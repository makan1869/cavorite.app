import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var lock: LockController
    @EnvironmentObject private var cloud: CloudStatus

    var body: some View {
        NavigationStack {
            List {
                Section("LOCK") {
                    Toggle("Face ID", isOn: $lock.faceIDEnabled)
                        .tint(Theme.accent)
                    HStack {
                        Text("Lock when leaving")
                        Spacer()
                        Text(lock.lockWhenLeaving ? "On" : "Off")
                            .foregroundStyle(Theme.gray)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { lock.lockWhenLeaving.toggle() }
                }
                Section("ICLOUD") {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(cloud.accountLabel)
                            .foregroundStyle(Theme.accent)
                    }
                    HStack {
                        Text("Private database")
                        Spacer()
                        Text(cloud.privateDatabaseOn ? "On" : "Off")
                            .foregroundStyle(Theme.gray)
                    }
                    HStack {
                        Text("Last sync")
                        Spacer()
                        Text(cloud.lastSync)
                            .foregroundStyle(Theme.gray)
                    }
                }
                Section("STORAGE") {
                    HStack {
                        Text("On this iPhone")
                        Spacer()
                        Text("Available offline")
                            .foregroundStyle(Theme.gray)
                    }
                    HStack {
                        Text("Account")
                        Spacer()
                        Text("None required")
                            .foregroundStyle(Theme.gray)
                    }
                }
                Section {
                    Text("Places stay in the local database and sync through your private iCloud. Face ID locks the app. Cavorite does not draw routes.")
                        .font(.footnote)
                        .foregroundStyle(Theme.gray)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.white)
            .navigationTitle("Settings")
            .task { await cloud.refresh() }
        }
    }
}
