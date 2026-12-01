import SwiftUI

struct ComputerEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var computer: Computer
    let onSave: (Computer) -> Void
    var onDelete: ((Computer) -> Void)? = nil
    @State private var password = ""
    @State private var tunnelPassword = ""
    @State private var confirmDelete = false
    @State private var showKeys = false

    private var existing: Bool { onDelete != nil }

    private var navigationTitle: Text {
        let name = computer.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return Text(verbatim: name) }
        return existing ? Text("Edit Computer") : Text("Add Computer")
    }

    var body: some View {
        Form {
            Section {
                field("Name", "Optional", $computer.name)
                field("Address", "Host name or IP Address", $computer.address, technical: true)
            }
            Section("Authentication") {
                field("Username", "Ask Every Time", $computer.username, technical: true)
                LabeledContent("Password") {
                    SecureField("Ask Every Time", text: $password).multilineTextAlignment(.trailing)
                        .accessibilityLabel("Password")
                }
            }
            Section("Security") {
                Toggle("Require Face ID or Touch ID", isOn: $computer.protectPassword)
                Toggle("Keep Out of Backups", isOn: $computer.excludeFromBackups)
            }
            Section("Displays") {
                Picker("Display Sizing", selection: $computer.displaySizing) {
                    ForEach(DisplaySizing.allCases) { sizing in
                        Text(sizing.rawValue).tag(sizing)
                    }
                }
                if computer.displaySizing == .resizeToFit {
                    Toggle("Retina", isOn: $computer.retina)
                    Toggle("Secondary Display", isOn: $computer.secondDisplay)
                }
                options("Quality", $computer.quality, ["Adaptive", "Full"])
            }
            Section("Connection") {
                options("Mode", $computer.mode, ["Automatic", "High Performance", "Standard"])
                    .disabled(computer.tunnel)
                field("Port", "5900", $computer.port, numeric: true)
                Toggle("View Only", isOn: $computer.viewOnly)
            }
            Section("SSH Tunnel") {
                Toggle("Use SSH Tunnel", isOn: $computer.tunnel)
                if computer.tunnel {
                    field("Server", "Same as Address", $computer.tunnelHost, technical: true)
                    field("Port", "22", $computer.tunnelPort, numeric: true)
                    field("Username", "Same as Authentication", $computer.tunnelUsername, technical: true)
                    LabeledContent("Password") {
                        SecureField("Ask Every Time", text: $tunnelPassword).multilineTextAlignment(.trailing)
                            .accessibilityLabel("SSH Password")
                    }
                    options("SSH Key", $computer.tunnelKey, ["None", "Demo Key"])
                    Button("Manage SSH Keys") { showKeys = true }
                }
            }
            Section("Audio and Clipboard") {
                Toggle("Play Sound", isOn: $computer.sound)
                Toggle("Share Clipboard", isOn: $computer.clipboard)
            }
            if existing {
                Section { Button("Delete Computer", role: .destructive) { confirmDelete = true } }
            }
        }
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if existing {
                ToolbarItem(placement: .cancellationAction) { Button(role: .cancel) { dismiss() } }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) {
                    computer.address = computer.address.trimmingCharacters(in: .whitespacesAndNewlines)
                    computer.name = computer.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    onSave(computer)
                    if existing { dismiss() }
                }
                .accessibilityLabel(existing ? "Save" : "Add")
                .disabled(computer.address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .confirmationDialog("Delete this computer?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete Computer", role: .destructive) { onDelete?(computer); dismiss() }
        }
        .sheet(isPresented: $showKeys) {
            MockSheet("SSH Keys") { SSHKeysView() }
        }
    }

    private func field(_ title: String, _ placeholder: String, _ text: Binding<String>, technical: Bool = false, numeric: Bool = false) -> some View {
        LabeledContent(title) {
            TextField(placeholder, text: text)
                .keyboardType(numeric ? .numberPad : technical ? .URL : .default)
                .textInputAutocapitalization(technical || numeric ? .never : .sentences)
                .autocorrectionDisabled(technical || numeric)
                .multilineTextAlignment(.trailing)
                .accessibilityLabel(title)
        }
    }
}

func options(_ title: String, _ selection: Binding<String>, _ choices: [String]) -> some View {
    Picker(title, selection: selection) {
        ForEach(choices, id: \.self) { Text($0).tag($0) }
    }
}
