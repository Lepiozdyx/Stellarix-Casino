import SwiftUI
import SwiftData

struct StellarixApp: View {
    var body: some View {
        RootView()
            .preferredColorScheme(.dark)
            .tint(Theme.gold)
            .modelContainer(for: [PlayerProfile.self, SessionRecord.self, ConstellationRecord.self])
    }
}

struct RootView: View {
    @AppStorage(SettingsKey.onboardingDone) private var onboardingDone = false
    @AppStorage(SettingsKey.tutorialDone) private var tutorialDone = false
    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                SplashView {
                    withAnimation(.easeInOut(duration: 0.6)) { showSplash = false }
                }
                .transition(.opacity)
            } else if !onboardingDone {
                OnboardingView(
                    onStartTutorial: { withAnimation(.easeInOut(duration: 0.5)) { onboardingDone = true } },
                    onSkip: {
                        withAnimation(.easeInOut(duration: 0.5)) {
                            onboardingDone = true
                            tutorialDone = true
                        }
                    }
                )
                .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading).combined(with: .opacity)))
            } else if !tutorialDone {
                TutorialView { withAnimation(.easeInOut(duration: 0.5)) { tutorialDone = true } }
                    .transition(.opacity.combined(with: .scale(scale: 1.08)))
            } else {
                MainTabView()
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
    }
}
