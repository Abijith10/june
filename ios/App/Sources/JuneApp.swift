import SwiftUI
import GlassesKit

@main
struct JuneApp: App {
    @StateObject private var glasses: GlassesService
    @StateObject private var providers = ProviderManager.shared
    @StateObject private var hermes: HermesService
    @StateObject private var router = AppRouter.shared
    /// One shared assistant session — wake word, skip, and LiveAIView share it.
    @StateObject private var session = RealtimeSession()
    @StateObject private var wakeListener = WakeWordListener.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        _glasses = StateObject(wrappedValue: GlassesService())
        _hermes = StateObject(wrappedValue: HermesService())
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(glasses)
                .environmentObject(providers)
                .environmentObject(hermes)
                .environmentObject(router)
                .environmentObject(session)
                .environmentObject(wakeListener)
                .onOpenURL { url in glasses.handleCallbackURL(url) }
                .onAppear(perform: configure)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active, .background:
                if wakeListener.enabled { wakeListener.start() }
                if phase == .active {
                    hermes.resyncOnForeground()
                    MediaRemoteController.shared.beginOwnership(live: session.status == .live)
                }
            case .inactive:
                break
            @unknown default:
                break
            }
        }
    }

    private func configure() {
        let session = self.session
        let hermes = self.hermes
        if hermes.isConfigured { hermes.connect() }

        // Claim Now Playing so glasses skip reaches June even before Live starts.
        MediaRemoteController.shared.beginOwnership(live: false)

        let startLive: () -> Void = { [providers, glasses] in
            router.liveAIWoke = true
            MediaRemoteController.shared.setLiveActive(true)
            if session.status != .connecting && session.status != .live {
                let hermesReady = hermes.state == .connected
                session.start(
                    instructions: LiveAIMode.standard.instructions
                        + GlassesTools.instructionsAddendum
                        + PhoneTools.instructionsAddendum
                        + (hermesReady ? HermesTools.instructionsAddendum : HermesTools.unavailableInstructions),
                    providers: providers, glasses: glasses,
                    injectFrames: glasses.isAvailable,
                    tools: GlassesTools.all + PhoneTools.all + (hermesReady ? HermesTools.all : []))
            }
        }

        let stopLive: () -> Void = {
            session.stop()
            MediaRemoteController.shared.setLiveActive(false)
        }

        wakeListener.onWake = startLive
        NotificationCenter.default.addObserver(
            forName: .startLiveAI, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated(startLive)
        }

        // Temple tap during live DAT camera → toggle Live AI.
        glasses.onStreamPrivacyTap = { [session] in
            if session.status == .live || session.status == .connecting {
                stopLive()
            } else {
                startLive()
            }
        }

        // Glasses skip (next track) → start Hermes Live AI.
        MediaRemoteController.shared.onSkipToAgent = startLive
        MediaRemoteController.shared.onToggleWhileLive = stopLive

        session.toolHandler = { [weak hermes] name, argumentsJSON in
            await hermes?.handleToolCall(name: name, argumentsJSON: argumentsJSON)
                ?? #"{"error":"Hermes is not available"}"#
        }
        hermes.onLateReply = { [weak session] reply in
            session?.announce("Hermes has finished working. Relay this answer to the user: \(reply)")
        }
        if wakeListener.enabled { wakeListener.start() }
    }
}
