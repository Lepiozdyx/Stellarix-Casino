import SwiftUI

struct OnboardingView: View {
    var onStartTutorial: () -> Void
    var onSkip: () -> Void

    @State private var page = 0
    private let pageCount = 4

    var body: some View {
        ZStack {
            StarfieldBackground(tint: [Theme.violet, Theme.magenta, Theme.cyan, Theme.gold][min(max(page, 0), 3)])

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Пропустить", action: onSkip)
                        .font(.stxHeadline)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                }

                TabView(selection: $page) {
                    OnboardingPage(
                        title: "Добро пожаловать на Stellarix",
                        text: "Это тренажёр памяти в стиле космического слот-автомата. Здесь не ставят деньги: здесь тренируют мозг.",
                        art: { WelcomeArt() }
                    ).tag(0)
                    OnboardingPage(
                        title: "Зачем это нужно",
                        text: "Ты привык следить за барабанами. Направим это внимание на пользу: запоминай символы, порядок и позиции, и твоя память будет становиться сильнее.",
                        art: { WhyArt() }
                    ).tag(1)
                    OnboardingPage(
                        title: "Как играть",
                        text: "Барабаны показывают комбинацию на несколько секунд, потом гаснут. Восстанови её по памяти. Чем дальше, тем сложнее.",
                        art: { DemoLoopArt() }
                    ).tag(2)
                    OnboardingPage(
                        title: "Твой путь по галактике",
                        text: "Открывай созвездия-уровни, держи серию дней и следи за индексом памяти. 5–10 минут в день достаточно.",
                        art: { JourneyArt() }
                    ).tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                StarPageIndicator(count: pageCount, current: page)
                    .padding(.vertical, 18)

                Group {
                    if page == pageCount - 1 {
                        Button(action: onStartTutorial) {
                            Text("НАЧАТЬ ОБУЧЕНИЕ").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(NeonButtonStyle())
                        .pulseGlow(Theme.gold)
                        .transition(.scale.combined(with: .opacity))
                    } else {
                        Button {
                            withAnimation { page = min(page + 1, pageCount - 1) }
                        } label: {
                            Text("Дальше").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(NeonButtonStyle(color: Theme.cyan, prominent: false))
                        .transition(.opacity)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 24)
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
            }
        }
    }
}

private struct OnboardingPage<Art: View>: View {
    let title: LocalizedStringKey
    let text: LocalizedStringKey
    @ViewBuilder var art: () -> Art
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                art()
                    .frame(height: 300)
                    .scaleEffect(appeared ? 1 : 0.8)
                    .opacity(appeared ? 1 : 0)
                Text(title)
                    .font(.stxTitle)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(LinearGradient(colors: [.white, Theme.cyan], startPoint: .top, endPoint: .bottom))
                    .offset(y: appeared ? 0 : 20)
                    .opacity(appeared ? 1 : 0)
                Text(text)
                    .font(.stxBody)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 28)
                    .offset(y: appeared ? 0 : 30)
                    .opacity(appeared ? 1 : 0)
            }
            .padding(.top, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75).delay(0.05)) { appeared = true }
        }
        .onDisappear { appeared = false }
    }
}

struct StarPageIndicator: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 14) {
            ForEach(0..<count, id: \.self) { i in
                StarShape(points: 5, innerRatio: 0.45)
                    .fill(i == current ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Color.white.opacity(0.2)))
                    .frame(width: i == current ? 22 : 14, height: i == current ? 22 : 14)
                    .shadow(color: i == current ? Theme.gold : .clear, radius: 8)
                    .rotationEffect(.degrees(i == current ? 0 : -36))
                    .animation(.spring(response: 0.4, dampingFraction: 0.5), value: current)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Страница \(current + 1) из \(count)"))
    }
}

// MARK: - Иллюстрации

private struct WelcomeArt: View {
    @State private var rotate = false

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(Theme.cyan.opacity(0.25 - Double(i) * 0.06), lineWidth: 1)
                    .frame(width: CGFloat(150 + i * 60), height: CGFloat(150 + i * 60))
            }
            ForEach(Array([SpaceSymbol.planet, .moon, .comet, .crystal, .ufo, .rocket].enumerated()), id: \.offset) { i, symbol in
                SymbolGlyph(symbol: symbol)
                    .frame(width: 40, height: 40)
                    .offset(y: -CGFloat(75 + (i % 3) * 30))
                    .rotationEffect(.degrees(Double(i) * 60 + (rotate ? 360 : 0)))
            }
            NovaMascot(size: 92)
        }
        .onAppear {
            withAnimation(.linear(duration: 24).repeatForever(autoreverses: false)) { rotate = true }
        }
    }
}

private struct WhyArt: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            Image(systemName: "brain.head.profile")
                .resizable()
                .scaledToFit()
                .frame(width: 150)
                .foregroundStyle(LinearGradient(colors: [Theme.magenta, Theme.violet, Theme.cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                .neonGlow(Theme.magenta, radius: pulse ? 24 : 8)
            ForEach(0..<6, id: \.self) { i in
                StarShape(points: 4, innerRatio: 0.3)
                    .fill(Theme.gold)
                    .frame(width: 16, height: 16)
                    .offset(x: pulse ? CGFloat(cos(Double(i)) * 120) : 0, y: pulse ? CGFloat(sin(Double(i)) * 120) : 0)
                    .opacity(pulse ? 0 : 1)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { pulse = true }
        }
    }
}

/// Мини-демонстрация цикла: вращение → показ → скрытие → восстановление.
private struct DemoLoopArt: View {
    @State private var bank = ReelBank()
    @State private var answers: [SpaceSymbol] = []
    private let target: [SpaceSymbol] = [.comet, .planet, .supernova]

    var body: some View {
        VStack(spacing: 16) {
            ReactorMachineView(mood: answers.count == 3 ? .success : .idle) {
                HStack(spacing: 8) {
                    ForEach(bank.reels) { ReelView(reel: $0, size: 52) }
                }
            }
            .frame(width: 220, height: 220)
            AnswerSlots(count: 3, answers: answers)
        }
        .task {
            bank.configure(count: 3)
            while !Task.isCancelled {
                answers = []
                await bank.spin(to: target, spinUp: 0.4, stagger: 0.2)
                try? await Task.sleep(for: .seconds(1.4))
                bank.hideAll()
                try? await Task.sleep(for: .seconds(0.6))
                for s in target {
                    try? await Task.sleep(for: .seconds(0.45))
                    withAnimation { answers.append(s) }
                }
                bank.reveal(highlights: [.correct, .correct, .correct])
                try? await Task.sleep(for: .seconds(1.6))
            }
        }
    }
}

private struct JourneyArt: View {
    @State private var draw: CGFloat = 0
    private let nodes: [CGPoint] = [CGPoint(x: -90, y: 100), CGPoint(x: 40, y: 50), CGPoint(x: -40, y: -20), CGPoint(x: 80, y: -70), CGPoint(x: 0, y: -120)]
    private let colors: [Color] = [Theme.cyan, Color(hex: 0xFF8A3D), Theme.success, Theme.magenta, Theme.violet]

    var body: some View {
        ZStack {
            ConstellationPath(points: nodes)
                .trim(from: 0, to: draw)
                .stroke(Theme.gold.opacity(0.7), style: StrokeStyle(lineWidth: 2, dash: [6, 6]))
            ForEach(nodes.indices, id: \.self) { i in
                Circle()
                    .fill(RadialGradient(colors: [.white, colors[i], colors[i].opacity(0.2)], center: .topLeading, startRadius: 1, endRadius: 26))
                    .frame(width: 38, height: 38)
                    .shadow(color: colors[i], radius: 10)
                    .offset(x: nodes[i].x, y: nodes[i].y)
                    .scaleEffect(draw >= CGFloat(i) / CGFloat(nodes.count - 1) ? 1 : 0.4)
            }
            HStack(spacing: 6) {
                Image(systemName: "flame.fill").foregroundStyle(Color(hex: 0xFF8A3D))
                Text("7").font(.stxNumber).foregroundStyle(.white)
            }
            .padding(10)
            .glassPanel(cornerRadius: 14, tint: Color(hex: 0xFF8A3D))
            .offset(x: 110, y: 110)
        }
        .onAppear {
            draw = 0
            withAnimation(.easeInOut(duration: 1.8)) { draw = 1 }
        }
    }
}

#Preview {
    OnboardingView(onStartTutorial: {}, onSkip: {})
}
