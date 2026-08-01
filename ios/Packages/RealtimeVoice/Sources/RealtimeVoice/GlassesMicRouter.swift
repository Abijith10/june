#if os(iOS)
import AVFoundation
import os.log

private let log = Logger(subsystem: "com.abijith.june", category: "GlassesMic")

/// Activates the Ray-Ban Meta microphone over Bluetooth HFP.
///
/// Meta DAT has no mic API — glasses audio is standard iOS HFP
/// (see https://wearables.developer.meta.com/docs/develop/dat/microphones-and-speakers/).
/// DAT "connected" only means the camera session; HFP is a separate Bluetooth route.
///
/// HFP and A2DP are mutually exclusive on the glasses. Prefer A2DP-friendly
/// sessions while idle (wake / music); use exclusive HFP only during Live AI.
public enum GlassesMicRouter {
    private static let nameHints = [
        "meta", "ray-ban", "rayban", "ray ban", "rb ", "sunglasses", "oakley"
    ]

    /// Best available glasses-like input, if any.
    public static func preferredGlassesInput(
        in session: AVAudioSession = .sharedInstance()
    ) -> AVAudioSessionPortDescription? {
        let inputs = session.availableInputs ?? []
        if let named = inputs.first(where: { input in
            input.portType == .bluetoothHFP
                && nameHints.contains { input.portName.lowercased().contains($0) }
        }) {
            return named
        }
        if let hfp = inputs.first(where: { $0.portType == .bluetoothHFP }) {
            return hfp
        }
        let fallbackTypes: Set<AVAudioSession.Port> = [.bluetoothLE, .headsetMic]
        if let named = inputs.first(where: { input in
            fallbackTypes.contains(input.portType)
                && nameHints.contains { input.portName.lowercased().contains($0) }
        }) {
            return named
        }
        return nil
    }

    /// Wake-word idle listening: keep music on A2DP / phone speakers.
    /// Uses the **built-in mic** on purpose — preferring glasses HFP here would
    /// switch Bluetooth to call-quality (8 kHz) and tank music.
    @discardableResult
    public static func configureForWakeListening(
        session: AVAudioSession = .sharedInstance()
    ) throws -> String {
        try session.setCategory(
            .playAndRecord,
            mode: .default,
            options: [
                .mixWithOthers,
                .duckOthers,
                .allowBluetoothA2DP,
                .defaultToSpeaker
            ]
        )
        try session.setActive(true)
        // Explicitly avoid HFP so Spotify/Apple Music stay hi-fi on the glasses.
        try? session.setPreferredInput(nil)
        try? session.overrideOutputAudioPort(.none)

        let description = currentInputDescription(session: session)
        log.info("Wake mic (A2DP-friendly) → \(description, privacy: .public)")
        return description
    }

    /// Live AI capture: Meta-documented exclusive HFP (pauses A2DP music on glasses).
    public static func configureForCapture(
        session: AVAudioSession = .sharedInstance()
    ) throws -> String {
        try? session.setActive(false, options: .notifyOthersOnDeactivation)

        try session.setCategory(
            .playAndRecord,
            mode: .default,
            options: [.allowBluetoothHFP]
        )
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        if let glasses = preferredGlassesInput(in: session) {
            try session.setPreferredInput(glasses)
            try? session.overrideOutputAudioPort(.none)
        }

        return currentInputDescription(session: session)
    }

    /// Configure HFP, then poll until the current route is Bluetooth HFP (or timeout).
    /// Call this *before* starting a DAT camera stream.
    @discardableResult
    public static func activateHFP(
        settleNanoseconds: UInt64 = 2_000_000_000,
        session: AVAudioSession = .sharedInstance()
    ) async throws -> String {
        _ = try configureForCapture(session: session)

        let deadline = Date().addingTimeInterval(Double(settleNanoseconds) / 1_000_000_000)
        while Date() < deadline {
            if let glasses = preferredGlassesInput(in: session) {
                try? session.setPreferredInput(glasses)
                try? session.overrideOutputAudioPort(.none)
            }
            if isUsingGlassesMic(session: session) {
                break
            }
            try await Task.sleep(nanoseconds: 100_000_000)
        }

        try await Task.sleep(nanoseconds: 300_000_000)

        let description = currentInputDescription(session: session)
        let available = (session.availableInputs ?? [])
            .map { "\($0.portName)[\($0.portType.rawValue)]" }
            .joined(separator: ", ")
        let routed = isUsingGlassesMic(session: session)
        log.info(
            "HFP activate → \(description, privacy: .public); glassesRoute=\(routed) available=[\(available, privacy: .public)]"
        )
        return description
    }

    /// After Live AI ends: drop HFP and leave a playback-friendly session so
    /// Music can reclaim A2DP on the glasses.
    public static func restorePlaybackFriendlySession(
        session: AVAudioSession = .sharedInstance()
    ) {
        do {
            try? session.setPreferredInput(nil)
            try session.setActive(false, options: .notifyOthersOnDeactivation)
            try session.setCategory(
                .playback,
                mode: .default,
                options: [.mixWithOthers, .allowBluetoothA2DP]
            )
            // Stay inactive so Music/Spotify own the route; activating empty playback
            // can keep us holding Bluetooth.
            log.info("Restored A2DP-friendly playback category (inactive)")
        } catch {
            log.error("Failed to restore playback session: \(error.localizedDescription)")
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    public static func currentInputDescription(
        session: AVAudioSession = .sharedInstance()
    ) -> String {
        if let input = session.currentRoute.inputs.first {
            let kind = input.portType == .bluetoothHFP || input.portType == .bluetoothLE
                ? "glasses"
                : "phone"
            return "\(input.portName) · \(kind)"
        }
        if let preferred = session.preferredInput {
            return "preferred \(preferred.portName)"
        }
        return "iPhone mic (no HFP route)"
    }

    public static func isUsingGlassesMic(
        session: AVAudioSession = .sharedInstance()
    ) -> Bool {
        session.currentRoute.inputs.contains {
            $0.portType == .bluetoothHFP || $0.portType == .bluetoothLE || $0.portType == .headsetMic
        }
    }
}
#endif
