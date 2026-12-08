import SwiftUI

/// Маскот «Нова» — робот-крупье в форме звезды с бабочкой.
struct NovaMascot: View {
    var size: CGFloat = 72
    var mood: Mood = .happy

    enum Mood { case happy, wow, calm }

    @State private var blink = false
    @State private var spin = 0.0

    var body: some View {
        ZStack {
            // Ореол
            Circle()
                .fill(RadialGradient(colors: [Theme.gold.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: size * 0.7))
                .frame(width: size * 1.5, height: size * 1.5)
            // Орбитальное колечко
            Ellipse()
                .stroke(LinearGradient(colors: [Theme.cyan, Theme.magenta], startPoint: .leading, endPoint: .trailing), lineWidth: 2)
                .frame(width: size * 1.25, height: size * 0.38)
                .rotationEffect(.degrees(-15 + spin))
            // Тело-звезда
            StarShape(points: 5, innerRatio: 0.55)
                .fill(LinearGradient(colors: [Color(hex: 0xFFF3B0), Theme.gold, Color(hex: 0xFF9A00)], startPoint: .top, endPoint: .bottom))
                .overlay(StarShape(points: 5, innerRatio: 0.55).stroke(Color.white.opacity(0.8), lineWidth: 1.5))
                .frame(width: size, height: size)
            // Лицо-визор
            Capsule()
                .fill(Theme.spaceTop)
                .frame(width: size * 0.44, height: size * 0.2)
                .overlay {
                    HStack(spacing: size * 0.1) {
                        eye
                        eye
                    }
                }
                .offset(y: size * 0.02)
            // Улыбка
            Circle()
                .trim(from: 0.1, to: 0.4)
                .stroke(Theme.spaceTop, style: StrokeStyle(lineWidth: size * 0.035, lineCap: .round))
                .frame(width: size * 0.22, height: size * 0.22)
                .offset(y: size * 0.07)
                .opacity(mood == .wow ? 0 : 1)
            if mood == .wow {
                Circle().fill(Theme.spaceTop).frame(width: size * 0.08).offset(y: size * 0.2)
            }
            // Бабочка
            BowTie()
                .fill(LinearGradient(colors: [Theme.magenta, Color(hex: 0xB0005A)], startPoint: .top, endPoint: .bottom))
                .frame(width: size * 0.3, height: size * 0.13)
                .offset(y: size * 0.3)
        }
        .frame(width: size * 1.3, height: size * 1.3)
        .floating(amplitude: 4, duration: 1.8)
        .task {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { spin = 30 }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 2.2...4)))
                withAnimation(.easeInOut(duration: 0.08)) { blink = true }
                try? await Task.sleep(for: .seconds(0.12))
                withAnimation(.easeInOut(duration: 0.08)) { blink = false }
            }
        }
        .accessibilityHidden(true)
    }

    private var eye: some View {
        Capsule()
            .fill(Theme.cyan)
            .frame(width: size * 0.07, height: blink ? size * 0.012 : size * 0.1)
            .shadow(color: Theme.cyan, radius: 3)
    }
}

struct BowTie: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.midY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        p.move(to: CGPoint(x: r.midX, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        p.addEllipse(in: CGRect(x: r.midX - r.height * 0.3, y: r.midY - r.height * 0.3, width: r.height * 0.6, height: r.height * 0.6))
        return p
    }
}

/// Нова с репликой в облачке. Текст печатается по буквам.
struct NovaGuideView: View {
    let message: LocalizedStringKey
    var mood: NovaMascot.Mood = .happy
    var size: CGFloat = 64

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            NovaMascot(size: size, mood: mood)
            Text(message)
                .font(.stxCallout.weight(.medium))
                .foregroundStyle(Theme.starWhite)
                .fixedSize(horizontal: false, vertical: true)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    SpeechBubble()
                        .fill(Color(hex: 0x1C1245).opacity(0.92))
                        .overlay(SpeechBubble().stroke(LinearGradient(colors: [Theme.gold, Theme.magenta], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5))
                        .shadow(color: Theme.magenta.opacity(0.4), radius: 12)
                }
                .id(String(describing: message))
                .transition(.asymmetric(insertion: .scale(scale: 0.6, anchor: .leading).combined(with: .opacity), removal: .opacity))
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.7), value: String(describing: message))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Нова: ") + Text(message))
    }
}

struct SpeechBubble: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(roundedRect: CGRect(x: r.minX + 10, y: r.minY, width: r.width - 10, height: r.height), cornerRadius: 16)
        p.move(to: CGPoint(x: r.minX + 11, y: r.midY - 8))
        p.addLine(to: CGPoint(x: r.minX, y: r.midY))
        p.addLine(to: CGPoint(x: r.minX + 11, y: r.midY + 8))
        p.closeSubpath()
        return p
    }
}

#Preview {
    VStack(spacing: 30) {
        NovaMascot(size: 100)
        NovaGuideView(message: "Привет, пилот! Я Нова, твой крупье на станции Stellarix.")
    }
    .padding()
    .background(Theme.spaceGradient)
}
