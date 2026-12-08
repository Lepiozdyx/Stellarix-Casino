import SwiftUI
import SwiftData

struct AchievementsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ConstellationRecord.date, order: .reverse) private var constellations: [ConstellationRecord]
    @Query private var sessions: [SessionRecord]
    @Query private var profiles: [PlayerProfile]

    private var snapshot: Achievement.Snapshot {
        let p = profiles.first
        return Achievement.Snapshot(sessions: sessions.count, bestPerfectRun: p?.bestPerfectRun ?? 0,
                                    bestStreak: p?.bestStreak ?? 0, constellations: constellations.count,
                                    level: p?.level ?? 1, maxLength: sessions.map(\.maxLength).max() ?? 0)
    }

    var body: some View {
        ZStack {
            StarfieldBackground(tint: Theme.gold)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Достижения").font(.stxDisplay).foregroundStyle(.white)

                    EqualTileGrid(spacing: 14) {
                        ForEach(Achievement.allCases) { a in
                            let progress = a.progress(snapshot)
                            AchievementCard(achievement: a, progress: progress)
                        }
                    }

                    HStack {
                        Text("Звёздный атлас").font(.stxTitle).foregroundStyle(.white)
                        Spacer()
                        Text("\(constellations.count)").font(.stxNumber).foregroundStyle(Theme.magenta)
                    }
                    .padding(.top, 8)

                    if constellations.isEmpty {
                        HStack(spacing: 14) {
                            Image(systemName: "sparkles").font(.largeTitle).foregroundStyle(Theme.magenta)
                            Text("Собирай созвездия на станции Constellation — каждое попадёт сюда со своим именем и датой.")
                                .font(.stxCallout).foregroundStyle(Theme.textSecondary)
                        }
                        .padding(16)
                        .glassPanel(cornerRadius: 20, tint: Theme.magenta)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                            ForEach(constellations) { AtlasCard(record: $0) }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 110)
            }
        }
    }
}

/// Жетон достижения: шестиугольная «фишка» с иконкой.
struct AchievementBadge: View {
    let achievement: Achievement
    let unlocked: Bool
    var size: CGFloat = 70
    @State private var spin = false

    var body: some View {
        ZStack {
            HexagonShape()
                .fill(unlocked ? AnyShapeStyle(LinearGradient(colors: [achievement.color, achievement.color.opacity(0.45)], startPoint: .top, endPoint: .bottom))
                               : AnyShapeStyle(Color.white.opacity(0.08)))
            HexagonShape()
                .stroke(unlocked ? Color.white.opacity(0.8) : Color.white.opacity(0.2),
                        style: StrokeStyle(lineWidth: 2, dash: unlocked ? [] : [4, 4]))
                .padding(size * 0.06)
            Image(systemName: unlocked ? achievement.icon : "lock.fill")
                .font(.system(size: size * 0.34, weight: .bold))
                .foregroundStyle(unlocked ? .white : Theme.textSecondary)
        }
        .frame(width: size, height: size)
        .rotation3DEffect(.degrees(spin ? 360 : 0), axis: (x: 0, y: 1, z: 0))
        .shadow(color: unlocked ? achievement.color : .clear, radius: 12)
        .onAppear {
            guard unlocked else { return }
            withAnimation(.easeInOut(duration: 1.2).delay(0.2)) { spin = true }
        }
    }
}

struct HexagonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        for i in 0..<6 {
            let a = Double(i) * .pi / 3 - .pi / 2
            let pt = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }
}

private struct AchievementCard: View {
    let achievement: Achievement
    let progress: Double

    var body: some View {
        VStack(spacing: 10) {
            AchievementBadge(achievement: achievement, unlocked: progress >= 1)
            Text(achievement.title).font(.stxHeadline).foregroundStyle(.white).multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.8)
            Text(achievement.detail).font(.stxCaption).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            ProgressView(value: progress)
                .tint(achievement.color)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 220, maxHeight: .infinity, alignment: .top)
        .glassPanel(cornerRadius: 20, tint: progress >= 1 ? achievement.color : Theme.cyan)
        .modifier(UnlockedShimmer(active: progress >= 1))
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(progress >= 1 ? "Получено" : "Прогресс \(Int(progress * 100)) процентов"))
    }
}

private struct UnlockedShimmer: ViewModifier {
    let active: Bool
    func body(content: Content) -> some View {
        if active { content.holoShimmer(duration: 3.5) } else { content }
    }
}

/// Карточка созвездия в атласе с миниатюрой.
struct AtlasCard: View {
    let record: ConstellationRecord
    @State private var draw: CGFloat = 0

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let cw = geo.size.width / CGFloat(record.columns)
                let ch = geo.size.height / CGFloat(record.rows)
                let pt: (Int) -> CGPoint = { CGPoint(x: (CGFloat($0 % record.columns) + 0.5) * cw, y: (CGFloat($0 / record.columns) + 0.5) * ch) }
                ZStack {
                    Path { p in
                        guard let f = record.cells.first else { return }
                        p.move(to: pt(f))
                        for c in record.cells.dropFirst() { p.addLine(to: pt(c)) }
                    }
                    .trim(from: 0, to: draw)
                    .stroke(Theme.gold, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .neonGlow(Theme.gold, radius: 4)
                    ForEach(record.cells, id: \.self) { c in
                        StarShape(points: 4, innerRatio: 0.35)
                            .fill(.white)
                            .frame(width: 10, height: 10)
                            .shadow(color: Theme.cyan, radius: 4)
                            .position(pt(c))
                    }
                }
            }
            .aspectRatio(0.8, contentMode: .fit)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.35)))
            Text(verbatim: record.name).font(.stxHeadline).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
            Text(record.date, format: .dateTime.day().month().year()).font(.stxCaption).foregroundStyle(Theme.textSecondary)
        }
        .padding(12)
        .glassPanel(cornerRadius: 18, tint: Theme.magenta)
        .onAppear { withAnimation(.easeInOut(duration: 1.2)) { draw = 1 } }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    AchievementsView()
        .modelContainer(for: [PlayerProfile.self, SessionRecord.self, ConstellationRecord.self], inMemory: true)
}
