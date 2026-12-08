import SwiftUI

enum RoundPhase: Equatable {
    case ready, spinning, memorize, shifting, input, reveal
}

/// Общий каркас раунда: подсказка, реактор, область ответа и нижние контролы.
struct RoundScaffold<Reactor: View, Middle: View, Controls: View>: View {
    let prompt: LocalizedStringKey
    var promptColor: Color = Theme.starWhite
    @ViewBuilder var reactor: () -> Reactor
    @ViewBuilder var middle: () -> Middle
    @ViewBuilder var controls: () -> Controls

    var body: some View {
        VStack(spacing: 14) {
            PromptBanner(text: prompt, color: promptColor)
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: String(describing: prompt))
            reactor()
            middle()
            Spacer(minLength: 0)
            // Фиксированная высота, чтобы реактор не «прыгал» между фазами
            controls()
                .frame(maxWidth: .infinity)
                .frame(height: 170)
                .padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
    }
}

/// Таймер запоминания: кольцо вокруг иллюминатора сжимается за время показа.
@MainActor
@Observable
final class MemorizeTimer {
    var progress: Double?

    func run(_ seconds: Double) async {
        progress = 1
        withAnimation(.linear(duration: seconds)) { progress = 0 }
        try? await Task.sleep(for: .seconds(seconds))
        progress = nil
    }
}

@MainActor private func feedbackPrompt(_ correct: Bool) -> LocalizedStringKey {
    correct ? "Идеально! Память в форме" : "Почти! Вот правильный ответ"
}

@MainActor private func playFeedback(_ correct: Bool) {
    if correct {
        Haptics.success()
        SoundManager.shared.play(.success)
    } else {
        Haptics.error()
        SoundManager.shared.play(.error)
    }
}

// MARK: - Orbit Recall и Launch Sequence

/// Orbit Recall: восстанови комбинацию слева направо.
/// Launch Sequence: барабаны останавливаются в случайном порядке — восстанови символы в порядке остановки.
struct SequenceRound: View {
    let session: GameSession
    let mode: GameMode
    var onWarp: (Bool) -> Void
    let onComplete: (RoundResult) -> Void

    @State private var bank = ReelBank()
    @State private var timer = MemorizeTimer()
    @State private var phase: RoundPhase = .ready
    @State private var targets: [SpaceSymbol] = []
    @State private var order: [Int] = []
    @State private var answers: [SpaceSymbol] = []
    @State private var results: [Bool]?
    @State private var difficulty = Difficulty(length: 3, displayTime: 3, poolSize: 5)
    @State private var inputStart = Date()
    @State private var mood: ReactorMood = .idle

    private var isLaunch: Bool { mode == .launchSequence }

    /// Ожидаемый ответ: в Launch Sequence — символы в порядке остановки.
    private var expected: [SpaceSymbol] { isLaunch ? order.map { targets[$0] } : targets }

    private var prompt: LocalizedStringKey {
        switch phase {
        case .ready: isLaunch ? "Следи, в каком порядке остановятся барабаны" : "Нажми SPIN или потяни рычаг"
        case .spinning: isLaunch ? "Отсчёт пошёл… запоминай порядок!" : "Барабаны вращаются…"
        case .memorize: "Запомни символы!"
        case .shifting: ""
        case .input: isLaunch ? "Выбери символы в порядке ОСТАНОВКИ" : "Восстанови комбинацию по памяти"
        case .reveal: feedbackPrompt(results?.allSatisfy { $0 } ?? false)
        }
    }

    var body: some View {
        RoundScaffold(prompt: prompt, promptColor: phase == .reveal ? (mood == .success ? Theme.success : Theme.danger) : Theme.starWhite) {
            SlotCabinetView(mood: mood, timerProgress: timer.progress) {
                ReelLayout(bank: bank, maxWidth: 300)
            }
        } middle: {
            AnswerSlots(count: targets.count, answers: answers, results: results, numbered: isLaunch)
        } controls: {
            if phase == .input {
                VStack(spacing: 8) {
                    SymbolPalette(symbols: SpaceSymbol.pool(size: difficulty.poolSize)) { pick($0) }
                    Button("Стереть последний") { if !answers.isEmpty { answers.removeLast() } }
                        .font(.stxCaption)
                        .foregroundStyle(Theme.textSecondary)
                        .disabled(answers.isEmpty)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                SpinControls(enabled: phase == .ready) { spin() }
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: phase)
        .onAppear(perform: setup)
    }

    private func setup() {
        difficulty = session.currentDifficulty
        targets = GameEngine.combination(length: difficulty.length, poolSize: difficulty.poolSize,
                                         unique: isLaunch, rng: &session.rng)
        order = isLaunch ? GameEngine.stopOrder(count: targets.count, rng: &session.rng) : Array(targets.indices)
        bank.configure(count: targets.count)
    }

    private func spin() {
        guard phase == .ready else { return }
        phase = .spinning
        mood = .active
        onWarp(true)
        Task {
            if isLaunch {
                await bank.spin(to: targets, order: order, spinUp: 0.6, stagger: 0.5)
            } else {
                await bank.spin(to: targets)
            }
            onWarp(false)
            phase = .memorize
            await timer.run(difficulty.displayTime)
            bank.hideAll()
            mood = .idle
            phase = .input
            inputStart = Date()
        }
    }

    private func pick(_ symbol: SpaceSymbol) {
        guard phase == .input, answers.count < targets.count else { return }
        answers.append(symbol)
        guard answers.count == targets.count else { return }

        let exp = expected
        let res = zip(answers, exp).map { $0 == $1 }
        results = res
        let correct = res.allSatisfy { $0 }
        // Подсветка барабанов: в Launch Sequence ответ i относится к барабану order[i]
        var highlights = Array(repeating: ReelHighlight.none, count: targets.count)
        for (i, ok) in res.enumerated() {
            highlights[isLaunch ? order[i] : i] = ok ? .correct : .wrong
        }
        bank.reveal(highlights: highlights)
        if isLaunch {
            for (pos, reel) in order.enumerated() { bank.reels[reel].badge = "\(pos + 1)" }
        }
        mood = correct ? .success : .failure
        phase = .reveal
        playFeedback(correct)

        let accuracy = GameEngine.sequenceAccuracy(answer: answers, target: exp)
        let time = Date().timeIntervalSince(inputStart)
        let result = RoundResult(correct: correct, accuracy: accuracy, responseTime: time, length: targets.count,
                                 points: GameEngine.points(correct: correct, accuracy: accuracy, length: targets.count, responseTime: time))
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            onComplete(result)
        }
    }
}

// MARK: - Anomaly

struct AnomalyRound: View {
    let session: GameSession
    var onWarp: (Bool) -> Void
    let onComplete: (RoundResult) -> Void

    @State private var bank = ReelBank()
    @State private var timer = MemorizeTimer()
    @State private var phase: RoundPhase = .ready
    @State private var original: [SpaceSymbol] = []
    @State private var changed: [SpaceSymbol] = []
    @State private var anomalyIndex = 0
    @State private var difficulty = Difficulty(length: 4, displayTime: 3, poolSize: 5)
    @State private var inputStart = Date()
    @State private var mood: ReactorMood = .idle
    @State private var correct = false
    @State private var scan: CGFloat = -1

    private var prompt: LocalizedStringKey {
        switch phase {
        case .ready: "Запусти реактор и запомни комбинацию"
        case .spinning: "Барабаны вращаются…"
        case .memorize: "Запомни каждый символ!"
        case .shifting: "Перезапуск реактора… ищи аномалию"
        case .input: "Какой барабан изменился? Нажми на него"
        case .reveal: correct ? "Аномалия найдена!" : "Аномалия была здесь"
        }
    }

    var body: some View {
        RoundScaffold(prompt: prompt, promptColor: phase == .reveal ? (correct ? Theme.success : Theme.danger) : Theme.starWhite) {
            SlotCabinetView(mood: mood, timerProgress: timer.progress) {
                ReelLayout(bank: bank, maxWidth: 300, onTap: phase == .input ? { choose($0) } : nil)
                    .overlay {
                        if phase == .shifting {
                            LinearGradient(colors: [.clear, Theme.success.opacity(0.7), .clear], startPoint: .top, endPoint: .bottom)
                                .frame(height: 30)
                                .offset(y: scan * 70)
                                .blendMode(.plusLighter)
                                .allowsHitTesting(false)
                        }
                    }
            }
        } middle: {
            if phase == .reveal {
                HStack(spacing: 12) {
                    Text("Было").font(.stxCaption).foregroundStyle(Theme.textSecondary)
                    SymbolView(symbol: original[anomalyIndex], size: 40)
                    Image(systemName: "arrow.right").foregroundStyle(Theme.gold)
                    SymbolView(symbol: changed[anomalyIndex], size: 40)
                    Text("Стало").font(.stxCaption).foregroundStyle(Theme.textSecondary)
                }
                .transition(.scale.combined(with: .opacity))
            } else {
                Color.clear.frame(height: 40)
            }
        } controls: {
            if phase == .ready {
                SpinControls(enabled: true) { start() }
            } else if phase == .input {
                Label("Нажми на барабан с аномалией", systemImage: "hand.tap.fill")
                    .font(.stxHeadline)
                    .foregroundStyle(Theme.success)
                    .pulseGlow(Theme.success)
            } else {
                Color.clear
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: phase)
        .onAppear(perform: setup)
    }

    private func setup() {
        difficulty = session.currentDifficulty
        original = GameEngine.combination(length: difficulty.length, poolSize: difficulty.poolSize, unique: false, rng: &session.rng)
        let a = GameEngine.anomaly(from: original, poolSize: difficulty.poolSize, rng: &session.rng)
        changed = a.changed
        anomalyIndex = a.index
        bank.configure(count: original.count)
    }

    private func start() {
        phase = .spinning
        mood = .active
        onWarp(true)
        Task {
            await bank.spin(to: original)
            onWarp(false)
            phase = .memorize
            await timer.run(difficulty.displayTime)
            bank.hideAll()
            phase = .shifting
            scan = -1
            withAnimation(.easeInOut(duration: 0.8).repeatCount(2, autoreverses: true)) { scan = 1 }
            SoundManager.shared.play(.whoosh)
            try? await Task.sleep(for: .seconds(1.0))
            await bank.spin(to: changed, spinUp: 0.3, stagger: 0.12)
            mood = .idle
            phase = .input
            inputStart = Date()
        }
    }

    private func choose(_ index: Int) {
        guard phase == .input else { return }
        correct = index == anomalyIndex
        bank.setHighlight(.correct, at: anomalyIndex)
        if !correct { bank.setHighlight(.wrong, at: index) }
        mood = correct ? .success : .failure
        phase = .reveal
        playFeedback(correct)
        let time = Date().timeIntervalSince(inputStart)
        let result = RoundResult(correct: correct, accuracy: correct ? 1 : 0, responseTime: time, length: original.count,
                                 points: GameEngine.points(correct: correct, accuracy: correct ? 1 : 0, length: original.count, responseTime: time))
        Task {
            try? await Task.sleep(for: .seconds(1.7))
            onComplete(result)
        }
    }
}

// MARK: - Gravity Shift

struct GravityShiftRound: View {
    let session: GameSession
    var onWarp: (Bool) -> Void
    let onComplete: (RoundResult) -> Void

    @State private var bank = ReelBank()
    @State private var timer = MemorizeTimer()
    @State private var phase: RoundPhase = .ready
    @State private var symbols: [SpaceSymbol] = []
    @State private var shift = 1
    @State private var askIndex = 0
    @State private var difficulty = Difficulty(length: 3, displayTime: 3, poolSize: 5)
    @State private var inputStart = Date()
    @State private var mood: ReactorMood = .idle
    @State private var correct = false
    @State private var slide: CGFloat = 0
    @State private var tilt: Double = 0

    private var newIndex: Int { GameEngine.shiftedIndex(askIndex, shift: shift, count: symbols.count) }

    private var prompt: LocalizedStringKey {
        switch phase {
        case .ready: "Запомни, где стоит каждый символ"
        case .spinning: "Барабаны вращаются…"
        case .memorize: "Запомни позиции!"
        case .shifting: shift > 0 ? "Гравитация сдвигает барабаны вправо на \(abs(shift))" : "Гравитация сдвигает барабаны влево на \(abs(shift))"
        case .input: "Где теперь этот символ?"
        case .reveal: correct ? "Точно в цель!" : "Он был здесь"
        }
    }

    var body: some View {
        RoundScaffold(prompt: prompt, promptColor: phase == .reveal ? (correct ? Theme.success : Theme.danger) : Theme.starWhite) {
            SlotCabinetView(mood: mood, timerProgress: timer.progress) {
                ReelLayout(bank: bank, maxWidth: 300, onTap: phase == .input ? { choose($0) } : nil)
                    .offset(x: slide)
                    .rotation3DEffect(.degrees(tilt), axis: (x: 0, y: 1, z: 0))
            }
        } middle: {
            Group {
                if phase == .shifting || phase == .input || phase == .reveal {
                    HStack(spacing: 14) {
                        Image(systemName: shift > 0 ? "arrow.right" : "arrow.left")
                            .font(.title2.weight(.black))
                            .foregroundStyle(Theme.violet)
                            .neonGlow(Theme.violet, radius: 6)
                        Text(shift > 0 ? "+\(shift)" : "\(shift)")
                            .font(.stxNumber)
                            .foregroundStyle(.white)
                        if phase != .shifting, symbols.indices.contains(askIndex) {
                            SymbolView(symbol: symbols[askIndex], size: 46, isSelected: true)
                                .pulseGlow(Theme.gold)
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .glassPanel(cornerRadius: 16, tint: Theme.violet)
                    .transition(.scale.combined(with: .opacity))
                } else {
                    Color.clear.frame(height: 50)
                }
            }
        } controls: {
            if phase == .ready {
                SpinControls(enabled: true) { start() }
            } else if phase == .input {
                Label("Нажми на нужный барабан", systemImage: "hand.tap.fill")
                    .font(.stxHeadline)
                    .foregroundStyle(Theme.violet)
                    .pulseGlow(Theme.violet)
            } else {
                Color.clear
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: phase)
        .onAppear(perform: setup)
    }

    private func setup() {
        difficulty = session.currentDifficulty
        symbols = GameEngine.combination(length: difficulty.length, poolSize: max(difficulty.poolSize, difficulty.length),
                                         unique: true, rng: &session.rng)
        shift = GameEngine.gravityShift(count: symbols.count, rng: &session.rng)
        askIndex = Int.random(in: 0..<symbols.count, using: &session.rng)
        bank.configure(count: symbols.count)
    }

    private func start() {
        phase = .spinning
        mood = .active
        onWarp(true)
        Task {
            await bank.spin(to: symbols)
            onWarp(false)
            phase = .memorize
            await timer.run(difficulty.displayTime)
            bank.hideAll()
            phase = .shifting
            SoundManager.shared.play(.whoosh)
            // Барабаны «съезжают» под действием гравитации и возвращаются уже сдвинутыми
            withAnimation(.easeIn(duration: 0.35)) {
                slide = CGFloat(shift.signum()) * 70
                tilt = Double(shift.signum()) * 25
            }
            try? await Task.sleep(for: .seconds(0.35))
            slide = -CGFloat(shift.signum()) * 70
            tilt = -Double(shift.signum()) * 25
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { slide = 0; tilt = 0 }
            Haptics.lever()
            try? await Task.sleep(for: .seconds(0.9))
            mood = .idle
            phase = .input
            inputStart = Date()
        }
    }

    private func choose(_ index: Int) {
        guard phase == .input else { return }
        correct = index == newIndex
        bank.reveal(symbols: GameEngine.rotate(symbols, by: shift))
        bank.setHighlight(.correct, at: newIndex)
        if !correct { bank.setHighlight(.wrong, at: index) }
        mood = correct ? .success : .failure
        phase = .reveal
        playFeedback(correct)
        let time = Date().timeIntervalSince(inputStart)
        let result = RoundResult(correct: correct, accuracy: correct ? 1 : 0, responseTime: time, length: symbols.count,
                                 points: GameEngine.points(correct: correct, accuracy: correct ? 1 : 0, length: symbols.count, responseTime: time))
        Task {
            try? await Task.sleep(for: .seconds(1.7))
            onComplete(result)
        }
    }
}
