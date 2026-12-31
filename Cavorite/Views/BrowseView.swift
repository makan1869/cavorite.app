import CoreLocation
import SwiftData
import SwiftUI

struct BrowseView: View {
    @EnvironmentObject private var session: AppSession
    @Query(sort: \Place.houseName) private var places: [Place]
    @Query(sort: \Tag.name) private var tags: [Tag]
    @State private var path = NavigationPath()
    @State private var showComposer = false
    @State private var draftCoordinate: (lat: Double, lon: Double)?
    @State private var draftKind = "pin"

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if session.browseMode == .map {
                    ZStack(alignment: .top) {
                        content
                        VStack(spacing: 10) {
                            if session.selectedTag != nil {
                                header
                            }
                            BrowseSwitch(mode: browseModeBinding, modes: BrowseMode.allCases)
                                .padding(.horizontal, 20)
                        }
                        .padding(.top, session.selectedTag == nil ? 62 : 8)
                    }
                } else {
                    VStack(spacing: 12) {
                        header
                        BrowseSwitch(mode: browseModeBinding, modes: BrowseMode.allCases)
                            .padding(.horizontal, 20)
                        content
                    }
                }
            }
            .background(Theme.white)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: UUID.self) { id in
                if let place = places.first(where: { $0.uuid == id }) {
                    PlaceDetailView(place: place)
                }
            }
            .sheet(isPresented: $showComposer) {
                ComposerView(
                    existing: nil,
                    latitude: draftCoordinate?.lat ?? 52.3676,
                    longitude: draftCoordinate?.lon ?? 4.9041,
                    sourceKind: draftKind
                )
            }
        }
    }

    private var browseModeBinding: Binding<BrowseMode> {
        Binding(
            get: { session.browseMode },
            set: { newValue in
                session.browseMode = newValue
                if newValue == .tags {
                    session.selectedTag = nil
                }
            }
        )
    }

    @ViewBuilder
    private var header: some View {
        if session.browseMode == .map && session.selectedTag == nil {
            EmptyView()
        } else if let tag = session.selectedTag {
            HStack {
                Button {
                    session.selectedTag = nil
                    session.browseMode = .tags
                } label: {
                    Label("Tags", systemImage: "chevron.left")
                        .foregroundStyle(Theme.accent)
                }
                Spacer()
                Text(tag)
                    .font(.headline)
                    .foregroundStyle(Theme.black)
                Spacer()
                Color.clear.frame(width: 60)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        } else {
            Text(session.browseMode == .tags ? "Tags" : "Places")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.black)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
        }
    }

    @ViewBuilder
    private var content: some View {
        let visible = filteredPlaces
        switch session.browseMode {
        case .tags:
            tagsList
        case .list:
            list(visible)
        case .map:
            PlaceMapView(
                places: visible,
                searchPlaceholder: session.selectedTag.map { "Tag: \($0)" } ?? "Search places, notes, tags",
                onSearchTap: { session.tab = .search },
                onAdd: {
                    draftKind = "location"
                    draftCoordinate = nil
                    showComposer = true
                },
                onOpen: { path.append($0.uuid) },
                onDropPin: { coordinate in
                    draftKind = "pin"
                    draftCoordinate = (coordinate.latitude, coordinate.longitude)
                    showComposer = true
                }
            )
        }
    }

    private var tagsList: some View {
        VStack(alignment: .leading, spacing: 8) {
            EmptyHint(text: "Select a tag to open the List of places with that tag.")
            List(tags.filter { !(($0.places ?? []).isEmpty) }) { tag in
                Button {
                    session.selectedTag = tag.name
                    session.browseMode = .list
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tag.name)
                                .font(.headline)
                                .foregroundStyle(Theme.black)
                            Text(placeCount(tag))
                                .font(.subheadline)
                                .foregroundStyle(Theme.gray)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(Theme.grayLight)
                    }
                }
                .accessibilityIdentifier("tag-\(tag.name)")
            }
            .listStyle(.plain)
        }
    }

    private func list(_ items: [Place]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let tag = session.selectedTag {
                EmptyHint(text: "Places tagged \(tag). Switch to Map to see the same places.")
            }
            List(items) { place in
                Button {
                    path.append(place.uuid)
                } label: {
                    PlaceRow(place: place)
                }
                .accessibilityIdentifier("place-\(place.houseName)")
            }
            .listStyle(.plain)
        }
    }

    private var filteredPlaces: [Place] {
        guard let tag = session.selectedTag else { return places }
        return places.filter { $0.tagNames.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) }
    }

    private func placeCount(_ tag: Tag) -> String {
        let count = (tag.places ?? []).count
        return count == 1 ? "1 place" : "\(count) places"
    }
}

extension Tag: Identifiable {
    public var id: String { name }
}
