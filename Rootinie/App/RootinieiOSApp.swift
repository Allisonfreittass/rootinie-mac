#if os(iOS)
import SwiftUI

@main
struct RootinieiOSApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            HomeScreen()
                .environment(model)
        }
    }
}

/// Tela inicial do iPhone: o painel do dia, com as rotinas e pausas abrindo por cima.
struct HomeScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false

    var body: some View {
        @Bindable var windows = model.windows
        NavigationStack {
            ScrollView {
                TodayPanel()
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Palette.window.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Ajustes")
                    .tint(Palette.textPrimary)
                }
            }
            .toolbarBackground(Palette.window, for: .navigationBar)
            .sheet(isPresented: $showSettings) {
                SettingsScreen(onDone: { showSettings = false })
                    .environment(model)
            }
        }
        .sheet(item: $windows.current) { screen in
            screen.content
                .environment(model)
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(28)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.becameActive() }
        }
        .tint(Tone.accent.color)
    }
}
#endif
