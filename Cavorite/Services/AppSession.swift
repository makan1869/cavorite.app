import Combine
import Foundation
import SwiftUI

enum AppTab: Hashable {
    case map
    case search
    case settings
}

@MainActor
final class AppSession: ObservableObject {
    @Published var tab: AppTab = .map
    @Published var browseMode: BrowseMode = .map
    @Published var selectedTag: String?
    @Published var searchText = ""
    @Published var searchLocation = ""
    @Published var searchRadius: SearchRadius = .any
    @Published var searchShowsMap = false
    @Published var composerPlaceID: UUID?
    @Published var presentedPlaceID: UUID?
    @AppStorage("recentSearches") private var recentRaw = "X House\nPizza in Amsterdam"

    var recentSearches: [String] {
        recentRaw.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }

    func rememberSearch(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var items = recentSearches.filter { $0.caseInsensitiveCompare(trimmed) != .orderedSame }
        items.insert(trimmed, at: 0)
        recentRaw = items.prefix(8).joined(separator: "\n")
    }

    func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-screenshot-map") {
            tab = .map
            browseMode = .map
        }
        if args.contains("-screenshot-x-house") {
            tab = .search
            searchText = "X House"
            searchShowsMap = false
        }
        if args.contains("-screenshot-pizza") {
            tab = .search
            searchText = "Pizza in Amsterdam"
            searchShowsMap = false
        }
        if let index = args.firstIndex(of: "-search"), args.indices.contains(index + 1) {
            tab = .search
            searchText = args[index + 1]
        }
    }
}
