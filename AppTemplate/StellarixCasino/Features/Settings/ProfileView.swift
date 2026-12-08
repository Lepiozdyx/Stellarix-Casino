import SwiftUI
import SwiftData

/// Профиль пилота, настройки и «О приложении».
struct ProfileView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Query private var profiles: [PlayerProfile]

    @AppStorage(SettingsKey.sound) private var sound = true
    @AppStorage(SettingsKey.haptics) private var haptics = true
    @AppStorage(SettingsKey.parallax) private var parallax = true
    @AppStorage(SettingsKey.breakMinutes) private var breakMinutes = 20
    @AppStorage(SettingsKey.tutorialDone) private var tutorialDone = true

    @State private var confirmReset = false
    @State private var showPrivacyPolicy = false
    private let gameCenter = GameCenterManager.shared

    var body: some View {
        ZStack {
            StarfieldBackground(tint: Theme.violet)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Профиль").font(.stxDisplay).foregroundStyle(.white)
                    PilotHeader(profile: profiles.first)

                    section("Настройки") {
                        toggleRow("Звук", icon: "speaker.wave.2.fill", isOn: $sound)
                        toggleRow("Вибрация", icon: "iphone.radiowaves.left.and.right", isOn: $haptics)
                        toggleRow("Параллакс от наклона", icon: "move.3d", isOn: $parallax)
                            .onChange(of: parallax) { _, _ in MotionManager.shared.refreshSetting() }
                        HStack {
                            Label("Таймер сессии", systemImage: "timer").foregroundStyle(.white)
                            Spacer()
                            Picker("Таймер сессии", selection: $breakMinutes) {
                                Text("10 мин").tag(10)
                                Text("20 мин").tag(20)
                                Text("30 мин").tag(30)
                                Text("45 мин").tag(45)
                            }
                            .pickerStyle(.menu)
                            .tint(Theme.gold)
                        }
                        Text("Нова предложит перерыв, когда непрерывная игра достигнет этого времени.")
                            .font(.stxCaption).foregroundStyle(Theme.textSecondary)
                        actionRow("Язык", icon: "globe") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    }

                    section("Обучение и прогресс") {
                        actionRow("Пройти обучение снова", icon: "graduationcap.fill") {
                            withAnimation { tutorialDone = false }
                        }
                        actionRow("Сбросить прогресс", icon: "trash.fill", color: Theme.danger) {
                            confirmReset = true
                        }
                    }

                    section("Game Center") {
                        if gameCenter.isAuthenticated {
                            Label(gameCenter.playerName ?? "Game Center", systemImage: "person.crop.circle.badge.checkmark")
                                .foregroundStyle(Theme.success)
                            actionRow("Таблица лидеров и достижения", icon: "trophy.fill") { gameCenter.showDashboard() }
                        } else {
                            Text("Не выполнен вход. Игра полностью работает и без Game Center — прогресс хранится на устройстве.")
                                .font(.stxCallout).foregroundStyle(Theme.textSecondary)
                        }
                    }

                    section("О приложении") {
                        Text("Stellarix Casino — тренажёр когнитивных навыков в эстетике космического слот-автомата. В приложении нет реальных денег, ставок, покупок и призов. Звёздные фишки — только игровые очки, их нельзя купить, вывести или обменять.")
                            .font(.stxCallout).foregroundStyle(Theme.starWhite)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Если азартные игры доставляют тебе или близким проблемы, обратись за поддержкой.")
                            .font(.stxCallout).foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        actionRow("Помощь при игровой зависимости", icon: "lifepreserver.fill", color: Theme.success) {
                            openURL(AppLinks.gamblingHelp)
                        }
                        actionRow("Политика конфиденциальности", icon: "hand.raised.fill") {
                            showPrivacyPolicy = true
                        }
                        Text("Версия \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                            .font(.stxCaption).foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(20)
                .padding(.bottom, 110)
            }
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            PrivacyPolicyView()
        }
        .confirmationDialog("Сбросить весь прогресс?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Сбросить", role: .destructive) { ProgressService.resetAll(in: context) }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Уровень, фишки, статистика, достижения и Звёздный атлас будут удалены. Это действие нельзя отменить.")
        }
    }

    private func section<C: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.stxHeadline).foregroundStyle(Theme.gold)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel(cornerRadius: 20)
    }

    private func toggleRow(_ title: LocalizedStringKey, icon: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Label(title, systemImage: icon).foregroundStyle(.white)
        }
        .tint(Theme.cyan)
    }

    private func actionRow(_ title: LocalizedStringKey, icon: String, color: Color = .white, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: icon).foregroundStyle(color)
                Spacer()
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Theme.textSecondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ProfileView()
        .modelContainer(for: [PlayerProfile.self, SessionRecord.self, ConstellationRecord.self], inMemory: true)
}
