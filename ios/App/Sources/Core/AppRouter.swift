import Foundation
import SwiftUI

extension Notification.Name {
    static let startLiveAI = Notification.Name("june.startLiveAI")
}

/// Lightweight router so App Intents / Shortcuts / media skip can drive Live AI.
@MainActor
final class AppRouter: ObservableObject {
    static let shared = AppRouter()
    /// Set when wake / skip / Siri fires so the Live AI sheet can surface.
    @Published var liveAIWoke = false

    private init() {
        NotificationCenter.default.addObserver(
            forName: .startLiveAI, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.liveAIWoke = true }
        }
    }
}
