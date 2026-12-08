import SwiftUI

/// Превью: звёзды загораются, стягиваются в созвездие-логотип, загорается неон CASINO,
/// мини-барабаны останавливаются на трёх сверхновых, вспышка — и переход дальше.
struct SplashView: View {
    var onFinish: () -> Void

    @State private var starsVisible = false
    @State private var converged = false
    @State private var linesProgress: CGFloat = 0
    @State private var titleVisible = false
    @State private var casinoOn = false
    @State private var flash = false
    @State private var finished = false
    @State private var bank = ReelBank()
    @State private var burst = 0

    private let scatter: [CGPoint] = (0..<9).map { _ in CGPoint(x: .random(in: -180...180), y: .random(in: -380...380)) }
    // Точки созвездия-логотипа над надписью
    private let constellation: [CGPoint] = [
        CGPoint(x: -130, y: -10), CGPoint(x: -90, y: -42), CGPoint(x: -40, y: -20), CGPoint(x: 0, y: -60),
        CGPoint(x: 40, y: -22), CGPoint(x: 92, y: -46), CGPoint(x: 132, y: -8), CGPoint(x: 0, y: -100), CGPoint(x: -40, y: -20)
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            StarfieldBackground(warp: flash)
                .opacity(starsVisible ? 1 : 0)

            VStack(spacing: 18) {
                Spacer()
                ZStack {
                    // Линии созвездия
                    ConstellationPath(points: constellation)
                        .trim(from: 0, to: linesProgress)
                        .stroke(LinearGradient(colors: [Theme.cyan, Theme.magenta], startPoint: .leading, endPoint: .trailing),
                                style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                        .neonGlow(Theme.cyan, radius: 6)
                        .frame(width: 1, height: 1)

                    ForEach(constellation.indices, id: \.self) { i in
                        StarShape(points: 4, innerRatio: 0.3)
                            .fill(Color.white)
                            .frame(width: 14, height: 14)
                            .neonGlow(Theme.cyan, radius: 8)
                            .offset(x: converged ? constellation[i].x : scatter[i].x,
                                    y: converged ? constellation[i].y : scatter[i].y)
                            .scaleEffect(starsVisible ? 1 : 0.1)
                            .opacity(starsVisible ? 1 : 0)
                    }

                    Text("STELLARIX")
                        .font(.system(size: 50, weight: .black, design: .rounded))
                        .tracking(titleVisible ? 6 : 30)
                        .foregroundStyle(LinearGradient(colors: [.white, Theme.cyan], startPoint: .top, endPoint: .bottom))
                        .neonGlow(Theme.cyan, radius: 14)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .opacity(titleVisible ? 1 : 0)
                        .blur(radius: titleVisible ? 0 : 12)
                        .offset(y: 36)
                        .holoShimmer(active: titleVisible, duration: 1.8)
                }
                .frame(height: 170)

                NeonSignText(text: "CASINO", on: casinoOn)
                    .padding(.top, 8)

                HStack(spacing: 10) {
                    ForEach(bank.reels) { ReelView(reel: $0, size: 54) }
                }
                .padding(.top, 20)
                .opacity(casinoOn ? 1 : 0)
                .scaleEffect(casinoOn ? 1 : 0.7)

                Text("Крути звёзды. Прокачивай память.")
                    .font(.stxHeadline)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, 14)
                    .opacity(casinoOn ? 1 : 0)
                Spacer()
                Text("Нажми, чтобы пропустить")
                    .font(.stxCaption)
                    .foregroundStyle(Theme.textSecondary.opacity(0.6))
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 20)

            ParticleBurstView(trigger: burst, origin: UnitPoint(x: 0.5, y: 0.55), count: 140)

            // Вспышка сверхновой
            RadialGradient(colors: [.white, Theme.gold.opacity(0.7), .clear], center: .center, startRadius: 0, endRadius: flash ? 900 : 10)
                .ignoresSafeArea()
                .opacity(flash ? 1 : 0)
                .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .task { await run() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Stellarix Casino. Крути звёзды. Прокачивай память."))
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Нажми, чтобы продолжить"))
    }

    private func run() async {
        bank.configure(count: 3, hidden: true)
        withAnimation(.easeOut(duration: 0.4)) { starsVisible = true }
        try? await Task.sleep(for: .seconds(0.3))
        withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) { converged = true }
        SoundManager.shared.play(.whoosh)
        try? await Task.sleep(for: .seconds(0.35))
        withAnimation(.easeInOut(duration: 0.5)) { linesProgress = 1 }
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { titleVisible = true }
        try? await Task.sleep(for: .seconds(0.45))
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { casinoOn = true }
        await bank.spin(to: [.supernova, .supernova, .supernova], spinUp: 0.3, stagger: 0.18)
        guard !finished else { return }
        bank.reveal(highlights: [.correct, .correct, .correct])
        burst += 1
        SoundManager.shared.play(.success)
        withAnimation(.easeIn(duration: 0.3)) { flash = true }
        try? await Task.sleep(for: .seconds(0.45))
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }
}

struct ConstellationPath: Shape {
    let points: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard let first = points.first else { return p }
        let c = CGPoint(x: rect.midX, y: rect.midY)
        p.move(to: CGPoint(x: c.x + first.x, y: c.y + first.y))
        for pt in points.dropFirst() { p.addLine(to: CGPoint(x: c.x + pt.x, y: c.y + pt.y)) }
        return p
    }
}

/// Неоновая вывеска с «мерцанием» при включении.
struct NeonSignText: View {
    let text: String
    let on: Bool

    var body: some View {
        Text(verbatim: text)
            .font(.system(size: 30, weight: .heavy, design: .rounded))
            .tracking(14)
            .foregroundStyle(on ? Theme.magenta : Theme.magenta.opacity(0.15))
            .neonGlow(on ? Theme.magenta : .clear, radius: 14)
            .padding(.horizontal, 22)
            .padding(.vertical, 8)
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(on ? Theme.magenta : Theme.magenta.opacity(0.15), lineWidth: 2))
            .keyframeAnimator(initialValue: 1.0, trigger: on) { content, value in
                content.opacity(value)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0.2, duration: 0.06)
                    LinearKeyframe(1.0, duration: 0.06)
                    LinearKeyframe(0.3, duration: 0.08)
                    LinearKeyframe(1.0, duration: 0.05)
                    LinearKeyframe(0.6, duration: 0.1)
                    LinearKeyframe(1.0, duration: 0.1)
                }
            }
    }
}

#Preview {
    SplashView {}
}
