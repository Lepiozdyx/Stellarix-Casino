import Testing
import Foundation
@testable import StellarixCasino

struct GameEngineTests {
    @Test func combinationRespectsLengthAndPool() {
        var rng = SplitMix64(seed: 42)
        for length in 3...7 {
            let combo = GameEngine.combination(length: length, poolSize: 5, unique: false, rng: &rng)
            #expect(combo.count == length)
            #expect(combo.allSatisfy { SpaceSymbol.pool(size: 5).contains($0) })
        }
    }

    @Test func uniqueCombinationHasNoDuplicates() {
        var rng = SplitMix64(seed: 7)
        let combo = GameEngine.combination(length: 6, poolSize: 9, unique: true, rng: &rng)
        #expect(Set(combo).count == 6)
    }

    @Test func sequenceAccuracyCountsPositionalHits() {
        let target: [SpaceSymbol] = [.moon, .comet, .ufo, .rocket]
        #expect(GameEngine.sequenceAccuracy(answer: target, target: target) == 1)
        #expect(GameEngine.sequenceAccuracy(answer: [.moon, .ufo, .comet, .rocket], target: target) == 0.5)
        #expect(GameEngine.sequenceAccuracy(answer: [], target: target) == 0)
    }

    @Test func stopOrderIsPermutationAndNotIdentity() {
        var rng = SplitMix64(seed: 99)
        for count in 2...6 {
            let order = GameEngine.stopOrder(count: count, rng: &rng)
            #expect(order.sorted() == Array(0..<count))
            #expect(order != Array(0..<count))
        }
    }

    @Test func anomalyChangesExactlyOneSymbol() {
        var rng = SplitMix64(seed: 3)
        let original: [SpaceSymbol] = [.moon, .moon, .planet, .comet, .supernova]
        for _ in 0..<50 {
            let a = GameEngine.anomaly(from: original, poolSize: 5, rng: &rng)
            let diffs = zip(original, a.changed).enumerated().filter { $0.element.0 != $0.element.1 }.map(\.offset)
            #expect(diffs == [a.index])
        }
    }

    @Test func gravityShiftWrapsAround() {
        #expect(GameEngine.shiftedIndex(4, shift: 1, count: 5) == 0)
        #expect(GameEngine.shiftedIndex(0, shift: -2, count: 5) == 3)
        #expect(GameEngine.rotate([1, 2, 3, 4], by: 1) == [4, 1, 2, 3])
        #expect(GameEngine.rotate([1, 2, 3, 4], by: -2) == [3, 4, 1, 2])
    }

    @Test func constellationIsConnectedPathWithoutRepeats() {
        var rng = SplitMix64(seed: 11)
        for stars in 3...7 {
            let path = GameEngine.constellation(stars: stars, rng: &rng)
            #expect(path.count == stars)
            #expect(Set(path).count == stars)
            for (a, b) in zip(path, path.dropFirst()) {
                #expect(GameEngine.neighbors(of: a).contains(b))
            }
        }
    }

    @Test func constellationAcceptsReversedDrawing() {
        let target = [0, 5, 10, 11]
        #expect(GameEngine.constellationMatches(drawn: target, target: target))
        #expect(GameEngine.constellationMatches(drawn: target.reversed(), target: target))
        #expect(!GameEngine.constellationMatches(drawn: [0, 5, 11, 10], target: target))
    }

    @Test func pointsRewardCorrectnessAndSpeed() {
        let fast = GameEngine.points(correct: true, accuracy: 1, length: 4, responseTime: 1)
        let slow = GameEngine.points(correct: true, accuracy: 1, length: 4, responseTime: 20)
        let wrong = GameEngine.points(correct: false, accuracy: 0.5, length: 4, responseTime: 1)
        #expect(fast > slow)
        #expect(slow > wrong)
        #expect(wrong == 20)
    }
}

struct AdaptiveDifficultyTests {
    @Test func levelsUpAfterPerfectStreak() {
        var d = AdaptiveDifficulty()
        for _ in 0..<4 { d.register(correct: true) }
        #expect(d.level == 1)
    }

    @Test func levelsDownWhenStruggling() {
        var d = AdaptiveDifficulty(level: 3)
        for _ in 0..<4 { d.register(correct: false) }
        #expect(d.level == 2)
    }

    @Test func staysInTargetCorridor() {
        var d = AdaptiveDifficulty(level: 2)
        // 3 из 4 = 75% — внутри коридора 70–80%, уровень не меняется
        [true, true, false, true].forEach { d.register(correct: $0) }
        #expect(d.level == 2)
    }

    @Test func difficultyScalesWithLevel() {
        let easy = AdaptiveDifficulty(level: 0).difficulty(for: .orbitRecall)
        let hard = AdaptiveDifficulty(level: AdaptiveDifficulty.maxLevel).difficulty(for: .orbitRecall)
        #expect(easy.length == 3)
        #expect(hard.length == 5)
        #expect(easy.displayTime == 3.0)
        #expect(hard.displayTime == 1.2)
        #expect(hard.poolSize == 9)
    }

    @Test func lockedDifficultyNeverChanges() {
        var d = AdaptiveDifficulty(level: 4, locked: true)
        for _ in 0..<10 { d.register(correct: true) }
        #expect(d.level == 4)
    }
}

struct DailySeedTests {
    @Test func sameDaySameSeed() {
        let morning = ISO8601DateFormatter().date(from: "2026-12-07T01:00:00Z")!
        let evening = ISO8601DateFormatter().date(from: "2026-12-07T22:00:00Z")!
        let tomorrow = ISO8601DateFormatter().date(from: "2026-12-08T01:00:00Z")!
        #expect(DailySeed.seed(for: morning) == DailySeed.seed(for: evening))
        #expect(DailySeed.seed(for: morning) != DailySeed.seed(for: tomorrow))
        #expect(DailySeed.modes(for: morning) == DailySeed.modes(for: evening))
    }

    @Test func dailyCombinationsAreDeterministic() {
        let date = ISO8601DateFormatter().date(from: "2026-12-07T12:00:00Z")!
        var a = SplitMix64(seed: DailySeed.seed(for: date))
        var b = SplitMix64(seed: DailySeed.seed(for: date))
        #expect(GameEngine.combination(length: 5, poolSize: 9, unique: false, rng: &a)
                == GameEngine.combination(length: 5, poolSize: 9, unique: false, rng: &b))
    }

    @Test func dailyPlanCoversAllModes() {
        let modes = DailySeed.modes(for: Date())
        #expect(Set(modes) == Set(GameMode.playable))
    }
}

@MainActor
struct GameSessionTests {
    @Test func sessionEndsWhenLivesRunOut() {
        let s = GameSession(mode: .orbitRecall)
        for _ in 0..<3 {
            s.register(RoundResult(correct: false, accuracy: 0, responseTime: 1, length: 3, points: 0))
        }
        #expect(s.isFinished)
        #expect(s.lives == 0)
    }

    @Test func trialHasThreeRounds() {
        let s = GameSession(mode: .anomaly, isTrial: true)
        #expect(s.maxRounds == 3)
    }

    @Test func summaryTracksPerfectRun() {
        let s = GameSession(mode: .orbitRecall)
        for ok in [true, true, true, false, true] {
            s.register(RoundResult(correct: ok, accuracy: ok ? 1 : 0, responseTime: 2, length: 4, points: ok ? 100 : 0))
        }
        #expect(s.summary.perfectRun == 3)
        #expect(s.summary.correctRounds == 4)
        #expect(s.score == 400)
    }

    @Test func memoryIndexMovesTowardPerformance() {
        let summary = SessionSummary(mode: .orbitRecall, score: 0, rounds: 5, correctRounds: 5, accuracy: 1,
                                     averageResponse: 1, maxLength: 5, duration: 60, perfectRun: 5, constellations: [])
        let next = ProgressService.nextMemoryIndex(current: 100, summary: summary)
        #expect(next > 100)
    }
}
