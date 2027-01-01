/**
 * Siri-Qwen-Bridge 轻量代理（Cloudflare Workers）
 *
 * 作用：让阿里云百炼 API Key 只保存在服务端环境变量中，
 * iPhone App 仅保存此代理地址与可选的访问令牌。
 *
 * 需在 Cloudflare 控制台配置 Secrets：
 *   DASHSCOPE_API_KEY    百炼 API Key（必填，与 DASHSCOPE_BASE_URL 地域一致）
 *   PROXY_ACCESS_TOKEN   自定义访问令牌（建议填写，App 端需填同样令牌）
 *   DASHSCOPE_BASE_URL   可选，默认华北2（北京）共享域名
 */

const SYSTEM_PROMPT =
  '你是简洁、准确的中文 AI 助手。回答尽量简短自然，适合语音朗读，不要使用 Markdown 格式。';

function jsonResponse(payload, status) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store'
    }
  });
}

export default {
  async fetch(request, env) {
    if (request.method !== 'POST') {
      return jsonResponse({ error: { message: 'Method not allowed' } }, 405);
    }

    const url = new URL(request.url);
    if (url.pathname !== '/v1/chat/completions') {
      return jsonResponse({ error: { message: 'Not found' } }, 404);
    }

    if (env.PROXY_ACCESS_TOKEN) {
      const auth = request.headers.get('Authorization') || '';
      if (auth !== `Bearer ${env.PROXY_ACCESS_TOKEN}`) {
        return jsonResponse({ error: { message: 'Unauthorized' } }, 401);
      }
    }

    if (!env.DASHSCOPE_API_KEY) {
      return jsonResponse({ error: { message: 'Server API key not configured' } }, 500);
    }

    const raw = await request.text();
    if (raw.length > 16 * 1024) {
      return jsonResponse({ error: { message: 'Payload too large' } }, 413);
    }

    let parsed;
    try {
      parsed = JSON.parse(raw);
    } catch {
      return jsonResponse({ error: { message: 'Invalid JSON' } }, 400);
    }

    const model =
      typeof parsed.model === 'string' && /^[a-zA-Z0-9._-]{1,80}$/.test(parsed.model)
        ? parsed.model
        : 'qwen3.7-flash';

    const userText = (Array.isArray(parsed.messages) ? parsed.messages : [])
      .filter((m) => m && m.role === 'user' && typeof m.content === 'string')
      .map((m) => m.content)
      .join('\n')
      .trim();

    if (!userText || userText.length > 2000) {
      return jsonResponse({ error: { message: 'Empty or too long question' } }, 400);
    }

    const upstream = `${(env.DASHSCOPE_BASE_URL || 'https://dashscope.aliyuncs.com/compatible-mode/v1').replace(/\/$/, '')}/chat/completions`;

    const upstreamResponse = await fetch(upstream, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${env.DASHSCOPE_API_KEY}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        model,
        messages: [
          { role: 'system', content: SYSTEM_PROMPT },
          { role: 'user', content: userText }
        ],
        temperature: 0.7
      })
    });

    if (!upstreamResponse.ok) {
      // 不回传上游原始响应体，避免泄露内部信息；仅透传状态码供 App 分类提示。
      return jsonResponse(
        { error: { message: 'Upstream model service error', status: upstreamResponse.status } },
        upstreamResponse.status
      );
    }

    return new Response(await upstreamResponse.text(), {
      status: 200,
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        'Cache-Control': 'no-store'
      }
    });
  }
};
