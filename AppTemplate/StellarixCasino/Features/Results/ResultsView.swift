import SwiftUI

struct ResultsView: View {
    let summary: SessionSummary
    let outcome: SessionOutcome
    var onReplay: () -> Void
    var onExit: () -> Void

    @State private var shownScore = 0
    @State private var appeared = false
    @State private var rays = false

    private var headline: LocalizedStringKey {
        switch summary.accuracy {
        case 0.9...: "Сверхновая!"
        case 0.7..<0.9: "Отличный полёт!"
        case 0.4..<0.7: "Хороший старт"
        default: "Разминка завершена"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                ZStack {
                    // Вращающиеся лучи за табло
                    ForEach(0..<12, id: \.self) { i in
                        Capsule()
                            .fill(LinearGradient(colors: [summary.mode.glow.opacity(0.5), .clear], startPoint: .bottom, endPoint: .top))
                            .frame(width: 10, height: 150)
                            .offset(y: -75)
                            .rotationEffect(.degrees(Double(i) * 30 + (rays ? 360 : 0)))
                    }
                    VStack(spacing: 6) {
                        Text(headline)
                            .font(.stxTitle)
                            .foregroundStyle(.white)
                        Text(summary.mode.title)
                            .font(.stxCaption)
                            .foregroundStyle(summary.mode.glow)
                        ScoreBoard(value: shownScore)
                    }
                }
                .frame(height: 230)
                .padding(.top, 20)

                HStack(spacing: 12) {
                    StatTile(title: "Точность", value: summary.accuracy.formatted(.percent.precision(.fractionLength(0))), icon: "scope", color: Theme.cyan)
                    StatTile(title: "Ответ", value: String(localized: "\(summary.averageResponse.formatted(.number.precision(.fractionLength(1)))) с"), icon: "timer", color: Theme.magenta)
                    StatTile(title: "Раунды", value: "\(summary.correctRounds)/\(summary.rounds)", icon: "checkmark.seal.fill", color: Theme.success)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 30)

                VStack(spacing: 12) {
                    InfoRow(icon: "brain.head.profile", color: Theme.violet, title: "Индекс памяти",
                            value: String(format: "%.1f", outcome.memoryIndex),
                            delta: outcome.memoryDelta)
                    InfoRow(icon: "bolt.fill", color: Theme.gold, title: "Опыт пилота", value: "+\(outcome.xpGained) XP")
                    InfoRow(icon: "flame.fill", color: Color(hex: 0xFF8A3D), title: "Серия дней", value: "\(outcome.streak)")
                }
                .padding(16)
                .glassPanel(cornerRadius: 20)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 40)

                if outcome.leveledUp {
                    Label("Новый уровень пилота: \(outcome.level)", systemImage: "arrow.up.circle.fill")
                        .font(.stxHeadline)
                        .foregroundStyle(Theme.gold)
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .glassPanel(cornerRadius: 18, tint: Theme.gold)
                        .holoShimmer()
                }

                ForEach(outcome.newAchievements) { a in
                    HStack(spacing: 14) {
                        AchievementBadge(achievement: a, unlocked: true, size: 52)
                        VStack(alignment: .leading) {
                            Text("Новое достижение").font(.stxCaption).foregroundStyle(Theme.textSecondary)
                            Text(a.title).font(.stxHeadline).foregroundStyle(.white)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .glassPanel(cornerRadius: 18, tint: a.color)
                    .holoShimmer()
                }

                if !outcome.newConstellations.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("В Звёздный атлас добавлено", systemImage: "sparkles")
                            .font(.stxHeadline).foregroundStyle(Theme.magenta)
                        ForEach(outcome.newConstellations, id: \.self) { Text(verbatim: $0).foregroundStyle(.white) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .glassPanel(cornerRadius: 18, tint: Theme.magenta)
                }

                VStack(spacing: 12) {
                    Button(action: onReplay) {
                        Label("Ещё раз", systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(NeonButtonStyle())
                    Button(action: onExit) {
                        Label("В галактику", systemImage: "sparkles").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(NeonButtonStyle(color: Theme.cyan, prominent: false))
                }
                .padding(.top, 6)
            }
            .padding(20)
        }
        .task {
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) { rays = true }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.3)) { appeared = true }
            // Анимированный подсчёт очков на табло
            let steps = 30
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(35))
                withAnimation(.snappy(duration: 0.1)) { shownScore = summary.score * i / steps }
                if i % 3 == 0 { SoundManager.shared.play(.tap) }
            }
            SoundManager.shared.play(.chip)
        }
    }
}

/// Табло со счётом в стиле перекидных цифр.
struct ScoreBoard: View {
    let value: Int

    var body: some View {
        HStack(spacing: 8) {
            ChipIcon(size: 34)
            Text(value, format: .number)
                .font(.system(size: 48, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(Theme.goldGradient)
                .contentTransition(.numericText(value: Double(value)))
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.goldGradient, lineWidth: 2))
        .neonGlow(Theme.gold, radius: 10)
        .accessibilityElement(children: .combine)
    }
}

struct StatTile: View {
    let title: LocalizedStringKey
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon).foregroundStyle(color).font(.title3)
            Text(verbatim: value).font(.stxNumber).foregroundStyle(.white).minimumScaleFactor(0.6).lineLimit(1)
            Text(title).font(.stxCaption).foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassPanel(cornerRadius: 18, tint: color)
        .accessibilityElement(children: .combine)
    }
}

struct InfoRow: View {
    let icon: String
    let color: Color
    let title: LocalizedStringKey
    let value: String
    var delta: Double?

    var body: some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).frame(width: 28)
            Text(title).foregroundStyle(Theme.textSecondary)
            Spacer()
            Text(verbatim: value).font(.stxHeadline).foregroundStyle(.white)
            if let delta, abs(delta) >= 0.05 {
                Text(verbatim: String(format: "%+.1f", delta))
                    .font(.stxCaption)
                    .foregroundStyle(delta >= 0 ? Theme.success : Theme.danger)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
