import Foundation

/// 连接模式：
/// - proxy：推荐。API Key 只保存在自建服务端，App 仅保存代理地址与可选的代理访问令牌。
/// - temporaryKey：仅用于真机临时测试。使用百炼临时 API Key（最长 1800 秒），存于钥匙串。
enum AIConnectionMode: String, Codable, Sendable {
    case proxy
    case temporaryKey
}

struct AIConfiguration: Sendable {
    let mode: AIConnectionMode
    let model: String
    let endpoint: URL
    /// 代理模式下为代理访问令牌（可为空）；临时密钥模式下为百炼临时 API Key。
    let credential: String?
    let timeout: TimeInterval

    static let defaultModel = "qwen3.7-flash"
    static let defaultDirectBaseURL = "https://dashscope.aliyuncs.com/compatible-mode/v1"
    static let defaultTimeout: TimeInterval = 20
}
