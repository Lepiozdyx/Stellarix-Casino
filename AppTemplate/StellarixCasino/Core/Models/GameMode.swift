import SwiftUI

enum GameMode: String, CaseIterable, Identifiable, Codable {
    case dailySupernova
    case orbitRecall
    case launchSequence
    case anomaly
    case constellation
    case gravityShift

    var id: String { rawValue }

    /// Порядок станций на карте галактики (снизу вверх по маршруту).
    static let mapOrder: [GameMode] = [.orbitRecall, .launchSequence, .anomaly, .constellation, .gravityShift]

    /// Режимы, из которых собирается ежедневный челлендж.
    static let playable: [GameMode] = [.orbitRecall, .launchSequence, .anomaly, .gravityShift, .constellation]

    var title: LocalizedStringResource {
        switch self {
        case .dailySupernova: "Daily Supernova"
        case .orbitRecall: "Orbit Recall"
        case .launchSequence: "Launch Sequence"
        case .anomaly: "Anomaly"
        case .constellation: "Constellation"
        case .gravityShift: "Gravity Shift"
        }
    }

    var subtitle: LocalizedStringResource {
        switch self {
        case .dailySupernova: "Ежедневный челлендж для всех пилотов"
        case .orbitRecall: "Запомни комбинацию и восстанови её"
        case .launchSequence: "Символы и порядок остановки барабанов"
        case .anomaly: "Найди символ, который изменился"
        case .constellation: "Повтори форму созвездия пальцем"
        case .gravityShift: "Пространственная память: куда всё сдвинулось?"
        }
    }

    var howTo: LocalizedStringResource {
        switch self {
        case .dailySupernova:
            "Пять раундов из разных режимов. Комбинации одинаковые у всех игроков в этот день — сравни результат в таблице лидеров Game Center."
        case .orbitRecall:
            "Барабаны показывают комбинацию на несколько секунд и гаснут. Выбери символы в том же порядке. С ростом уровня барабанов становится больше, а время показа короче."
        case .launchSequence:
            "Барабаны останавливаются по одному в случайном порядке — как отсчёт перед стартом. Повтори символы в том порядке, в котором барабаны ОСТАНОВИЛИСЬ."
        case .anomaly:
            "Запомни комбинацию. Реактор перезапустится, и один символ изменится. Найди барабан с аномалией."
        case .constellation:
            "На поле 4×5 загорятся звёзды и соединятся линиями. Когда линии погаснут, проведи пальцем по тем же клеткам в том же порядке. Собранные созвездия попадают в твой Звёздный атлас."
        case .gravityShift:
            "Запомни, где стоит каждый символ. Гравитация сдвинет барабаны на 1–2 позиции по кругу — укажи, где теперь нужный символ."
        }
    }

    var icon: String {
        switch self {
        case .dailySupernova: "sun.max.fill"
        case .orbitRecall: "circle.dotted.circle"
        case .launchSequence: "list.number"
        case .anomaly: "eye.fill"
        case .constellation: "sparkles"
        case .gravityShift: "arrow.left.arrow.right"
        }
    }

    var glow: Color {
        switch self {
        case .dailySupernova: Theme.gold
        case .orbitRecall: Theme.cyan
        case .launchSequence: Color(hex: 0xFF8A3D)
        case .anomaly: Theme.success
        case .constellation: Theme.magenta
        case .gravityShift: Theme.violet
        }
    }

    /// Уровень пилота, с которого режим открыт. Закрытые режимы можно попробовать в пробном полёте.
    var requiredLevel: Int {
        switch self {
        case .dailySupernova, .orbitRecall: 1
        case .launchSequence, .anomaly: 2
        case .constellation, .gravityShift: 3
        }
    }

    var lengthRange: ClosedRange<Int> {
        switch self {
        case .orbitRecall: 3...5
        case .launchSequence: 3...6
        case .anomaly: 4...7
        case .gravityShift: 3...6
        case .constellation: 3...7
        case .dailySupernova: 3...6
        }
    }

    var extraDisplayTime: Double {
        switch self {
        case .constellation: 1.0
        case .anomaly: 0.5
        default: 0
        }
    }
}
