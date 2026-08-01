import Foundation
import SwiftUI
import AIProviders

/// Owns the user's AI provider selection and API keys, and builds the active
/// `ChatVisionProvider` for vision/chat features. Keys live in the Keychain;
/// vendor + per-vendor model live in UserDefaults.
@MainActor
final class ProviderManager: ObservableObject {
    static let shared = ProviderManager()

    @Published var visionVendor: AIVendor {
        didSet { defaults.set(visionVendor.rawValue, forKey: Keys.visionVendor) }
    }

    /// Which provider powers Live AI realtime voice. Default: OpenAI Realtime.
    @Published var realtimeVendor: AIVendor {
        didSet { defaults.set(realtimeVendor.rawValue, forKey: Keys.realtimeVendor) }
    }

    /// The realtime model Live AI / Live Translate connect to (per current vendor).
    @Published var realtimeModel: String {
        didSet { defaults.set(realtimeModel, forKey: Keys.realtimeModel) }
    }

    /// Default realtime model — OpenAI Realtime for voice.
    static let defaultRealtimeModel = "gpt-realtime"

    /// Curated OpenAI Realtime models offered in Settings.
    static let knownOpenAIRealtimeModels = ["gpt-realtime", "gpt-4o-realtime-preview"]

    /// Curated Gemini Live models (optional alternate).
    static let knownGeminiRealtimeModels = ["gemini-3.1-flash-live-preview", "gemini-2.5-flash-native-audio-preview-12-2025"]

    /// Per-vendor selected model id.
    @Published private(set) var models: [AIVendor: String]

    private let defaults = UserDefaults.standard
    private enum Keys {
        static let visionVendor = "vision_vendor"
        static let realtimeVendor = "realtime_vendor"
        static let realtimeModel = "realtime_model"
        static func model(_ v: AIVendor) -> String { "model_\(v.rawValue)" }
        static func key(_ v: AIVendor) -> String { "apikey_\(v.rawValue)" }
    }

    private init() {
        let savedVendor = defaults.string(forKey: Keys.visionVendor).flatMap(AIVendor.init) ?? .gemini
        self.visionVendor = savedVendor
        // Live AI defaults to OpenAI Realtime.
        let savedRealtimeVendor = defaults.string(forKey: Keys.realtimeVendor).flatMap(AIVendor.init) ?? .openAI
        let realtimeVendor: AIVendor = (savedRealtimeVendor == .openAI || savedRealtimeVendor == .gemini)
            ? savedRealtimeVendor
            : .openAI
        self.realtimeVendor = realtimeVendor
        defaults.set(realtimeVendor.rawValue, forKey: Keys.realtimeVendor)
        var rtModel = defaults.string(forKey: Keys.realtimeModel) ?? Self.defaultRealtimeModel
        if realtimeVendor == .openAI, !Self.knownOpenAIRealtimeModels.contains(rtModel) {
            rtModel = Self.defaultRealtimeModel
        } else if realtimeVendor == .gemini, !Self.knownGeminiRealtimeModels.contains(rtModel) {
            rtModel = "gemini-3.1-flash-live-preview"
        }
        self.realtimeModel = rtModel
        var loaded: [AIVendor: String] = [:]
        for vendor in AIVendor.allCases {
            loaded[vendor] = defaults.string(forKey: Keys.model(vendor)) ?? vendor.defaultModel
        }
        self.models = loaded
    }

    // MARK: Models

    /// Model ids that only work on non-chat endpoints (Realtime/audio/etc.). If one
    /// was ever selected for vision, fall back to the vendor's default chat model so
    /// requests don't 404 with "This is not a chat model."
    private static let nonChatMarkers = ["realtime", "audio", "tts", "whisper", "embedding", "transcribe", "dall-e", "image"]

    func model(for vendor: AIVendor) -> String {
        let saved = models[vendor] ?? vendor.defaultModel
        if Self.nonChatMarkers.contains(where: saved.lowercased().contains) { return vendor.defaultModel }
        return saved
    }

    func setModel(_ model: String, for vendor: AIVendor) {
        models[vendor] = model
        defaults.set(model, forKey: Keys.model(vendor))
    }

    // MARK: API keys (Keychain)

    func apiKey(for vendor: AIVendor) -> String {
        KeychainStore.get(Keys.key(vendor)) ?? ""
    }

    func setAPIKey(_ key: String, for vendor: AIVendor) {
        KeychainStore.set(key, for: Keys.key(vendor))
        objectWillChange.send()
    }

    func hasKey(for vendor: AIVendor) -> Bool {
        !apiKey(for: vendor).isEmpty
    }

    /// API key for the realtime voice provider. Falls back to bundled keys from
    /// Config/Secrets.xcconfig → Info.plist when the user hasn't entered one.
    func realtimeAPIKey() -> String {
        let saved = apiKey(for: realtimeVendor)
        if !saved.isEmpty { return saved }
        switch realtimeVendor {
        case .openAI:
            return (Bundle.main.object(forInfoDictionaryKey: "OpenAILiveKey") as? String) ?? ""
        case .gemini:
            return (Bundle.main.object(forInfoDictionaryKey: "GeminiLiveKey") as? String) ?? ""
        default:
            return ""
        }
    }

    // MARK: Active provider

    /// The provider to use for vision/chat features, or nil if no key is set.
    func visionProvider() -> ChatVisionProvider? {
        let key = apiKey(for: visionVendor)
        guard !key.isEmpty else { return nil }
        return makeProvider(visionVendor, apiKey: key)
    }

    func currentModel() -> String { model(for: visionVendor) }
}
