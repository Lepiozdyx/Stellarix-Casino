import SwiftUI

// MARK: - Неоновая кнопка

struct NeonButtonStyle: ButtonStyle {
    var color: Color = Theme.gold
    var prominent = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.stxHeadline)
            .tracking(1.5)
            .foregroundStyle(prominent ? Theme.spaceTop : color)
            .padding(.horizontal, 26)
            .padding(.vertical, 15)
            .frame(minHeight: 50)
            .background {
                ZStack {
                    if prominent {
                        Capsule().fill(Color.black.opacity(0.5)).offset(y: configuration.isPressed ? 1 : 5)
                        Capsule().fill(color == Theme.gold ? AnyShapeStyle(Theme.goldGradient)
                                                           : AnyShapeStyle(LinearGradient(colors: [color.opacity(0.95), color.opacity(0.7)],
                                                                                          startPoint: .top, endPoint: .bottom)))
                        Capsule().strokeBorder(Color.white.opacity(0.55), lineWidth: 1.2)
                        Capsule().fill(LinearGradient(colors: [.white.opacity(0.45), .clear], startPoint: .top, endPoint: .center))
                            .padding(3)
                    } else {
                        Capsule().fill(color.opacity(0.08))
                        Capsule().strokeBorder(color.opacity(0.8), lineWidth: 1.5)
                    }
                }
            }
            .offset(y: configuration.isPressed ? 4 : 0)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .shadow(color: color.opacity(prominent ? 0.55 : 0.25), radius: configuration.isPressed ? 4 : 14)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { Haptics.tap(); SoundManager.shared.play(.tap) }
            }
    }
}

// MARK: - Рычаг тяги

/// Рычаг тяги корабля: тянешь вниз — барабаны запускаются.
struct ThrustLever: View {
    var enabled = true
    var action: () -> Void

    @State private var drag: CGFloat = 0
    @State private var fired = false
    private let track: CGFloat = 110

    var body: some View {
        ZStack(alignment: .top) {
            Capsule()
                .fill(LinearGradient(colors: [Color(hex: 0x05030F), Color(hex: 0x2A1C66)], startPoint: .top, endPoint: .bottom))
                .frame(width: 16, height: track + 40)
                .overlay(Capsule().strokeBorder(Theme.cyan.opacity(0.4), lineWidth: 1))
                .overlay(alignment: .top) {
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.cyan, Theme.magenta], startPoint: .top, endPoint: .bottom))
                        .frame(width: 6, height: drag + 6)
                        .padding(.top, 20)
                        .neonGlow(Theme.cyan, radius: 6)
                }
            ZStack {
                Circle().fill(RadialGradient(colors: [Color.white, Theme.magenta, Color(hex: 0x8A0047)],
                                             center: .topLeading, startRadius: 2, endRadius: 30))
                Circle().strokeBorder(Color.white.opacity(0.7), lineWidth: 1.5)
            }
            .frame(width: 44, height: 44)
            .shadow(color: Theme.magenta.opacity(0.8), radius: 10)
            .offset(y: drag)
        }
        .frame(width: 48, height: track + 44)
        .opacity(enabled ? 1 : 0.45)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    guard enabled else { return }
                    drag = min(max(0, value.translation.height), track)
                    if drag > track * 0.8, !fired {
                        fired = true
                        Haptics.lever()
                        action()
                    }
                }
                .onEnded { _ in
                    fired = false
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.45)) { drag = 0 }
                }
        )
        .accessibilityElement()
        .accessibilityLabel(Text("Рычаг тяги"))
        .accessibilityHint(Text("Запускает барабаны"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if enabled { action() } }
    }
}

/// Кнопка SPIN + рычаг.
struct SpinControls: View {
    var enabled: Bool
    var action: () -> Void

    var body: some View {
        HStack(spacing: 28) {
            Button(action: action) {
                Label("SPIN", systemImage: "sparkles")
                    .labelStyle(.titleAndIcon)
                    .font(.system(.title3, design: .rounded, weight: .black))
                    .padding(.horizontal, 18)
            }
            .buttonStyle(NeonButtonStyle())
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.5)
            .modifier(ConditionalPulse(active: enabled))

            ThrustLever(enabled: enabled, action: action)
        }
    }
}

private struct ConditionalPulse: ViewModifier {
    let active: Bool
    func body(content: Content) -> some View {
        if active { content.pulseGlow(Theme.gold) } else { content }
    }
}

// MARK: - Палитра выбора символов

struct SymbolPalette: View {
    let symbols: [SpaceSymbol]
    var enabled = true
    var onPick: (SpaceSymbol) -> Void

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: min(5, max(3, symbols.count)))
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(symbols) { symbol in
                Button {
                    Haptics.tap()
                    SoundManager.shared.play(.tap)
                    onPick(symbol)
                } label: {
                    SymbolView(symbol: symbol, size: 58)
                }
                .buttonStyle(PressableStyle())
                .disabled(!enabled)
            }
        }
        .opacity(enabled ? 1 : 0.4)
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1)
            .brightness(configuration.isPressed ? 0.15 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

// MARK: - Слоты ответа

struct AnswerSlots: View {
    let count: Int
    let answers: [SpaceSymbol]
    var results: [Bool]?
    var numbered = false

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { i in
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(borderColor(i), style: StrokeStyle(lineWidth: 1.5, dash: i < answers.count ? [] : [4, 4]))
                    if i < answers.count {
                        SymbolGlyph(symbol: answers[i])
                            .padding(7)
                            .transition(.scale(scale: 0.2).combined(with: .opacity))
                    } else if numbered {
                        Text("\(i + 1)").font(.stxCaption).foregroundStyle(Theme.textSecondary)
                    }
                }
                .frame(width: 44, height: 44)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: answers)
    }

    private func borderColor(_ i: Int) -> Color {
        if let results, i < results.count { return results[i] ? Theme.success : Theme.danger }
        return i == answers.count ? Theme.gold : Theme.cyan.opacity(0.4)
    }
}

// MARK: - HUD

struct EnergyCellsView: View {
    let lives: Int
    var maxLives = GameSession.maxLives

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<maxLives, id: \.self) { i in
                let on = i < lives
                RoundedRectangle(cornerRadius: 3)
                    .fill(on ? AnyShapeStyle(LinearGradient(colors: [Theme.cyan, Theme.success], startPoint: .bottom, endPoint: .top))
                             : AnyShapeStyle(Color.white.opacity(0.1)))
                    .frame(width: 12, height: 22)
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Theme.cyan.opacity(0.5), lineWidth: 1))
                    .shadow(color: on ? Theme.cyan : .clear, radius: 5)
                    .scaleEffect(on ? 1 : 0.85)
                    .animation(.spring(response: 0.3, dampingFraction: 0.4), value: on)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Энергоячейки: \(lives) из \(maxLives)"))
    }
}

struct ChipCounter: View {
    let value: Int

    var body: some View {
        HStack(spacing: 6) {
            ChipIcon(size: 20)
            Text(value, format: .number)
                .font(.stxNumber)
                .foregroundStyle(Theme.gold)
                .contentTransition(.numericText(value: Double(value)))
                .animation(.spring(response: 0.4), value: value)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Звёздная фишка — фирменная игровая валюта (без денежной ценности).
struct ChipIcon: View {
    var size: CGFloat = 24
    var color: Color = Theme.gold

    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [color, color.opacity(0.6)], startPoint: .top, endPoint: .bottom))
            Circle()
                .strokeBorder(Color.white.opacity(0.85), style: StrokeStyle(lineWidth: size * 0.09, dash: [size * 0.16, size * 0.12]))
                .padding(size * 0.06)
            StarShape(points: 5, innerRatio: 0.45)
                .fill(Theme.spaceTop)
                .padding(size * 0.28)
        }
        .frame(width: size, height: size)
        .shadow(color: color.opacity(0.6), radius: size * 0.2)
    }
}

/// Текст подсказки над реактором с плавной сменой.
struct PromptBanner: View {
    let text: LocalizedStringKey
    var color: Color = Theme.starWhite

    var body: some View {
        Text(text)
            .font(.stxHeadline)
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .glassPanel(cornerRadius: 16)
            .id(String(describing: text))
            .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
    }
}

#Preview {
    VStack(spacing: 24) {
        SpinControls(enabled: true) {}
        AnswerSlots(count: 4, answers: [.moon, .ufo], numbered: true)
        SymbolPalette(symbols: SpaceSymbol.pool(size: 7)) { _ in }
        HStack { EnergyCellsView(lives: 2); ChipCounter(value: 1250) }
    }
    .padding()
    .background(Theme.spaceGradient)
}
