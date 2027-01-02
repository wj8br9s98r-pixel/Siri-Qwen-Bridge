import AppIntents

/// 安装 App 后系统自动发现这些快捷指令，无需手动注册。
/// 语音短语必须包含 .applicationName 令牌，且不包含开放式字符串参数；
/// 问题由系统的 requestValueDialog 追问收集。
/// 应用显示名为「千问」，所以短语读作「使用千问提问」等。
struct SiriShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AskAIIntent(),
            phrases: [
                "使用 \(.applicationName) 提问",
                "问一下 \(.applicationName)",
                "问 \(.applicationName)",
                "用 \(.applicationName) 回答",
                "Ask \(.applicationName)"
            ],
            shortTitle: "AI 问答",
            systemImageName: "sparkles"
        )
    }
}
