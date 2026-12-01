import SwiftUI

// Only optional session tools are listed here. Disconnect and Immersive Mode
// are always installed separately by SessionView.
enum SessionTool: String, CaseIterable, Identifiable {
    case touchMode, input, paste, actualSize, scaleToFit, display
    case quality, curtain, shortcuts, files, sound

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .touchMode: "Touch Mode"
        case .input: "On-Screen Input"
        case .paste: "Paste"
        case .actualSize: "Actual Size"
        case .scaleToFit: "Scale to Fit"
        case .display: "Display"
        case .quality: "Quality"
        case .curtain: "Curtain Mode"
        case .shortcuts: "Keyboard Shortcuts"
        case .files: "Files"
        case .sound: "Sound"
        }
    }

    var systemImage: String {
        switch self {
        case .touchMode: "hand.tap"
        case .input: "keyboard"
        case .paste: "document.on.clipboard"
        case .actualSize: "1.magnifyingglass"
        case .scaleToFit: "arrow.up.left.and.down.right.magnifyingglass"
        case .display: "display.2"
        case .quality: "dial.medium"
        case .curtain: "lock.display"
        case .shortcuts: "command"
        case .files: "folder"
        case .sound: "speaker.wave.2"
        }
    }
}

struct ToolbarSettingsView: View {
    @Binding var tools: [SessionTool]
    @State private var editMode: EditMode = .active

    private var availableTools: [SessionTool] {
        SessionTool.allCases.filter { !tools.contains($0) }
    }

    var body: some View {
        List {
            Section {
                if tools.isEmpty {
                    Text("No optional items").foregroundStyle(.secondary)
                }
                ForEach(tools) { tool in
                    Label(tool.title, systemImage: tool.systemImage)
                }
                .onMove { tools.move(fromOffsets: $0, toOffset: $1) }
                .onDelete { tools.remove(atOffsets: $0) }
            } header: {
                Text("Toolbar Items")
            } footer: {
                Text("Disconnect and Immersive Mode are always included.")
            }

            if !availableTools.isEmpty {
                Section("Available Items") {
                    ForEach(availableTools) { tool in
                        Button {
                            withAnimation { tools.append(tool) }
                        } label: {
                            HStack {
                                Label(tool.title, systemImage: tool.systemImage)
                                Spacer()
                                Image(systemName: "plus.circle")
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                }
            }

            Section {
                Button("Reset to Default") {
                    withAnimation { tools = SessionTool.allCases }
                }
                .disabled(tools == SessionTool.allCases)
            }
        }
        .listStyle(.insetGrouped)
        .environment(\.editMode, $editMode)
        .navigationTitle("Toolbar")
        .navigationBarTitleDisplayMode(.inline)
    }
}
