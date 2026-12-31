import Foundation
import SwiftData

enum Persistence {
    static let schema = Schema([
        Place.self,
        Note.self,
        Tag.self,
        Attachment.self,
        ContactLink.self
    ])

    static func makeContainer() -> ModelContainer {
        let cloud = ModelConfiguration(
            "Cavorite",
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .automatic
        )
        do {
            return try ModelContainer(for: schema, configurations: [cloud])
        } catch {
            let local = ModelConfiguration(
                "CavoriteLocal",
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )
            do {
                return try ModelContainer(for: schema, configurations: [local])
            } catch {
                let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                return try! ModelContainer(for: schema, configurations: [memory])
            }
        }
    }

    @MainActor
    static func previewContainer() -> ModelContainer {
        let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [memory])
        SampleData.seed(into: container.mainContext)
        return container
    }
}
