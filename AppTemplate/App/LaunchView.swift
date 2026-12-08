import SwiftUI

struct LaunchView: View {
    let route: LaunchRoute

    var body: some View {
        Group {
            switch route {
            case .loading:
                LoadingView()
            case .native:
                StellarixApp()
            case .web(let url):
                ZStack {
                    Color.black.ignoresSafeArea()
                    WebView(url: url)
                }
            }
        }
        .background {
            RouteWindowConfiguration(route: route)
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
        }
    }
}

private struct LoadingView: View {
    @State private var isPulsing = false

    var body: some View {
        if let icon = UIImage(named: "icon") {
            Image(uiImage: icon)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 250, maxHeight: 250)
                .scaleEffect(isPulsing ? 0.7 : 1)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    Color.clear
                        .overlay {
                            Image(uiImage: icon)
                                .resizable()
                                .scaledToFill()
                        }
                        .clipped()
                        .overlay {
                            Rectangle()
                                .fill(.regularMaterial)
                                .opacity(0.7)
                        }
                        .ignoresSafeArea()
                }
                .onAppear {
                    withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                        isPulsing = true
                    }
                }
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
