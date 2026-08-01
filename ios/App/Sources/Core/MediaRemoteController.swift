import Foundation
import MediaPlayer
import os.log

private let log = Logger(subsystem: "com.abijith.june", category: "MediaRemote")

/// Receives Ray-Ban Meta **media** buttons (AVRCP / iOS Now Playing).
///
/// June claims Now Playing while the app is active so glasses **skip**
/// (double-tap / next track) always reaches us — that starts Live AI → Hermes.
/// Play/pause while live stops the session. Idle Spotify control is traded away
/// for a reliable hands-free agent trigger.
@MainActor
final class MediaRemoteController {
    static let shared = MediaRemoteController()

    /// Skip / next track while we own Now Playing → start the agent.
    var onSkipToAgent: (() -> Void)?
    /// Play/pause / stop while Live AI is active → stop the session.
    var onToggleWhileLive: (() -> Void)?

    private var claimed = false
    private var liveActive = false

    private init() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.isEnabled = true
        center.pauseCommand.isEnabled = true
        center.togglePlayPauseCommand.isEnabled = true
        center.stopCommand.isEnabled = true
        // Hijack skip (next) — the glasses double-tap / skip path.
        center.nextTrackCommand.isEnabled = true
        center.previousTrackCommand.isEnabled = false

        let toggle: (MediaRemoteController?) -> MPRemoteCommandHandlerStatus = { controller in
            guard let controller else { return .commandFailed }
            if Thread.isMainThread {
                return controller.handleMediaToggle()
            }
            var status: MPRemoteCommandHandlerStatus = .commandFailed
            DispatchQueue.main.sync { status = controller.handleMediaToggle() }
            return status
        }
        let skip: (MediaRemoteController?) -> MPRemoteCommandHandlerStatus = { controller in
            guard let controller else { return .commandFailed }
            if Thread.isMainThread {
                return controller.handleSkip()
            }
            var status: MPRemoteCommandHandlerStatus = .commandFailed
            DispatchQueue.main.sync { status = controller.handleSkip() }
            return status
        }

        center.playCommand.addTarget { [weak self] _ in toggle(self) }
        center.pauseCommand.addTarget { [weak self] _ in toggle(self) }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in toggle(self) }
        center.stopCommand.addTarget { [weak self] _ in toggle(self) }
        center.nextTrackCommand.addTarget { [weak self] _ in skip(self) }
    }

    /// Claim Now Playing so glasses skip reaches June (idle or live).
    func beginOwnership(live: Bool) {
        claimed = true
        liveActive = live
        publishNowPlaying(live: live)
    }

    /// Release Now Playing so Music/Spotify can own AVRCP again.
    func endOwnership() {
        claimed = false
        liveActive = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        log.info("Released Now Playing")
    }

    func setLiveActive(_ live: Bool) {
        liveActive = live
        guard claimed else { return }
        publishNowPlaying(live: live)
    }

    private func publishNowPlaying(live: Bool) {
        var info = [String: Any]()
        info[MPMediaItemPropertyTitle] = "June"
        info[MPMediaItemPropertyArtist] = live ? "Live · talking to Hermes…" : "Skip to talk to Hermes"
        info[MPMediaItemPropertyAlbumTitle] = "June"
        info[MPNowPlayingInfoPropertyPlaybackRate] = 1.0
        info[MPNowPlayingInfoPropertyIsLiveStream] = true
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        log.info("Claimed Now Playing as June (live=\(live))")
    }

    private func handleSkip() -> MPRemoteCommandHandlerStatus {
        guard claimed else { return .commandFailed }
        onSkipToAgent?()
        return .success
    }

    private func handleMediaToggle() -> MPRemoteCommandHandlerStatus {
        guard claimed else { return .commandFailed }
        if liveActive {
            onToggleWhileLive?()
        } else {
            // Idle play/pause also starts the agent — same as skip.
            onSkipToAgent?()
        }
        return .success
    }
}
