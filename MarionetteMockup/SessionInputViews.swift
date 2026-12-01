import SwiftUI
import UIKit

@MainActor
final class DemoKeyboardFocus {
    fileprivate weak var receiver: DemoSystemKeyboard.Receiver?
    fileprivate private(set) var acceptsRequests = true

    func release() { receiver?.releaseFocus() }

    func close() {
        acceptsRequests = false
        release()
    }
}

/// Opens the native keyboard without storing or transmitting anything typed.
struct DemoSystemKeyboard: UIViewRepresentable {
    let requested: Bool
    let focus: DemoKeyboardFocus

    func makeUIView(context: Context) -> Receiver { Receiver(frame: .zero) }

    func updateUIView(_ view: Receiver, context: Context) {
        focus.receiver = view
        view.setRequested(requested && focus.acceptsRequests)
    }

    static func dismantleUIView(_ view: Receiver, coordinator: ()) {
        view.releaseFocus()
    }

    final class Receiver: UIView, UIKeyInput {
        private var requested = false

        override var canBecomeFirstResponder: Bool { true }
        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { false }
        var hasText: Bool { true }
        func insertText(_ text: String) {}
        func deleteBackward() {}

        var autocorrectionType: UITextAutocorrectionType = .no
        var autocapitalizationType: UITextAutocapitalizationType = .none
        var spellCheckingType: UITextSpellCheckingType = .no
        var keyboardType: UIKeyboardType = .asciiCapable
        var keyboardAppearance: UIKeyboardAppearance = .dark

        func releaseFocus() {
            requested = false
            if isFirstResponder { resignFirstResponder() }
        }

        func setRequested(_ value: Bool) {
            guard value != requested else { return }
            requested = value
            updateFocus()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            updateFocus()
        }

        private func updateFocus() {
            DispatchQueue.main.async { [weak self] in
                guard let self, self.window != nil else { return }
                if self.requested && !self.isFirstResponder {
                    self.becomeFirstResponder()
                } else if !self.requested && self.isFirstResponder {
                    self.resignFirstResponder()
                }
            }
        }

    }
}

struct DemoKeyboardBar<Trailing: View>: View {
    let trailing: Trailing

    init(@ViewBuilder trailing: () -> Trailing) {
        self.trailing = trailing()
    }

    @State private var modifiers: Set<String> = []

    var body: some View {
        HStack(spacing: 4) {
            ScrollView(.horizontal) {
                HStack(spacing: 5) {
                    ForEach(["⌃", "⌥", "⇧", "⌘"], id: \.self) { key in
                        cap(key, selected: modifiers.contains(key)) {
                            if !modifiers.insert(key).inserted { modifiers.remove(key) }
                        }
                    }
                    ForEach(["esc", "tab", "del", "←", "↓", "↑", "→"], id: \.self) { key in
                        cap(key) {}
                    }
                    ForEach(1...12, id: \.self) { key in cap("F\(key)") {} }
                    ForEach(["home", "end", "pg up", "pg dn", "ins"], id: \.self) { key in
                        cap(key, width: 54) {}
                    }
                }
                .padding(.horizontal, 7)
            }
            .scrollIndicators(.hidden)

            trailing
        }
        .frame(maxHeight: .infinity)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
    }

    private func cap(_ key: String, width: CGFloat = 40, selected: Bool = false, action: @escaping () -> Void) -> some View {
        DemoKeyCap(title: key, selected: selected, action: action)
            .frame(width: width, height: 34)
    }
}

struct DemoInputDeck: View {
    let panel: InputPanel
    let onMotion: (CGSize) -> Void
    let onSwitch: () -> Void

    @State private var modifiers: Set<String> = []
    @State private var lastTrackpadTranslation = CGSize.zero
    private let letters: [[String]] = [
        ["`"] + "1234567890".map { String($0) } + ["−", "=", "⌫"],
        ["tab"] + "QWERTYUIOP".map { String($0) } + ["[", "]", "\\"],
        ["caps"] + "ASDFGHJKL".map { String($0) } + [";", "’", "return"],
        ["⇧"] + "ZXCVBNM".map { String($0) } + [",", ".", "/", "⇧"]
    ]

    var body: some View {
        GeometryReader { proxy in
            let sideTrackpad = proxy.size.width > 570 && proxy.size.height < 300
            let bottomTrackpad = !sideTrackpad && proxy.size.height > 300
            ZStack(alignment: .bottomTrailing) {
                if panel == .trackpad {
                    trackpad
                } else if sideTrackpad {
                    HStack(spacing: 5) {
                        keyboard(functionRow: proxy.size.height >= 245)
                        trackpad.frame(width: min(176, proxy.size.width * 0.25))
                    }
                } else {
                    VStack(spacing: 5) {
                        keyboard(functionRow: proxy.size.height >= 245)
                            .padding(.trailing, bottomTrackpad ? 0 : 50)
                        if bottomTrackpad { trackpad.frame(height: 46) }
                    }
                }

                let other = panel == .trackpad ? InputPanel.macKeyboard : .trackpad
                Button(other.rawValue, systemImage: other.icon, action: onSwitch)
                    .labelStyle(.iconOnly)
                    .font(.callout.weight(.medium))
                    .buttonStyle(.plain)
                    .frame(width: 44, height: 34)
                    .background(Color(uiColor: .systemGray5), in: .rect(cornerRadius: 7))
                    .padding(5)
            }
        }
        .padding(6)
        .background {
            Color(uiColor: .secondarySystemBackground).ignoresSafeArea(.container, edges: [.horizontal, .bottom])
        }
    }

    private var trackpad: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color(uiColor: .tertiarySystemBackground))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.separator, lineWidth: 0.5) }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let delta = CGSize(width: value.translation.width - lastTrackpadTranslation.width,
                                           height: value.translation.height - lastTrackpadTranslation.height)
                        if delta != .zero { onMotion(delta) }
                        lastTrackpadTranslation = value.translation
                    }
                    .onEnded { _ in lastTrackpadTranslation = .zero }
            )
            .accessibilityLabel("Simulated trackpad")
    }

    private func keyboard(functionRow: Bool) -> some View {
        VStack(spacing: 4) {
            if functionRow { row(["esc"] + (1...12).map { "F\($0)" }) }
            ForEach(letters.indices, id: \.self) { index in row(letters[index]) }
            HStack(spacing: 4) {
                ForEach(["⌃", "⌥", "⌘"], id: \.self) { key in keyCap(key).frame(maxWidth: 44) }
                keyCap("space")
                ForEach(["⌘", "←", "↑", "↓", "→"], id: \.self) { key in keyCap(key).frame(maxWidth: 44) }
            }
        }
    }

    private func row(_ keys: [String]) -> some View {
        HStack(spacing: 4) {
            ForEach(keys.indices, id: \.self) { index in keyCap(keys[index]) }
        }
    }

    private func keyCap(_ key: String) -> some View {
        DemoKeyCap(title: key, selected: modifiers.contains(key)) {
            if ["⌃", "⌥", "⇧", "⌘", "caps"].contains(key) {
                if !modifiers.insert(key).inserted { modifiers.remove(key) }
            } else {
                modifiers.removeAll()
            }
        }
    }
}

private struct DemoKeyCap: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(selected ? Color.accentColor : Color(uiColor: .systemGray5), in: .rect(cornerRadius: 5))
        }
        .buttonStyle(.plain)
    }
}
