import Foundation
import Observation

struct RoundResult: Equatable {
    var correct: Bool
    var accuracy: Double
    var responseTime: Double
    var length: Int
    var points: Int
}

struct SessionSummary {
    var mode: GameMode
    var score: Int
    var rounds: Int
    var correctRounds: Int
    var accuracy: Double
    var averageResponse: Double
    var maxLength: Int
    var duration: Double
    var perfectRun: Int
    var constellations: [ConstellationDraft]
}

@MainActor
@Observable
final class GameSession {
    static let maxLives = 3

    let mode: GameMode
    let isTrial: Bool
    let maxRounds: Int
    let startDate = Date()
    private let dailyModes: [GameMode]

    var lives = GameSession.maxLives
    var score = 0
    var round = 0
    var results: [RoundResult] = []
    var constellations: [ConstellationDraft] = []
    var difficulty: AdaptiveDifficulty
    var rng: SplitMix64
    private(set) var currentPerfectRun = 0
    private(set) var bestPerfectRun = 0

    init(mode: GameMode, isTrial: Bool = false, date: Date = Date()) {
        self.mode = mode
        self.isTrial = isTrial
        if mode == .dailySupernova {
            maxRounds = 5
            dailyModes = DailySeed.modes(for: date)
            rng = SplitMix64(seed: DailySeed.seed(for: date))
            difficulty = AdaptiveDifficulty(level: 4, locked: true)
        } else {
            maxRounds = isTrial ? 3 : 10
            dailyModes = []
            rng = SplitMix64(seed: UInt64.random(in: 1...UInt64.max))
            difficulty = AdaptiveDifficulty(level: 0)
        }
    }

    var isFinished: Bool { lives <= 0 || round >= maxRounds }

    /// Режим текущего раунда (в Daily Supernova меняется каждый раунд).
    var roundMode: GameMode {
        guard mode == .dailySupernova else { return mode }
        return dailyModes[min(round, dailyModes.count - 1)]
    }

    var currentDifficulty: Difficulty { difficulty.difficulty(for: roundMode) }

    func register(_ result: RoundResult) {
        results.append(result)
        round += 1
        score += result.points
        if result.correct {
            currentPerfectRun += 1
            bestPerfectRun = max(bestPerfectRun, currentPerfectRun)
        } else {
            lives -= 1
            currentPerfectRun = 0
        }
        difficulty.register(correct: result.correct)
    }

    var summary: SessionSummary {
        let correct = results.filter(\.correct).count
        let accuracy = results.isEmpty ? 0 : results.map(\.accuracy).reduce(0, +) / Double(results.count)
        let response = results.isEmpty ? 0 : results.map(\.responseTime).reduce(0, +) / Double(results.count)
        let maxLength = results.filter(\.correct).map(\.length).max() ?? 0
        return SessionSummary(mode: mode, score: score, rounds: results.count, correctRounds: correct,
                              accuracy: accuracy, averageResponse: response, maxLength: maxLength,
                              duration: Date().timeIntervalSince(startDate), perfectRun: bestPerfectRun,
                              constellations: constellations)
    }
}
