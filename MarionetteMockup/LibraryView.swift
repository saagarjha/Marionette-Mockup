import SwiftUI
import UIKit

@MainActor
struct LibraryView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var saved = SampleData.saved
    @State private var preferences = MockPreferences()
    @State private var appearanceSession = SessionAppearanceState()
    @State private var appearanceSnapshot: AppearanceSnapshot?
    @State private var sheet: LibrarySheet?
    @State private var session: Computer?
    @State private var pendingDeletion: Computer?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if saved.isEmpty {
                        ContentUnavailableView {
                            Label("No Computers", systemImage: "desktopcomputer")
                        } description: {
                            Text("Add a nearby computer or enter an address manually.")
                        } actions: {
                            Button("Add Computer") { sheet = .add }
                                .buttonStyle(.borderedProminent)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        grid(saved)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .navigationTitle("Computers")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gear") { sheet = .settings }
                        .labelStyle(.iconOnly)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Computer", systemImage: "plus") { sheet = .add }
                        .labelStyle(.iconOnly)
                }
            }
        }
        .sheet(item: $sheet) { item in
            switch item {
            case .add:
                AddComputerSheet(nearby: preferences.showNearby ? nearby : []) { computer in
                    save(computer)
                    sheet = nil
                }
            case .editor(let computer):
                NavigationStack {
                    ComputerEditor(computer: computer, onSave: save, onDelete: remove)
                }
            case .settings:
                SettingsSheet(
                    preferences: $preferences,
                    appearanceSession: $appearanceSession,
                    appearanceSnapshot: $appearanceSnapshot
                ) {
                    saved = SampleData.saved
                }
            }
        }
        .fullScreenCover(item: $session) { computer in
            SessionView(computer: computer, defaultPanel: preferences.input, toolbarTools: preferences.toolbarTools)
        }
    }

    private var nearby: [Computer] {
        let savedIDs = Set(saved.map(\.id))
        return SampleData.nearby.filter { !savedIDs.contains($0.id) }
    }

    private var columns: [GridItem] {
        if textSize.isAccessibilitySize, sizeClass != .regular {
            return [GridItem(.flexible(), alignment: .top)]
        }
        let minimum: CGFloat = sizeClass == .regular ? (textSize.isAccessibilitySize ? 320 : 220) : 158
        return [GridItem(.adaptive(minimum: minimum, maximum: 360), spacing: 16, alignment: .top)]
    }

    private func grid(_ computers: [Computer]) -> some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 20) {
            ForEach(computers) { computer in
                Button { session = computer } label: { ComputerCard(computer: computer) }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens a simulated session")
                    .contextMenu {
                        Button("Connect", systemImage: "play") { session = computer }
                        Button("Edit", systemImage: "pencil") { sheet = .editor(computer) }
                        Button("Duplicate", systemImage: "plus.square.on.square") {
                            var copy = computer
                            copy.id = UUID()
                            copy.name = computer.title + " Copy"
                            copy.lastSeen = nil
                            save(copy)
                        }
                        Divider()
                        Button("Delete", systemImage: "trash", role: .destructive) { pendingDeletion = computer }
                    }
                    .confirmationDialog("Delete “\(computer.title)”?", isPresented: Binding(
                        get: { pendingDeletion?.id == computer.id },
                        set: { if !$0 && pendingDeletion?.id == computer.id { pendingDeletion = nil } }
                    ), titleVisibility: .visible) {
                        Button("Delete Computer", role: .destructive) { remove(computer) }
                    }
            }
        }
    }

    private func save(_ computer: Computer) {
        if let index = saved.firstIndex(where: { $0.id == computer.id }) {
            saved[index] = computer
        } else {
            saved.append(computer)
        }
    }

    private func remove(_ computer: Computer) {
        pendingDeletion = nil
        saved.removeAll { $0.id == computer.id }
    }
}

#Preview("Computers") { LibraryView() }

private enum LibrarySheet: Identifiable {
    case add, editor(Computer), settings

    var id: String {
        switch self {
        case .add: "add"
        case .editor(let computer): computer.id.uuidString
        case .settings: "settings"
        }
    }
}

private struct ComputerCard: View {
    let computer: Computer

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Color.clear.aspectRatio(1.6, contentMode: .fit)
                .overlay {
                    if let wallpaper = computer.wallpaper {
                        DemoDesktop(wallpaper: wallpaper)
                    } else {
                        ZStack {
                            Rectangle().fill(.fill.tertiary)
                            Image(systemName: "desktopcomputer").font(.largeTitle).foregroundStyle(.secondary)
                        }
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if computer.online {
                        Circle().fill(.green).stroke(.background, lineWidth: 2)
                            .frame(width: 12, height: 12).padding(8)
                    }
                }
                .clipShape(.rect(cornerRadius: 12))
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.separator, lineWidth: 0.5) }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(computer.title).font(.headline)
                Text(computer.subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
