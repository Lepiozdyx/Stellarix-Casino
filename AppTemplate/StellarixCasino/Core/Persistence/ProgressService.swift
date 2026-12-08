import Foundation
import SwiftData

struct SessionOutcome {
    var xpGained: Int
    var chipsGained: Int
    var leveledUp: Bool
    var level: Int
    var memoryIndex: Double
    var memoryDelta: Double
    var newAchievements: [Achievement]
    var newConstellations: [String]
    var streak: Int
}

@MainActor
enum ProgressService {
    static func profile(in context: ModelContext) -> PlayerProfile {
        if let existing = try? context.fetch(FetchDescriptor<PlayerProfile>()).first {
            return existing
        }
        let profile = PlayerProfile()
        context.insert(profile)
        try? context.save()
        return profile
    }

    static func snapshot(in context: ModelContext) -> Achievement.Snapshot {
        let profile = profile(in: context)
        let sessions = (try? context.fetch(FetchDescriptor<SessionRecord>())) ?? []
        let constellations = (try? context.fetchCount(FetchDescriptor<ConstellationRecord>())) ?? 0
        return Achievement.Snapshot(
            sessions: sessions.count,
            bestPerfectRun: profile.bestPerfectRun,
            bestStreak: profile.bestStreak,
            constellations: constellations,
            level: profile.level,
            maxLength: sessions.map(\.maxLength).max() ?? 0
        )
    }

    static func unlockedAchievements(in context: ModelContext) -> Set<Achievement> {
        let s = snapshot(in: context)
        return Set(Achievement.allCases.filter { $0.isUnlocked(s) })
    }

    /// Обновляет streak по календарным дням.
    static func touchStreak(_ profile: PlayerProfile, now: Date = Date(), calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        if let last = profile.lastPlayedDay {
            let lastDay = calendar.startOfDay(for: last)
            let diff = calendar.dateComponents([.day], from: lastDay, to: today).day ?? 0
            if diff == 0 { return }
            profile.streak = diff == 1 ? profile.streak + 1 : 1
        } else {
            profile.streak = 1
        }
        profile.lastPlayedDay = today
        profile.bestStreak = max(profile.bestStreak, profile.streak)
    }

    /// Новый индекс памяти — сглаженное среднее между прошлым значением и результатом сессии.
    static func nextMemoryIndex(current: Double, summary: SessionSummary) -> Double {
        let performance = 60 + summary.accuracy * 60 + Double(summary.maxLength) * 8
        return ((current * 0.85 + performance * 0.15) * 10).rounded() / 10
    }

    @discardableResult
    static func record(_ summary: SessionSummary, in context: ModelContext) -> SessionOutcome {
        let before = unlockedAchievements(in: context)
        let profile = profile(in: context)
        let oldLevel = profile.level

        context.insert(SessionRecord(
            mode: summary.mode, date: Date(), score: summary.score, rounds: summary.rounds,
            correctRounds: summary.correctRounds, accuracy: summary.accuracy,
            averageResponse: summary.averageResponse, maxLength: summary.maxLength,
            durationSeconds: summary.duration
        ))
        for draft in summary.constellations {
            context.insert(ConstellationRecord(name: draft.name, date: Date(), cells: draft.cells,
                                               columns: GameEngine.gridColumns, rows: GameEngine.gridRows))
        }

        let xp = summary.score / 4 + summary.correctRounds * 10
        profile.xp += xp
        profile.chips += summary.score
        profile.bestPerfectRun = max(profile.bestPerfectRun, summary.perfectRun)
        touchStreak(profile)
        let oldIndex = profile.memoryIndex
        profile.memoryIndex = nextMemoryIndex(current: oldIndex, summary: summary)
        try? context.save()

        let after = unlockedAchievements(in: context)
        let fresh = Achievement.allCases.filter { after.contains($0) && !before.contains($0) }
        return SessionOutcome(
            xpGained: xp, chipsGained: summary.score, leveledUp: profile.level > oldLevel,
            level: profile.level, memoryIndex: profile.memoryIndex,
            memoryDelta: profile.memoryIndex - oldIndex, newAchievements: fresh,
            newConstellations: summary.constellations.map(\.name), streak: profile.streak
        )
    }

    static func claimTutorialReward(in context: ModelContext) -> Bool {
        let profile = profile(in: context)
        guard !profile.tutorialRewardClaimed else { return false }
        profile.tutorialRewardClaimed = true
        profile.chips += 100
        profile.xp += 50
        try? context.save()
        return true
    }

    static func resetAll(in context: ModelContext) {
        try? context.delete(model: SessionRecord.self)
        try? context.delete(model: ConstellationRecord.self)
        try? context.delete(model: PlayerProfile.self)
        try? context.save()
        _ = profile(in: context)
    }
}
