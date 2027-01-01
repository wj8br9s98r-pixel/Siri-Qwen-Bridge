import Foundation

/// 负责根据当前配置选择 Provider 并保存最近一次问答。
/// 第二阶段接入 GPT / Gemini 时，只需在此处按配置切换对应 Provider。
@MainActor
final class AIService {
    static let shared = AIService()

    private let provider: any AIProvider = QwenProvider()

    private init() {}

    func ask(_ question: String, saveToHistory: Bool = true) async throws -> String {
        let configuration = try SettingsStore.shared.currentConfiguration()
        let answer = try await provider.answer(question: question, configuration: configuration)
        if saveToHistory {
            SettingsStore.shared.saveLatest(question: question, answer: answer)
        }
        return answer
    }
}
