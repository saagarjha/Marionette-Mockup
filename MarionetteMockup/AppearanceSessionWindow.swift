import SwiftUI
import UIKit

/// A separate key window for the interactive preview. Settings keeps its own
/// navigation stack and never presents a controller containing session tools.
@MainActor
final class AppearanceSessionWindow {
    fileprivate weak var anchor: UIView?
    private weak var returnWindow: UIWindow?
    private var previewWindow: UIWindow?

    func open(
        computer: Computer,
        defaultPanel: InputPanel,
        toolbarTools: [SessionTool],
        appearanceState: Binding<SessionAppearanceState>
    ) {
        guard previewWindow == nil, let source = anchor?.window,
              let scene = source.windowScene else { return }

        let window = UIWindow(windowScene: scene)
        window.frame = source.frame
        window.windowLevel = UIWindow.Level(rawValue: source.windowLevel.rawValue + 1)
        window.overrideUserInterfaceStyle = .dark
        window.backgroundColor = .black
        window.rootViewController = UIHostingController(rootView: SessionView(
            computer: computer,
            defaultPanel: defaultPanel,
            toolbarTools: toolbarTools,
            appearanceState: appearanceState,
            onClose: { [weak self] in self?.close() }
        ))

        returnWindow = source
        previewWindow = window
        window.makeKeyAndVisible()
    }

    func close() {
        guard let window = previewWindow else { return }
        let restoreKeyWindow = window.isKeyWindow
        let scene = window.windowScene
        let previous = returnWindow

        previewWindow = nil
        returnWindow = nil
        window.isHidden = true
        window.rootViewController = nil
        window.windowScene = nil
        if let previous, previous.windowScene === scene, !previous.isHidden,
           restoreKeyWindow || scene?.keyWindow == nil {
            previous.makeKey()
        }
    }
}

/// Supplies the Settings window without querying global application windows.
struct AppearanceWindowAnchor: UIViewRepresentable {
    let presenter: AppearanceSessionWindow
    let onViewportChange: (AppearanceSnapshot.Viewport) -> Void

    final class Anchor: UIView {
        var onViewportChange: ((AppearanceSnapshot.Viewport) -> Void)?
        private var lastViewport: AppearanceSnapshot.Viewport?
        private var scheduled = false

        override func didMoveToWindow() { super.didMoveToWindow(); schedule() }
        override func layoutSubviews() { super.layoutSubviews(); schedule() }
        override func safeAreaInsetsDidChange() { super.safeAreaInsetsDidChange(); schedule() }

        func schedule() {
            guard !scheduled, window != nil else { return }
            scheduled = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.scheduled = false
                guard let window = self.window else { return }
                let viewport = AppearanceSnapshot.Viewport(window: window)
                guard viewport.size.width > 0, viewport.size.height > 0, viewport != self.lastViewport else { return }
                self.lastViewport = viewport
                self.onViewportChange?(viewport)
            }
        }
    }

    func makeCoordinator() -> AppearanceSessionWindow { presenter }

    func makeUIView(context: Context) -> Anchor {
        let view = Anchor(frame: .zero)
        view.isUserInteractionEnabled = false
        view.registerForTraitChanges([UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self,
                                      UITraitPreferredContentSizeCategory.self, UITraitLayoutDirection.self,
                                      UITraitDisplayScale.self]) { (anchor: Anchor, _: UITraitCollection) in
            anchor.schedule()
        }
        presenter.anchor = view
        return view
    }

    func updateUIView(_ view: Anchor, context: Context) {
        presenter.anchor = view
        view.onViewportChange = onViewportChange
        view.schedule()
    }

    static func dismantleUIView(_ view: Anchor, coordinator: AppearanceSessionWindow) {
        view.onViewportChange = nil
        guard coordinator.anchor === view else { return }
        coordinator.anchor = nil
        // Don't mutate SwiftUI state while it's dismantling this representable.
        DispatchQueue.main.async {
            if coordinator.anchor == nil { coordinator.close() }
        }
    }
}
