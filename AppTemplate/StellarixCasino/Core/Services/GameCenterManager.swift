import GameKit
import Observation
import UIKit

/// Game Center опционален: если игрок не вошёл, всё работает локально.
@MainActor
@Observable
final class GameCenterManager {
    static let shared = GameCenterManager()
    static let dailyLeaderboardID = "stellarix.leaderboard.dailySupernova"

    private(set) var isAuthenticated = false
    private(set) var playerName: String?
    private var didStart = false

    func authenticate() {
        guard !didStart else { return }
        didStart = true
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, _ in
            Task { @MainActor in
                if let controller {
                    Self.topViewController()?.present(controller, animated: true)
                }
                self?.isAuthenticated = GKLocalPlayer.local.isAuthenticated
                self?.playerName = GKLocalPlayer.local.isAuthenticated ? GKLocalPlayer.local.displayName : nil
            }
        }
    }

    func submitDaily(score: Int) {
        guard isAuthenticated else { return }
        Task {
            try? await GKLeaderboard.submitScore(score, context: 0, player: GKLocalPlayer.local,
                                                  leaderboardIDs: [Self.dailyLeaderboardID])
        }
    }

    func report(_ achievements: [Achievement]) {
        guard isAuthenticated, !achievements.isEmpty else { return }
        let items = achievements.map { a -> GKAchievement in
            let item = GKAchievement(identifier: a.gameCenterID)
            item.percentComplete = 100
            item.showsCompletionBanner = true
            return item
        }
        Task { try? await GKAchievement.report(items) }
    }

    func showDashboard() {
        guard isAuthenticated else { return }
        GKAccessPoint.shared.trigger(state: .dashboard) {}
    }

    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
