import AppIntents
import Foundation

/// Siri 自定义短语触发的问答入口。
/// openAppWhenRun = false：尽可能保持 Siri 原生语音交互，不强制打开第三方页面。
struct AskAIIntent: AppIntent {
    static var title: LocalizedStringResource = "向千问提问"
    static var description = IntentDescription("通过 Siri-Qwen-Bridge 向 AI 提出问题。")
    static var openAppWhenRun = false

    @Parameter(
        title: "问题",
        requestValueDialog: "你想问什么？"
    )
    var question: String

    static var parameterSummary: some ParameterSummary {
        Summary("向千问提问：\(\.$question)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let cleanedQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedQuestion.isEmpty else {
            let message = String(localized: "请告诉我你想问的问题。")
            return .result(dialog: Self.dialog(full: message, supporting: message))
        }

        do {
            let answer = try await AIService.shared.ask(cleanedQuestion)
            return .result(dialog: Self.dialog(
                full: Self.spokenSummary(of: answer),
                supporting: Self.displayText(of: answer)
            ))
        } catch let error as AIError {
            return .result(dialog: Self.dialog(
                full: error.spokenDescription,
                supporting: error.spokenDescription
            ))
        } catch {
            let message = String(localized: "模型服务返回错误")
            return .result(dialog: Self.dialog(full: message, supporting: message))
        }
    }

    /// IntentDialog 只接受 LocalizedStringResource，运行时文本通过 stringLiteral 包装。
    private static func dialog(full: String, supporting: String) -> IntentDialog {
        IntentDialog(
            full: LocalizedStringResource(stringLiteral: full),
            supporting: LocalizedStringResource(stringLiteral: supporting)
        )
    }

    /// 适合 Siri 朗读的纯文本：去除 Markdown 标记、压平换行并限制长度。
    private static func spokenSummary(of answer: String) -> String {
        var text = answer
            .replacingOccurrences(of: "```", with: "")
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "`", with: "")
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "\n+", with: "。", options: .regularExpression)

        let limit = 360
        if text.count > limit {
            let end = text.index(text.startIndex, offsetBy: limit)
            text = String(text[..<end]) + String(localized: "……完整回答请在应用中查看。")
        }
        return text
    }

    /// 适合 Siri 界面显示的完整文本。
    private static func displayText(of answer: String) -> String {
        let limit = 1200
        if answer.count > limit {
            let end = answer.index(answer.startIndex, offsetBy: limit)
            return String(answer[..<end]) + String(localized: "……完整回答请在应用中查看。")
        }
        return answer
    }
}
