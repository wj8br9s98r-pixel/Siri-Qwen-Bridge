import AppIntents
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var settings: SettingsStore
    @State private var tipVisible = true

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 24) {
                Text("Siri-Qwen-Bridge")
                    .font(.largeTitle.bold())

                SiriTipView(intent: AskAIIntent(), isVisible: $tipVisible)

                VStack(alignment: .leading, spacing: 12) {
                    Text("最近回答")
                        .font(.headline)
                        .foregroundStyle(.secondary)

                    if let record = settings.latestQA {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(record.question)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                                Text(record.answer)
                                    .font(.body)
                                    .textSelection(.enabled)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        Text("还没有问答记录")
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Text("说「嘿 Siri，使用 Siri-Qwen-Bridge 提问」，然后说出你的问题。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .tint(.primary)
            .toolbar {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                        .accessibilityLabel(Text("设置"))
                }
            }
        }
    }
}
