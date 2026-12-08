import SwiftUI
import Observation

enum ReelHighlight: Equatable {
    case none, focus, correct, wrong
}

/// Состояние набора барабанов и асинхронная логика вращения.
@MainActor
@Observable
final class ReelBank {
    struct Reel: Identifiable, Equatable {
        let id: Int
        var symbol: SpaceSymbol
        var isSpinning = false
        var isHidden = false
        var highlight: ReelHighlight = .none
        var badge: String?
    }

    var reels: [Reel] = []

    var count: Int { reels.count }

    func configure(count: Int, hidden: Bool = true) {
        reels = (0..<count).map { Reel(id: $0, symbol: SpaceSymbol.allCases[$0 % SpaceSymbol.allCases.count], isHidden: hidden) }
    }

    /// Крутит все барабаны и останавливает их в заданном порядке.
    func spin(to targets: [SpaceSymbol], order: [Int]? = nil, spinUp: Double = 0.55, stagger: Double = 0.22) async {
        if reels.count != targets.count { configure(count: targets.count) }
        for i in reels.indices {
            reels[i].isHidden = false
            reels[i].highlight = .none
            reels[i].badge = nil
            reels[i].isSpinning = true
        }
        SoundManager.shared.play(.spin)
        try? await Task.sleep(for: .seconds(spinUp))
        for i in order ?? Array(targets.indices) {
            try? await Task.sleep(for: .seconds(stagger))
            withAnimation(.spring(response: 0.32, dampingFraction: 0.55)) {
                reels[i].symbol = targets[i]
                reels[i].isSpinning = false
            }
            SoundManager.shared.play(.reelStop)
            Haptics.reelStop()
        }
    }

    func hideAll() {
        withAnimation(.easeInOut(duration: 0.3)) {
            for i in reels.indices { reels[i].isHidden = true; reels[i].highlight = .none }
        }
    }

    func reveal(symbols: [SpaceSymbol]? = nil, highlights: [ReelHighlight]? = nil) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            for i in reels.indices {
                if let symbols, i < symbols.count { reels[i].symbol = symbols[i] }
                reels[i].isHidden = false
                if let highlights, i < highlights.count { reels[i].highlight = highlights[i] }
            }
        }
    }

    func setHighlight(_ highlight: ReelHighlight, at index: Int) {
        guard reels.indices.contains(index) else { return }
        withAnimation(.easeOut(duration: 0.2)) { reels[index].highlight = highlight }
    }
}

/// Один барабан за иллюминатором.
struct ReelView: View {
    let reel: ReelBank.Reel
    var size: CGFloat = 60

    private var borderColor: Color {
        switch reel.highlight {
        case .none: Theme.cyan.opacity(0.35)
        case .focus: Theme.gold
        case .correct: Theme.success
        case .wrong: Theme.danger
        }
    }

    private var height: CGFloat { size * 1.55 }

    /// Соседние символы на ленте барабана — как на настоящем слоте.
    private func neighbor(_ offset: Int) -> SpaceSymbol {
        let all = SpaceSymbol.allCases
        let i = all.firstIndex(of: reel.symbol) ?? 0
        return all[(i + offset + all.count * 2 + reel.id) % all.count]
    }

    var body: some View {
        ZStack {
            // Лента барабана
            LinearGradient(colors: [Color(hex: 0x0B0720), Color(hex: 0x2A1C66), Color(hex: 0x3A2A88), Color(hex: 0x2A1C66), Color(hex: 0x0B0720)],
                           startPoint: .top, endPoint: .bottom)

            if reel.isSpinning {
                SpinningStrip(size: size, reelID: reel.id)
            } else if reel.isHidden {
                HiddenCover(size: size)
                    .transition(.opacity)
            } else {
                VStack(spacing: size * 0.08) {
                    SymbolGlyph(symbol: neighbor(-1))
                        .frame(width: size * 0.5, height: size * 0.5)
                        .scaleEffect(x: 1, y: 0.7)
                        .opacity(0.4)
                    SymbolGlyph(symbol: reel.symbol)
                        .frame(width: size * 0.7, height: size * 0.7)
                    SymbolGlyph(symbol: neighbor(1))
                        .frame(width: size * 0.5, height: size * 0.5)
                        .scaleEffect(x: 1, y: 0.7)
                        .opacity(0.4)
                }
                .transition(.asymmetric(insertion: .move(edge: .top), removal: .move(edge: .bottom)))
                .id(reel.symbol)
            }

            // Объём цилиндра: затемнение сверху и снизу, блик посередине
            LinearGradient(stops: [
                .init(color: .black.opacity(0.85), location: 0),
                .init(color: .black.opacity(0.1), location: 0.3),
                .init(color: .white.opacity(0.1), location: 0.45),
                .init(color: .clear, location: 0.55),
                .init(color: .black.opacity(0.1), location: 0.7),
                .init(color: .black.opacity(0.85), location: 1)
            ], startPoint: .top, endPoint: .bottom)
            .allowsHitTesting(false)
        }
        .frame(width: size, height: height)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
                .strokeBorder(borderColor, lineWidth: reel.highlight == .none ? 1 : 2.5)
        }
        .shadow(color: reel.highlight == .none ? .clear : borderColor.opacity(0.8), radius: 8)
        .overlay(alignment: .top) {
            if let badge = reel.badge {
                Text(badge)
                    .font(.stxCaption)
                    .foregroundStyle(Theme.spaceTop)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(Theme.gold))
                    .offset(y: -10)
                    .transition(.scale)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
        .onAppear { SpinningStrip.prepare() }
    }

    private var accessibilityText: Text {
        if reel.isSpinning { return Text("Барабан вращается") }
        if reel.isHidden { return Text("Скрытый барабан \(reel.id + 1)") }
        return Text(reel.symbol.name)
    }
}

private struct SpinningStrip: View {
    let size: CGFloat
    let reelID: Int
    @State private var moving = false

    private static let symbols = SpaceSymbol.allCases
    // Запас строк позволяет любой фазе прокрутить полный цикл внутри окна барабана.
    private static let rowCount = symbols.count * 2 + 3
    @MainActor private static let texture: UIImage? = {
        let rowSize: CGFloat = 60
        let strip = VStack(spacing: 0) {
            ForEach(0..<rowCount, id: \.self) { row in
                SymbolGlyph(symbol: symbols[row % symbols.count])
                    .frame(width: 52, height: 52)
                    .blur(radius: 3)
                    .frame(width: rowSize, height: rowSize)
            }
        }
        let renderer = ImageRenderer(content: strip)
        renderer.scale = 3
        return renderer.uiImage
    }()

    @MainActor static func prepare() {
        _ = texture
    }

    var body: some View {
        let step = size * 0.72
        let phase = reelID % Self.symbols.count

        if let texture = Self.texture {
            Image(uiImage: texture)
                .resizable()
                .frame(width: step, height: step * CGFloat(Self.rowCount))
                .offset(y: -step * CGFloat(phase + (moving ? 0 : Self.symbols.count)))
                .animation(.linear(duration: Double(Self.symbols.count) / 9).repeatForever(autoreverses: false),
                           value: moving)
                .frame(width: size, height: size * 1.55, alignment: .top)
                .clipped()
                .opacity(0.85)
                .onAppear { moving = true }
        } else {
            SymbolGlyph(symbol: Self.symbols[phase])
                .frame(width: size * 0.62, height: size * 0.62)
        }
    }
}

private struct HiddenCover: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x2A1C66), Color(hex: 0x0E0828)], startPoint: .top, endPoint: .bottom)
            Image(systemName: "questionmark")
                .font(.system(size: size * 0.38, weight: .black, design: .rounded))
                .foregroundStyle(Theme.cyan.opacity(0.75))
                .neonGlow(Theme.cyan, radius: 6)
        }
    }
}

/// Раскладка барабанов в один или два ряда.
struct ReelLayout: View {
    let bank: ReelBank
    var maxWidth: CGFloat = 280
    var onTap: ((Int) -> Void)?
    @Environment(\.reactorInnerWidth) private var innerWidth

    private var width: CGFloat { min(maxWidth, innerWidth) }

    private var rows: [[ReelBank.Reel]] {
        let reels = bank.reels
        guard reels.count > 5 else { return [reels] }
        let firstCount = Int(ceil(Double(reels.count) / 2))
        return [Array(reels.prefix(firstCount)), Array(reels.dropFirst(firstCount))]
    }

    private var reelSize: CGFloat {
        let perRow = rows.map(\.count).max() ?? 1
        let usable = width - 20
        let byWidth = (usable - CGFloat(perRow - 1) * 6) / CGFloat(perRow)
        // В два ряда барабаны чуть меньше, чтобы автомат не был слишком высоким
        return min(rows.count > 1 ? 48 : (perRow <= 3 ? 80 : 64), byWidth)
    }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(rows.indices, id: \.self) { r in
                HStack(spacing: 6) {
                    ForEach(rows[r]) { reel in
                        if let onTap {
                            Button { onTap(reel.id) } label: { ReelView(reel: reel, size: reelSize) }
                                .buttonStyle(.plain)
                        } else {
                            ReelView(reel: reel, size: reelSize)
                        }
                    }
                }
                .overlay { Payline() }
            }
        }
    }
}

/// Линия выплат через центр ряда с треугольными указателями по краям.
private struct Payline: View {
    var body: some View {
        ZStack {
            Rectangle()
                .fill(Theme.gold.opacity(0.45))
                .frame(height: 1.5)
                .shadow(color: Theme.gold, radius: 3)
            HStack {
                PaylineArrow().fill(Theme.goldGradient).frame(width: 8, height: 12)
                    .offset(x: -9)
                Spacer()
                PaylineArrow().fill(Theme.goldGradient).frame(width: 8, height: 12)
                    .rotationEffect(.degrees(180))
                    .offset(x: 9)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct PaylineArrow: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

#Preview {
    let bank = ReelBank()
    bank.reels = [
        .init(id: 0, symbol: .planet),
        .init(id: 1, symbol: .rocket, highlight: .correct),
        .init(id: 2, symbol: .ufo, isHidden: true),
        .init(id: 3, symbol: .comet, isSpinning: true)
    ]
    return ReelLayout(bank: bank)
        .padding()
        .background(Theme.spaceGradient)
}
