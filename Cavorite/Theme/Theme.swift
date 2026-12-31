import SwiftUI

enum Theme {
    static let accent = Color(red: 241 / 255, green: 90 / 255, blue: 36 / 255)
    static let black = Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255)
    static let gray = Color(red: 107 / 255, green: 107 / 255, blue: 112 / 255)
    static let grayLight = Color(red: 142 / 255, green: 142 / 255, blue: 147 / 255)
    static let white = Color.white
    static let fill = Color(red: 244 / 255, green: 244 / 255, blue: 246 / 255)
    static let card = Color.white
}

enum BrowseMode: String, CaseIterable, Identifiable {
    case tags
    case list
    case map

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tags: return "Tags"
        case .list: return "List"
        case .map: return "Map"
        }
    }
}

enum SearchRadius: String, CaseIterable, Identifiable {
    case one = "1 km"
    case two = "2 km"
    case five = "5 km"
    case any = "Any"

    var id: String { rawValue }

    var kilometers: Double? {
        switch self {
        case .one: return 1
        case .two: return 2
        case .five: return 5
        case .any: return nil
        }
    }

    var summary: String {
        switch self {
        case .any: return "Any distance"
        default: return rawValue
        }
    }
}
