import SwiftUI
import DesignSystem
import AIProviders
import GlassesKit
import Inject

struct SettingsView: View {
    @EnvironmentObject private var providers: ProviderManager
    @EnvironmentObject private var glasses: GlassesService
    @EnvironmentObject private var wakeListener: WakeWordListener
    @Environment(\.dismiss) private var dismiss
    @ObserveInjection var inject

    /// Hidden when embedded as a tab (there's no sheet to dismiss).
    var showsDoneButton = true

    struct ModelOption { let id: String; let title: String; let subtitle: String }
    /// Selectable OpenAI Realtime models (default voice path).
    static let openAILiveModels: [ModelOption] = [
        .init(id: "gpt-realtime", title: "OpenAI Realtime", subtitle: "Low-latency voice (recommended)"),
        .init(id: "gpt-4o-realtime-preview", title: "OpenAI · GPT-4o Realtime", subtitle: "Preview realtime model")
    ]
    /// Selectable Gemini Live models (optional alternate).
    static let geminiLiveModels: [ModelOption] = [
        .init(id: "gemini-3.1-flash-live-preview", title: "Gemini Live · Flash 3.1", subtitle: "Current low-latency voice model"),
        .init(id: "gemini-2.5-flash-native-audio-preview-12-2025", title: "Gemini Live · Native Audio", subtitle: "Natural expressive voice · preview")
    ]
    /// On-device Gemma models — shown disabled (local support coming soon).
    static let gemmaModels: [ModelOption] = [
        .init(id: "gemma-3n-e2b", title: "Gemma 4 · E2B", subtitle: "On-device · offline"),
        .init(id: "gemma-3n-e4b", title: "Gemma 4 · E4B", subtitle: "On-device · offline")
    ]

    var body: some View {
        NavigationStack {
            List {
                deviceSection
                providerSection
                voiceSection
                handsFreeSection
                keysSection
                aboutSection
            }
            .scrollContentBackground(.hidden)
            .contentMargins(.bottom, 90, for: .scrollContent)
            .background(Theme.Palette.canvas.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if showsDoneButton {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { dismiss() }
                            .foregroundStyle(Theme.Palette.textPrimary)
                    }
                }
            }
        }
        .preferredColorScheme(.light)
        .enableInjection()
    }

    private func modelRow(_ title: String, _ subtitle: String, selected: Bool, trailing: String?) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(Theme.Palette.textPrimary)
                Text(subtitle).font(Theme.Font.readout(11)).foregroundStyle(Theme.Palette.textMuted)
            }
            Spacer()
            if let trailing {
                Text(trailing).font(Theme.Font.readout(11)).foregroundStyle(Theme.Palette.textMuted)
            } else if selected {
                Image(systemName: "checkmark").foregroundStyle(Theme.Palette.accent)
            }
        }
    }

    private var deviceSection: some View {
        Section {
            HStack {
                Text("Glasses")
                Spacer()
                StatusBadge(glassesStatus.0, color: glassesStatus.1)
            }
        } header: { sectionHeader("Device") }
        .listRowBackground(Theme.Palette.surface)
        .foregroundStyle(Theme.Palette.textPrimary)
    }

    private var glassesStatus: (String, Color) {
        guard glasses.isAvailable else { return ("unavailable", Theme.Palette.textMuted) }
        switch glasses.registration {
        case .registered:
            return glasses.hasActiveDevice ? ("connected", Theme.Palette.positive) : ("linked · turn on glasses", Theme.Palette.accent)
        case .registering:
            return ("connecting…", Theme.Palette.accent)
        default:
            return ("not linked", Theme.Palette.textMuted)
        }
    }

    private var providerSection: some View {
        Section {
            Picker("Provider", selection: $providers.visionVendor) {
                ForEach(AIVendor.allCases, id: \.self) { vendor in
                    Text(vendor.displayName).tag(vendor)
                }
            }
            .tint(Theme.Palette.accent)

            NavigationLink {
                ModelPickerView(vendor: providers.visionVendor)
            } label: {
                HStack {
                    Text("Model")
                    Spacer()
                    Text(providers.model(for: providers.visionVendor))
                        .font(Theme.Font.readout(12))
                        .foregroundStyle(Theme.Palette.textSecondary)
                }
            }
        } header: { sectionHeader("AI Provider") } footer: {
            Text("Used for image recognition and chat. Realtime voice defaults to OpenAI — pick the model under Voice.")
                .foregroundStyle(Theme.Palette.textMuted)
        }
        .listRowBackground(Theme.Palette.surface)
        .foregroundStyle(Theme.Palette.textPrimary)
    }

    private var voiceSection: some View {
        Section {
            Picker("Voice provider", selection: Binding(
                get: { providers.realtimeVendor },
                set: { newValue in
                    providers.realtimeVendor = newValue
                    if newValue == .openAI {
                        providers.realtimeModel = "gpt-realtime"
                    } else if newValue == .gemini {
                        providers.realtimeModel = "gemini-3.1-flash-live-preview"
                    }
                }
            )) {
                Text("OpenAI").tag(AIVendor.openAI)
                Text("Gemini Live").tag(AIVendor.gemini)
            }
            .tint(Theme.Palette.accent)

            ForEach(providers.realtimeVendor == .openAI ? Self.openAILiveModels : Self.geminiLiveModels, id: \.id) { model in
                Button {
                    providers.realtimeModel = model.id
                } label: {
                    modelRow(model.title, model.subtitle, selected: providers.realtimeModel == model.id, trailing: nil)
                }
            }
            ForEach(Self.gemmaModels, id: \.id) { model in
                modelRow(model.title, model.subtitle, selected: false, trailing: "Soon")
                    .foregroundStyle(Theme.Palette.textMuted)
            }

            Toggle("Wake word (phone mic only)", isOn: $wakeListener.enabled)
                .tint(Theme.Palette.accent)

            if wakeListener.enabled {
                TextField("Wake phrase, e.g. hey june / junebug / junesy", text: $wakeListener.phrase)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(Theme.Palette.textPrimary)
            }
        } header: { sectionHeader("Voice") } footer: {
            Text("Glasses skip starts Live AI → Hermes while June owns Now Playing. Optional phone-mic wake word is off by default. Siri: “Talk to June”.")
                .foregroundStyle(Theme.Palette.textMuted)
        }
        .listRowBackground(Theme.Palette.surface)
        .foregroundStyle(Theme.Palette.textPrimary)
    }

    private var handsFreeSection: some View {
        Section {
            triggerRow("Glasses skip", "Double-tap / next track while June is Now Playing → starts Live AI and Hermes.")
            triggerRow("Siri / Shortcuts", "“Hey Siri, talk to June” — opens the app and starts Live AI.")
            triggerRow("Action Button / Back Tap", "Shortcuts → Talk to June.")
            triggerRow("Temple tap while camera is live", "DAT stream pause → toggles Live AI. Cannot cold-start the app.")
        } header: { sectionHeader("Hands-free triggers") } footer: {
            Text("June claims Now Playing so glasses skip reaches Hermes. That trades idle Spotify AVRCP while the app is active.")
                .foregroundStyle(Theme.Palette.textMuted)
        }
        .listRowBackground(Theme.Palette.surface)
        .foregroundStyle(Theme.Palette.textPrimary)
    }

    private func triggerRow(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).foregroundStyle(Theme.Palette.textPrimary)
            Text(detail)
                .font(Theme.Font.readout(11))
                .foregroundStyle(Theme.Palette.textMuted)
        }
    }

    private var keysSection: some View {
        Section {
            ForEach(AIVendor.allCases, id: \.self) { vendor in
                NavigationLink {
                    APIKeyEntryView(vendor: vendor)
                } label: {
                    HStack {
                        Text(vendor.displayName)
                        Spacer()
                        if providers.hasKey(for: vendor) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.Palette.positive)
                        } else {
                            Text("not set")
                                .font(Theme.Font.readout(12))
                                .foregroundStyle(Theme.Palette.textMuted)
                        }
                    }
                }
            }
        } header: { sectionHeader("API Keys") }
        .listRowBackground(Theme.Palette.surface)
        .foregroundStyle(Theme.Palette.textPrimary)
    }

    private var aboutSection: some View {
        Section {
            HStack { Text("Version"); Spacer(); Text("0.0.1").foregroundStyle(Theme.Palette.textSecondary) }
        } header: { sectionHeader("About") }
        .listRowBackground(Theme.Palette.surface)
        .foregroundStyle(Theme.Palette.textPrimary)
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Theme.Font.readout(11))
            .tracking(1.5)
            .foregroundStyle(Theme.Palette.textSecondary)
    }
}

/// Secure entry for one vendor's API key.
struct APIKeyEntryView: View {
    let vendor: AIVendor
    @EnvironmentObject private var providers: ProviderManager
    @Environment(\.dismiss) private var dismiss
    @State private var draft: String = ""

    var body: some View {
        List {
            Section {
                SecureField("Paste your \(vendor.displayName) API key", text: $draft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(Theme.Palette.textPrimary)
            } footer: {
                Text(footerHint).foregroundStyle(Theme.Palette.textMuted)
            }
            .listRowBackground(Theme.Palette.surface)

            Section {
                Button("Save") {
                    providers.setAPIKey(draft, for: vendor)
                    dismiss()
                }
                .foregroundStyle(Theme.Palette.accent)
                if providers.hasKey(for: vendor) {
                    Button("Remove key", role: .destructive) {
                        providers.setAPIKey("", for: vendor)
                        draft = ""
                        dismiss()
                    }
                }
            }
            .listRowBackground(Theme.Palette.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.Palette.canvas.ignoresSafeArea())
        .navigationTitle(vendor.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { draft = providers.apiKey(for: vendor) }
        .preferredColorScheme(.light)
    }

    private var footerHint: String {
        switch vendor {
        case .gemini: return "Get a key at aistudio.google.com/apikey"
        case .openAI: return "Get a key at platform.openai.com/api-keys"
        case .claude: return "Get a key at console.anthropic.com"
        case .openRouter: return "Get a key at openrouter.ai/keys"
        }
    }
}

/// Fetches and lists every model the provider exposes; tap to select.
/// Falls back to manual entry if there's no key or the fetch fails.
struct ModelPickerView: View {
    let vendor: AIVendor
    @EnvironmentObject private var providers: ProviderManager
    @Environment(\.dismiss) private var dismiss

    @State private var models: [AIModelInfo] = []
    @State private var loading = false
    @State private var loadError: String?
    @State private var search = ""
    @State private var manual = ""

    private var filtered: [AIModelInfo] {
        guard !search.isEmpty else { return models }
        return models.filter { $0.id.localizedCaseInsensitiveContains(search) || $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        List {
            if loading {
                Section { HStack { ProgressView().tint(Theme.Palette.accent); Text("Loading models…").foregroundStyle(Theme.Palette.textSecondary) } }
                    .listRowBackground(Theme.Palette.surface)
            }

            if let loadError {
                Section {
                    Text(loadError).font(Theme.Font.body(14)).foregroundStyle(Theme.Palette.live)
                    TextField("Model id", text: $manual)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Button("Use \"\(manual.isEmpty ? vendor.defaultModel : manual)\"") {
                        providers.setModel(manual.isEmpty ? vendor.defaultModel : manual, for: vendor); dismiss()
                    }.foregroundStyle(Theme.Palette.accent)
                } header: { Text("Manual entry") }
                .listRowBackground(Theme.Palette.surface)
            }

            if !models.isEmpty {
                Section {
                    ForEach(filtered) { model in
                        Button { providers.setModel(model.id, for: vendor); dismiss() } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(model.name).foregroundStyle(Theme.Palette.textPrimary)
                                    if model.name != model.id {
                                        Text(model.id).font(Theme.Font.readout(11)).foregroundStyle(Theme.Palette.textMuted)
                                    }
                                }
                                Spacer()
                                if providers.model(for: vendor) == model.id {
                                    Image(systemName: "checkmark").foregroundStyle(Theme.Palette.accent)
                                }
                            }
                        }
                    }
                } header: { Text("\(models.count) models") }
                .listRowBackground(Theme.Palette.surface)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.Palette.canvas.ignoresSafeArea())
        .navigationTitle("\(vendor.displayName) Model")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Filter models")
        .preferredColorScheme(.light)
        .task { await load() }
    }

    private func load() async {
        let key = providers.apiKey(for: vendor)
        manual = providers.model(for: vendor)
        guard !key.isEmpty else {
            loadError = "Add your \(vendor.displayName) API key first to load the model list."
            return
        }
        loading = true
        defer { loading = false }
        do {
            models = try await listModels(vendor, apiKey: key)
            if models.isEmpty { loadError = "No models returned." }
        } catch {
            loadError = (error as? AIProviderError)?.errorDescription ?? error.localizedDescription
        }
    }
}
