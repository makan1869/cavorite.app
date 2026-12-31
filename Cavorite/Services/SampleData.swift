import Foundation
import SwiftData

enum SampleData {
    static func seedIfNeeded(container: ModelContainer) {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<Place>()
        let count = (try? context.fetchCount(descriptor)) ?? 0
        guard count == 0 else { return }
        seed(into: context)
        try? context.save()
    }

    static func seed(into context: ModelContext) {
        let pizza = tag("pizza", in: context)
        let dinner = tag("dinner", in: context)
        let amsterdam = tag("amsterdam", in: context)
        let keys = tag("keys", in: context)

        let house = Place(
            latitude: 52.3672,
            longitude: 4.8838,
            houseName: "X House",
            street: "Prinsengracht",
            houseNumber: "12",
            addendum: "A",
            postalCode: "1015 DV",
            city: "Amsterdam",
            country: "Netherlands",
            category: "home",
            sourceKind: "pin"
        )
        house.tags = [keys]
        house.contacts = [
            ContactLink(name: "X"),
            ContactLink(name: "Noor Bakker")
        ]
        let houseNote = Note(
            title: "Keys and arrival",
            body: "Side door on the canal. Addendum A is upstairs.",
            createdAt: date(year: 2026, month: 3, day: 12)
        )
        houseNote.place = house
        house.notes = [houseNote]
        house.attachments = [
            file("lease.pdf", in: house),
            file("inventory.pdf", in: house),
            photo("canal-house.png", in: house),
            photo("canal-bridge.png", in: house)
        ]
        context.insert(house)

        let noord = Place(
            latitude: 52.3548,
            longitude: 4.8912,
            houseName: "Pizzeria Noord",
            street: "Ferdinand Bolstraat",
            houseNumber: "48",
            postalCode: "1072 LM",
            city: "Amsterdam",
            country: "Netherlands",
            category: "restaurant",
            sourceKind: "pin"
        )
        noord.tags = [pizza, dinner, amsterdam]
        noord.contacts = [
            ContactLink(name: "Mara Visser"),
            ContactLink(name: "Jonas Meijer")
        ]
        let pizzaNote = Note(
            title: "Friday pizza",
            body: "Best pizza in the neighborhood. Order the margherita with chili oil."
        )
        pizzaNote.place = noord
        pizzaNote.tags = [pizza]
        noord.notes = [pizzaNote]
        noord.attachments = [
            photo("pizza-dish.png", in: noord),
            photo("restaurant.png", in: noord),
            file("menu.pdf", in: noord),
            file("receipt.pdf", in: noord)
        ]
        context.insert(noord)

        let forno = Place(
            latitude: 52.3818,
            longitude: 4.8845,
            houseName: "Forno Jordaan",
            street: "Haarlemmerdijk",
            houseNumber: "88",
            postalCode: "1013 JE",
            city: "Amsterdam",
            country: "Netherlands",
            category: "restaurant",
            sourceKind: "search"
        )
        forno.tags = [pizza, amsterdam]
        let fornoNote = Note(
            title: "Canal oven",
            body: "Wood oven on the canal side."
        )
        fornoNote.place = forno
        forno.notes = [fornoNote]
        context.insert(forno)
    }

    private static func tag(_ name: String, in context: ModelContext) -> Tag {
        let tag = Tag(name: name)
        context.insert(tag)
        return tag
    }

    private static func photo(_ filename: String, in place: Place) -> Attachment {
        let data = load(filename, folder: "SamplePhotos")
        let attachment = Attachment(kind: .photo, filename: filename, data: data)
        attachment.place = place
        return attachment
    }

    private static func file(_ filename: String, in place: Place) -> Attachment {
        let data = load(filename, folder: "SampleFiles")
        let attachment = Attachment(kind: .file, filename: filename, data: data)
        attachment.place = place
        return attachment
    }

    private static func load(_ filename: String, folder: String) -> Data? {
        let name = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension
        if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: folder) {
            return try? Data(contentsOf: url)
        }
        if let url = Bundle.main.url(forResource: name, withExtension: ext) {
            return try? Data(contentsOf: url)
        }
        return nil
    }

    private static func date(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return Calendar(identifier: .gregorian).date(from: components) ?? Date()
    }
}
