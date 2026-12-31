import CoreLocation
import PhotosUI
import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ComposerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var location: LocationProvider

    var existing: Place?
    var latitude: Double
    var longitude: Double
    var sourceKind: String

    @State private var houseName = ""
    @State private var street = ""
    @State private var houseNumber = ""
    @State private var addendum = ""
    @State private var postalCode = ""
    @State private var city = ""
    @State private var country = ""
    @State private var noteTitle = ""
    @State private var noteBody = ""
    @State private var tagText = ""
    @State private var tags: [String] = []
    @State private var contactNames: [String] = [""]
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var pendingPhotos: [Data] = []
    @State private var pendingFiles: [(String, Data)] = []
    @State private var existingMedia: [Attachment] = []
    @State private var existingFiles: [Attachment] = []
    @State private var showFileImporter = false
    @State private var coordinateQuery = ""
    @State private var placeQuery = ""
    @State private var lat: Double = 0
    @State private var lon: Double = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Saved from")
                                .font(.caption)
                                .foregroundStyle(Theme.gray)
                            Text(sourceLabel)
                                .foregroundStyle(Theme.black)
                        }
                        Spacer()
                        Text(String(format: "%.4f, %.4f", lat, lon))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Theme.accent.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    TextField("Place name or Maps link", text: $placeQuery)
                    Button("Look up place") {
                        Task { await lookupPlace() }
                    }
                    .foregroundStyle(Theme.accent)
                    TextField("Coordinates", text: $coordinateQuery)
                    Button("Use coordinates") {
                        applyCoordinates()
                    }
                    .foregroundStyle(Theme.accent)
                    Button("Use current location") {
                        location.request()
                        if let coordinate = location.coordinate {
                            lat = coordinate.latitude
                            lon = coordinate.longitude
                            Task { await fillAddress() }
                        }
                    }
                    .foregroundStyle(Theme.accent)
                }

                Section("ADDRESS") {
                    TextField("House name", text: $houseName)
                    TextField("Street", text: $street)
                    TextField("Number", text: $houseNumber)
                    TextField("Addendum", text: $addendum)
                    TextField("Postal code", text: $postalCode)
                    TextField("City", text: $city)
                    TextField("Country", text: $country)
                }

                Section("NOTE") {
                    TextField("Title", text: $noteTitle)
                    TextField("Note", text: $noteBody, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("TAGS") {
                    HStack {
                        ForEach(tags, id: \.self) { tag in
                            TagChip(text: tag, emphasized: tag == "pizza")
                        }
                    }
                    HStack {
                        TextField("Add tag", text: $tagText)
                        Button("+") { addTag() }
                            .foregroundStyle(Theme.accent)
                    }
                }

                Section("ATTACHMENTS") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(existingMedia) { item in
                                AttachmentThumb(attachment: item)
                            }
                            ForEach(Array(pendingPhotos.enumerated()), id: \.offset) { _, data in
                                if let image = UIImage(data: data) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 72, height: 72)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                            PhotosPicker(selection: $photoItems, maxSelectionCount: 8, matching: .any(of: [.images, .videos])) {
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 1, dash: [4]))
                                    .frame(width: 72, height: 72)
                                    .overlay(Image(systemName: "plus").foregroundStyle(Theme.accent))
                            }
                        }
                    }
                }

                Section("FILES") {
                    ForEach(existingFiles) { file in
                        HStack {
                            Text(file.filename)
                            Spacer()
                            Text(file.sizeLabel).foregroundStyle(Theme.gray)
                        }
                    }
                    ForEach(Array(pendingFiles.enumerated()), id: \.offset) { _, file in
                        HStack {
                            Text(file.0)
                            Spacer()
                            Text(ByteCountFormatter.string(fromByteCount: Int64(file.1.count), countStyle: .file))
                                .foregroundStyle(Theme.gray)
                        }
                    }
                    Button("Add file") { showFileImporter = true }
                        .foregroundStyle(Theme.accent)
                }

                Section("CONTACTS") {
                    ForEach(contactNames.indices, id: \.self) { index in
                        TextField("Contact name", text: $contactNames[index])
                    }
                    Button("Add contact") { contactNames.append("") }
                        .foregroundStyle(Theme.accent)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.white)
            .navigationTitle(existing == nil ? "New place" : "Edit place")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.accent)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .foregroundStyle(Theme.accent)
                        .accessibilityIdentifier("save-place")
                }
            }
            .onAppear(perform: load)
            .onChange(of: photoItems) { _, items in
                Task { await loadPhotos(items) }
            }
            .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
                if case .success(let urls) = result {
                    for url in urls {
                        let accessed = url.startAccessingSecurityScopedResource()
                        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                        if let data = try? Data(contentsOf: url) {
                            pendingFiles.append((url.lastPathComponent, data))
                        }
                    }
                }
            }
        }
    }

    private var sourceLabel: String {
        switch sourceKind {
        case "location": return "Current location"
        case "search": return "Place search"
        case "coordinates": return "Coordinates"
        case "share": return "Maps share"
        default: return "Dropped pin"
        }
    }

    private func load() {
        lat = existing?.latitude ?? latitude
        lon = existing?.longitude ?? longitude
        coordinateQuery = String(format: "%.4f, %.4f", lat, lon)
        guard let existing else {
            if sourceKind == "location" {
                location.request()
            }
            Task { await fillAddress() }
            return
        }
        houseName = existing.houseName
        street = existing.street
        houseNumber = existing.houseNumber
        addendum = existing.addendum
        postalCode = existing.postalCode
        city = existing.city
        country = existing.country
        tags = existing.tagNames
        contactNames = existing.contactNames.isEmpty ? [""] : existing.contactNames
        existingMedia = existing.media
        existingFiles = existing.files
        if let note = existing.notes?.first {
            noteTitle = note.title
            noteBody = note.body
        }
    }

    private func addTag() {
        let value = tagText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !value.isEmpty, !tags.contains(value) else { return }
        tags.append(value)
        tagText = ""
    }

    private func applyCoordinates() {
        if let coordinate = PlaceGeocoder.parseCoordinates(coordinateQuery) {
            lat = coordinate.latitude
            lon = coordinate.longitude
            Task { await fillAddress() }
        }
    }

    private func lookupPlace() async {
        let resolved = await LinkResolver.resolve(placeQuery)
        if let coordinate = resolved.coordinate {
            lat = coordinate.latitude
            lon = coordinate.longitude
            if houseName.isEmpty { houseName = resolved.name ?? "" }
            await fillAddress()
        }
    }

    private func fillAddress() async {
        let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
        guard let placemark = await PlaceGeocoder.reverseGeocode(coordinate) else { return }
        if street.isEmpty { street = placemark.thoroughfare ?? "" }
        if houseNumber.isEmpty { houseNumber = placemark.subThoroughfare ?? "" }
        if postalCode.isEmpty { postalCode = placemark.postalCode ?? "" }
        if city.isEmpty { city = placemark.locality ?? "" }
        if country.isEmpty { country = placemark.country ?? "" }
        if houseName.isEmpty { houseName = placemark.name ?? "" }
    }

    private func loadPhotos(_ items: [PhotosPickerItem]) async {
        var loaded: [Data] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) {
                loaded.append(data)
            }
        }
        pendingPhotos = loaded
    }

    private func save() {
        let place = existing ?? Place(latitude: lat, longitude: lon, sourceKind: sourceKind)
        place.latitude = lat
        place.longitude = lon
        place.houseName = houseName
        place.street = street
        place.houseNumber = houseNumber
        place.addendum = addendum
        place.postalCode = postalCode
        place.city = city
        place.country = country
        place.sourceKind = sourceKind
        TagStore.setTags(tags, on: place, in: modelContext)

        let names = contactNames.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        for contact in place.contacts ?? [] {
            modelContext.delete(contact)
        }
        place.contacts = names.map { ContactLink(name: $0) }

        if let note = place.notes?.first {
            note.title = noteTitle
            note.body = noteBody
        } else if !noteTitle.isEmpty || !noteBody.isEmpty {
            let note = Note(title: noteTitle, body: noteBody)
            note.place = place
            place.notes = [note]
        }

        var attachments = place.attachments ?? []
        for (index, data) in pendingPhotos.enumerated() {
            let attachment = Attachment(kind: .photo, filename: "photo-\(index + 1).jpg", data: data)
            attachment.place = place
            attachments.append(attachment)
        }
        for file in pendingFiles {
            let attachment = Attachment(kind: .file, filename: file.0, data: file.1)
            attachment.place = place
            attachments.append(attachment)
        }
        place.attachments = attachments

        if existing == nil {
            modelContext.insert(place)
        }
        try? modelContext.save()
        dismiss()
    }
}
