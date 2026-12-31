import CoreLocation
import Foundation

struct ParsedQuery {
    var terms: [String]
    var city: String?
}

struct SearchHit: Identifiable {
    var id: UUID
    var place: Place
    var snippet: String
    var distanceKm: Double?
}

enum SearchEngine {
    static func parse(_ raw: String) -> ParsedQuery {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return ParsedQuery(terms: [], city: nil) }
        let lowered = trimmed.lowercased()
        if let range = lowered.range(of: " in ") {
            let left = String(trimmed[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
            let right = String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespaces)
            if !right.isEmpty {
                return ParsedQuery(terms: tokens(left), city: right)
            }
        }
        return ParsedQuery(terms: tokens(trimmed), city: nil)
    }

    static func tokens(_ text: String) -> [String] {
        text.split { $0.isWhitespace || $0.isPunctuation }.map(String.init).filter { !$0.isEmpty }
    }

    static func hits(
        places: [Place],
        query: String,
        origin: CLLocation?,
        radiusKm: Double?
    ) -> [SearchHit] {
        let parsed = parse(query)
        let hasText = !parsed.terms.isEmpty || parsed.city != nil
        var results: [SearchHit] = []

        for place in places {
            if let city = parsed.city, !place.city.localizedCaseInsensitiveContains(city) {
                continue
            }
            if hasText {
                let blob = place.searchBlob
                let matched = parsed.terms.allSatisfy { blob.localizedCaseInsensitiveContains($0) }
                if !parsed.terms.isEmpty && !matched { continue }
                if parsed.terms.isEmpty && parsed.city != nil {
                    // City-only queries still need the city match already applied.
                }
            }

            var distance: Double?
            if let origin {
                distance = place.location.distance(from: origin) / 1000
            }
            if let radiusKm, let origin {
                let km = place.location.distance(from: origin) / 1000
                if km > radiusKm { continue }
                distance = km
            } else if radiusKm != nil && origin == nil {
                continue
            }

            if !hasText && origin == nil && radiusKm == nil {
                continue
            }
            if !hasText && origin != nil && radiusKm == nil {
                // Location without radius does not filter.
                continue
            }

            results.append(
                SearchHit(
                    id: place.uuid,
                    place: place,
                    snippet: snippet(for: place, parsed: parsed),
                    distanceKm: distance
                )
            )
        }

        return results.sorted { lhs, rhs in
            lhs.place.displayName.localizedCaseInsensitiveCompare(rhs.place.displayName) == .orderedAscending
        }
    }

    static func snippet(for place: Place, parsed: ParsedQuery) -> String {
        let terms = parsed.terms
        if terms.contains(where: { place.houseName.localizedCaseInsensitiveContains($0) }) {
            var parts = ["House name matches \(place.houseName)."]
            if !place.addendum.isEmpty {
                parts.append("Addendum \(place.addendum).")
            }
            if !place.contactNames.isEmpty {
                parts.append("Linked contacts \(joined(place.contactNames)).")
            }
            return parts.joined(separator: " ")
        }
        if let note = (place.notes ?? []).first(where: { note in
            terms.contains(where: { note.body.localizedCaseInsensitiveContains($0) || note.title.localizedCaseInsensitiveContains($0) })
        }) {
            return "Note: \(note.body.isEmpty ? note.title : note.body)"
        }
        if let tag = place.tagNames.first(where: { tag in terms.contains(where: { tag.localizedCaseInsensitiveContains($0) }) }) {
            let note = (place.notes ?? []).first?.body ?? ""
            if note.isEmpty {
                return "Tag \(tag)."
            }
            return "Tag \(tag). \(note)"
        }
        if let contact = place.contactNames.first(where: { name in terms.contains(where: { name.localizedCaseInsensitiveContains($0) }) }) {
            return "Linked contact \(contact)."
        }
        if !place.addendum.isEmpty && terms.contains(where: { place.addendum.localizedCaseInsensitiveContains($0) }) {
            return "Addendum \(place.addendum)."
        }
        return place.fullAddress
    }

    static func joined(_ names: [String]) -> String {
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        case 2: return "\(names[0]) and \(names[1])"
        default:
            return names.dropLast().joined(separator: ", ") + ", and " + (names.last ?? "")
        }
    }
}
