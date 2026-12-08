import SwiftUI

/// Многослойное звёздное небо: параллакс от наклона устройства, дрейфующие туманности,
/// пролетающие кометы и режим «гиперпрыжка» (звёзды вытягиваются в лучи).
struct StarfieldBackground: View {
    var warp: Bool = false
    var tint: Color = Theme.violet
    var paused = false

    private static let stars = Star.generate(count: 170)
    @State private var warpLevel: Double = 0
    private let motion = MotionManager.shared

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: paused)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let warpLevel = warpLevel
            Canvas { ctx, size in
                draw(in: &ctx, size: size, time: t, warpLevel: warpLevel)
            }
        }
        .background(Theme.spaceGradient)
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
        .onChange(of: warp, initial: true) { _, value in
            withAnimation(.easeInOut(duration: value ? 0.5 : 0.9)) { warpLevel = value ? 1 : 0 }
        }
    }

    private func draw(in ctx: inout GraphicsContext, size: CGSize, time t: Double, warpLevel: Double) {
        let center = CGPoint(x: size.width / 2, y: size.height * 0.42)
        let tiltX = motion.roll * 40
        let tiltY = motion.pitch * 40

        // Туманности — медленно дрейфующие цветные облака
        let nebulae: [(Color, Double, Double, Double)] = [
            (tint, 0.25, 0.3, 0.9), (Theme.magenta, 0.8, 0.65, 0.7), (Theme.cyan, 0.15, 0.85, 0.5)
        ]
        for (i, n) in nebulae.enumerated() {
            let drift = sin(t * 0.07 + Double(i) * 2.1)
            let x = size.width * (n.1 + drift * 0.06) + tiltX * 0.3
            let y = size.height * (n.2 + cos(t * 0.05 + Double(i)) * 0.05) + tiltY * 0.3
            let r = size.width * (0.55 + 0.08 * sin(t * 0.2 + Double(i)))
            let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
            ctx.fill(Path(ellipseIn: rect), with: .radialGradient(
                Gradient(colors: [n.0.opacity(0.28 * n.3), n.0.opacity(0)]),
                center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r))
        }

        // Звёзды
        for star in Self.stars {
            let depth = star.depth
            var x = star.x * size.width + tiltX * depth
            var y = star.y * size.height + tiltY * depth
            let twinkle = 0.55 + 0.45 * sin(t * star.speed + star.phase)
            let alpha = twinkle * (0.35 + 0.65 * depth)

            if warpLevel > 0.01 {
                // Гиперпрыжок: звезда летит от центра и вытягивается в луч
                let dx = x - center.x, dy = y - center.y
                let dist = max(1, sqrt(dx * dx + dy * dy))
                let travel = (t * (220 + 380 * depth) + star.phase * 120).truncatingRemainder(dividingBy: 600)
                let push = CGFloat(travel * warpLevel)
                x += dx / dist * push
                y += dy / dist * push
                let len = CGFloat(8 + 60 * depth) * warpLevel
                var p = Path()
                p.move(to: CGPoint(x: x, y: y))
                p.addLine(to: CGPoint(x: x - dx / dist * len, y: y - dy / dist * len))
                ctx.stroke(p, with: .color(star.color.opacity(alpha)), lineWidth: star.size * 0.8)
            } else {
                let s = star.size * (0.6 + 0.4 * twinkle)
                ctx.fill(Path(ellipseIn: CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)),
                         with: .color(star.color.opacity(alpha)))
                if star.size > 2.2 {
                    // Лучики у ярких звёзд
                    var cross = Path()
                    cross.move(to: CGPoint(x: x - s * 2, y: y)); cross.addLine(to: CGPoint(x: x + s * 2, y: y))
                    cross.move(to: CGPoint(x: x, y: y - s * 2)); cross.addLine(to: CGPoint(x: x, y: y + s * 2))
                    ctx.stroke(cross, with: .color(star.color.opacity(alpha * 0.5)), lineWidth: 0.6)
                }
            }
        }

        // Комета раз в ~9 секунд
        let cycle = 9.0
        let phase = t.truncatingRemainder(dividingBy: cycle) / 2.2
        if phase < 1, warpLevel < 0.5 {
            let lane = (floor(t / cycle).truncatingRemainder(dividingBy: 3)) / 3
            let start = CGPoint(x: size.width * 1.1, y: size.height * (0.08 + lane * 0.25))
            let end = CGPoint(x: -size.width * 0.1, y: start.y + size.height * 0.35)
            let head = CGPoint(x: start.x + (end.x - start.x) * phase, y: start.y + (end.y - start.y) * phase)
            let tail = CGPoint(x: head.x + (start.x - end.x) * 0.18, y: head.y + (start.y - end.y) * 0.18)
            var path = Path(); path.move(to: head); path.addLine(to: tail)
            ctx.stroke(path, with: .linearGradient(Gradient(colors: [.white, Theme.cyan.opacity(0)]),
                                                   startPoint: head, endPoint: tail),
                       style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            ctx.fill(Path(ellipseIn: CGRect(x: head.x - 3, y: head.y - 3, width: 6, height: 6)), with: .color(.white))
        }
    }
}

private struct Star {
    var x: Double
    var y: Double
    var size: Double
    var depth: Double
    var speed: Double
    var phase: Double
    var color: Color

    static func generate(count: Int) -> [Star] {
        let palette: [Color] = [.white, .white, .white, Theme.cyan, Color(hex: 0xFFE6A8), Color(hex: 0xC9B8FF)]
        return (0..<count).map { _ in
            let depth = Double.random(in: 0.1...1)
            return Star(x: .random(in: 0...1), y: .random(in: 0...1), size: 0.8 + depth * 2.2,
                        depth: depth, speed: .random(in: 0.8...3), phase: .random(in: 0...(2 * .pi)),
                        color: palette.randomElement()!)
        }
    }
}

#Preview {
    StarfieldBackground()
}
