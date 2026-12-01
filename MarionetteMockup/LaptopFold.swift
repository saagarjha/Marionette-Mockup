import SwiftUI

extension EnvironmentValues {
    /// Window-relative center Y of an active horizontal fold. No value for
    /// flat or book posture, or for devices without a folding display.
    @Entry var laptopFoldY: CGFloat? = nil
}

extension View {
    func readingLaptopFold() -> some View { modifier(LaptopFoldReader()) }
}

private struct LaptopFoldReader: ViewModifier {
    @State private var foldY: CGFloat?

    func body(content: Content) -> some View {
        content
            .environment(\.laptopFoldY, foldY)
            .background {
                // Only the measuring view ignores all insets. The keyboard and
                // navigation bar must not change the coordinate of the fold.
                GeometryReader { proxy in
                    Color.clear.onChange(of: horizontalFoldY(in: proxy), initial: true) { _, value in
                        foldY = value
                    }
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }

    private func horizontalFoldY(in proxy: GeometryProxy) -> CGFloat? {
        if #available(iOS 27.1, *),
           let fold = proxy.reservedRegions(kind: .division).first(where: {
               $0.isActive && $0.frame.width > $0.frame.height
           }) {
            return proxy.frame(in: .global).minY + fold.frame.midY
        }
        return nil
    }
}
