import SwiftUI

struct MainTabView: View {
    enum Tab: Int, CaseIterable {
        case lobby, stats, achievements, profile

        var title: LocalizedStringKey {
            switch self {
            case .lobby: "Галактика"
            case .stats: "Статистика"
            case .achievements: "Достижения"
            case .profile: "Профиль"
            }
        }

        var icon: String {
            switch self {
            case .lobby: "sparkles"
            case .stats: "chart.xyaxis.line"
            case .achievements: "medal.fill"
            case .profile: "person.fill"
            }
        }

        var color: Color {
            switch self {
            case .lobby: Theme.cyan
            case .stats: Theme.magenta
            case .achievements: Theme.gold
            case .profile: Theme.violet
            }
        }
    }

    @State private var tab: Tab = .lobby
    @Namespace private var ns

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .lobby: LobbyView()
                case .stats: StatsView()
                case .achievements: AchievementsView()
                case .profile: ProfileView()
                }
            }
            .transition(.opacity)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            tabBar
        }
        .ignoresSafeArea(.keyboard)
    }

    private var tabBar: some View {
        HStack {
            ForEach(Tab.allCases, id: \.self) { item in
                Button {
                    guard tab != item else { return }
                    Haptics.tap()
                    SoundManager.shared.play(.tap)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { tab = item }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if tab == item {
                                Circle()
                                    .fill(item.color.opacity(0.25))
                                    .matchedGeometryEffect(id: "chip", in: ns)
                                    .frame(width: 46, height: 46)
                                    .shadow(color: item.color, radius: 10)
                            }
                            // Фишка казино: кольцо с насечками
                            Circle()
                                .strokeBorder(tab == item ? item.color : Color.white.opacity(0.3),
                                              style: StrokeStyle(lineWidth: 3, dash: [5, 4]))
                                .frame(width: 42, height: 42)
                                .rotationEffect(.degrees(tab == item ? 180 : 0))
                            Image(systemName: item.icon)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(tab == item ? .white : Theme.textSecondary)
                        }
                        Text(item.title)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(tab == item ? item.color : Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(item.title))
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color(hex: 0x0E0828).opacity(0.92))
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [Theme.cyan.opacity(0.6), Theme.magenta.opacity(0.5)], startPoint: .leading, endPoint: .trailing), lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 20, y: 8)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 4)
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: [PlayerProfile.self, SessionRecord.self, ConstellationRecord.self], inMemory: true)
}
