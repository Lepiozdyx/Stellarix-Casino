import SwiftUI

/// Constellation: поле 4×5, звёзды соединяются линиями — повтори форму пальцем по памяти.
struct ConstellationRound: View {
    let session: GameSession
    var onWarp: (Bool) -> Void
    let onComplete: (RoundResult) -> Void

    @State private var bank = ReelBank()
    @State private var phase: RoundPhase = .ready
    @State private var target: [Int] = []
    @State private var drawn: [Int] = []
    @State private var lineProgress: CGFloat = 0
    @State private var lit: Set<Int> = []
    @State private var difficulty = Difficulty(length: 3, displayTime: 3, poolSize: 5)
    @State private var inputStart = Date()
    @State private var correct = false
    @State private var name = ""
    @State private var fingerPoint: CGPoint?

    private let columns = GameEngine.gridColumns
    private let rows = GameEngine.gridRows

    private var prompt: LocalizedStringKey {
        switch phase {
        case .ready: "Запусти обсерваторию"
        case .spinning: "Настраиваем телескоп…"
        case .memorize: "Запомни форму созвездия!"
        case .shifting: ""
        case .input: "Проведи пальцем по тем же звёздам"
        case .reveal: correct ? "Созвездие «\(name)» в атласе!" : "Вот каким было созвездие"
        }
    }

    var body: some View {
        RoundScaffold(prompt: prompt, promptColor: phase == .reveal ? (correct ? Theme.success : Theme.danger) : Theme.starWhite) {
            board
                .padding(.horizontal, 24)
        } middle: {
            HStack(spacing: 6) {
                ForEach(0..<target.count, id: \.self) { i in
                    StarShape(points: 5, innerRatio: 0.45)
                        .fill(i < drawn.count ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Color.white.opacity(0.15)))
                        .frame(width: 18, height: 18)
                        .scaleEffect(i < drawn.count ? 1.15 : 1)
                        .animation(.spring(response: 0.3, dampingFraction: 0.4), value: drawn.count)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(Text("Отмечено звёзд: \(drawn.count) из \(target.count)"))
        } controls: {
            if phase == .ready {
                SpinControls(enabled: true) { start() }
            } else if phase == .input {
                HStack(spacing: 16) {
                    Button("Сбросить") { withAnimation { drawn = [] } }
                        .buttonStyle(NeonButtonStyle(color: Theme.magenta, prominent: false))
                        .disabled(drawn.isEmpty)
                    Button("Готово") { evaluate() }
                        .buttonStyle(NeonButtonStyle())
                        .disabled(drawn.count < 2)
                }
            } else {
                Color.clear
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: phase)
        .onAppear(perform: setup)
    }

    // MARK: - Поле обсерватории

    private var board: some View {
        GeometryReader { geo in
            let cellW = geo.size.width / CGFloat(columns)
            let cellH = geo.size.height / CGFloat(rows)
            let center: (Int) -> CGPoint = { i in
                CGPoint(x: (CGFloat(i % columns) + 0.5) * cellW, y: (CGFloat(i / columns) + 0.5) * cellH)
            }
            ZStack {
                // Сетка ячеек-барабанов
                ForEach(bank.reels) { reel in
                    let isLit = lit.contains(reel.id) || drawn.contains(reel.id)
                    ZStack {
                        if reel.isSpinning {
                            ReelView(reel: reel, size: min(cellW, cellH / 1.25) * 0.78)
                        } else {
                            SymbolGlyph(symbol: reel.symbol)
                                .frame(width: cellW * 0.52, height: cellW * 0.52)
                                .opacity(isLit ? 1 : 0.28)
                                .scaleEffect(isLit ? 1.15 : 1)
                                .saturation(isLit ? 1.2 : 0.4)
                        }
                        if isLit {
                            Circle()
                                .stroke(drawn.contains(reel.id) ? Theme.cyan : Theme.gold, lineWidth: 2)
                                .frame(width: cellW * 0.78, height: cellW * 0.78)
                                .neonGlow(drawn.contains(reel.id) ? Theme.cyan : Theme.gold, radius: 8)
                                .transition(.scale(scale: 0.2).combined(with: .opacity))
                        }
                    }
                    .position(center(reel.id))
                    .animation(.spring(response: 0.3, dampingFraction: 0.5), value: isLit)
                }

                // Линии созвездия-образца
                if phase == .memorize || phase == .reveal {
                    path(through: target, center: center)
                        .trim(from: 0, to: lineProgress)
                        .stroke(LinearGradient(colors: [Theme.gold, Theme.magenta], startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        .neonGlow(Theme.gold, radius: 8)
                        .allowsHitTesting(false)
                }

                // Линии, нарисованные игроком
                path(through: drawn, center: center, extra: phase == .input ? fingerPoint : nil)
                    .stroke(Theme.cyan, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round, dash: phase == .reveal ? [6, 6] : []))
                    .neonGlow(Theme.cyan, radius: 6)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard phase == .input else { return }
                        fingerPoint = value.location
                        let col = Int(value.location.x / cellW), row = Int(value.location.y / cellH)
                        guard col >= 0, col < columns, row >= 0, row < rows else { return }
                        let cell = row * columns + col
                        let c = center(cell)
                        let dist = hypot(value.location.x - c.x, value.location.y - c.y)
                        guard dist < min(cellW, cellH) * 0.4, !drawn.contains(cell), drawn.count < target.count else { return }
                        drawn.append(cell)
                        Haptics.tap()
                        SoundManager.shared.play(.tap)
                        if drawn.count == target.count {
                            fingerPoint = nil
                            evaluate()
                        }
                    }
                    .onEnded { _ in fingerPoint = nil }
            )
        }
        .aspectRatio(CGFloat(columns) / CGFloat(rows) * 1.0, contentMode: .fit)
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(RadialGradient(colors: [Color(hex: 0x2A1B6B), Color(hex: 0x0B0620)], center: .center, startRadius: 10, endRadius: 260))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Theme.chromeGradient, lineWidth: 5)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Theme.magenta.opacity(0.6), lineWidth: 1)
                .padding(6)
        }
        .shadow(color: Theme.magenta.opacity(0.35), radius: 20)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Поле созвездия 4 на 5"))
    }

    private func path(through cells: [Int], center: (Int) -> CGPoint, extra: CGPoint? = nil) -> Path {
        var p = Path()
        guard let first = cells.first else { return p }
        p.move(to: center(first))
        for c in cells.dropFirst() { p.addLine(to: center(c)) }
        if let extra { p.addLine(to: extra) }
        return p
    }

    // MARK: - Логика

    private func setup() {
        difficulty = session.currentDifficulty
        let symbols = GameEngine.combination(length: columns * rows, poolSize: 9, unique: false, rng: &session.rng)
        target = GameEngine.constellation(stars: difficulty.length, columns: columns, rows: rows, rng: &session.rng)
        name = GameEngine.constellationName(rng: &session.rng)
        bank.configure(count: columns * rows, hidden: false)
        for i in bank.reels.indices { bank.reels[i].symbol = symbols[i] }
        bank.reels = bank.reels.map { var r = $0; r.isHidden = false; return r }
        targetSymbols = symbols
    }

    @State private var targetSymbols: [SpaceSymbol] = []

    private func start() {
        phase = .spinning
        onWarp(true)
        Task {
            // Колонки останавливаются по очереди
            let order = (0..<columns).flatMap { c in (0..<rows).map { $0 * columns + c } }
            await bank.spin(to: targetSymbols, order: order, spinUp: 0.4, stagger: 0.045)
            onWarp(false)
            phase = .memorize
            // Звёзды загораются по одной, линии прорисовываются
            for (i, cell) in target.enumerated() {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { _ = lit.insert(cell) }
                withAnimation(.easeInOut(duration: 0.25)) {
                    lineProgress = target.count > 1 ? CGFloat(i) / CGFloat(target.count - 1) : 1
                }
                SoundManager.shared.play(.chip)
                try? await Task.sleep(for: .seconds(0.3))
            }
            try? await Task.sleep(for: .seconds(difficulty.displayTime))
            withAnimation(.easeOut(duration: 0.4)) {
                lit = []
                lineProgress = 0
            }
            phase = .input
            inputStart = Date()
        }
    }

    private func evaluate() {
        guard phase == .input else { return }
        correct = GameEngine.constellationMatches(drawn: drawn, target: target)
        let accuracy = GameEngine.constellationAccuracy(drawn: drawn, target: target)
        phase = .reveal
        withAnimation(.spring) { lit = Set(target) }
        withAnimation(.easeInOut(duration: 0.6)) { lineProgress = 1 }
        playFeedback(correct)
        if correct {
            session.constellations.append(ConstellationDraft(name: name, cells: target))
        }
        let time = Date().timeIntervalSince(inputStart)
        let result = RoundResult(correct: correct, accuracy: accuracy, responseTime: time, length: target.count,
                                 points: GameEngine.points(correct: correct, accuracy: accuracy, length: target.count, responseTime: time))
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            onComplete(result)
        }
    }

    private func playFeedback(_ ok: Bool) {
        if ok { Haptics.success(); SoundManager.shared.play(.success) } else { Haptics.error(); SoundManager.shared.play(.error) }
    }
}
