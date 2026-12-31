import CoreLocation
import Foundation
import SwiftData

@Model
final class Place {
    var uuid: UUID = UUID()
    var latitude: Double = 0
    var longitude: Double = 0
    var houseName: String = ""
    var street: String = ""
    var houseNumber: String = ""
    var addendum: String = ""
    var postalCode: String = ""
    var city: String = ""
    var country: String = ""
    var category: String = ""
    var pinColor: String = "orange"
    var sourceURL: String = ""
    var sourceKind: String = "pin"
    var createdAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \Note.place)
    var notes: [Note]? = []

    @Relationship(deleteRule: .cascade, inverse: \Attachment.place)
    var attachments: [Attachment]? = []

    @Relationship(deleteRule: .cascade, inverse: \ContactLink.place)
    var contacts: [ContactLink]? = []

    @Relationship(inverse: \Tag.places)
    var tags: [Tag]? = []

    init(
        latitude: Double,
        longitude: Double,
        houseName: String = "",
        street: String = "",
        houseNumber: String = "",
        addendum: String = "",
        postalCode: String = "",
        city: String = "",
        country: String = "",
        category: String = "",
        pinColor: String = "orange",
        sourceURL: String = "",
        sourceKind: String = "pin"
    ) {
        self.uuid = UUID()
        self.latitude = latitude
        self.longitude = longitude
        self.houseName = houseName
        self.street = street
        self.houseNumber = houseNumber
        self.addendum = addendum
        self.postalCode = postalCode
        self.city = city
        self.country = country
        self.category = category
        self.pinColor = pinColor
        self.sourceURL = sourceURL
        self.sourceKind = sourceKind
        self.createdAt = Date()
        self.notes = []
        self.attachments = []
        self.contacts = []
        self.tags = []
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }

    var displayName: String {
        if !houseName.isEmpty { return houseName }
        if !addressLine.isEmpty { return addressLine }
        return "Saved place"
    }

    var addressLine: String {
        let number = [houseNumber, addendum].filter { !$0.isEmpty }.joined()
        return [street, number].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var cityLine: String {
        [postalCode, city].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var fullAddress: String {
        [addressLine, cityLine, country].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var tagNames: [String] {
        (tags ?? []).map(\.name).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    var contactNames: [String] {
        (contacts ?? []).map(\.name).filter { !$0.isEmpty }
    }

    var files: [Attachment] {
        (attachments ?? []).filter { $0.kind == AttachmentKind.file.rawValue }
    }

    var media: [Attachment] {
        (attachments ?? []).filter { $0.kind != AttachmentKind.file.rawValue }
    }

    var searchBlob: String {
        let noteText = (notes ?? []).flatMap { [$0.title, $0.body] + (($0.tags ?? []).map(\.name)) }
        let parts: [String] = [
            houseName, street, houseNumber, addendum, postalCode, city, country, category, sourceURL
        ] + contactNames + tagNames + noteText
        return parts.joined(separator: " ")
    }
}

@Model
final class Note {
    var uuid: UUID = UUID()
    var title: String = ""
    var body: String = ""
    var createdAt: Date = Date()
    var place: Place?

    @Relationship(inverse: \Tag.notes)
    var tags: [Tag]? = []

    init(title: String = "", body: String = "", createdAt: Date = Date()) {
        self.uuid = UUID()
        self.title = title
        self.body = body
        self.createdAt = createdAt
        self.tags = []
    }
}

@Model
final class Tag {
    var name: String = ""
    var places: [Place]? = []
    var notes: [Note]? = []

    init(name: String) {
        self.name = name
        self.places = []
        self.notes = []
    }
}

enum AttachmentKind: String {
    case photo
    case video
    case audio
    case file
}

@Model
final class Attachment {
    var uuid: UUID = UUID()
    var kind: String = AttachmentKind.photo.rawValue
    var filename: String = ""
    var byteCount: Int = 0
    @Attribute(.externalStorage) var data: Data?
    var place: Place?

    init(kind: AttachmentKind, filename: String, data: Data?) {
        self.uuid = UUID()
        self.kind = kind.rawValue
        self.filename = filename
        self.data = data
        self.byteCount = data?.count ?? 0
    }

    var sizeLabel: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(byteCount))
    }
}

@Model
final class ContactLink {
    var uuid: UUID = UUID()
    var name: String = ""
    var phone: String = ""
    var email: String = ""
    var place: Place?

    init(name: String, phone: String = "", email: String = "") {
        self.uuid = UUID()
        self.name = name
        self.phone = phone
        self.email = email
    }

    var initial: String {
        String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased()
    }
}
