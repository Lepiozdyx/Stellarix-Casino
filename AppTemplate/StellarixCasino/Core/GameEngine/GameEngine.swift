import Foundation

// MARK: - Детерминированный генератор (для Daily Supernova и тестов)

struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

enum DailySeed {
    /// Одинаковый seed для всех игроков в один календарный день (UTC).
    static func seed(for date: Date) -> UInt64 {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let value = (c.year ?? 2000) * 10_000 + (c.month ?? 1) * 100 + (c.day ?? 1)
        return UInt64(value) &* 0x2545_F491_4F6C_DD1D
    }

    static func modes(for date: Date) -> [GameMode] {
        var rng = SplitMix64(seed: seed(for: date) ^ 0xDA11)
        return GameMode.playable.shuffled(using: &rng)
    }
}

// MARK: - Сложность

struct Difficulty: Equatable {
    var length: Int
    var displayTime: Double
    var poolSize: Int
}

/// Адаптивная сложность: держит точность игрока в коридоре ~70–80% по последним 5 раундам.
struct AdaptiveDifficulty: Equatable {
    static let maxLevel = 8
    static let window = 5

    private(set) var level: Int
    private(set) var recent: [Bool] = []
    let isLocked: Bool

    init(level: Int = 0, locked: Bool = false) {
        self.level = min(max(0, level), Self.maxLevel)
        self.isLocked = locked
    }

    var recentAccuracy: Double {
        guard !recent.isEmpty else { return 0 }
        return Double(recent.filter { $0 }.count) / Double(recent.count)
    }

    mutating func register(correct: Bool) {
        guard !isLocked else { return }
        recent.append(correct)
        if recent.count > Self.window { recent.removeFirst(recent.count - Self.window) }
        guard recent.count >= 4 else { return }
        let accuracy = recentAccuracy
        if accuracy > 0.8, level < Self.maxLevel {
            level += 1
            recent.removeAll()
        } else if accuracy < 0.7, level > 0 {
            level -= 1
            recent.removeAll()
        }
    }

    func difficulty(for mode: GameMode) -> Difficulty {
        let t = Double(level) / Double(Self.maxLevel)
        let range = mode.lengthRange
        let length = range.lowerBound + Int((t * Double(range.upperBound - range.lowerBound)).rounded())
        let time = 3.0 - t * 1.8 + mode.extraDisplayTime
        let pool = 5 + Int((t * 4).rounded())
        return Difficulty(length: length, displayTime: (time * 10).rounded() / 10, poolSize: pool)
    }
}

// MARK: - Генерация и проверка

struct ConstellationDraft: Equatable {
    var name: String
    var cells: [Int]
}

enum GameEngine {
    static let gridColumns = 4
    static let gridRows = 5

    static func combination<R: RandomNumberGenerator>(length: Int, poolSize: Int, unique: Bool, rng: inout R) -> [SpaceSymbol] {
        let pool = SpaceSymbol.pool(size: poolSize)
        if unique {
            var source = pool
            while source.count < length { source += pool }
            return Array(source.shuffled(using: &rng).prefix(length))
        }
        return (0..<length).map { _ in pool.randomElement(using: &rng)! }
    }

    /// Доля символов, совпавших по позиции.
    static func sequenceAccuracy<T: Equatable>(answer: [T], target: [T]) -> Double {
        guard !target.isEmpty else { return 0 }
        let hits = zip(answer, target).filter { $0 == $1 }.count
        return Double(hits) / Double(target.count)
    }

    static func stopOrder<R: RandomNumberGenerator>(count: Int, rng: inout R) -> [Int] {
        var order = Array(0..<count)
        guard count > 1 else { return order }
        repeat { order.shuffle(using: &rng) } while order == Array(0..<count)
        return order
    }

    /// Возвращает копию комбинации, где ровно один символ заменён другим.
    static func anomaly<R: RandomNumberGenerator>(from original: [SpaceSymbol], poolSize: Int, rng: inout R) -> (changed: [SpaceSymbol], index: Int) {
        let index = Int.random(in: 0..<original.count, using: &rng)
        let candidates = SpaceSymbol.pool(size: poolSize).filter { $0 != original[index] }
        var changed = original
        changed[index] = candidates.randomElement(using: &rng)!
        return (changed, index)
    }

    /// Сдвиг: величина 1...2, направление ±1.
    static func gravityShift<R: RandomNumberGenerator>(count: Int, rng: inout R) -> Int {
        let magnitude = count > 3 ? Int.random(in: 1...2, using: &rng) : 1
        return Bool.random(using: &rng) ? magnitude : -magnitude
    }

    static func shiftedIndex(_ index: Int, shift: Int, count: Int) -> Int {
        ((index + shift) % count + count) % count
    }

    static func rotate<T>(_ items: [T], by shift: Int) -> [T] {
        guard !items.isEmpty else { return items }
        var result = items
        for (i, item) in items.enumerated() {
            result[shiftedIndex(i, shift: shift, count: items.count)] = item
        }
        return result
    }

    static func neighbors(of cell: Int, columns: Int = gridColumns, rows: Int = gridRows) -> [Int] {
        let col = cell % columns, row = cell / columns
        var result: [Int] = []
        for dr in -1...1 {
            for dc in -1...1 where !(dr == 0 && dc == 0) {
                let r = row + dr, c = col + dc
                if r >= 0, r < rows, c >= 0, c < columns { result.append(r * columns + c) }
            }
        }
        return result
    }

    /// Случайное «созвездие»: путь по соседним клеткам без повторов.
    static func constellation<R: RandomNumberGenerator>(stars: Int, columns: Int = gridColumns, rows: Int = gridRows, rng: inout R) -> [Int] {
        let total = columns * rows
        let count = min(max(2, stars), total)
        for _ in 0..<50 {
            var path = [Int.random(in: 0..<total, using: &rng)]
            while path.count < count {
                let options = neighbors(of: path.last!, columns: columns, rows: rows).filter { !path.contains($0) }
                guard let next = options.randomElement(using: &rng) else { break }
                path.append(next)
            }
            if path.count == count { return path }
        }
        return Array(0..<count)
    }

    /// Созвездие засчитывается, если путь повторён в прямом или обратном порядке.
    static func constellationMatches(drawn: [Int], target: [Int]) -> Bool {
        drawn == target || drawn == target.reversed()
    }

    static func constellationAccuracy(drawn: [Int], target: [Int]) -> Double {
        max(sequenceAccuracy(answer: drawn, target: target),
            sequenceAccuracy(answer: drawn, target: Array(target.reversed())))
    }

    static func constellationName<R: RandomNumberGenerator>(rng: inout R) -> String {
        let roots = [
            String(localized: "Орион"), String(localized: "Лира"), String(localized: "Вега"),
            String(localized: "Кассиопея"), String(localized: "Андромеда"), String(localized: "Феникс"),
            String(localized: "Дракон"), String(localized: "Пегас"), String(localized: "Лебедь"),
            String(localized: "Персей"), String(localized: "Сириус"), String(localized: "Полярис")
        ]
        let greek = ["α", "β", "γ", "δ", "ε", "ζ", "η", "θ", "κ", "λ", "σ", "ω"]
        return "\(roots.randomElement(using: &rng)!) \(greek.randomElement(using: &rng)!)-\(Int.random(in: 2...99, using: &rng))"
    }

    /// Очки за раунд: база за длину + бонус за скорость, частичные очки при ошибке.
    static func points(correct: Bool, accuracy: Double, length: Int, responseTime: Double) -> Int {
        guard correct else { return Int((accuracy * 40).rounded()) }
        let speedBonus = max(0, 50 - Int(responseTime * 5))
        return 100 + length * 20 + speedBonus
    }
}
