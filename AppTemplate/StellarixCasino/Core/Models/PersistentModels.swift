import Foundation
import SwiftData

@Model
final class PlayerProfile {
    var chips: Int = 0
    var xp: Int = 0
    var streak: Int = 0
    var bestStreak: Int = 0
    var lastPlayedDay: Date?
    var perfectRoundsInRow: Int = 0
    var bestPerfectRun: Int = 0
    var memoryIndex: Double = 100
    var tutorialRewardClaimed: Bool = false
    var createdAt: Date = Date()

    init() {}

    static let xpPerLevel = 500

    var level: Int { xp / Self.xpPerLevel + 1 }
    var levelProgress: Double { Double(xp % Self.xpPerLevel) / Double(Self.xpPerLevel) }
    var xpToNextLevel: Int { Self.xpPerLevel - xp % Self.xpPerLevel }
}

@Model
final class SessionRecord {
    var modeRaw: String = GameMode.orbitRecall.rawValue
    var date: Date = Date()
    var score: Int = 0
    var rounds: Int = 0
    var correctRounds: Int = 0
    var accuracy: Double = 0
    var averageResponse: Double = 0
    var maxLength: Int = 0
    var durationSeconds: Double = 0

    init(mode: GameMode, date: Date, score: Int, rounds: Int, correctRounds: Int,
         accuracy: Double, averageResponse: Double, maxLength: Int, durationSeconds: Double) {
        self.modeRaw = mode.rawValue
        self.date = date
        self.score = score
        self.rounds = rounds
        self.correctRounds = correctRounds
        self.accuracy = accuracy
        self.averageResponse = averageResponse
        self.maxLength = maxLength
        self.durationSeconds = durationSeconds
    }

    var mode: GameMode { GameMode(rawValue: modeRaw) ?? .orbitRecall }
}

@Model
final class ConstellationRecord {
    var name: String = ""
    var date: Date = Date()
    var cells: [Int] = []
    var columns: Int = 4
    var rows: Int = 5

    init(name: String, date: Date, cells: [Int], columns: Int, rows: Int) {
        self.name = name
        self.date = date
        self.cells = cells
        self.columns = columns
        self.rows = rows
    }
}
