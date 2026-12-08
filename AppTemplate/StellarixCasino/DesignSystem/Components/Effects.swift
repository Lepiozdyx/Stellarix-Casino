import SwiftUI

// MARK: - Взрыв частиц (сверхновая)

/// Звёздный взрыв: частицы-искры, конфетти-ромбы и звёздочки разлетаются с гравитацией и вращением.
struct ParticleBurstView: View {
    var trigger: Int
    var colors: [Color] = [Theme.gold, Theme.cyan, Theme.magenta, Theme.success, .white]
    var origin: UnitPoint = .center
    var count = 90

    @State private var particles: [Particle] = []
    @State private var start: Date = .distantPast

    var body: some View {
        TimelineView(.animation(paused: particles.isEmpty)) { context in
            let elapsed = context.date.timeIntervalSince(start)
            Canvas { ctx, size in
                let o = CGPoint(x: size.width * origin.x, y: size.height * origin.y)
                for p in particles {
                    let life = elapsed / p.lifetime
                    guard life < 1 else { continue }
                    let tt = elapsed
                    let x = o.x + p.vx * tt
                    let y = o.y + p.vy * tt + 0.5 * 520 * tt * tt * p.gravity
                    let alpha = 1 - life * life
                    var c = ctx
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(p.spin * tt))
                    c.opacity = alpha
                    let s = p.size * (1 - life * 0.4)
                    switch p.kind {
                    case 0:
                        c.fill(Path(ellipseIn: CGRect(x: -s / 2, y: -s / 2, width: s, height: s)), with: .color(p.color))
                    case 1:
                        var d = Path()
                        d.move(to: CGPoint(x: 0, y: -s)); d.addLine(to: CGPoint(x: s * 0.6, y: 0))
                        d.addLine(to: CGPoint(x: 0, y: s)); d.addLine(to: CGPoint(x: -s * 0.6, y: 0)); d.closeSubpath()
                        c.fill(d, with: .color(p.color))
                    default:
                        c.fill(StarShape(points: 4, innerRatio: 0.3).path(in: CGRect(x: -s, y: -s, width: s * 2, height: s * 2)),
                               with: .color(p.color))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in fire() }
    }

    private func fire() {
        start = Date()
        particles = (0..<count).map { _ in
            let angle = Double.random(in: 0...(2 * .pi))
            let speed = Double.random(in: 120...520)
            return Particle(vx: cos(angle) * speed, vy: sin(angle) * speed - 140,
                            size: .random(in: 3...9), color: colors.randomElement()!,
                            lifetime: .random(in: 0.9...1.6), spin: .random(in: -8...8),
                            kind: Int.random(in: 0...2), gravity: .random(in: 0.6...1.2))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
            if Date().timeIntervalSince(start) >= 1.6 { particles = [] }
        }
    }

    private struct Particle {
        var vx, vy, size: Double
        var color: Color
        var lifetime, spin: Double
        var kind: Int
        var gravity: Double
    }
}

// MARK: - Ударная волна

/// Расходящиеся неоновые кольца — при победе раунда и при остановке реактора.
struct ShockwaveView: View {
    var trigger: Int
    var color: Color = Theme.gold

    @State private var waves: [Wave] = []

    var body: some View {
        ZStack {
            ForEach(waves) { wave in
                WaveRing(color: color, delay: wave.delay)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in
            let base = Int.random(in: 0...Int.max / 2)
            waves = (0..<3).map { Wave(id: base + $0, delay: Double($0) * 0.12) }
        }
    }

    private struct Wave: Identifiable {
        let id: Int
        let delay: Double
    }

    private struct WaveRing: View {
        let color: Color
        let delay: Double
        @State private var expanded = false

        var body: some View {
            Circle()
                .stroke(color, lineWidth: expanded ? 1 : 10)
                .scaleEffect(expanded ? 2.2 : 0.2)
                .opacity(expanded ? 0 : 0.9)
                .neonGlow(color, radius: 10)
                .onAppear {
                    withAnimation(.easeOut(duration: 0.9).delay(delay)) { expanded = true }
                }
        }
    }
}

// MARK: - Формы

struct StarShape: Shape {
    var points: Int = 5
    var innerRatio: CGFloat = 0.45

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * innerRatio
        var p = Path()
        for i in 0..<(points * 2) {
            let r = i.isMultiple(of: 2) ? outer : inner
            let a = Double(i) * .pi / Double(points) - .pi / 2
            let pt = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }
}

// MARK: - Модификаторы

/// Голографический блик, пробегающий по поверхности.
struct HoloShimmer: ViewModifier {
    var active = true
    var duration: Double = 2.6
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                if active {
                    GeometryReader { geo in
                        LinearGradient(colors: [.clear, Theme.cyan.opacity(0.35), .white.opacity(0.55),
                                                Theme.magenta.opacity(0.35), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: geo.size.width * 0.6)
                            .rotationEffect(.degrees(20))
                            .offset(x: phase * geo.size.width * 1.6)
                            .blendMode(.plusLighter)
                    }
                    .mask(content)
                    .allowsHitTesting(false)
                }
            }
            .onAppear {
                withAnimation(.easeInOut(duration: duration).delay(0.4).repeatForever(autoreverses: false)) { phase = 1 }
            }
    }
}

/// Плавное «парение» в невесомости.
struct FloatingModifier: ViewModifier {
    var amplitude: CGFloat = 6
    var duration: Double = 2.4
    @State private var up = false

    func body(content: Content) -> some View {
        content
            .offset(y: up ? -amplitude : amplitude)
            .rotationEffect(.degrees(up ? 1.5 : -1.5))
            .onAppear {
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) { up = true }
            }
    }
}

/// Пульсирующий неоновый ореол.
struct PulseGlow: ViewModifier {
    var color: Color
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(on ? 0.95 : 0.3), radius: on ? 18 : 6)
            .scaleEffect(on ? 1.03 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { on = true }
            }
    }
}

/// Переливающийся по спектру неоновый текст.
struct HueCycleText: View {
    let text: LocalizedStringKey
    var font: Font = .stxDisplay

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            Text(text)
                .font(font)
                .foregroundStyle(
                    LinearGradient(colors: [Theme.cyan, Theme.magenta, Theme.gold, Theme.cyan],
                                   startPoint: UnitPoint(x: -1 + (t * 0.25).truncatingRemainder(dividingBy: 2), y: 0),
                                   endPoint: UnitPoint(x: 1 + (t * 0.25).truncatingRemainder(dividingBy: 2), y: 1))
                )
        }
    }
}

extension View {
    func holoShimmer(active: Bool = true, duration: Double = 2.6) -> some View {
        modifier(HoloShimmer(active: active, duration: duration))
    }

    func floating(amplitude: CGFloat = 6, duration: Double = 2.4) -> some View {
        modifier(FloatingModifier(amplitude: amplitude, duration: duration))
    }

    func pulseGlow(_ color: Color) -> some View {
        modifier(PulseGlow(color: color))
    }
}

#Preview {
    struct Demo: View {
        @State private var n = 0
        var body: some View {
            ZStack {
                StarfieldBackground()
                ShockwaveView(trigger: n).frame(width: 200, height: 200)
                ParticleBurstView(trigger: n)
                Button("Boom") { n += 1 }.buttonStyle(NeonButtonStyle())
            }
        }
    }
    return Demo()
}
