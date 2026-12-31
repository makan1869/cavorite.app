import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var session: AppSession
    @EnvironmentObject private var lock: LockController

    var body: some View {
        ZStack {
            TabView(selection: $session.tab) {
                BrowseView()
                    .tabItem { Label("Map", systemImage: "mappin.circle") }
                    .tag(AppTab.map)
                SearchView()
                    .tabItem { Label("Search", systemImage: "magnifyingglass") }
                    .tag(AppTab.search)
                SettingsView()
                    .tabItem { Label("Settings", systemImage: "gearshape") }
                    .tag(AppTab.settings)
            }
            .tint(Theme.accent)

            if lock.isLocked {
                LockScreen()
            }
        }
    }
}

struct LockScreen: View {
    @EnvironmentObject private var lock: LockController

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "faceid")
                .font(.system(size: 48))
                .foregroundStyle(Theme.accent)
            Text("Cavorite is locked")
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.black)
            Button("Unlock") {
                Task { await lock.unlock() }
            }
            .font(.headline)
            .foregroundStyle(Theme.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Theme.accent)
            .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.white)
        .task { await lock.unlock() }
    }
}
