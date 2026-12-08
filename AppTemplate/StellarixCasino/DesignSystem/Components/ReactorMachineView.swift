import SwiftUI

enum ReactorMood: Equatable {
    case idle, active, success, failure

    var color: Color {
        switch self {
        case .idle: Theme.cyan
        case .active: Theme.gold
        case .success: Theme.success
        case .failure: Theme.danger
        }
    }
}

private struct ReactorInnerWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = .infinity
}

extension EnvironmentValues {
    /// Ширина, доступная содержимому внутри иллюминатора реактора.
    var reactorInnerWidth: CGFloat {
        get { self[ReactorInnerWidthKey.self] }
        set { self[ReactorInnerWidthKey.self] = newValue }
    }
}

/// «Звёздный реактор»: круглый корпус-портал с кольцом огней и иллюминатором, внутри которого барабаны.
struct ReactorMachineView<Content: View>: View {
    var mood: ReactorMood = .idle
    var timerProgress: Double?
    @ViewBuilder var content: () -> Content

    @State private var rotation = 0.0
    @State private var shake: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let d = min(geo.size.width, geo.size.height)
            ZStack {
                // Внешнее свечение
                Circle()
                    .fill(RadialGradient(colors: [mood.color.opacity(0.35), .clear], center: .center,
                                         startRadius: d * 0.3, endRadius: d * 0.62))
                    .frame(width: d * 1.2, height: d * 1.2)

                // Хромированный корпус
                Circle()
                    .fill(Theme.chromeGradient)
                    .frame(width: d, height: d)
                    .shadow(color: .black.opacity(0.6), radius: 12, y: 8)
                Circle()
                    .fill(Theme.spaceTop)
                    .frame(width: d * 0.9, height: d * 0.9)

                // Вращающееся кольцо огней
                lightRing(d)
                    .rotationEffect(.degrees(rotation))

                // Таймер запоминания
                if let timerProgress {
                    Circle()
                        .trim(from: 0, to: timerProgress)
                        .stroke(Theme.gold, style: StrokeStyle(lineWidth: d * 0.018, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: d * 0.8, height: d * 0.8)
                        .neonGlow(Theme.gold, radius: 6)
                }

                // Иллюминатор
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: 0x2A1B6B), Color(hex: 0x0B0620)], center: .center,
                                         startRadius: 0, endRadius: d * 0.38))
                    .frame(width: d * 0.76, height: d * 0.76)
                    .overlay(Circle().strokeBorder(mood.color.opacity(0.6), lineWidth: 1.5))

                content()
                    .environment(\.reactorInnerWidth, d * 0.66)

                // Блик стекла
                Ellipse()
                    .fill(LinearGradient(colors: [Color.white.opacity(0.16), .clear], startPoint: .top, endPoint: .bottom))
                    .frame(width: d * 0.6, height: d * 0.26)
                    .offset(y: -d * 0.24)
                    .allowsHitTesting(false)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .offset(x: shake)
        .onAppear {
            withAnimation(.linear(duration: 18).repeatForever(autoreverses: false)) { rotation = 360 }
        }
        .onChange(of: mood) { _, newValue in
            guard newValue == .failure else { return }
            withAnimation(.linear(duration: 0.06).repeatCount(5, autoreverses: true)) { shake = 8 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { withAnimation { shake = 0 } }
        }
    }

    private func lightRing(_ d: CGFloat) -> some View {
        ZStack {
            ForEach(0..<28, id: \.self) { i in
                Circle()
                    .fill(i.isMultiple(of: 2) ? mood.color : Theme.magenta)
                    .frame(width: d * 0.028, height: d * 0.028)
                    .neonGlow(i.isMultiple(of: 2) ? mood.color : Theme.magenta, radius: 4)
                    .offset(y: -d * 0.418)
                    .rotationEffect(.degrees(Double(i) / 28 * 360))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: mood)
    }
}

#Preview {
    let bank = ReelBank()
    bank.configure(count: 3, hidden: false)
    return ReactorMachineView(mood: .active, timerProgress: 0.6) {
        ReelLayout(bank: bank, maxWidth: 230)
    }
    .padding(24)
    .background(Theme.spaceGradient)
}
