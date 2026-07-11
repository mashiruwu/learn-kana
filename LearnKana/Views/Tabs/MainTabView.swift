import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Practice", systemImage: "pencil.and.outline")
                }
            
            KanaGridView()
                .tabItem {
                    Label("Kana", systemImage: "square.grid.3x3.fill")
                }
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(.indigo)
    }
}
