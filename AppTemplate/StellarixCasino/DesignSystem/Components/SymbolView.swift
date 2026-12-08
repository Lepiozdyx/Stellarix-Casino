import SwiftUI

/// Глиф символа без подложки. Часть символов нарисована вручную (Shape), часть — SF Symbols с градиентом.
struct SymbolGlyph: View {
    let symbol: SpaceSymbol

    private var gradient: LinearGradient {
        LinearGradient(colors: symbol.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                switch symbol.glyph {
                case .system(let name):
                    Image(systemName: name)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(gradient)
                        .padding(s * 0.12)
                case .planet:
                    planet(s)
                case .comet:
                    comet(s)
                case .ufo:
                    ufo(s)
                case .rocket:
                    rocket(s)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .shadow(color: symbol.accent.opacity(0.8), radius: s * 0.08)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func planet(_ s: CGFloat) -> some View {
        ZStack {
            Ellipse()
                .stroke(LinearGradient(colors: [Theme.gold, Theme.magenta], startPoint: .leading, endPoint: .trailing),
                        lineWidth: s * 0.06)
                .frame(width: s * 0.92, height: s * 0.3)
            Circle()
                .fill(RadialGradient(colors: symbol.colors, center: .topLeading, startRadius: 0, endRadius: s * 0.5))
                .frame(width: s * 0.52)
            Ellipse()
                .trim(from: 0, to: 0.5)
                .stroke(LinearGradient(colors: [Theme.magenta, Theme.gold], startPoint: .leading, endPoint: .trailing),
                        lineWidth: s * 0.06)
                .frame(width: s * 0.92, height: s * 0.3)
        }
        .rotationEffect(.degrees(-18))
    }

    private func comet(_ s: CGFloat) -> some View {
        ZStack {
            CometTail()
                .fill(LinearGradient(colors: [Theme.cyan.opacity(0), Theme.cyan.opacity(0.9)], startPoint: .leading, endPoint: .trailing))
                .frame(width: s * 0.78, height: s * 0.34)
                .offset(x: -s * 0.12)
            Circle()
                .fill(RadialGradient(colors: [.white, Theme.cyan], center: .center, startRadius: 0, endRadius: s * 0.16))
                .frame(width: s * 0.3)
                .offset(x: s * 0.22)
        }
        .rotationEffect(.degrees(-35))
    }

    private func ufo(_ s: CGFloat) -> some View {
        ZStack {
            Circle()
                .trim(from: 0.5, to: 1)
                .fill(LinearGradient(colors: [Color.white.opacity(0.9), Theme.cyan.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                .frame(width: s * 0.42, height: s * 0.42)
                .offset(y: -s * 0.02)
            Ellipse()
                .fill(gradient)
                .frame(width: s * 0.86, height: s * 0.26)
                .offset(y: s * 0.06)
            HStack(spacing: s * 0.12) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle().fill(Theme.gold).frame(width: s * 0.07)
                }
            }
            .offset(y: s * 0.07)
        }
        .offset(y: s * 0.04)
    }

    private func rocket(_ s: CGFloat) -> some View {
        ZStack {
            RocketFlame()
                .fill(LinearGradient(colors: [Theme.gold, Color(hex: 0xFF5A1F)], startPoint: .top, endPoint: .bottom))
            RocketFins()
                .fill(LinearGradient(colors: [Theme.magenta, Color(hex: 0xB0005A)], startPoint: .top, endPoint: .bottom))
            RocketBody()
                .fill(gradient)
            Circle()
                .fill(Theme.cyan)
                .overlay(Circle().stroke(Color.white, lineWidth: s * 0.02))
                .frame(width: s * 0.14)
                .offset(y: -s * 0.1)
        }
        .frame(width: s * 0.9, height: s * 0.9)
        .rotationEffect(.degrees(35))
    }
}

struct CometTail: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.minY + r.height * 0.3))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.midY), control: CGPoint(x: r.midX, y: r.maxY - r.height * 0.3))
        p.closeSubpath()
        return p
    }
}

struct RocketBody: Shape {
    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var p = Path()
        p.move(to: pt(0.5, 0.04))
        p.addQuadCurve(to: pt(0.66, 0.42), control: pt(0.68, 0.14))
        p.addLine(to: pt(0.64, 0.76))
        p.addLine(to: pt(0.36, 0.76))
        p.addLine(to: pt(0.34, 0.42))
        p.addQuadCurve(to: pt(0.5, 0.04), control: pt(0.32, 0.14))
        p.closeSubpath()
        return p
    }
}

struct RocketFins: Shape {
    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var p = Path()
        p.move(to: pt(0.35, 0.5)); p.addLine(to: pt(0.18, 0.8)); p.addLine(to: pt(0.36, 0.74)); p.closeSubpath()
        p.move(to: pt(0.65, 0.5)); p.addLine(to: pt(0.82, 0.8)); p.addLine(to: pt(0.64, 0.74)); p.closeSubpath()
        return p
    }
}

struct RocketFlame: Shape {
    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var p = Path()
        p.move(to: pt(0.4, 0.74))
        p.addQuadCurve(to: pt(0.5, 0.98), control: pt(0.38, 0.9))
        p.addQuadCurve(to: pt(0.6, 0.74), control: pt(0.62, 0.9))
        p.closeSubpath()
        return p
    }
}

/// Символ на стеклянной плитке — используется в палитре ответов и мини-превью.
struct SymbolView: View {
    let symbol: SpaceSymbol
    var size: CGFloat = 56
    var isSelected = false

    var body: some View {
        SymbolGlyph(symbol: symbol)
            .padding(size * 0.14)
            .frame(width: size, height: size)
            .background {
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0x241A4F), Color(hex: 0x120B2E)], startPoint: .top, endPoint: .bottom))
            }
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .strokeBorder(isSelected ? Theme.gold : symbol.accent.opacity(0.45), lineWidth: isSelected ? 2 : 1)
            }
            .accessibilityElement()
            .accessibilityLabel(Text(symbol.name))
    }
}

#Preview {
    LazyVGrid(columns: Array(repeating: GridItem(.fixed(70)), count: 3)) {
        ForEach(SpaceSymbol.allCases) { SymbolView(symbol: $0, size: 64) }
    }
    .padding()
    .background(Theme.spaceGradient)
}
