import SwiftUI

/// Корпус классического слот-автомата: верхний маркиз с бегущими лампами,
/// хромированная рамка, окно барабанов с линией выплат, боковые колонны огней
/// и светодиодное табло с таймером запоминания.
struct SlotCabinetView<Content: View>: View {
    var mood: ReactorMood = .idle
    var timerProgress: Double?
    var compact = false
    @ViewBuilder var content: () -> Content

    @State private var windowWidth: CGFloat = 260
    @State private var shake: CGFloat = 0

    private var bulbCount: Int { compact ? 7 : 9 }

    var body: some View {
        VStack(spacing: 0) {
            Marquee(mood: mood, compact: compact)
                .padding(.horizontal, 14)
                .zIndex(1)

            // Корпус
            HStack(spacing: 0) {
                BulbColumn(count: bulbCount, mood: mood, reversed: false)
                reelWindow
                BulbColumn(count: bulbCount, mood: mood, reversed: true)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 12)
            .padding(.horizontal, 6)
            .background(cabinetBody)

            LEDPanel(mood: mood, timerProgress: timerProgress)
                .padding(.horizontal, 22)
                .offset(y: -10)
        }
        .fixedSize(horizontal: false, vertical: true)
        .offset(x: shake)
        .onChange(of: mood) { _, newValue in
            guard newValue == .failure else { return }
            withAnimation(.linear(duration: 0.06).repeatCount(5, autoreverses: true)) { shake = 8 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { withAnimation { shake = 0 } }
        }
    }

    private var reelWindow: some View {
        content()
            .environment(\.reactorInnerWidth, max(windowWidth - 20, 120))
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background {
                // Глубокая ниша окна барабанов
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LinearGradient(colors: [.black, Color(hex: 0x120A30), .black],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(LinearGradient(colors: [.black.opacity(0.9), Color.white.opacity(0.25)],
                                                         startPoint: .top, endPoint: .bottom), lineWidth: 3)
                    }
            }
            .overlay {
                // Блик стекла
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LinearGradient(colors: [Color.white.opacity(0.12), .clear, .clear, Color.white.opacity(0.05)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(mood.color.opacity(0.7), lineWidth: 1.5)
                    .shadow(color: mood.color, radius: 6)
                    .allowsHitTesting(false)
                    .animation(.easeInOut(duration: 0.3), value: mood)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { windowWidth = $0 }
    }

    private var cabinetBody: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(LinearGradient(colors: [Color(hex: 0x3A1E7A), Color(hex: 0x1A0D3F), Color(hex: 0x2B145E)],
                                 startPoint: .top, endPoint: .bottom))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Theme.chromeGradient, lineWidth: 5)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.5), lineWidth: 1)
                    .padding(5)
            }
            .shadow(color: .black.opacity(0.6), radius: 14, y: 10)
            .shadow(color: mood.color.opacity(0.35), radius: 24)
    }
}

// MARK: - Маркиз

private struct Marquee: View {
    let mood: ReactorMood
    let compact: Bool

    var body: some View {
        ZStack {
            MarqueeShape()
                .fill(LinearGradient(colors: [Theme.magenta, Theme.violet, Color(hex: 0x2B145E)],
                                     startPoint: .top, endPoint: .bottom))
            MarqueeShape()
                .stroke(Theme.chromeGradient, lineWidth: 4)

            ChaseBulbs(mood: mood)
                .padding(.horizontal, 10)
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.top, 7)

            HStack(spacing: 8) {
                StarShape(points: 5, innerRatio: 0.45)
                    .fill(Theme.goldGradient)
                    .frame(width: 14, height: 14)
                Text("STELLARIX")
                    .font(.system(size: compact ? 18 : 22, weight: .black, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(Theme.goldGradient)
                    .shadow(color: Theme.gold.opacity(0.8), radius: 6)
                    .shadow(color: .black.opacity(0.6), radius: 1, y: 2)
                StarShape(points: 5, innerRatio: 0.45)
                    .fill(Theme.goldGradient)
                    .frame(width: 14, height: 14)
            }
            .padding(.top, 14)
        }
        .frame(height: compact ? 50 : 58)
    }
}

/// Маркиз с выпуклой аркой сверху.
private struct MarqueeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let arc = rect.height * 0.32
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + arc + 8))
        p.addQuadCurve(to: CGPoint(x: rect.minX + 8, y: rect.minY + arc),
                       control: CGPoint(x: rect.minX, y: rect.minY + arc))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - 8, y: rect.minY + arc),
                       control: CGPoint(x: rect.midX, y: rect.minY - arc * 0.9))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + arc + 8),
                       control: CGPoint(x: rect.maxX, y: rect.minY + arc))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Лампы

private extension ReactorMood {
    var bulbRate: Double {
        switch self {
        case .idle: 3
        case .active: 14
        case .success: 8
        case .failure: 6
        }
    }

    var bulbSchedule: PeriodicTimelineSchedule {
        .periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: 1 / bulbRate)
    }
}

/// Рисунок «бегущих огней» меняется один раз за такт.
private func bulbIsOn(index: Int, time: Double, mood: ReactorMood) -> Bool {
    let tick = Int((time * mood.bulbRate).rounded())
    switch mood {
    case .idle:
        return (tick + index) % 3 == 0
    case .active:
        return (tick + index) % 3 != 0
    case .success:
        return tick.isMultiple(of: 2) || !index.isMultiple(of: 2)
    case .failure:
        return tick.isMultiple(of: 2)
    }
}

private struct Bulb: View {
    let on: Bool
    let color: Color
    var size: CGFloat = 8

    var body: some View {
        Circle()
            .fill(RadialGradient(colors: on ? [.white, color] : [color.opacity(0.35), color.opacity(0.12)],
                                 center: UnitPoint(x: 0.35, y: 0.35), startRadius: 0, endRadius: size * 0.6))
            .frame(width: size, height: size)
            .shadow(color: on ? color : .clear, radius: on ? 5 : 0)
    }
}

private struct ChaseBulbs: View {
    let mood: ReactorMood
    private let count = 13

    var body: some View {
        TimelineView(mood.bulbSchedule) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                ForEach(0..<count, id: \.self) { i in
                    let x = geo.size.width * CGFloat(i) / CGFloat(count - 1)
                    // Лампы повторяют изгиб арки
                    let u = CGFloat(i) / CGFloat(count - 1) * 2 - 1
                    let y = abs(u) * abs(u) * 9 + 4
                    Bulb(on: bulbIsOn(index: i, time: t, mood: mood),
                         color: mood == .idle ? Theme.gold : mood.color, size: 7)
                        .position(x: x, y: y)
                }
            }
        }
        .frame(height: 18)
    }
}

private struct BulbColumn: View {
    let count: Int
    let mood: ReactorMood
    let reversed: Bool

    var body: some View {
        TimelineView(mood.bulbSchedule) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            VStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                    let idx = reversed ? i : count - 1 - i
                    Bulb(on: bulbIsOn(index: idx, time: t, mood: mood),
                         color: i.isMultiple(of: 2) ? Theme.magenta : (mood == .idle ? Theme.cyan : mood.color))
                    if i < count - 1 { Spacer(minLength: 4) }
                }
            }
        }
        .padding(.vertical, 10)
        .frame(width: 22)
    }
}

// MARK: - Светодиодное табло

private struct LEDPanel: View {
    let mood: ReactorMood
    let timerProgress: Double?

    private var label: LocalizedStringKey {
        if timerProgress != nil { return "ЗАПОМНИ" }
        return switch mood {
        case .idle: "ГОТОВ"
        case .active: "ВРАЩЕНИЕ"
        case .success: "ТОЧНО!"
        case .failure: "ПРОМАХ"
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                .tracking(2)
                .foregroundStyle(mood == .idle ? Theme.cyan : mood.color)
                .shadow(color: mood == .idle ? Theme.cyan : mood.color, radius: 4)
                .contentTransition(.opacity)
                .frame(minWidth: 92, alignment: .leading)

            // Таймер запоминания: полоса сегментов, гаснущих справа налево
            GeometryReader { geo in
                let segments = 16
                let progress = timerProgress ?? 0
                HStack(spacing: 2) {
                    ForEach(0..<segments, id: \.self) { i in
                        let lit = Double(i) < progress * Double(segments)
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(lit ? Theme.gold : Theme.gold.opacity(0.12))
                            .shadow(color: lit ? Theme.gold : .clear, radius: 3)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .frame(height: 10)
            .opacity(timerProgress == nil ? 0.5 : 1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.black)
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Theme.chromeGradient, lineWidth: 2.5)
                }
        }
        .animation(.easeInOut(duration: 0.25), value: mood)
        .accessibilityHidden(true)
    }
}

#Preview {
    let bank = ReelBank()
    bank.configure(count: 4, hidden: false)
    return SlotCabinetView(mood: .active, timerProgress: 0.6) {
        ReelLayout(bank: bank, maxWidth: 260)
    }
    .padding(24)
    .background(Theme.spaceGradient)
}
