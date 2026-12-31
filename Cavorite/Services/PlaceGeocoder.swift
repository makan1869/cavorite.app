import CoreLocation
import Foundation
import MapKit

enum PlaceGeocoder {
    static let knownLocations: [String: CLLocationCoordinate2D] = [
        "amsterdam": CLLocationCoordinate2D(latitude: 52.3676, longitude: 4.9041),
        "1072lm": CLLocationCoordinate2D(latitude: 52.3536, longitude: 4.8924),
        "1015dv": CLLocationCoordinate2D(latitude: 52.3672, longitude: 4.8838)
    ]

    static func normalize(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: " ", with: "")
    }

    static func fallbackCoordinate(for text: String) -> CLLocationCoordinate2D? {
        knownLocations[normalize(text)]
    }

    static func coordinate(for text: String) async -> CLLocationCoordinate2D? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let known = fallbackCoordinate(for: trimmed) {
            return known
        }
        if let parsed = parseCoordinates(trimmed) {
            return parsed
        }
        do {
            let marks = try await CLGeocoder().geocodeAddressString(trimmed)
            if let location = marks.first?.location {
                return location.coordinate
            }
        } catch {
            return fallbackCoordinate(for: trimmed)
        }
        return nil
    }

    static func reverseGeocode(_ coordinate: CLLocationCoordinate2D) async -> CLPlacemark? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return try? await CLGeocoder().reverseGeocodeLocation(location).first
    }

    static func parseCoordinates(_ text: String) -> CLLocationCoordinate2D? {
        let cleaned = text.replacingOccurrences(of: " ", with: "")
        let parts = cleaned.split(separator: ",")
        guard parts.count == 2,
              let lat = Double(parts[0]),
              let lon = Double(parts[1]),
              (-90...90).contains(lat),
              (-180...180).contains(lon) else {
            return nil
        }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    static func apply(_ placemark: CLPlacemark, to place: Place) {
        if place.street.isEmpty { place.street = placemark.thoroughfare ?? "" }
        if place.houseNumber.isEmpty { place.houseNumber = placemark.subThoroughfare ?? "" }
        if place.postalCode.isEmpty { place.postalCode = placemark.postalCode ?? "" }
        if place.city.isEmpty { place.city = placemark.locality ?? placemark.subAdministrativeArea ?? "" }
        if place.country.isEmpty { place.country = placemark.country ?? "" }
        if place.houseName.isEmpty { place.houseName = placemark.name ?? "" }
    }
}
