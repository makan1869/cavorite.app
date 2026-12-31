import Foundation
import SwiftData

enum TagStore {
    static func tag(named raw: String, in context: ModelContext) -> Tag {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let descriptor = FetchDescriptor<Tag>()
        let existing = (try? context.fetch(descriptor)) ?? []
        if let match = existing.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            return match
        }
        let tag = Tag(name: name)
        context.insert(tag)
        return tag
    }

    static func setTags(_ names: [String], on place: Place, in context: ModelContext) {
        let unique = Array(Set(names.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }.filter { !$0.isEmpty }))
        place.tags = unique.map { tag(named: $0, in: context) }
    }
}
