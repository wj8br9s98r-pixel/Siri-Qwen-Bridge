import Foundation

/// 统一的 AI 模型接口。
/// 第一阶段只实现 QwenProvider；第二阶段新增 GPTProvider、GeminiProvider 时，
/// 各自独立文件并遵循本协议，无需改动 Intents 层。
protocol AIProvider: Sendable {
    var identifier: String { get }
    var displayName: String { get }

    func answer(question: String, configuration: AIConfiguration) async throws -> String
}
