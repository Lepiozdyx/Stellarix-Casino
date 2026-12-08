import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("В нативном режиме Stellarix Casino для игры не нужны интернет или регистрация. Для загрузки встроенных веб-страниц нужен интернет.")
                        .font(.stxCallout)
                        .foregroundStyle(Theme.starWhite)

                    policySection("Данные на устройстве", text: "Игра сохраняет игровой профиль, очки, статистику полётов, достижения, созвездия и настройки в локальном хранилище приложения. Когда включён параллакс, наклон iPhone используется для движения звёздного фона. Показания датчиков не сохраняются и не отправляются.")

                    policySection("AppsFlyer", text: "AppsFlyer получает сведения о запуске приложения, идентификаторы установки и устройства и технические данные для измерения установок и эффективности рекламных кампаний. Доступ к рекламному идентификатору зависит от разрешения на отслеживание в настройках iOS.")

                    policySection("Game Center", text: "Если ты вошёл в Game Center, игра может показывать твоё игровое имя и отправлять в сервис Apple результаты ежедневного испытания и полученные достижения. Эти данные обрабатывает Apple по своей политике конфиденциальности. Для игры и локального прогресса вход необязателен.")

                    policySection("Внешние сайты", text: "Ссылка на помощь при игровой зависимости открывает сторонний сайт в браузере. Когда ты посещаешь этот сайт, действует его политика конфиденциальности.")

                    policySection("Удаление прогресса", text: "В профиле нажми «Сбросить прогресс», чтобы удалить локальный игровой профиль, статистику и созвездия. Настройки приложения и ранее отправленные в Game Center результаты и достижения сохраняются.")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .background(Theme.spaceGradient.ignoresSafeArea())
            .navigationTitle("Политика конфиденциальности")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }

    private func policySection(_ title: LocalizedStringKey, text: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.stxHeadline).foregroundStyle(Theme.gold)
            Text(text).font(.stxCallout).foregroundStyle(Theme.textSecondary)
        }
    }
}
