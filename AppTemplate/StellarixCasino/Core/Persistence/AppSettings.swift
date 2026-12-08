import Foundation
import Observation

enum SettingsKey {
    static let onboardingDone = "stx.onboardingDone"
    static let tutorialDone = "stx.tutorialDone"
    static let sound = "stx.sound"
    static let haptics = "stx.haptics"
    static let parallax = "stx.parallax"
    static let breakMinutes = "stx.breakMinutes"
}

enum AppLinks {
    static let gamblingHelp = URL(string: "https://www.begambleaware.org")!
}

extension UserDefaults {
    func bool(_ key: String, default value: Bool) -> Bool {
        object(forKey: key) == nil ? value : bool(forKey: key)
    }
}

/// Отслеживает непрерывное время игры, чтобы Нова могла предложить перерыв.
@MainActor
@Observable
final class PlayTimeTracker {
    static let shared = PlayTimeTracker()

    private var continuousStart: Date?
    private var lastActivity: Date?
    private var snoozedUntil: Date?
    private let idleGap: TimeInterval = 5 * 60

    var breakMinutes: Int {
        let value = UserDefaults.standard.integer(forKey: SettingsKey.breakMinutes)
        return value == 0 ? 20 : value
    }

    func markActivity(now: Date = Date()) {
        if let last = lastActivity, now.timeIntervalSince(last) < idleGap, continuousStart != nil {
            // продолжаем текущую серию
        } else {
            continuousStart = now
            snoozedUntil = nil
        }
        lastActivity = now
    }

    func shouldSuggestBreak(now: Date = Date()) -> Bool {
        guard let start = continuousStart else { return false }
        if let snoozed = snoozedUntil, now < snoozed { return false }
        return now.timeIntervalSince(start) >= Double(breakMinutes) * 60
    }

    func snooze(minutes: Double = 10) {
        snoozedUntil = Date().addingTimeInterval(minutes * 60)
    }

    func takeBreak() {
        continuousStart = nil
        lastActivity = nil
        snoozedUntil = nil
    }
}
