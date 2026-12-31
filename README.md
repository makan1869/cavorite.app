# Cavorite

Cavorite is a native iOS app for saving a place and finding it later. Search and tags are the main job. Directions stay in Google Maps or Apple Maps.

## What it does

- Save a place from the current location, a dropped pin, a place search, typed coordinates, or a Google/Apple Maps share.
- Store house name, street, number, addendum, postal code, city, and country.
- Attach notes, photos, video, audio, files, and contacts. A place can have more than one of each.
- Browse Tags, then List after selecting a tag, then Map of the same places.
- Search contact, house name, address, addendum, city, note text, and tags. Filter by place name or postcode and a radius.
- Search results open in List and can switch to Map.
- Keep data on device in SwiftData, with private iCloud sync and an optional Face ID lock.

## Open the project

```bash
xcodegen generate
open Cavorite.xcodeproj
```

The display name is Cavorite. The map is Apple Maps, and Apple attribution stays visible.

## Tasks

This repository uses [Backlog.md](https://github.com/MrLesk/Backlog.md).

```bash
npx backlog.md task list --plain
```

## Designs

Screen designs live in `docs/designs/`. The app icon is the orange faceted Cavorite mineral on black, stored at `Cavorite/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` and `docs/designs/cavorite-app-icon.png`.
