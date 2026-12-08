import SwiftUI
import SwiftData

enum TutorialTarget: Hashable {
    case reactor, controls, palette
}

struct TutorialAnchorKey: PreferenceKey {
    static var defaultValue: [TutorialTarget: Anchor<CGRect>] = [:]
    static func reduce(value: inout [TutorialTarget: Anchor<CGRect>], nextValue: () -> [TutorialTarget: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

extension View {
    func tutorialAnchor(_ target: TutorialTarget) -> some View {
        anchorPreference(key: TutorialAnchorKey.self, value: .bounds) { [target: $0] }
    }
}

/// Интерактивное обучение на настоящем игровом экране: Нова ведёт по шагам, активный элемент подсвечен.
struct TutorialView: View {
    var onFinish: () -> Void

    enum Step: Int {
        case intro, spin, spinning, memorize, input, success, retry, rules
    }

    @Environment(\.modelContext) private var context
    @State private var step: Step = .intro
    @State private var bank = ReelBank()
    @State private var answers: [SpaceSymbol] = []
    @State private var results: [Bool]?
    @State private var timer: Double?
    @State private var mood: ReactorMood = .idle
    @State private var burst = 0
    @State private var chips = 0
    @State private var rulesPage = 0

    private let target: [SpaceSymbol] = [.supernova, .moon, .planet]
    private let pool = SpaceSymbol.pool(size: 5)

    var body: some View {
        ZStack {
            StarfieldBackground(warp: step == .spinning)

            VStack(spacing: 16) {
                HStack {
                    EnergyCellsView(lives: 3)
                    Spacer()
                    ChipCounter(value: chips)
                }
                .padding(.horizontal, 20)

                guide
                    .frame(minHeight: 120, alignment: .top)

                SlotCabinetView(mood: mood, timerProgress: timer, compact: true) {
                    ReelLayout(bank: bank, maxWidth: 220)
                }
                .padding(.horizontal, 36)
                .tutorialAnchor(.reactor)
                .overlay { ShockwaveView(trigger: burst, color: Theme.success) }

                AnswerSlots(count: 3, answers: answers, results: results)

                Spacer(minLength: 0)

                ZStack {
                    if step == .input {
                        VStack(spacing: 10) {
                            SymbolPalette(symbols: pool) { pick($0) }
                            Button("Стереть последний") { if !answers.isEmpty { answers.removeLast() } }
                                .font(.stxCaption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .padding(.horizontal, 20)
                        .tutorialAnchor(.palette)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        SpinControls(enabled: step == .spin) { spin() }
                            .tutorialAnchor(.controls)
                            .transition(.opacity)
                    }
                }
                .frame(minHeight: 170)
                .padding(.bottom, 12)
            }
            .padding(.top, 8)

            ParticleBurstView(trigger: burst, origin: UnitPoint(x: 0.5, y: 0.35))
        }
        .overlayPreferenceValue(TutorialAnchorKey.self) { anchors in
            GeometryReader { proxy in
                spotlight(anchors: anchors, proxy: proxy)
            }
            .ignoresSafeArea()
        }
        .overlay { if step == .rules { rulesCard } }
        .onAppear { bank.configure(count: 3) }
    }

    // MARK: - Подсветка

    private var spotlightTarget: TutorialTarget? {
        switch step {
        case .spin: .controls
        case .memorize: .reactor
        case .input: .palette
        default: nil
        }
    }

    @ViewBuilder
    private func spotlight(anchors: [TutorialTarget: Anchor<CGRect>], proxy: GeometryProxy) -> some View {
        if let target = spotlightTarget, let anchor = anchors[target] {
            let rect = proxy[anchor].insetBy(dx: -12, dy: -12)
            Color.black.opacity(0.62)
                .mask {
                    Rectangle()
                        .overlay {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .frame(width: rect.width, height: rect.height)
                                .position(x: rect.midX, y: rect.midY)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(Theme.gold, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .pulseGlow(Theme.gold)
                }
                .allowsHitTesting(false)
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: rect)
                .transition(.opacity)
        }
    }

    // MARK: - Нова

    private var guideMessage: LocalizedStringKey {
        switch step {
        case .intro: "Привет, пилот! Я Нова, твой крупье на станции Stellarix. Покажу, как тут тренируют память."
        case .spin: "Нажми SPIN или потяни рычаг тяги вниз."
        case .spinning: "Барабаны вращаются… Приготовься смотреть внимательно!"
        case .memorize: "Запомни символы! У тебя 3 секунды."
        case .input: "Барабаны погасли. Что там было? Выбери символы по порядку."
        case .success: "Отлично! +100 звёздных фишек."
        case .retry: "Космос ошибок не боится, ещё раз!"
        case .rules: "Последнее: как устроен полёт."
        }
    }

    @ViewBuilder
    private var guide: some View {
        VStack(alignment: .trailing, spacing: 8) {
            NovaGuideView(message: guideMessage, mood: step == .success ? .wow : .happy, size: 56)
            switch step {
            case .intro:
                Button("Поехали") { withAnimation { step = .spin } }
                    .buttonStyle(NeonButtonStyle(color: Theme.cyan, prominent: false))
            case .success:
                Button("Дальше") { withAnimation { step = .rules } }
                    .buttonStyle(NeonButtonStyle(color: Theme.cyan, prominent: false))
            case .retry:
                Button("Ещё раз") { retry() }
                    .buttonStyle(NeonButtonStyle(color: Theme.cyan, prominent: false))
            default:
                EmptyView()
            }
        }
        .padding(.horizontal, 16)
        .opacity(step == .rules ? 0 : 1)
    }

    private var rulesCard: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 18) {
                NovaMascot(size: 70)
                Text("Правила полёта").font(.stxTitle).foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 14) {
                    RuleRow(icon: AnyView(EnergyCellsView(lives: 3)), title: "3 энергоячейки",
                            text: "Каждая ошибка тратит одну ячейку. Закончились — полёт завершён.")
                    RuleRow(icon: AnyView(ChipIcon(size: 30)), title: "Звёздные фишки",
                            text: "Очки за точность и скорость. Это игровой счёт, а не деньги.")
                    RuleRow(icon: AnyView(Image(systemName: "flame.fill").font(.title).foregroundStyle(Color(hex: 0xFF8A3D))),
                            title: "Серия дней", text: "Тренируйся каждый день, чтобы двигатель не остыл.")
                    RuleRow(icon: AnyView(Image(systemName: "sparkles").font(.title).foregroundStyle(Theme.magenta)),
                            title: "Новые созвездия", text: "Опыт повышает уровень пилота и открывает новые режимы на карте галактики.")
                }
                Button {
                    finish()
                } label: {
                    Text("В галактику!").frame(maxWidth: .infinity)
                }
                .buttonStyle(NeonButtonStyle())
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(hex: 0x120B2E).opacity(0.96)))
            .glassPanel(cornerRadius: 28, tint: Theme.gold)
            .padding(20)
            .transition(.scale(scale: 0.85).combined(with: .opacity))
        }
    }

    // MARK: - Логика

    private func spin() {
        guard step == .spin else { return }
        withAnimation { step = .spinning }
        mood = .active
        Task {
            await bank.spin(to: target)
            withAnimation { step = .memorize }
            timer = 1
            withAnimation(.linear(duration: 3)) { timer = 0 }
            try? await Task.sleep(for: .seconds(3))
            timer = nil
            bank.hideAll()
            mood = .idle
            withAnimation(.spring) { step = .input }
        }
    }

    private func pick(_ symbol: SpaceSymbol) {
        guard step == .input, answers.count < target.count else { return }
        answers.append(symbol)
        guard answers.count == target.count else { return }
        let res = zip(answers, target).map { $0 == $1 }
        results = res
        bank.reveal(highlights: res.map { $0 ? .correct : .wrong })
        if res.allSatisfy({ $0 }) {
            mood = .success
            burst += 1
            Haptics.success()
            SoundManager.shared.play(.success)
            if ProgressService.claimTutorialReward(in: context) || chips == 0 {
                withAnimation { chips += 100 }
                SoundManager.shared.play(.chip)
            }
            withAnimation { step = .success }
        } else {
            mood = .failure
            Haptics.error()
            SoundManager.shared.play(.error)
            withAnimation { step = .retry }
        }
    }

    private func retry() {
        answers = []
        results = nil
        mood = .idle
        bank.hideAll()
        withAnimation { step = .spin }
    }

    private func finish() {
        onFinish()
    }
}

private struct RuleRow: View {
    let icon: AnyView
    let title: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            icon.frame(width: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.stxHeadline).foregroundStyle(.white)
                Text(text).font(.stxCallout).foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    TutorialView {}
        .modelContainer(for: [PlayerProfile.self, SessionRecord.self, ConstellationRecord.self], inMemory: true)
}
