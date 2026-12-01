import SwiftUI
import UIKit

/// Only this bitmap and its inputs survive the capture. No controller or
/// navigation item is retained by the thumbnail.
@MainActor
struct AppearanceSnapshot {
    struct Viewport: Equatable {
        let size: CGSize
        let scale: CGFloat
        let insets: UIEdgeInsets
        let horizontal, vertical: UIUserInterfaceSizeClass
        let textSize: UIContentSizeCategory
        let direction: UITraitEnvironmentLayoutDirection
        @MainActor init(window: UIWindow) {
            size = window.bounds.size
            scale = window.traitCollection.displayScale
            insets = window.safeAreaInsets
            horizontal = window.traitCollection.horizontalSizeClass
            vertical = window.traitCollection.verticalSizeClass
            textSize = window.traitCollection.preferredContentSizeCategory
            direction = window.traitCollection.layoutDirection
        }
    }

    struct Key: Equatable {
        let viewport: Viewport
        let tools: [SessionTool]
        let input: InputPanel
        let appearance: SessionAppearanceState
        let laptopFoldY: CGFloat?
    }

    let key: Key
    let image: UIImage

    /// First visit or changed settings/viewport: lay out one disposable copy
    /// of the actual view. It has no UIWindow, UIWindowScene or Settings parent.
    static func render(_ key: Key) -> Self? {
        let viewport = key.viewport
        guard viewport.size.width > 0, viewport.size.height > 0 else { return nil }
        let host = UIHostingController(rootView: SessionView(computer: AppearancePreview.sampleComputer,
            defaultPanel: key.input, toolbarTools: key.tools, appearanceState: .constant(key.appearance))
            .environment(\.laptopFoldY, key.laptopFoldY))
        // Capture the hosting view as a root. An intermediate controller would
        // still be its parent when UIKit expects a parentless snapshot root.
        host.overrideUserInterfaceStyle = .dark
        host.traitOverrides.horizontalSizeClass = viewport.horizontal
        host.traitOverrides.verticalSizeClass = viewport.vertical
        host.traitOverrides.preferredContentSizeCategory = viewport.textSize
        host.traitOverrides.layoutDirection = viewport.direction
        host.traitOverrides.displayScale = viewport.scale
        host.additionalSafeAreaInsets = viewport.insets
        host.view.frame = CGRect(origin: .zero, size: viewport.size)
        host.view.setNeedsLayout()
        host.view.layoutIfNeeded()
        return withExtendedLifetime(host) { rasterize(host.view, key: key) }
    }

    private static func rasterize(_ view: UIView, key: Key) -> Self? {
        let bounds = view.bounds
        guard bounds.width > 0, bounds.height > 0 else { return nil }
        let scale = min(1, 600 / max(bounds.width, bounds.height))
        let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            ctx.cgContext.scaleBy(x: scale, y: scale)
            if !view.drawHierarchy(in: CGRect(origin: .zero, size: bounds.size), afterScreenUpdates: true) {
                view.layer.render(in: ctx.cgContext)
            }
        }
        return Self(key: key, image: image)
    }
}
