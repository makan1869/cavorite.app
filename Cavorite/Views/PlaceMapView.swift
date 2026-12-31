import MapKit
import SwiftUI

struct PlaceMapView: View {
    var places: [Place]
    var radiusCenter: CLLocationCoordinate2D? = nil
    var radiusKm: Double? = nil
    var searchPlaceholder: String = "Search places, notes, tags"
    var showsChrome: Bool = true
    var onSearchTap: (() -> Void)? = nil
    var onAdd: (() -> Void)? = nil
    var onOpen: (Place) -> Void
    var onDropPin: ((CLLocationCoordinate2D) -> Void)? = nil

    @EnvironmentObject private var location: LocationProvider
    @State private var position: MapCameraPosition = .region(Self.amsterdam)
    @State private var selected: Place?
    @State private var dropMode = false

    static let amsterdam = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 52.3676, longitude: 4.9041),
        span: MKCoordinateSpan(latitudeDelta: 0.055, longitudeDelta: 0.055)
    )

    var body: some View {
        ZStack(alignment: .top) {
            MapReader { proxy in
                Map(position: $position) {
                    ForEach(places) { place in
                        Annotation("", coordinate: place.coordinate, anchor: .bottom) {
                            PinMarker(selected: selected?.uuid == place.uuid)
                                .onTapGesture {
                                    selected = place
                                }
                        }
                    }
                    if let radiusCenter, let radiusKm {
                        MapCircle(center: radiusCenter, radius: radiusKm * 1000)
                            .foregroundStyle(Theme.accent.opacity(0.16))
                            .stroke(Theme.accent, lineWidth: 2)
                    }
                    if let coordinate = location.coordinate {
                        Annotation("You", coordinate: coordinate) {
                            Circle()
                                .fill(Color.blue)
                                .frame(width: 12, height: 12)
                                .overlay(Circle().stroke(Theme.white, lineWidth: 2))
                        }
                    }
                }
                .mapStyle(.standard)
                .mapControls {
                    MapCompass()
                }
                .onTapGesture { point in
                    if dropMode, let coordinate = proxy.convert(point, from: .local) {
                        dropMode = false
                        onDropPin?(coordinate)
                    } else {
                        selected = nil
                    }
                }
            }
            .padding(.bottom, 8)

            if showsChrome {
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Button {
                            onSearchTap?()
                        } label: {
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(Theme.gray)
                                Text(searchPlaceholder)
                                    .foregroundStyle(Theme.gray)
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("map-search")

                        Button {
                            location.request()
                            if let coordinate = location.coordinate {
                                position = .region(MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)))
                            }
                        } label: {
                            Image(systemName: "location.circle")
                                .font(.title2)
                                .foregroundStyle(Theme.black)
                                .padding(8)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }
                        .accessibilityLabel("Current location")
                    }

                    HStack {
                        Spacer()
                        VStack(spacing: 10) {
                            Color.clear.frame(height: 44)
                            Button {
                                onAdd?()
                            } label: {
                                Image(systemName: "plus")
                                    .font(.title2.weight(.bold))
                                    .foregroundStyle(Theme.white)
                                    .frame(width: 52, height: 52)
                                    .background(Theme.accent)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .shadow(color: Theme.accent.opacity(0.35), radius: 8, y: 3)
                            }
                            .accessibilityLabel("Add place")
                            .accessibilityIdentifier("add-place")

                            Button {
                                dropMode.toggle()
                            } label: {
                                Text(dropMode ? "Tap map" : "Drop pin")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(dropMode ? Theme.white : Theme.black)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(dropMode ? Theme.accent : Theme.white)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }

            if let selected {
                VStack {
                    Spacer()
                    peek(selected)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 18)
                }
            }
        }
        .onAppear {
            fitPlaces()
        }
        .onChange(of: places.map(\.uuid)) { _, _ in
            fitPlaces()
        }
    }

    private func peek(_ place: Place) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if let photo = place.media.first {
                    AttachmentThumb(attachment: photo)
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Theme.fill)
                        .frame(width: 72, height: 72)
                        .overlay(PinMarker())
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(place.displayName)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.black)
                    Text(place.addressLine)
                        .foregroundStyle(Theme.black)
                    Text(peekSubtitle(place))
                        .font(.subheadline)
                        .foregroundStyle(Theme.gray)
                }
                Spacer()
            }
            Button {
                onOpen(place)
            } label: {
                Text("Open place")
                    .font(.headline)
                    .foregroundStyle(Theme.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .accessibilityIdentifier("open-place")
        }
        .padding(16)
        .background(Theme.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.12), radius: 16, y: 4)
    }

    private func peekSubtitle(_ place: Place) -> String {
        var parts = [place.city]
        if let contact = place.contactNames.first {
            parts.append("Contact \(contact)")
        }
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func fitPlaces() {
        if let radiusCenter, let radiusKm {
            let delta = max(0.02, radiusKm / 80)
            position = .region(MKCoordinateRegion(center: radiusCenter, span: MKCoordinateSpan(latitudeDelta: delta, longitudeDelta: delta)))
            return
        }
        guard let first = places.first else {
            position = .region(Self.amsterdam)
            return
        }
        if places.count == 1 {
            position = .region(MKCoordinateRegion(center: first.coordinate, span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)))
            return
        }
        position = .region(Self.amsterdam)
    }
}
