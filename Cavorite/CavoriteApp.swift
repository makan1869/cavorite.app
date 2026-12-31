import SwiftData
import SwiftUI

@main
struct CavoriteApp: App {
    private let container: ModelContainer
    @StateObject private var session = AppSession()
    @StateObject private var lock = LockController()
    @StateObject private var cloud = CloudStatus()
    @StateObject private var location = LocationProvider()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let container = Persistence.makeContainer()
        SampleData.seedIfNeeded(container: container)
        self.container = container
        Task {
            await ShareImporter.importPending(container: container)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(session)
                .environmentObject(lock)
                .environmentObject(cloud)
                .environmentObject(location)
                .preferredColorScheme(.light)
                .onAppear {
                    session.applyLaunchArguments()
                    lock.lockIfNeeded()
                    location.request()
                }
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            lock.handleScenePhase(phase)
        }
    }
}
