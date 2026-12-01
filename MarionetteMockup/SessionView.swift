import SwiftUI
import UIKit

/// Values that affect session appearance, not live focus or presented controllers.
struct SessionAppearanceState: Equatable {
    var panel: InputPanel?
    var lastPanel: InputPanel?
    var isImmersive = false
    var trackpadMode = false
    var zoom = DemoZoom.fit
    var muted = false
    var curtain = false
    var quality = "Adaptive"
    var secondaryDisplay = false
}

@MainActor
struct SessionView: View {
    let computer: Computer
    let defaultPanel: InputPanel
    let toolbarTools: [SessionTool]
    private let appearanceState: Binding<SessionAppearanceState>?
    private let onClose: (() -> Void)?
    @State private var localAppearance: SessionAppearanceState

    init(
        computer: Computer,
        defaultPanel: InputPanel,
        toolbarTools: [SessionTool] = SessionTool.allCases,
        appearanceState: Binding<SessionAppearanceState>? = nil,
        onClose: (() -> Void)? = nil
    ) {
        self.computer = computer
        self.toolbarTools = toolbarTools
        self.defaultPanel = defaultPanel
        self.appearanceState = appearanceState
        self.onClose = onClose
        _localAppearance = State(initialValue: SessionAppearanceState(quality: computer.quality))
    }

    var body: some View {
        let isRendering = appearanceState != nil && onClose == nil
        let surface = SessionSurface(computer: computer, defaultPanel: defaultPanel, toolbarTools: toolbarTools,
                                     appearance: appearanceState ?? $localAppearance,
                                     isRendering: isRendering, onClose: onClose)
        if isRendering {
            surface // The windowless renderer supplies the source window's fold.
        } else {
            surface.readingLaptopFold()
        }
    }
}

@MainActor
private struct SessionSurface: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.laptopFoldY) private var laptopFoldY
    let computer: Computer
    let defaultPanel: InputPanel
    let toolbarTools: [SessionTool]
    @Binding var appearance: SessionAppearanceState
    var isInteractivePreview: Bool { onClose != nil }
    let isRendering: Bool
    let onClose: (() -> Void)?

    @State private var keyboardFocus = DemoKeyboardFocus()
    @State private var deckMotion = CGSize.zero
    @State private var showFiles = false
    @State private var toast: String?

    init(computer: Computer, defaultPanel: InputPanel, toolbarTools: [SessionTool],
         appearance: Binding<SessionAppearanceState>, isRendering: Bool, onClose: (() -> Void)?) {
        self.computer = computer
        self.defaultPanel = defaultPanel
        self.toolbarTools = toolbarTools
        _appearance = appearance
        self.isRendering = isRendering
        self.onClose = onClose
    }

    private var highPerformance: Bool { computer.mode != "Standard" && !computer.tunnel }
    private var offersSecondDisplay: Bool { computer.displaySizing == .resizeToFit && computer.secondDisplay }
    private var showsKeyboard: Bool { appearance.panel == .systemKeyboard }
    private var showsDeck: Bool { appearance.panel != nil && !showsKeyboard }
    private var animation: Animation? { reduceMotion ? nil : .smooth(duration: 0.25) }
    private var showsToolbar: Bool { !appearance.isImmersive }
    private var usesEditorToolbar: Bool { UIDevice.current.userInterfaceIdiom == .pad && sizeClass == .regular }

    var body: some View {
        if isInteractivePreview || isRendering {
            sessionNavigation
                .environment(\.colorScheme, .dark)
                .sheet(isPresented: $showFiles) { FilesSheet() }
                .onDisappear { keyboardFocus.release() }
        } else {
            sessionNavigation
                .preferredColorScheme(.dark)
                .statusBarHidden(!showsToolbar)
                .persistentSystemOverlays(showsToolbar ? .automatic : .hidden)
                .sheet(isPresented: $showFiles) { FilesSheet() }
                .onDisappear { keyboardFocus.release() }
        }
    }

    private var sessionNavigation: some View {
        NavigationStack {
            stage
                .toolbarRole(usesEditorToolbar ? .editor : .automatic)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { disconnectButton }
                    immersiveToolbarItem
                    ForEach(toolbarTools) { tool in
                        ToolbarItem(placement: usesEditorToolbar ? .secondaryAction : .topBarTrailing) {
                            control(for: tool)
                        }
                    }
                }
        }
    }

    @ToolbarContentBuilder
    private var immersiveToolbarItem: some CustomizableToolbarContent {
        let item = ToolbarItem(id: "immersive", placement: .primaryAction) { enterImmersiveButton }
            .customizationBehavior(.disabled)

        if #available(iOS 27.0, *) {
            item.visibilityPriority(.high)
        } else {
            item
        }
    }

    @ViewBuilder
    private func control(for tool: SessionTool) -> some View {
        switch tool {
        case .touchMode: touchModeButton
        case .input: inputMenu
        case .paste: pasteButton
        case .actualSize: actualSizeButton
        case .scaleToFit: scaleToFitButton
        case .display: displayMenu
        case .quality: qualityMenu
        case .curtain: curtainButton
        case .shortcuts: shortcutsMenu
        case .files: filesButton
        case .sound: soundButton
        }
    }

    @ViewBuilder
    private var stage: some View {
        if #available(iOS 27.2, *) {
            sessionContent.toolbarTitleAlignment(.leading)
        } else {
            sessionContent
        }
    }

    private var sessionContent: some View {
        let barTop = showsKeyboard ? laptopFoldY : nil
        let barHeight: CGFloat = 48
        let barPadding: CGFloat = 4
        let barDrop: CGFloat = 8
        let inlineBarHeight = showsKeyboard && barTop == nil ? barHeight + 2 * barPadding : 0
        // The desktop respects the docked keyboard's safe area in every posture.
        // Only an inline bar takes additional space out of the desktop.
        return GeometryReader { proxy in
            sessionLayout(proxy)
        }
        .padding(.bottom, inlineBarHeight)
        .overlay {
            if showsKeyboard {
                GeometryReader { viewport in
                    let foldInset = barTop.map { max(0, $0 - viewport.frame(in: .global).minY) }
                    DemoKeyboardBar {
                        if !showsToolbar {
                            showToolbarButton(inKeysBar: true)
                                .buttonStyle(.plain)
                                .padding(.trailing, 4)
                        }
                    }
                        .frame(height: barHeight)
                        .padding(.horizontal, 6)
                        .padding(.top, foldInset.map { $0 + barDrop } ?? 0)
                        .padding(.bottom, foldInset == nil ? max(0, barPadding - barDrop) : 0)
                        .frame(maxWidth: .infinity, maxHeight: .infinity,
                               alignment: foldInset == nil ? .bottom : .top)
                }
                // Only the bar can cross the keyboard boundary in laptop mode.
                .ignoresSafeArea(barTop == nil ? [] : .keyboard, edges: .bottom)
                .transition(.opacity)
            }
        }
        .animation(animation, value: showsKeyboard)
        .background {
            if !isRendering {
                DemoSystemKeyboard(requested: showsKeyboard && !showFiles, focus: keyboardFocus)
                    .accessibilityHidden(true)
            }
        }
        .background { Color.black.ignoresSafeArea() }
        .navigationTitle(computer.title)
        .navigationSubtitle("Simulated Session")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarVisibility(showsToolbar ? .visible : .hidden, for: .navigationBar)
    }

    private func sessionLayout(_ proxy: GeometryProxy) -> some View {
        let deckHeight = min(380, max(270, proxy.size.height * 0.48), max(100, proxy.size.height - 68))
        let obstruction = showsDeck ? deckHeight : 0
        let pictureObstruction = obstruction > 0 ? obstruction + proxy.safeAreaInsets.bottom : 0

        return ZStack(alignment: .bottom) {
            SessionDesktopStage(
                wallpaper: appearance.secondaryDisplay ? .dusk : (computer.wallpaper ?? .coast),
                sizing: appearance.secondaryDisplay ? .original : computer.displaySizing,
                isTrackpad: appearance.trackpadMode,
                obstruction: pictureObstruction,
                deckMotion: deckMotion,
                zoom: $appearance.zoom
            )
            .ignoresSafeArea(.container, edges: showsKeyboard ? [] : .all)

            if showsDeck, let panel = appearance.panel {
                DemoInputDeck(panel: panel) { delta in
                    deckMotion.width += delta.width
                    deckMotion.height += delta.height
                } onSwitch: {
                    selectPanel(panel == .trackpad ? .macKeyboard : .trackpad)
                }
                .frame(height: deckHeight)
                .transition(.move(edge: .bottom))
            }

            if let toast {
                Text(toast)
                    .font(.footnote.weight(.medium))
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.bottom, obstruction + 12)
                    .allowsHitTesting(false)
                    .task(id: toast) {
                        try? await Task.sleep(for: .seconds(2))
                        if !Task.isCancelled { self.toast = nil }
                    }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if !showsToolbar && !showsKeyboard {
                showToolbarButton(inKeysBar: false)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                    .padding(16)
                    .transition(.opacity)
            }
        }
        .animation(animation, value: appearance.panel)
    }

    private var disconnectButton: some View {
        Button(role: .cancel, action: closeSession)
            .accessibilityLabel(isInteractivePreview ? "Close Preview" : "Disconnect")
    }

    private func closeSession() {
        keyboardFocus.close()
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private var enterImmersiveButton: some View {
        Button("Enter Immersive Mode", systemImage: "arrow.up.left.and.arrow.down.right") {
            withAnimation(animation) {
                toast = nil
                appearance.isImmersive = true
            }
        }
        .labelStyle(.iconOnly)
    }

    @ViewBuilder
    private func showToolbarButton(inKeysBar: Bool) -> some View {
        let button = Button {
            withAnimation(animation) { appearance.isImmersive = false }
        } label: {
            Label("Show Toolbar", systemImage: "rectangle.topthird.inset.filled")
                .labelStyle(.iconOnly)
                .frame(minWidth: inKeysBar ? 44 : nil, minHeight: inKeysBar ? 44 : nil)
                .contentShape(Rectangle())
        }

        if isInteractivePreview {
            button.contextMenu {
                Button("Close Preview", systemImage: "xmark", action: closeSession)
            }
        } else {
            button
        }
    }

    private var touchModeButton: some View {
        Button("Touch Mode", systemImage: appearance.trackpadMode ? "cursorarrow.motionlines" : "hand.tap") {
            appearance.trackpadMode.toggle()
        }
        .labelStyle(.iconOnly)
        .accessibilityValue(appearance.trackpadMode ? "Trackpad" : "Direct Input")
    }

    private var inputMenu: some View {
        Menu {
            Picker("On-Screen Input", selection: Binding(get: { appearance.panel }, set: selectPanel)) {
                ForEach(InputPanel.allCases) { option in
                    Label(option.rawValue, systemImage: option.icon).tag(Optional(option))
                }
                Label("Hide Input", systemImage: "keyboard.chevron.compact.down").tag(nil as InputPanel?)
            }
        } label: {
            Label("On-Screen Input", systemImage: (appearance.panel ?? appearance.lastPanel ?? defaultPanel).icon)
        } primaryAction: {
            selectPanel(appearance.panel == nil ? (appearance.lastPanel ?? defaultPanel) : nil)
        }
        .labelStyle(.iconOnly)
        .symbolVariant(appearance.panel == nil ? .none : .fill)
        .tint(appearance.panel == nil ? nil : Color.accentColor)
        .accessibilityAddTraits(appearance.panel == nil ? [] : .isSelected)
        .accessibilityValue(appearance.panel?.rawValue ?? "Hidden")
        .accessibilityHint("Tap to toggle input. Touch and hold to choose the input type.")
        .disabled(computer.viewOnly)
    }

    private var actualSizeButton: some View {
        Button("Actual Size", systemImage: "1.magnifyingglass") {
            withAnimation(animation) { appearance.zoom = .actual }
        }
        .labelStyle(.iconOnly)
        .disabled(appearance.zoom == .actual)
    }

    private var scaleToFitButton: some View {
        Button("Scale to Fit", systemImage: "arrow.up.left.and.down.right.magnifyingglass") {
            withAnimation(animation) { appearance.zoom = .fit }
        }
        .labelStyle(.iconOnly)
        .disabled(appearance.zoom == .fit)
    }

    private var filesButton: some View {
        Button("Files…", systemImage: "folder") {
            if showsKeyboard { selectPanel(nil) }
            showFiles = true
        }
        .labelStyle(.iconOnly)
    }

    private var pasteButton: some View {
        Button("Paste", systemImage: "document.on.clipboard") { toast = "Paste is simulated" }
            .labelStyle(.iconOnly)
            .disabled(computer.viewOnly)
    }

    private var displayMenu: some View {
        Menu("Display", systemImage: "display.2") {
            Picker("Display", selection: $appearance.secondaryDisplay) {
                Label("Main Display", systemImage: "display").tag(false)
                Label("Secondary Display", systemImage: "display").tag(true)
            }
        }
        .labelStyle(.iconOnly)
        .disabled(!offersSecondDisplay)
    }

    private var qualityMenu: some View {
        Menu("Quality", systemImage: "dial.medium") {
            Picker("Quality", selection: $appearance.quality) {
                Text("Adaptive Quality").tag("Adaptive")
                Text("Full Quality").tag("Full")
            }
        }
        .labelStyle(.iconOnly)
        .disabled(highPerformance)
    }

    private var curtainButton: some View {
        Button(appearance.curtain ? "Turn Off Curtain Mode" : "Turn On Curtain Mode", systemImage: "lock.display") {
            appearance.curtain.toggle()
        }
        .labelStyle(.iconOnly)
        .disabled(highPerformance)
    }

    private var shortcutsMenu: some View {
        Menu("Keyboard Shortcuts", systemImage: "command") {
            Button("Copy  ⌘C") { toast = "Copy is simulated" }
            Button("Paste  ⌘V") { toast = "Paste is simulated" }
            Button("Spotlight  ⌘Space") { toast = "Spotlight is simulated" }
        }
        .labelStyle(.iconOnly)
        .disabled(computer.viewOnly)
    }

    private var soundButton: some View {
        Button(appearance.muted ? "Unmute Sound" : "Mute Sound", systemImage: appearance.muted ? "speaker.slash" : "speaker.wave.2") {
            appearance.muted.toggle()
        }
        .labelStyle(.iconOnly)
        .disabled(!highPerformance || !computer.sound)
    }

    private func selectPanel(_ choice: InputPanel?) {
        if let choice { appearance.lastPanel = choice }
        appearance.panel = choice
    }

}

#Preview("Use Original") {
    SessionView(computer: SampleData.saved[0], defaultPanel: .systemKeyboard)
}

#Preview("Resize to Fit") {
    SessionView(computer: SampleData.saved[1], defaultPanel: .systemKeyboard)
}

private struct FilesSheet: View {
    var body: some View {
        MockSheet("Files") {
            List {
                Section {
                    ForEach(["Desktop", "Documents", "Downloads", "Pictures"], id: \.self) { name in
                        NavigationLink(value: name) { Label(name, systemImage: "folder.fill") }
                    }
                } footer: {
                    Text("Sample folders only. No files are read or transferred.")
                }
            }
            .navigationDestination(for: String.self) { name in
                List {
                    Label(name == "Pictures" ? "Wallpaper.png" : "Example.txt", systemImage: "doc")
                    Label("Read Me.pdf", systemImage: "doc")
                }
                .navigationTitle(name)
            }
        }
    }
}
