import Foundation

/// 面向用户的本地化错误，便于 Siri 直接朗读清晰原因。
enum AIError: LocalizedError, Equatable {
    case notConfigured
    case invalidEndpoint
    case emptyQuestion
    case network
    case timeout
    case unauthorized
    case rateLimited
    case modelUnavailable
    case server(status: Int)
    case emptyAnswer
    case decoding

    var spokenDescription: String {
        switch self {
        case .notConfigured:
            return String(localized: "请先在设置中配置代理地址或临时 API Key。")
        case .invalidEndpoint:
            return String(localized: "代理地址必须以 https:// 开头。")
        case .emptyQuestion:
            return String(localized: "请告诉我你想问的问题。")
        case .network:
            return String(localized: "网络错误，请检查连接后重试。")
        case .timeout:
            return String(localized: "请求超时，请稍后重试。")
        case .unauthorized:
            return String(localized: "身份验证失败，请检查代理令牌或临时 API Key。")
        case .rateLimited:
            return String(localized: "请求过于频繁，请稍后再试。")
        case .modelUnavailable:
            return String(localized: "模型不可用或额度不足，请检查百炼控制台。")
        case .server:
            return String(localized: "服务器返回错误")
        case .emptyAnswer:
            return String(localized: "AI 没有返回有效回答。")
        case .decoding:
            return String(localized: "无法解析服务器响应。")
        }
    }

    var errorDescription: String? { spokenDescription }
}
