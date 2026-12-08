import SwiftUI

enum Achievement: String, CaseIterable, Identifiable {
    case firstSupernova
    case tenOrbits
    case sevenDays
    case cartographer
    case commander
    case deepMemory

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .firstSupernova: "Первая сверхновая"
        case .tenOrbits: "10 орбит без ошибок"
        case .sevenDays: "7 дней в полёте"
        case .cartographer: "Картограф"
        case .commander: "Командир флота"
        case .deepMemory: "Глубокий космос"
        }
    }

    var detail: LocalizedStringResource {
        switch self {
        case .firstSupernova: "Заверши свою первую игровую сессию"
        case .tenOrbits: "Пройди 10 раундов подряд без единой ошибки"
        case .sevenDays: "Тренируйся 7 дней подряд"
        case .cartographer: "Собери 20 созвездий в Звёздном атласе"
        case .commander: "Достигни 5 уровня пилота"
        case .deepMemory: "Удержи в памяти последовательность из 6 символов"
        }
    }

    var icon: String {
        switch self {
        case .firstSupernova: "star.fill"
        case .tenOrbits: "circle.dotted.circle"
        case .sevenDays: "flame.fill"
        case .cartographer: "map.fill"
        case .commander: "medal.fill"
        case .deepMemory: "brain.head.profile"
        }
    }

    var color: Color {
        switch self {
        case .firstSupernova: Theme.gold
        case .tenOrbits: Theme.cyan
        case .sevenDays: Color(hex: 0xFF8A3D)
        case .cartographer: Theme.magenta
        case .commander: Theme.violet
        case .deepMemory: Theme.success
        }
    }

    var gameCenterID: String { "stellarix.achievement.\(rawValue)" }

    struct Snapshot {
        var sessions: Int
        var bestPerfectRun: Int
        var bestStreak: Int
        var constellations: Int
        var level: Int
        var maxLength: Int
    }

    func progress(_ s: Snapshot) -> Double {
        let value: Double
        switch self {
        case .firstSupernova: value = Double(s.sessions) / 1
        case .tenOrbits: value = Double(s.bestPerfectRun) / 10
        case .sevenDays: value = Double(s.bestStreak) / 7
        case .cartographer: value = Double(s.constellations) / 20
        case .commander: value = Double(s.level - 1) / 4
        case .deepMemory: value = Double(s.maxLength) / 6
        }
        return min(1, max(0, value))
    }

    func isUnlocked(_ s: Snapshot) -> Bool { progress(s) >= 1 }
}
