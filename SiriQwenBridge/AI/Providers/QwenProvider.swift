import Foundation

/// 阿里云百炼（DashScope）千问 API 实现，使用官方 OpenAI 兼容 Chat Completions 接口。
/// - 代理模式：POST 用户配置的代理地址（由服务端持有真实 API Key）
/// - 临时密钥模式：POST https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions
struct QwenProvider: AIProvider {
    let identifier = "qwen"
    let displayName = "Qwen"

    func answer(question: String, configuration: AIConfiguration) async throws -> String {
        let cleaned = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { throw AIError.emptyQuestion }

        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = configuration.timeout

        if let credential = configuration.credential, !credential.isEmpty {
            request.setValue("Bearer \(credential)", forHTTPHeaderField: "Authorization")
        }

        let body: [String: Any] = [
            "model": configuration.model,
            "messages": [
                [
                    "role": "system",
                    "content": "你是简洁、准确的中文 AI 助手。回答尽量简短自然，适合语音朗读，不要使用 Markdown 格式。"
                ],
                ["role": "user", "content": cleaned]
            ],
            "temperature": 0.7
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])

        // 使用临时会话，避免在磁盘缓存中包含问答内容。
        let session = URLSession(configuration: .ephemeral)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .timedOut {
            throw AIError.timeout
        } catch {
            throw AIError.network
        }

        guard let http = response as? HTTPURLResponse else {
            throw AIError.network
        }

        switch http.statusCode {
        case 200..<300:
            break
        case 401, 403:
            throw AIError.unauthorized
        case 404:
            throw AIError.modelUnavailable
        case 429:
            throw AIError.rateLimited
        default:
            throw AIError.server(status: http.statusCode)
        }

        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AIError.decoding
        }
        guard let choices = object["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any] else {
            throw AIError.decoding
        }

        let content = Self.extractContent(message["content"])
        guard !content.isEmpty else { throw AIError.emptyAnswer }
        return content
    }

    /// 兼容字符串内容与分段数组内容两种返回形式。
    private static func extractContent(_ raw: Any?) -> String {
        if let text = raw as? String {
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let parts = raw as? [[String: Any]] {
            return parts.compactMap { $0["text"] as? String }
                .joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }
}
