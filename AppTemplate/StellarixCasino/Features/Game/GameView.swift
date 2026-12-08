import SwiftUI
import SwiftData

/// Контейнер игровой сессии: HUD, раунды, эффекты победы, напоминание о перерыве и экран результата.
struct GameView: View {
    let mode: GameMode
    var isTrial = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var session: GameSession
    @State private var warp = false
    @State private var burst = 0
    @State private var shock = 0
    @State private var floatingPoints: Int?
    @State private var outcome: SessionOutcome?
    @State private var summary: SessionSummary?
    @State private var showBreak = false
    @State private var confirmExit = false
    @State private var roundBanner = false
    private let tracker = PlayTimeTracker.shared

    init(mode: GameMode, isTrial: Bool = false) {
        self.mode = mode
        self.isTrial = isTrial
        _session = State(initialValue: GameSession(mode: mode, isTrial: isTrial))
    }

    var body: some View {
        ZStack {
            StarfieldBackground(warp: warp, tint: session.roundMode.glow)

            if let summary, let outcome {
                ResultsView(summary: summary, outcome: outcome, onReplay: replay, onExit: { dismiss() })
                    .transition(.asymmetric(insertion: .scale(scale: 1.1).combined(with: .opacity), removal: .opacity))
            } else {
                VStack(spacing: 10) {
                    hud
                    roundView
                        .id(session.round)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .leading).combined(with: .opacity)))
                }
                .overlay(alignment: .center) { roundStartBanner }
            }

            ShockwaveView(trigger: shock, color: Theme.success)
                .frame(width: 260, height: 260)
                .offset(y: -80)
            ParticleBurstView(trigger: burst, origin: UnitPoint(x: 0.5, y: 0.38))

            if let floatingPoints {
                Text("+\(floatingPoints)")
                    .font(.system(size: 44, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.goldGradient)
                    .neonGlow(Theme.gold, radius: 14)
                    .transition(.asymmetric(insertion: .scale(scale: 0.3).combined(with: .opacity),
                                            removal: .move(edge: .top).combined(with: .opacity)))
                    .offset(y: -140)
                    .allowsHitTesting(false)
            }

            if showBreak { breakOverlay }
        }
        .confirmationDialog("Завершить полёт?", isPresented: $confirmExit, titleVisibility: .visible) {
            Button("Завершить и сохранить результат") { finish() }
            Button("Выйти без сохранения", role: .destructive) { dismiss() }
            Button("Продолжить полёт", role: .cancel) {}
        }
        .onAppear {
            tracker.markActivity()
            flashRoundBanner()
        }
    }

    // MARK: - HUD

    private var hud: some View {
        HStack(spacing: 12) {
            Button {
                if session.results.isEmpty { dismiss() } else { confirmExit = true }
            } label: {
                Image(systemName: "xmark")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.starWhite)
                    .frame(width: 40, height: 40)
                    .glassPanel(cornerRadius: 20)
            }
            .accessibilityLabel(Text("Закрыть"))

            VStack(alignment: .leading, spacing: 2) {
                Text(session.roundMode.title)
                    .font(.stxHeadline)
                    .foregroundStyle(session.roundMode.glow)
                Text("Раунд \(min(session.round + 1, session.maxRounds)) из \(session.maxRounds)")
                    .font(.stxCaption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            EnergyCellsView(lives: session.lives)
            ChipCounter(value: session.score)
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    @ViewBuilder
    private var roundView: some View {
        let onWarp: (Bool) -> Void = { value in withAnimation { warp = value } }
        switch session.roundMode {
        case .orbitRecall, .launchSequence, .dailySupernova:
            SequenceRound(session: session, mode: session.roundMode, onWarp: onWarp, onComplete: handle)
        case .anomaly:
            AnomalyRound(session: session, onWarp: onWarp, onComplete: handle)
        case .gravityShift:
            GravityShiftRound(session: session, onWarp: onWarp, onComplete: handle)
        case .constellation:
            ConstellationRound(session: session, onWarp: onWarp, onComplete: handle)
        }
    }

    @ViewBuilder
    private var roundStartBanner: some View {
        if roundBanner, mode == .dailySupernova {
            VStack(spacing: 6) {
                Image(systemName: session.roundMode.icon)
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(session.roundMode.glow)
                Text(session.roundMode.title).font(.stxTitle).foregroundStyle(.white)
                Text(session.roundMode.subtitle).font(.stxCallout).foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: 0x120B2E).opacity(0.94)))
            .glassPanel(cornerRadius: 24, tint: session.roundMode.glow)
            .padding(40)
            .transition(.scale(scale: 0.6).combined(with: .opacity))
            .allowsHitTesting(false)
        }
    }

    // MARK: - Ход игры

    private func handle(_ result: RoundResult) {
        if result.correct {
            burst += 1
            shock += 1
            SoundManager.shared.play(.chip)
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            floatingPoints = result.points > 0 ? result.points : nil
        }
        tracker.markActivity()
        Task {
            try? await Task.sleep(for: .seconds(0.7))
            withAnimation(.easeOut(duration: 0.3)) { floatingPoints = nil }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                session.register(result)
            }
            if session.isFinished {
                finish()
            } else {
                flashRoundBanner()
                if tracker.shouldSuggestBreak() {
                    withAnimation(.spring) { showBreak = true }
                }
            }
        }
    }

    private func flashRoundBanner() {
        guard mode == .dailySupernova else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { roundBanner = true }
        Task {
            try? await Task.sleep(for: .seconds(1.3))
            withAnimation(.easeOut) { roundBanner = false }
        }
    }

    private func finish() {
        guard summary == nil else { return }
        let s = session.summary
        let o = ProgressService.record(s, in: context)
        if mode == .dailySupernova { GameCenterManager.shared.submitDaily(score: s.score) }
        GameCenterManager.shared.report(o.newAchievements)
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            summary = s
            outcome = o
        }
        if o.newAchievements.count > 0 || o.leveledUp { burst += 1 }
    }

    private func replay() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
            summary = nil
            outcome = nil
            session = GameSession(mode: mode, isTrial: isTrial)
        }
        flashRoundBanner()
    }

    // MARK: - Перерыв

    private var breakOverlay: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 18) {
                NovaMascot(size: 80, mood: .calm)
                Text("Пора на перерыв, пилот").font(.stxTitle).foregroundStyle(.white)
                Text("Ты в полёте уже \(tracker.breakMinutes) минут. Короткий отдых помогает памяти закрепить результат — мозг лучше запоминает с паузами.")
                    .font(.stxCallout)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                Button {
                    tracker.takeBreak()
                    finish()
                } label: { Text("Сделать перерыв").frame(maxWidth: .infinity) }
                    .buttonStyle(NeonButtonStyle(color: Theme.cyan))
                Button("Ещё 10 минут") {
                    tracker.snooze()
                    withAnimation { showBreak = false }
                }
                .font(.stxHeadline)
                .foregroundStyle(Theme.textSecondary)
            }
            .padding(26)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(hex: 0x120B2E).opacity(0.96)))
            .glassPanel(cornerRadius: 28, tint: Theme.cyan)
            .padding(24)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }
}

#Preview {
    GameView(mode: .orbitRecall)
        .modelContainer(for: [PlayerProfile.self, SessionRecord.self, ConstellationRecord.self], inMemory: true)
}
