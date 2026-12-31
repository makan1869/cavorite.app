import CoreLocation
import Foundation

struct ResolvedLink {
    var coordinate: CLLocationCoordinate2D?
    var name: String?
    var sourceURL: String
}

enum LinkResolver {
    static func resolve(_ raw: String) async -> ResolvedLink {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var source = trimmed
        if let url = firstURL(in: trimmed) {
            source = url.absoluteString
            let expanded = await expand(url)
            if let coordinate = coordinates(in: expanded) {
                return ResolvedLink(coordinate: coordinate, name: placeName(in: expanded), sourceURL: expanded.absoluteString)
            }
            if let name = placeName(in: expanded), let coordinate = await PlaceGeocoder.coordinate(for: name) {
                return ResolvedLink(coordinate: coordinate, name: name, sourceURL: expanded.absoluteString)
            }
            if let coordinate = await PlaceGeocoder.coordinate(for: expanded.absoluteString) {
                return ResolvedLink(coordinate: coordinate, name: placeName(in: expanded), sourceURL: expanded.absoluteString)
            }
        }
        if let coordinate = PlaceGeocoder.parseCoordinates(trimmed) {
            return ResolvedLink(coordinate: coordinate, name: nil, sourceURL: source)
        }
        if let coordinate = await PlaceGeocoder.coordinate(for: trimmed) {
            return ResolvedLink(coordinate: coordinate, name: trimmed, sourceURL: source)
        }
        return ResolvedLink(coordinate: nil, name: trimmed, sourceURL: source)
    }

    static func firstURL(in text: String) -> URL? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let range = NSRange(text.startIndex..., in: text)
        if let match = detector?.firstMatch(in: text, options: [], range: range), let url = match.url {
            return url
        }
        return URL(string: text)
    }

    static func expand(_ url: URL) async -> URL {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 12
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            return response.url ?? url
        } catch {
            return url
        }
    }

    static func coordinates(in url: URL) -> CLLocationCoordinate2D? {
        let text = url.absoluteString.removingPercentEncoding ?? url.absoluteString
        let patterns = [
            #"@(-?\d+\.\d+),(-?\d+\.\d+)"#,
            #"q=(-?\d+\.\d+),(-?\d+\.\d+)"#,
            #"ll=(-?\d+\.\d+),(-?\d+\.\d+)"#,
            #"center=(-?\d+\.\d+),(-?\d+\.\d+)"#,
            #"destination=(-?\d+\.\d+),(-?\d+\.\d+)"#
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
               match.numberOfRanges == 3,
               let latRange = Range(match.range(at: 1), in: text),
               let lonRange = Range(match.range(at: 2), in: text),
               let lat = Double(text[latRange]),
               let lon = Double(text[lonRange]) {
                return CLLocationCoordinate2D(latitude: lat, longitude: lon)
            }
        }
        if let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems {
            if let ll = items.first(where: { $0.name == "ll" || $0.name == "q" })?.value,
               let coordinate = PlaceGeocoder.parseCoordinates(ll) {
                return coordinate
            }
        }
        return nil
    }

    static func placeName(in url: URL) -> String? {
        if let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems {
            if let q = items.first(where: { $0.name == "q" || $0.name == "query" || $0.name == "address" })?.value,
               PlaceGeocoder.parseCoordinates(q) == nil {
                return q.replacingOccurrences(of: "+", with: " ")
            }
        }
        let parts = url.path.split(separator: "/").map(String.init)
        if let placeIndex = parts.firstIndex(of: "place"), parts.count > placeIndex + 1 {
            return parts[placeIndex + 1].replacingOccurrences(of: "+", with: " ").removingPercentEncoding
        }
        return nil
    }
}
