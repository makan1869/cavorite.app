import CoreLocation
import SwiftData
import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var session: AppSession
    @Query(sort: \Place.houseName) private var places: [Place]
    @State private var origin: CLLocation?
    @State private var path = NavigationPath()
    @State private var resolving = false

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Search")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Theme.black)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                searchField
                filterCard

                if showsResults {
                    BrowseSwitch(mode: resultMode, modes: [.list, .map])
                        .padding(.horizontal, 20)
                    Text(summary)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.gray)
                        .padding(.horizontal, 20)
                    if session.searchShowsMap {
                        PlaceMapView(
                            places: hits.map(\.place),
                            radiusCenter: origin?.coordinate,
                            radiusKm: session.searchRadius.kilometers,
                            searchPlaceholder: mapPlaceholder,
                            showsChrome: true,
                            onSearchTap: nil,
                            onAdd: nil,
                            onOpen: { path.append($0.uuid) }
                        )
                    } else {
                        resultsList
                    }
                } else {
                    recents
                    Spacer()
                }
            }
            .background(Theme.white)
            .navigationBarHidden(true)
            .navigationDestination(for: UUID.self) { id in
                if let place = places.first(where: { $0.uuid == id }) {
                    PlaceDetailView(place: place)
                }
            }
            .task(id: session.searchLocation) {
                await resolveLocation()
            }
            .onChange(of: session.searchText) { _, newValue in
                if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    session.searchShowsMap = false
                }
            }
        }
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.gray)
            TextField("Contact, house, address, note, tag", text: $session.searchText)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .accessibilityIdentifier("search-field")
                .onSubmit {
                    session.rememberSearch(session.searchText)
                }
            if !session.searchText.isEmpty {
                Button {
                    session.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.grayLight)
                }
            }
        }
        .padding(12)
        .background(Theme.fill)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 20)
    }

    private var filterCard: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Location")
                    .foregroundStyle(Theme.gray)
                Spacer()
                TextField("Place name or postcode", text: $session.searchLocation)
                    .multilineTextAlignment(.trailing)
                    .accessibilityIdentifier("search-location")
            }
            HStack {
                Text("Radius")
                    .foregroundStyle(Theme.gray)
                Spacer()
                Text(session.searchRadius.summary)
                    .foregroundStyle(Theme.black)
            }
            HStack(spacing: 8) {
                ForEach(SearchRadius.allCases) { radius in
                    Button {
                        session.searchRadius = radius
                    } label: {
                        Text(radius.rawValue)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(session.searchRadius == radius ? Theme.white : Theme.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(session.searchRadius == radius ? Theme.black : Theme.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("radius-\(radius.rawValue)")
                }
            }
        }
        .padding(12)
        .background(Theme.fill)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 20)
    }

    private var recents: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("RECENT")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.gray)
                .padding(.horizontal, 20)
                .padding(.top, 8)
            ForEach(session.recentSearches, id: \.self) { item in
                Button {
                    session.searchText = item
                    session.rememberSearch(item)
                } label: {
                    HStack {
                        Text(item)
                            .foregroundStyle(Theme.black)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(Theme.grayLight)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                }
                .accessibilityIdentifier("recent-\(item)")
            }
            Text("SEARCH COVERS")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.gray)
                .padding(.horizontal, 20)
                .padding(.top, 12)
            Text("Contact name, house name, place name, street, number, addendum, city, note text, and tags. A location can be a place name or a postcode, with a radius that limits results to that area.")
                .font(.subheadline)
                .foregroundStyle(Theme.gray)
                .padding(.horizontal, 20)
        }
    }

    private var resultsList: some View {
        List(hits) { hit in
            Button {
                session.rememberSearch(session.searchText)
                path.append(hit.place.uuid)
            } label: {
                PlaceRow(
                    place: hit.place,
                    snippet: hit.snippet,
                    distanceKm: session.searchRadius.kilometers == nil ? nil : hit.distanceKm,
                    locationLabel: session.searchLocation.isEmpty ? nil : session.searchLocation
                )
            }
            .accessibilityIdentifier("result-\(hit.place.houseName)")
        }
        .listStyle(.plain)
    }

    private var resultMode: Binding<BrowseMode> {
        Binding(
            get: { session.searchShowsMap ? .map : .list },
            set: { session.searchShowsMap = $0 == .map }
        )
    }

    private var showsResults: Bool {
        let query = session.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let location = session.searchLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        return !query.isEmpty || (!location.isEmpty && session.searchRadius.kilometers != nil)
    }

    private var hits: [SearchHit] {
        SearchEngine.hits(
            places: places,
            query: session.searchText,
            origin: origin,
            radiusKm: session.searchRadius.kilometers
        )
    }

    private var summary: String {
        let count = hits.count
        let noun = count == 1 ? "PLACE" : "PLACES"
        if let km = session.searchRadius.kilometers, !session.searchLocation.isEmpty {
            return "\(count) \(noun) WITHIN \(Int(km)) KM OF \(session.searchLocation.uppercased()) · \(session.searchShowsMap ? "MAP" : "LIST")"
        }
        let parsed = SearchEngine.parse(session.searchText)
        if let city = parsed.city {
            return "\(count) \(noun) IN \(city.uppercased()) · \(session.searchShowsMap ? "MAP" : "LIST")"
        }
        return "\(count) \(noun) · \(session.searchShowsMap ? "MAP" : "LIST")"
    }

    private var mapPlaceholder: String {
        var parts = [session.searchText]
        if !session.searchLocation.isEmpty { parts.append(session.searchLocation) }
        if let km = session.searchRadius.kilometers { parts.append("\(Int(km)) km") }
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func resolveLocation() async {
        let text = session.searchLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            origin = nil
            return
        }
        resolving = true
        if let coordinate = await PlaceGeocoder.coordinate(for: text) {
            origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        } else {
            origin = nil
        }
        resolving = false
    }
}
