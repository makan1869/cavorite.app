import MapKit
import SwiftUI
import UIKit

struct PinMarker: View {
    var selected: Bool = false

    var body: some View {
        ZStack {
            Image(systemName: "mappin.circle.fill")
                .font(.system(size: selected ? 36 : 30))
                .foregroundStyle(Theme.accent)
                .background(Circle().fill(Theme.white).padding(6))
                .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
        }
        .accessibilityLabel("Saved place")
    }
}

struct BrowseSwitch: View {
    @Binding var mode: BrowseMode
    var modes: [BrowseMode]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(modes) { item in
                Button {
                    mode = item
                } label: {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(mode == item ? Theme.white : Theme.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(mode == item ? Theme.black : Color.clear)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("browse-\(item.rawValue)")
            }
        }
        .padding(3)
        .background(Theme.fill)
        .clipShape(Capsule())
    }
}

struct ChipLabel: Identifiable {
    var text: String
    var emphasized: Bool
    var id: String { text }
}

struct TagChip: View {
    var text: String
    var emphasized: Bool = false

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(emphasized ? Theme.accent : Theme.gray)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(emphasized ? Theme.accent.opacity(0.12) : Theme.fill)
            .clipShape(Capsule())
    }
}

struct PlaceRow: View {
    var place: Place
    var snippet: String? = nil
    var distanceKm: Double? = nil
    var locationLabel: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Theme.accent.opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: "mappin")
                    .foregroundStyle(Theme.accent)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(place.displayName)
                    .font(.headline)
                    .foregroundStyle(Theme.black)
                Text(place.addressLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.black)
                HStack(spacing: 6) {
                    Text(place.city)
                    if let distanceKm {
                        Text("·")
                        Text(String(format: "%.1f km", distanceKm))
                    } else if !place.tagNames.isEmpty && snippet == nil {
                        Text("·")
                        Text(place.tagNames.joined(separator: ", "))
                    }
                    if let locationLabel, distanceKm != nil {
                        Text("·")
                        Text(locationLabel)
                    }
                }
                .font(.caption)
                .foregroundStyle(Theme.gray)
                if let snippet, !snippet.isEmpty {
                    highlighted(snippet)
                        .font(.subheadline)
                        .foregroundStyle(Theme.gray)
                        .padding(.top, 2)
                }
                if snippet != nil {
                    HStack(spacing: 6) {
                        ForEach(chipLabels) { label in
                            TagChip(text: label.text, emphasized: label.emphasized)
                        }
                    }
                    .padding(.top, 4)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
    }

    private var chipLabels: [ChipLabel] {
        var items: [ChipLabel] = []
        if let contact = place.contactNames.first, place.tagNames.isEmpty || !place.addendum.isEmpty {
            items.append(ChipLabel(text: "Contact \(contact)", emphasized: true))
        }
        if !place.addendum.isEmpty {
            items.append(ChipLabel(text: "Addendum \(place.addendum)", emphasized: false))
        }
        for tag in place.tagNames.prefix(2) {
            items.append(ChipLabel(text: tag, emphasized: tag == "pizza" || tag == place.tagNames.first))
        }
        return Array(items.prefix(3))
    }

    private func highlighted(_ text: String) -> Text {
        Text(text)
    }
}

struct EmptyHint: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Theme.gray)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
    }
}

struct AttachmentThumb: View {
    var attachment: Attachment

    var body: some View {
        Group {
            if let data = attachment.data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Theme.fill
                    .overlay(Image(systemName: "photo").foregroundStyle(Theme.gray))
            }
        }
        .frame(width: 72, height: 72)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

extension Place: Identifiable {
    public var id: UUID { uuid }
}
