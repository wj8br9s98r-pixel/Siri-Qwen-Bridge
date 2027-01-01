import Foundation
import SwiftUI

struct LatestQA: Codable, Sendable {
    let question: String
    let answer: String
    let date: Date
}

@MainActor
final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    @Published var mode: AIConnectionMode = .proxy
    @Published var proxyEndpoint: String = ""
    @Published var directBaseURL: String = AIConfiguration.defaultDirectBaseURL
    @Published var model: String = AIConfiguration.defaultModel
    @Published var proxyToken: String = ""
    @Published var temporaryKey: String = ""
    @Published var latestQA: LatestQA?

    private let defaults = UserDefaults.standard
    private enum StorageKey {
        static let mode = "mode"
        static let proxyEndpoint = "proxyEndpoint"
        static let directBaseURL = "directBaseURL"
        static let model = "model"
        static let latestQA = "latestQA"
        static let proxyToken = "proxyToken"
        static let temporaryKey = "temporaryKey"
    }

    private init() {
        mode = AIConnectionMode(rawValue: defaults.string(forKey: StorageKey.mode) ?? "") ?? .proxy
        proxyEndpoint = defaults.string(forKey: StorageKey.proxyEndpoint) ?? ""
        directBaseURL = defaults.string(forKey: StorageKey.directBaseURL) ?? AIConfiguration.defaultDirectBaseURL
        model = defaults.string(forKey: StorageKey.model) ?? AIConfiguration.defaultModel
        if let data = defaults.data(forKey: StorageKey.latestQA),
           let decoded = try? JSONDecoder().decode(LatestQA.self, from: data) {
            latestQA = decoded
        }
        proxyToken = KeychainStore.get(StorageKey.proxyToken) ?? ""
        temporaryKey = KeychainStore.get(StorageKey.temporaryKey) ?? ""
    }

    /// 将非敏感设置写入 UserDefaults，将凭据写入钥匙串。
    func persist() {
        defaults.set(mode.rawValue, forKey: StorageKey.mode)
        defaults.set(proxyEndpoint, forKey: StorageKey.proxyEndpoint)
        defaults.set(directBaseURL, forKey: StorageKey.directBaseURL)
        defaults.set(model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                     ? AIConfiguration.defaultModel
                     : model.trimmingCharacters(in: .whitespacesAndNewlines),
                     forKey: StorageKey.model)
        KeychainStore.set(proxyToken, for: StorageKey.proxyToken)
        KeychainStore.set(temporaryKey, for: StorageKey.temporaryKey)
    }

    func saveLatest(question: String, answer: String) {
        let record = LatestQA(question: question, answer: answer, date: Date())
        latestQA = record
        if let data = try? JSONEncoder().encode(record) {
            defaults.set(data, forKey: StorageKey.latestQA)
        }
    }

    func effectiveModel() -> String {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? AIConfiguration.defaultModel : trimmed
    }

    func currentConfiguration() throws -> AIConfiguration {
        switch mode {
        case .proxy:
            let urlString = proxyEndpoint.trimmingCharacters(in: .whitespacesAndNewlines)
            guard urlString.hasPrefix("https://"), let url = URL(string: urlString) else {
                throw AIError.invalidEndpoint
            }
            let token = proxyToken.trimmingCharacters(in: .whitespacesAndNewlines)
            return AIConfiguration(
                mode: .proxy,
                model: effectiveModel(),
                endpoint: url,
                credential: token.isEmpty ? nil : token,
                timeout: AIConfiguration.defaultTimeout
            )

        case .temporaryKey:
            let key = temporaryKey.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty else { throw AIError.notConfigured }
            let base = directBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            guard base.hasPrefix("https://"), let url = URL(string: base + "/chat/completions") else {
                throw AIError.invalidEndpoint
            }
            return AIConfiguration(
                mode: .temporaryKey,
                model: effectiveModel(),
                endpoint: url,
                credential: key,
                timeout: AIConfiguration.defaultTimeout
            )
        }
    }
}
