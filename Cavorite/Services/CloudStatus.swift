import CloudKit
import Combine
import Foundation

@MainActor
final class CloudStatus: ObservableObject {
    @Published var accountLabel = "Checking"
    @Published var privateDatabaseOn = false
    @Published var lastSync = "Not yet"

    func refresh() async {
        do {
            let status = try await CKContainer(identifier: "iCloud.app.cavorite.Cavorite").accountStatus()
            switch status {
            case .available:
                accountLabel = "Up to date"
                privateDatabaseOn = true
                lastSync = Self.stamp()
            case .noAccount:
                accountLabel = "No iCloud account"
                privateDatabaseOn = false
            case .restricted:
                accountLabel = "Restricted"
                privateDatabaseOn = false
            case .couldNotDetermine:
                accountLabel = "Unknown"
                privateDatabaseOn = false
            case .temporarilyUnavailable:
                accountLabel = "Temporarily unavailable"
                privateDatabaseOn = false
            @unknown default:
                accountLabel = "Unknown"
                privateDatabaseOn = false
            }
        } catch {
            accountLabel = "Local only"
            privateDatabaseOn = false
        }
    }

    private static func stamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "'Today,' HH:mm"
        return formatter.string(from: Date())
    }
}
