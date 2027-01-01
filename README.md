# Siri-Qwen-Bridge

通过苹果官方 **App Intents / App Shortcuts** 从 Siri 自定义短语启动，调用阿里云百炼千问模型并返回回答的 iPhone 应用。

> 本项目仅使用苹果官方开发框架与模型官方 API，不拦截系统、不安装证书、不替换 Siri 底层模型。

## 一、当前完成状态（第一阶段）

| 模块 | 状态 | 说明 |
| --- | --- | --- |
| Xcode 工程 | 已完成 | `SiriQwenBridge.xcodeproj`，iOS 17.0+，Swift 5.0，无第三方依赖 |
| Siri 快捷指令 | 已完成 | 「使用 Siri-Qwen-Bridge 提问」，不强制打开 App 页面 |
| 语音追问 | 已完成 | 由系统 `requestValueDialog` 追问并收集问题 |
| 千问接入 | 已完成 | 百炼 OpenAI 兼容 `/chat/completions`，默认 `qwen3.7-flash` |
| 回答展示与朗读 | 已完成 | `ProvidesDialog` 返回 Siri 朗读文本与界面显示文本，并保存到主界面「最近回答」 |
| 错误处理 | 已完成 | 空问题、网络、超时、鉴权、限流、模型不可用、解析失败均给出中文提示 |
| 中英双语 | 已完成 | `Localizable.strings`（zh-Hans / en） |
| 安全密钥方案 | 已完成 | 推荐后端代理；临时 Key 模式仅用于真机测试，凭据存钥匙串 |
| 云端免签名构建 | 已完成 | `.github/workflows/ios-build.yml`，用云端 Mac 验证编译 |
| GPT / Gemini | 未实现 | 第二阶段规划，统一接口已预留 |

### 目录结构

```
SiriQwenBridge/
├── App/        SiriQwenBridgeApp.swift、Info.plist、Assets.xcassets
├── Intents/    AskAIIntent.swift、SiriShortcuts.swift
├── AI/         AIProvider.swift、AIConfiguration.swift、AIError.swift、AIService.swift
│   └── Providers/QwenProvider.swift   （千问独立文件）
├── Services/   SettingsStore.swift、KeychainStore.swift
├── Views/      ContentView.swift、SettingsView.swift
└── Resources/  zh-Hans.lproj / en.lproj 本地化
server/cloudflare-worker/               可选代理后端
.github/workflows/ios-build.yml         云端免签名编译
```

## 二、关于 Siri 语音交互的真实能力边界

苹果官方 App Intents 有两条硬性限制，本工程已按官方允许的方式适配：

1. **快捷指令短语不能包含开放式自由文本参数**。因此短语注册为「使用 Siri-Qwen-Bridge 提问」，不把问题拼在短语里；Siri 会通过参数追问提示「你想问什么？」来收集你的问题。
2. **第三方 App 不能接管原版 Siri，也不能替换 Siri 底层模型**，更不能强制显示全屏原生 Siri 界面。本工程设置 `openAppWhenRun = false`，执行完成后通过 `ProvidesDialog` 让 Siri 朗读回答，尽可能保持原生语音体验；完整长回答可在 App 主界面查看。
3. 长回答在朗读时会自动精简并限制长度，避免超出 Siri 对话播报的合理范围。

## 三、API Key 安全配置（重要）

阿里云百炼官方明确要求：**不要在移动 App 客户端配置或使用长期有效的 API Key**。因此提供两种方式：

### 方式 A：自建代理（推荐，正式使用方式）

真实 `DASHSCOPE_API_KEY` 只保存在 Cloudflare Workers 的环境变量中，App 里只填代理地址和可选访问令牌。

1. 注册 Cloudflare 账号，进入 Workers & Pages，创建 Worker，把 `server/cloudflare-worker/index.js` 内容粘贴进去并部署。
2. 在 Worker 的「设置 → 变量和机密」中添加机密：
   - `DASHSCOPE_API_KEY`：百炼控制台创建（地域需与 `DASHSCOPE_BASE_URL` 一致，华北2北京默认为 `https://dashscope.aliyuncs.com/compatible-mode/v1`）
   - `PROXY_ACCESS_TOKEN`：自己随意设定的一串随机字符串，用于保护代理
3. App「设置 → 连接方式」选「推荐：自建代理」，代理地址填 `https://<你的 Worker 域名>/v1/chat/completions`，访问令牌填与上面一致的字符串。
4. 点「测试连接」，看到一句话回复即配置成功。

密钥不会进入本仓库；`.gitignore` 已排除 `.env*`、`wrangler.toml.local` 等敏感文件。

### 方式 B：临时 API Key（仅真机临时测试）

百炼控制台可生成临时 API Key（最长 1800 秒）。App「设置」切换为「仅测试：临时 API Key」，粘贴后测试。该密钥仅存于 iOS 钥匙串（`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`），不写入 UserDefaults、plist 或源码。**不要在此处填写长期有效的 API Key。**

### 模型名称

默认 `qwen3.7-flash`（速度快，适合语音问答）。可在设置中改为百炼控制台已开通的其他模型 ID，例如 `qwen4-max`、`qwen3.8-flash`、`qwen3.7-plus`。若提示「模型不可用或额度不足」，请核对百炼控制台的模型开通与地域。

## 四、云端编译与验证

### 1. 免签名编译验证（免费，无需 Apple 账号）

把本目录内容上传到 GitHub 仓库 `main` 分支后，GitHub Actions 会自动在云端 Mac 上执行：

```
xcodebuild -project SiriQwenBridge.xcodeproj -scheme Siri-Qwen-Bridge \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

这一步只验证 **Swift 代码与工程配置能否编译通过**，不生成可安装到 iPhone 的包。公开仓库的 macOS runner 有免费额度。

### 2. 真机安装与签名条件区分

| 场景 | 费用 | 条件 | 能否用云端完成 |
| --- | --- | --- | --- |
| 云端模拟器编译检查 | 免费 | GitHub 公开仓库 | 可以 |
| 真机调试（免费 Apple ID） | 免费 | 需要一台 Mac 运行 Xcode，用数据线把 App 装到 iPhone；签名 7 天过期 | 不可以，个人免费签名需本地设备信任 |
| 真机分发 / TestFlight | 约 ¥688/年（Apple Developer Program） | 付费开发者账号 + App Store Connect | 可以，云端 Mac 可签名导出 IPA |
| App Store 上架 | 同上 | 付费账号 + 审核 + 隐私清单 | 可以 |

> 说明：Siri 快捷指令必须把 App 真正安装到 iPhone 上才能验证。因此「云端免签名编译通过」之后，真机 Siri 测试仍需要付费开发者账号配合云端签名，或一台 Mac 做免费个人签名。

## 五、第二阶段规划（尚未实现）

- `AI/Providers/GPTProvider.swift`：OpenAI 官方 Chat Completions
- `AI/Providers/GeminiProvider.swift`：Google Gemini 官方 generateContent
- 遵循统一的 `AIProvider` 协议，各自独立文件，在 `AIService` 中按配置切换
- 均通过同一代理后端转发，避免客户端保存任何长期密钥

## 六、隐私说明

问题文本会发送至你配置的百炼（或其兼容接口）以生成回答；使用代理模式时，代理服务会看到问题与回答。请勿在设置中填入来源不明的代理地址。
