import Foundation
import SwiftData

enum ShareImporter {
    static func importPending(container: ModelContainer) async {
        let url = AppGroup.pendingShareURL
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let pending = try? JSONDecoder().decode(PendingShare.self, from: data) else {
            return
        }
        try? FileManager.default.removeItem(at: url)
        let raw = pending.url ?? pending.text ?? ""
        guard !raw.isEmpty else { return }
        let resolved = await LinkResolver.resolve(raw)
        guard let coordinate = resolved.coordinate else { return }
        let context = ModelContext(container)
        let place = Place(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            houseName: resolved.name ?? "",
            sourceURL: resolved.sourceURL,
            sourceKind: "share"
        )
        if let placemark = await PlaceGeocoder.reverseGeocode(coordinate) {
            PlaceGeocoder.apply(placemark, to: place)
            if place.houseName.isEmpty {
                place.houseName = resolved.name ?? placemark.name ?? ""
            }
        }
        context.insert(place)
        try? context.save()
    }
}
