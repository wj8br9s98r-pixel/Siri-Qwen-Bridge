import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: SettingsStore
    @State private var isTesting = false
    @State private var statusMessage: String?

    var body: some View {
        Form {
            Section("连接方式") {
                Picker("", selection: $settings.mode) {
                    Text("推荐：自建代理（API Key 仅保存在服务器）")
                        .tag(AIConnectionMode.proxy)
                    Text("仅测试：临时 API Key（最长 1800 秒）")
                        .tag(AIConnectionMode.temporaryKey)
                }
                .pickerStyle(.inline)
            }

            if settings.mode == .proxy {
                Section("代理地址") {
                    TextField("例如 https://example.workers.dev/v1/chat/completions",
                              text: $settings.proxyEndpoint)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("代理访问令牌（可选）", text: $settings.proxyToken)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            } else {
                Section("临时 API Key") {
                    SecureField("临时 API Key", text: $settings.temporaryKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("仅用于真机临时测试，请勿使用长期有效的密钥。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section("模型") {
                TextField("模型", text: $settings.model)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            Section {
                Button {
                    testConnection()
                } label: {
                    Text(isTesting ? "测试中…" : "测试连接")
                }
                .disabled(isTesting)

                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }

        }
        .navigationTitle("连接设置")
        .tint(.primary)
        .onChange(of: settings.mode) { _ in settings.persist() }
        .onChange(of: settings.proxyEndpoint) { _ in settings.persist() }
        .onChange(of: settings.proxyToken) { _ in settings.persist() }
        .onChange(of: settings.temporaryKey) { _ in settings.persist() }
        .onChange(of: settings.model) { _ in settings.persist() }
    }

    private func testConnection() {
        settings.persist()
        isTesting = true
        statusMessage = nil
        Task {
            do {
                let answer = try await AIService.shared.ask(
                    String(localized: "你好，请用一句话回复。"),
                    saveToHistory: false
                )
                statusMessage = answer
            } catch let error as AIError {
                statusMessage = error.spokenDescription
            } catch {
                statusMessage = String(localized: "模型服务返回错误")
            }
            isTesting = false
        }
    }
}
