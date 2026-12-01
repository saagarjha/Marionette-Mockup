import SwiftUI
import UIKit

@MainActor
struct SettingsSheet: View {
    @Environment(\.laptopFoldY) private var laptopFoldY
    @Binding var preferences: MockPreferences
    @Binding var appearanceSession: SessionAppearanceState
    @Binding var appearanceSnapshot: AppearanceSnapshot?
    let reset: () -> Void
    @State private var appearanceWindow = AppearanceSessionWindow()
    @State private var previewViewport: AppearanceSnapshot.Viewport?

    var body: some View {
        MockSheet("Settings") {
            Form {
                Section {
                    NavigationLink {
                        inputSettings
                    } label: {
                        Label("Input", systemImage: "keyboard")
                    }
                    NavigationLink {
                        appearanceSettings
                    } label: {
                        Label("Appearance", systemImage: "paintbrush")
                    }
                    NavigationLink {
                        sharingSettings
                    } label: {
                        Label("Sharing", systemImage: "square.and.arrow.up")
                    }
                    NavigationLink {
                        SSHKeysView()
                    } label: {
                        Label("SSH Keys", systemImage: "key")
                    }
                }
                aboutSection
                mockupSection
            }
        }
    }

    private var inputSettings: some View {
        Form {
            Picker("Default Input", selection: $preferences.input) {
                ForEach(InputPanel.allCases) { Text($0.rawValue).tag($0) }
            }
            Toggle("Natural Scrolling", isOn: $preferences.naturalScrolling)
            VStack(alignment: .leading) {
                Text("Trackpad Speed").accessibilityHidden(true)
                Slider(value: $preferences.speed, in: 0.5...2.5, step: 0.25) {
                    Text("Trackpad Speed")
                } minimumValueLabel: {
                    Image(systemName: "tortoise")
                } maximumValueLabel: {
                    Image(systemName: "hare")
                }
            }
        }
        .navigationTitle("Input")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var appearanceSettings: some View {
        // Read the inputs in SwiftUI's body, not in a UIKit layout callback.
        // Editing a tool or a session option then invalidates this task directly.
        let key = previewViewport.map {
            AppearanceSnapshot.Key(viewport: $0, tools: preferences.toolbarTools,
                                   input: preferences.input, appearance: appearanceSession, laptopFoldY: laptopFoldY)
        }
        return Form {
            Section {
                options("Secondary Display Position", $preferences.displayEdge, ["Left", "Right", "Above", "Below"])
                NavigationLink("Toolbar") {
                    ToolbarSettingsView(tools: $preferences.toolbarTools)
                }
            } header: {
                AppearancePreview(snapshot: appearanceSnapshot?.image, onOpen: openAppearanceSession)
            }
        }
        .background {
            AppearanceWindowAnchor(presenter: appearanceWindow) { previewViewport = $0 }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .task(id: key) {
            guard let key, appearanceSnapshot?.key != key else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            if let fresh = AppearanceSnapshot.render(key) { appearanceSnapshot = fresh }
        }
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func openAppearanceSession() {
        appearanceWindow.open(
            computer: AppearancePreview.sampleComputer,
            defaultPanel: preferences.input,
            toolbarTools: preferences.toolbarTools,
            appearanceState: $appearanceSession
        )
    }

    private var sharingSettings: some View {
        Form {
            Section("Clipboard Sharing") {
                options("Clipboard Sharing", $preferences.clipboard, ["Never", "On Request", "Automatically"])
                    .pickerStyle(.inline)
                    .labelsHidden()
            }
        }
        .navigationTitle("Sharing")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Version", value: "1.0 (Mockup)")
            NavigationLink("Licences") {
                Form {
                    Section("Reference") {
                        Text("This prototype is based on Marionette by Turing Software. The original app is GPL-3.0-or-later. This project contains no original app source or dependencies.")
                    }
                }
                .navigationTitle("Licences")
            }
            NavigationLink("Support Us") { SupportView() }
        }
    }

    private var mockupSection: some View {
        Section {
            Toggle("Show Nearby Examples", isOn: $preferences.showNearby)
            Button("Reset Sample Computers", action: reset)
        } header: {
            Text("Mockup")
        } footer: {
            Text("Everything is sample data. Changes reset when the app relaunches.")
        }
    }
}

struct SSHKeysView: View {
    let knownHosts: [String]
    @State private var names: [String] = []
    @State private var action: KeyAction?
    @State private var name = ""

    init(knownHosts: [String] = []) {
        self.knownHosts = knownHosts
    }

    var body: some View {
        Group {
            if knownHosts.isEmpty && names.isEmpty {
                ContentUnavailableView("No SSH Keys or Known Hosts", systemImage: "key")
            } else {
                List {
                    Section("Known Hosts") {
                        if knownHosts.isEmpty {
                            Text("No known hosts").foregroundStyle(.secondary)
                        } else {
                            ForEach(knownHosts, id: \.self) { host in
                                Text(host)
                            }
                        }
                    }
                    Section("Keys") {
                        if names.isEmpty {
                            Text("No SSH keys").foregroundStyle(.secondary)
                        } else {
                            ForEach(names.indices, id: \.self) { index in
                                LabeledContent(names[index], value: "Sample key")
                            }
                            .onDelete { names.remove(atOffsets: $0) }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("SSH Keys")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Add Key", systemImage: "plus") {
                    Button("New Key", systemImage: "key") { begin(.create) }
                    Button("Import Existing Key", systemImage: "square.and.arrow.down") { begin(.importKey) }
                }
            }
        }
        .sheet(item: $action) { action in
            NavigationStack {
                Form {
                    TextField("Name", text: $name)
                    Text("This only adds a sample row. No key is generated or imported.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .navigationTitle(action.rawValue)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) { self.action = nil } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(role: .confirm) {
                            names.append(name.trimmingCharacters(in: .whitespacesAndNewlines))
                            self.action = nil
                        }
                        .accessibilityLabel("Add Key")
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func begin(_ action: KeyAction) {
        name = ""
        self.action = action
    }
}

private enum KeyAction: String, Identifiable {
    case create = "New Key"
    case importKey = "Import Existing Key"
    var id: Self { self }
}

struct ScreenSharingHelpView: View {
    var body: some View {
        List {
            Section("How to Turn On Screen Sharing") {
                Label("Open System Settings on your Mac.", systemImage: "gear")
                Label("Go to General → Sharing.", systemImage: "network")
                Label("Turn on Screen Sharing.", systemImage: "display")
            }
            Section {
                Label("You don’t need to do this to use the mockup.", systemImage: "info.circle")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Screen Sharing")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SupportView: View {
    @State private var acknowledged = false

    var body: some View {
        ContentUnavailableView {
            Label("Support Marionette", systemImage: "heart")
        } description: {
            Text("This is a preview. No purchase will be made.")
        } actions: {
            Button(acknowledged ? "Thank You!" : "Support Us") { acknowledged = true }
                .buttonStyle(.borderedProminent)
                .disabled(acknowledged)
        }
        .navigationTitle("Support Us")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MockSheet<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    @ViewBuilder let content: () -> Content

    init(_ title: String, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.content = content
    }

    var body: some View {
        NavigationStack {
            content()
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(role: .confirm) { dismiss() }
                            .accessibilityLabel("Done")
                    }
                }
        }
    }
}
