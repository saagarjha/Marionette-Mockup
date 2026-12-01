import SwiftUI

struct AddComputerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showsManualEntry = false
    @State private var showsScreenSharingHelp = false
    let nearby: [Computer]
    let onAdd: (Computer) -> Void

    var body: some View {
        NavigationStack {
            List {
                Section("Nearby Computers") {
                    if nearby.isEmpty {
                        Text("No nearby computers found")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(nearby) { computer in
                            NavigationLink {
                                ComputerEditor(computer: computer, onSave: onAdd)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(computer.title)
                                    Text(computer.address)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section {
                    Button("Add Other…") { showsManualEntry = true }
                }
            }
            .navigationDestination(isPresented: $showsManualEntry) {
                ComputerEditor(computer: Computer(), onSave: onAdd)
            }
            .navigationDestination(isPresented: $showsScreenSharingHelp) {
                ScreenSharingHelpView()
            }
            .navigationTitle("Add Computer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Screen Sharing Help", systemImage: "questionmark.circle") {
                        showsScreenSharingHelp = true
                    }
                    .labelStyle(.iconOnly)
                }
            }
        }
    }
}

#Preview("Nearby Computers") {
    AddComputerSheet(nearby: SampleData.nearby, onAdd: { _ in })
}
