import SwiftUI
import SwiftData

struct GameLaunch: Identifiable {
    let mode: GameMode
    let isTrial: Bool
    var id: String { mode.rawValue + (isTrial ? "-trial" : "") }
}

/// Лобби — «Карта галактики»: каждая станция-планета это режим игры.
struct LobbyView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [PlayerProfile]
    @Query(sort: \SessionRecord.date, order: .reverse) private var sessions: [SessionRecord]

    @State private var selected: GameMode?
    @State private var launch: GameLaunch?
    @State private var drawPath: CGFloat = 0

    private var profile: PlayerProfile? { profiles.first }
    private var level: Int { profile?.level ?? 1 }

    private var todayDaily: SessionRecord? {
        sessions.first { $0.mode == .dailySupernova && Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        ZStack {
            StarfieldBackground(paused: launch != nil)
            ScrollView {
                VStack(spacing: 18) {
                    PilotHeader(profile: profile)
                    DailyCard(played: todayDaily) { selected = .dailySupernova }
                    Text("Карта галактики")
                        .font(.stxTitle)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 6)
                    galaxyMap
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 120)
            }
        }
        .sheet(item: $selected) { mode in
            ModeDetailSheet(mode: mode, level: level, best: best(for: mode)) { trial in
                selected = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    launch = GameLaunch(mode: mode, isTrial: trial)
                }
            }
            .presentationDetents([.medium, .large])
            .presentationBackground(.ultraThinMaterial)
            .presentationCornerRadius(32)
        }
        .fullScreenCover(item: $launch) { l in
            GameView(mode: l.mode, isTrial: l.isTrial)
        }
        .onAppear {
            _ = ProgressService.profile(in: context)
            GameCenterManager.shared.authenticate()
            drawPath = 0
            withAnimation(.easeInOut(duration: 1.6)) { drawPath = 1 }
        }
    }

    private func best(for mode: GameMode) -> Int? {
        sessions.filter { $0.mode == mode }.map(\.score).max()
    }

    // Станции расположены зигзагом сверху вниз
    private let xs: [CGFloat] = [0.28, 0.72, 0.3, 0.7, 0.35]
    private let stationSpacing: CGFloat = 170

    private var galaxyMap: some View {
        let modes = GameMode.mapOrder
        let height = CGFloat(modes.count) * stationSpacing
        return GeometryReader { geo in
            let w = geo.size.width
            let point: (Int) -> CGPoint = { i in
                CGPoint(x: xs[i] * w, y: (CGFloat(i) + 0.5) * stationSpacing)
            }
            ZStack {
                // Маршрут
                Path { p in
                    p.move(to: point(0))
                    for i in 1..<modes.count {
                        let a = point(i - 1), b = point(i)
                        p.addCurve(to: b, control1: CGPoint(x: a.x, y: (a.y + b.y) / 2), control2: CGPoint(x: b.x, y: (a.y + b.y) / 2))
                    }
                }
                .trim(from: 0, to: drawPath)
                .stroke(LinearGradient(colors: [Theme.cyan, Theme.magenta, Theme.violet], startPoint: .top, endPoint: .bottom),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [2, 9]))
                .neonGlow(Theme.cyan, radius: 4)

                ForEach(Array(modes.enumerated()), id: \.element) { i, mode in
                    PlanetStation(mode: mode, locked: level < mode.requiredLevel, best: best(for: mode), index: i)
                        .position(point(i))
                        .onTapGesture {
                            Haptics.tap()
                            SoundManager.shared.play(.tap)
                            selected = mode
                        }
                        .accessibilityAddTraits(.isButton)
                }
            }
        }
        .frame(height: height)
    }
}

// MARK: - Шапка пилота

struct PilotHeader: View {
    let profile: PlayerProfile?

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .trim(from: 0, to: profile?.levelProgress ?? 0)
                    .stroke(Theme.goldGradient, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Circle().strokeBorder(Color.white.opacity(0.1), lineWidth: 4)
                VStack(spacing: -2) {
                    Text("УР.").font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(Theme.textSecondary)
                    Text("\(profile?.level ?? 1)").font(.stxNumber).foregroundStyle(.white)
                }
            }
            .frame(width: 56, height: 56)
            .accessibilityElement()
            .accessibilityLabel(Text("Уровень пилота \(profile?.level ?? 1)"))

            VStack(alignment: .leading, spacing: 4) {
                Text("Пилот памяти").font(.stxHeadline).foregroundStyle(.white)
                Text("До уровня \((profile?.level ?? 1) + 1): \(profile?.xpToNextLevel ?? PlayerProfile.xpPerLevel) XP")
                    .font(.stxCaption).foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                ChipCounter(value: profile?.chips ?? 0)
                StreakFlame(days: profile?.streak ?? 0)
            }
        }
        .padding(14)
        .glassPanel(cornerRadius: 22)
    }
}

struct StreakFlame: View {
    let days: Int
    @State private var flicker = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "flame.fill")
                .foregroundStyle(LinearGradient(colors: [Theme.gold, Color(hex: 0xFF5A1F)], startPoint: .top, endPoint: .bottom))
                .scaleEffect(y: flicker ? 1.12 : 0.92, anchor: .bottom)
                .shadow(color: Color(hex: 0xFF8A3D), radius: flicker ? 8 : 3)
            Text("\(days)").font(.stxHeadline).foregroundStyle(.white)
        }
        .opacity(days > 0 ? 1 : 0.5)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.35).repeatForever(autoreverses: true)) { flicker = true }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Серия: \(days) дн."))
    }
}

// MARK: - Карточка ежедневного челленджа

struct DailyCard: View {
    let played: SessionRecord?
    var action: () -> Void
    @State private var spin = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    ForEach(0..<8, id: \.self) { i in
                        Capsule()
                            .fill(Theme.gold.opacity(0.7))
                            .frame(width: 4, height: 18)
                            .offset(y: -30)
                            .rotationEffect(.degrees(Double(i) * 45 + (spin ? 45 : 0)))
                    }
                    Circle()
                        .fill(RadialGradient(colors: [.white, Theme.gold, Color(hex: 0xFF5A1F)], center: .center, startRadius: 2, endRadius: 26))
                        .frame(width: 44, height: 44)
                        .pulseGlow(Theme.gold)
                }
                .frame(width: 70, height: 70)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily Supernova").font(.stxTitle).foregroundStyle(.white)
                    if let played {
                        Text("Сегодня: \(played.score) фишек. Можно улучшить!")
                            .font(.stxCallout).foregroundStyle(Theme.success)
                    } else {
                        Text("Новый челлендж уже ждёт. Одинаковый для всех пилотов.")
                            .font(.stxCallout).foregroundStyle(Theme.textSecondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Theme.gold)
            }
            .padding(16)
            .glassPanel(cornerRadius: 24, tint: Theme.gold)
            .holoShimmer(duration: 3.2)
        }
        .buttonStyle(PressableStyle())
        .onAppear {
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) { spin = true }
        }
    }
}

// MARK: - Планета-станция

struct PlanetStation: View {
    let mode: GameMode
    let locked: Bool
    let best: Int?
    let index: Int

    @State private var orbit = false

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // Атмосфера
                Circle()
                    .fill(RadialGradient(colors: [mode.glow.opacity(0.55), .clear], center: .center, startRadius: 20, endRadius: 70))
                    .frame(width: 140, height: 140)
                // Орбита со спутником
                Ellipse()
                    .stroke(mode.glow.opacity(0.5), lineWidth: 1)
                    .frame(width: 118, height: 40)
                    .rotationEffect(.degrees(-20))
                Circle()
                    .fill(Color.white)
                    .frame(width: 8, height: 8)
                    .shadow(color: mode.glow, radius: 6)
                    .offset(x: 59)
                    .rotationEffect(.degrees(orbit ? 360 : 0))
                    .scaleEffect(x: 1, y: 40 / 118)
                    .rotationEffect(.degrees(-20))
                // Планета
                Circle()
                    .fill(RadialGradient(colors: [.white.opacity(0.9), mode.glow, mode.glow.opacity(0.35), Color(hex: 0x0B0620)],
                                         center: UnitPoint(x: 0.3, y: 0.25), startRadius: 2, endRadius: 52))
                    .frame(width: 78, height: 78)
                    .overlay(
                        Image(systemName: mode.icon)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.4), radius: 2)
                    )
                    .shadow(color: mode.glow, radius: 16)

                if locked {
                    // Туман над закрытой станцией
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 92, height: 92)
                        .overlay(Image(systemName: "lock.fill").font(.title2).foregroundStyle(.white.opacity(0.85)))
                }
            }
            .floating(amplitude: 5, duration: 2.2 + Double(index) * 0.3)

            VStack(spacing: 2) {
                Text(mode.title).font(.stxHeadline).foregroundStyle(.white)
                if locked {
                    Text("Откроется на уровне \(mode.requiredLevel)").font(.stxCaption).foregroundStyle(Theme.textSecondary)
                } else if let best {
                    Text("Рекорд: \(best)").font(.stxCaption).foregroundStyle(mode.glow)
                } else {
                    Text("Новая станция").font(.stxCaption).foregroundStyle(mode.glow)
                }
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 4 + Double(index)).repeatForever(autoreverses: false)) { orbit = true }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Детали режима

struct ModeDetailSheet: View {
    let mode: GameMode
    let level: Int
    let best: Int?
    var onStart: (_ trial: Bool) -> Void

    private var locked: Bool { level < mode.requiredLevel }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    Image(systemName: mode.icon)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                        .background(Circle().fill(mode.glow.gradient))
                        .shadow(color: mode.glow, radius: 12)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(mode.title).font(.stxTitle).foregroundStyle(.white)
                        Text(mode.subtitle).font(.stxCallout).foregroundStyle(Theme.textSecondary)
                    }
                }
                Text("Как играть").font(.stxHeadline).foregroundStyle(mode.glow)
                Text(mode.howTo).font(.stxBody).foregroundStyle(Theme.starWhite)
                    .fixedSize(horizontal: false, vertical: true)

                HStack {
                    Label(best.map { "\($0)" } ?? "—", systemImage: "trophy.fill")
                        .foregroundStyle(Theme.gold)
                    Spacer()
                    Label(mode == .dailySupernova ? "5 раундов" : "10 раундов", systemImage: "circle.grid.3x3.fill")
                        .foregroundStyle(Theme.textSecondary)
                }
                .font(.stxHeadline)

                if locked {
                    Text("Станция откроется на уровне пилота \(mode.requiredLevel). А пока можно совершить пробный полёт из 3 раундов.")
                        .font(.stxCallout)
                        .foregroundStyle(Theme.textSecondary)
                    Button { onStart(true) } label: {
                        Label("Пробный полёт", systemImage: "paperplane.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(NeonButtonStyle(color: mode.glow))
                } else {
                    Button { onStart(false) } label: {
                        Label("Старт", systemImage: "play.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(NeonButtonStyle())
                }
            }
            .padding(24)
        }
    }
}

#Preview {
    LobbyView()
        .modelContainer(for: [PlayerProfile.self, SessionRecord.self, ConstellationRecord.self], inMemory: true)
}
