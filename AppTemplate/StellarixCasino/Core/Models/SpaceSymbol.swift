import SwiftUI

/// Космические символы барабанов. Порядок важен: пул символов растёт с начала списка.
enum SpaceSymbol: Int, CaseIterable, Identifiable, Codable, Hashable {
    case supernova
    case moon
    case planet
    case comet
    case crystal
    case ufo
    case nebula
    case rocket
    case pulsar

    var id: Int { rawValue }

    enum Glyph {
        case system(String)
        case planet
        case comet
        case ufo
        case rocket
    }

    var glyph: Glyph {
        switch self {
        case .supernova: .system("star.fill")
        case .moon: .system("moon.fill")
        case .planet: .planet
        case .comet: .comet
        case .crystal: .system("suit.diamond.fill")
        case .ufo: .ufo
        case .nebula: .system("hurricane")
        case .rocket: .rocket
        case .pulsar: .system("dot.radiowaves.left.and.right")
        }
    }

    var name: LocalizedStringResource {
        switch self {
        case .supernova: "Сверхновая"
        case .moon: "Луна"
        case .planet: "Планета"
        case .comet: "Комета"
        case .crystal: "Кристалл"
        case .ufo: "НЛО"
        case .nebula: "Туманность"
        case .rocket: "Ракета"
        case .pulsar: "Пульсар"
        }
    }

    var localizedName: String { String(localized: name) }

    var colors: [Color] {
        switch self {
        case .supernova: [Color(hex: 0xFFF6C2), Color(hex: 0xFFC940), Color(hex: 0xFF8A00)]
        case .moon: [Color(hex: 0xF4F8FF), Color(hex: 0xA9C2FF)]
        case .planet: [Color(hex: 0xFFB36B), Color(hex: 0xFF2E9A)]
        case .comet: [Color(hex: 0xFFFFFF), Color(hex: 0x00E5FF)]
        case .crystal: [Color(hex: 0x7DF9FF), Color(hex: 0x7B5CFF)]
        case .ufo: [Color(hex: 0xB8FFE4), Color(hex: 0x00C98A)]
        case .nebula: [Color(hex: 0xFF7AD9), Color(hex: 0x8A2BFF)]
        case .rocket: [Color(hex: 0xFFFFFF), Color(hex: 0xC9D6F2)]
        case .pulsar: [Color(hex: 0xC6A6FF), Color(hex: 0x00E5FF)]
        }
    }

    var accent: Color { colors.last ?? .white }

    static func pool(size: Int) -> [SpaceSymbol] {
        Array(allCases.prefix(max(2, min(size, allCases.count))))
    }
}
