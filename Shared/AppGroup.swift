import Foundation

enum AppGroup {
    static let identifier = "group.app.cavorite"
    static let pendingShareFile = "pending-share.json"

    static var containerURL: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) {
            return url
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var pendingShareURL: URL {
        containerURL.appendingPathComponent(pendingShareFile)
    }
}

struct PendingShare: Codable {
    var url: String?
    var text: String?
    var createdAt: Date
}
