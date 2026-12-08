import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Query(sort: \SessionRecord.date) private var sessions: [SessionRecord]
    @Query private var profiles: [PlayerProfile]

    private struct DayPoint: Identifiable {
        let day: Date
        let accuracy: Double
        let response: Double
        var id: Date { day }
    }

    private var days: [DayPoint] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: sessions) { cal.startOfDay(for: $0.date) }
        return grouped.map { day, items in
            DayPoint(day: day,
                     accuracy: items.map(\.accuracy).reduce(0, +) / Double(items.count),
                     response: items.map(\.averageResponse).reduce(0, +) / Double(items.count))
        }
        .sorted { $0.day < $1.day }
        .suffix(14)
    }

    var body: some View {
        ZStack {
            StarfieldBackground(tint: Theme.magenta)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Статистика памяти").font(.stxDisplay).foregroundStyle(.white)
                        .minimumScaleFactor(0.6).lineLimit(1)

                    if sessions.isEmpty {
                        emptyState
                    } else {
                        tiles
                        chartCard(title: "Точность по дням", color: Theme.cyan) {
                            Chart(days) { p in
                                AreaMark(x: .value("День", p.day, unit: .day), y: .value("Точность", p.accuracy * 100))
                                    .foregroundStyle(LinearGradient(colors: [Theme.cyan.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom))
                                    .interpolationMethod(.catmullRom)
                                LineMark(x: .value("День", p.day, unit: .day), y: .value("Точность", p.accuracy * 100))
                                    .foregroundStyle(Theme.cyan)
                                    .lineStyle(StrokeStyle(lineWidth: 3))
                                    .interpolationMethod(.catmullRom)
                                PointMark(x: .value("День", p.day, unit: .day), y: .value("Точность", p.accuracy * 100))
                                    .foregroundStyle(.white)
                            }
                            .chartYScale(domain: 0...100)
                            .chartYAxis { AxisMarks(values: [0, 50, 100]) { AxisValueLabel().foregroundStyle(Theme.textSecondary); AxisGridLine().foregroundStyle(.white.opacity(0.1)) } }
                            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { AxisValueLabel(format: .dateTime.day().month(.narrow)).foregroundStyle(Theme.textSecondary) } }
                        }
                        chartCard(title: "Среднее время ответа, с", color: Theme.magenta) {
                            Chart(days) { p in
                                BarMark(x: .value("День", p.day, unit: .day), y: .value("Секунды", p.response))
                                    .foregroundStyle(LinearGradient(colors: [Theme.magenta, Theme.violet], startPoint: .top, endPoint: .bottom))
                                    .cornerRadius(6)
                            }
                            .chartYAxis { AxisMarks { AxisValueLabel().foregroundStyle(Theme.textSecondary); AxisGridLine().foregroundStyle(.white.opacity(0.1)) } }
                            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 2)) { AxisValueLabel(format: .dateTime.day().month(.narrow)).foregroundStyle(Theme.textSecondary) } }
                        }
                        bestByMode
                    }
                }
                .padding(20)
                .padding(.bottom, 110)
            }
        }
    }

    private var tiles: some View {
        let profile = profiles.first
        return EqualTileGrid(spacing: 12) {
            StatTile(title: "Индекс памяти", value: String(format: "%.1f", profile?.memoryIndex ?? 100), icon: "brain.head.profile", color: Theme.violet)
            StatTile(title: "Макс. последовательность", value: "\(sessions.map(\.maxLength).max() ?? 0)", icon: "list.number", color: Theme.cyan)
            StatTile(title: "Полётов", value: "\(sessions.count)", icon: "paperplane.fill", color: Theme.success)
            StatTile(title: "Лучшая серия", value: "\(profile?.bestStreak ?? 0)", icon: "flame.fill", color: Color(hex: 0xFF8A3D))
        }
    }

    private var bestByMode: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Рекорды станций").font(.stxHeadline).foregroundStyle(Theme.gold)
            ForEach(GameMode.allCases) { mode in
                let best = sessions.filter { $0.mode == mode }.map(\.score).max()
                HStack {
                    Image(systemName: mode.icon).foregroundStyle(mode.glow).frame(width: 26)
                    Text(mode.title).foregroundStyle(.white)
                    Spacer()
                    Text(best.map { "\($0)" } ?? "—").font(.stxHeadline).foregroundStyle(best == nil ? Theme.textSecondary : Theme.gold)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(16)
        .glassPanel(cornerRadius: 20, tint: Theme.gold)
    }

    private func chartCard<C: View>(title: LocalizedStringKey, color: Color, @ViewBuilder chart: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.stxHeadline).foregroundStyle(color)
            chart().frame(height: 170)
        }
        .padding(16)
        .glassPanel(cornerRadius: 20, tint: color)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            NovaMascot(size: 90)
            Text("Пока пусто").font(.stxTitle).foregroundStyle(.white)
            Text("Заверши первый полёт, и здесь появятся графики точности, скорости и индекс памяти.")
                .font(.stxCallout).foregroundStyle(Theme.textSecondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(30)
        .glassPanel(cornerRadius: 24)
    }
}

#Preview {
    StatsView()
        .modelContainer(for: [PlayerProfile.self, SessionRecord.self, ConstellationRecord.self], inMemory: true)
}
