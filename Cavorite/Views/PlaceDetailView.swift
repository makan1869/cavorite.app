import MapKit
import SwiftUI

struct PlaceDetailView: View {
    @Bindable var place: Place
    @State private var showComposer = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Map(initialPosition: .region(MKCoordinateRegion(center: place.coordinate, span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)))) {
                    Annotation(place.displayName, coordinate: place.coordinate) {
                        PinMarker(selected: true)
                    }
                }
                .mapStyle(.standard)
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 0))

                VStack(alignment: .leading, spacing: 4) {
                    Text(place.displayName)
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(Theme.black)
                    Text(place.addressLine)
                        .font(.title3)
                        .foregroundStyle(Theme.black)
                    Text([place.cityLine, place.country].filter { !$0.isEmpty }.joined(separator: ", "))
                        .foregroundStyle(Theme.gray)
                }
                .padding(.horizontal, 20)

                section("ADDRESS") {
                    addressRow("House name", place.houseName)
                    addressRow("Street", place.street)
                    addressRow("Number", place.houseNumber)
                    addressRow("Addendum", place.addendum.isEmpty ? "None" : place.addendum, accent: !place.addendum.isEmpty)
                    addressRow("Postal code", place.postalCode)
                    addressRow("City", place.city)
                    addressRow("Country", place.country)
                }

                section("CONTACTS") {
                    if (place.contacts ?? []).isEmpty {
                        Text("No contacts")
                            .foregroundStyle(Theme.gray)
                            .padding(12)
                    } else {
                        ForEach(place.contacts ?? []) { contact in
                            HStack(spacing: 12) {
                                Text(contact.initial)
                                    .font(.headline)
                                    .foregroundStyle(Theme.accent)
                                    .frame(width: 28, height: 28)
                                    .background(Theme.accent.opacity(0.12))
                                    .clipShape(Circle())
                                Text(contact.name)
                                    .foregroundStyle(Theme.black)
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                        }
                    }
                }

                section("NOTES") {
                    if (place.notes ?? []).isEmpty {
                        Text("No notes")
                            .foregroundStyle(Theme.gray)
                            .padding(12)
                    } else {
                        ForEach(place.notes ?? []) { note in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(note.title.isEmpty ? "Note" : note.title)
                                    .font(.headline)
                                    .foregroundStyle(Theme.black)
                                Text(note.body)
                                    .foregroundStyle(Theme.gray)
                                Text(note.createdAt.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(Theme.grayLight)
                            }
                            .padding(12)
                        }
                    }
                }

                section("FILES") {
                    if place.files.isEmpty {
                        Text("No files")
                            .foregroundStyle(Theme.gray)
                            .padding(12)
                    } else {
                        ForEach(place.files) { file in
                            HStack {
                                Image(systemName: "doc")
                                    .foregroundStyle(Theme.gray)
                                Text(file.filename)
                                    .foregroundStyle(Theme.black)
                                Spacer()
                                Text(file.sizeLabel)
                                    .foregroundStyle(Theme.gray)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("ATTACHMENTS")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.gray)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(place.media) { item in
                                AttachmentThumb(attachment: item)
                            }
                        }
                    }
                    if place.media.isEmpty {
                        Text("No attachments")
                            .foregroundStyle(Theme.gray)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(Theme.white)
        .navigationTitle("Place")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { showComposer = true }
                    .foregroundStyle(Theme.accent)
            }
        }
        .sheet(isPresented: $showComposer) {
            ComposerView(existing: place, latitude: place.latitude, longitude: place.longitude, sourceKind: place.sourceKind)
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.gray)
            VStack(spacing: 0) {
                content()
            }
            .background(Theme.fill)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal, 20)
    }

    private func addressRow(_ label: String, _ value: String, accent: Bool = false) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(Theme.gray)
            Spacer()
            Text(value)
                .foregroundStyle(accent ? Theme.accent : Theme.black)
                .fontWeight(accent ? .semibold : .regular)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}

extension Note: Identifiable {
    public var id: UUID { uuid }
}

extension Attachment: Identifiable {
    public var id: UUID { uuid }
}

extension ContactLink: Identifiable {
    public var id: UUID { uuid }
}
