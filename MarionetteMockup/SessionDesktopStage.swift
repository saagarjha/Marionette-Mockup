import SwiftUI

enum DemoZoom: Equatable {
    case fit
    case actual
    case custom(CGFloat)
}

struct SessionDesktopStage: View {
    @Environment(\.displayScale) private var displayScale
    let wallpaper: Wallpaper
    let sizing: DisplaySizing
    let isTrackpad: Bool
    let obstruction: CGFloat
    let deckMotion: CGSize
    @Binding var zoom: DemoZoom

    @GestureState private var pinchScale: CGFloat = 1
    @State private var pan: CGSize = .zero
    @State private var dragOrigin: CGSize?
    @State private var cursor: CGPoint?
    @State private var cursorOrigin: CGPoint?
    @State private var deckPointerVisible = false

    var body: some View {
        GeometryReader { proxy in
            let viewport = proxy.size
            let workspace = workspaceSize(in: viewport)
            let fitScale = max(0.0001, min(viewport.width / workspace.width, viewport.height / workspace.height))
            let relativeScale = scaleRelativeToFit(fitScale)
            let renderScale = fitScale * boundedScale(relativeScale * pinchScale)
            let picture = CGSize(width: workspace.width * renderScale, height: workspace.height * renderScale)
            let lift = obstruction > 0 ? max(0, min(obstruction / 2, (picture.height - viewport.height) / 2 + obstruction)) : 0
            let boundedPan = permittedPan(pan, picture: picture, viewport: viewport)

            ZStack(alignment: .topLeading) {
                Color.black
                DemoDesktop(wallpaper: wallpaper, adaptsToWorkspace: sizing == .resizeToFit)
                    .frame(width: workspace.width, height: workspace.height)
                    .scaleEffect(renderScale)
                    .frame(width: picture.width, height: picture.height)
                    .position(x: viewport.width / 2 + boundedPan.width,
                              y: viewport.height / 2 + boundedPan.height - lift)
                    .accessibilityHidden(true)
                if isTrackpad || deckPointerVisible, let cursor {
                    Image(systemName: "cursorarrow")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .shadow(color: .black, radius: 1.5)
                        .position(cursor)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: viewport.width, height: viewport.height)
            .clipped()
            .contentShape(Rectangle())
            .accessibilityLabel("Simulated desktop")
            .accessibilityValue(sizing.rawValue)
            .gesture(SpatialTapGesture().onEnded { value in
                if isTrackpad && cursor == nil { cursor = value.location }
            })
            .simultaneousGesture(drag(in: viewport, picture: picture))
            .onChange(of: deckMotion) { old, new in
                let origin = cursor ?? CGPoint(x: viewport.width / 2, y: viewport.height / 2)
                cursor = clampedCursor(
                    CGPoint(x: origin.x + new.width - old.width, y: origin.y + new.height - old.height),
                    in: viewport
                )
                deckPointerVisible = true
            }
            .simultaneousGesture(
                MagnifyGesture()
                    .updating($pinchScale) { value, state, _ in state = value.magnification }
                    .onEnded { value in
                        zoom = .custom(boundedScale(relativeScale * value.magnification))
                    }
            )
        }
        .onChange(of: zoom) { _, value in
            if value == .fit { pan = .zero }
        }
        .onChange(of: obstruction) { _, value in
            if value == 0 { deckPointerVisible = false }
        }
    }

    private func workspaceSize(in viewport: CGSize) -> CGSize {
        switch sizing {
        case .original:
            // This is the desktop's size, independent of the size of its picture.
            CGSize(width: 1440, height: 900)
        case .resizeToFit:
            CGSize(width: max(1, viewport.width), height: max(1, viewport.height - obstruction))
        }
    }

    private func scaleRelativeToFit(_ fitScale: CGFloat) -> CGFloat {
        switch zoom {
        case .fit: 1
        case .actual:
            // Original workspace units represent source pixels. The mock virtual
            // workspace is expressed in device points, so native zoom is 1:1.
            (sizing == .original ? 1 / displayScale : 1) / fitScale
        case .custom(let scale): scale
        }
    }

    private func boundedScale(_ scale: CGFloat) -> CGFloat {
        min(8, max(0.4, scale))
    }

    private func permittedPan(_ pan: CGSize, picture: CGSize, viewport: CGSize) -> CGSize {
        let x = max(0, (picture.width - viewport.width) / 2)
        let y = max(0, (picture.height - viewport.height) / 2)
        return CGSize(width: min(x, max(-x, pan.width)), height: min(y, max(-y, pan.height)))
    }

    private func clampedCursor(_ point: CGPoint, in viewport: CGSize) -> CGPoint {
        CGPoint(x: min(viewport.width, max(0, point.x)),
                y: min(max(0, viewport.height - obstruction), max(0, point.y)))
    }

    private func drag(in viewport: CGSize, picture: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                if isTrackpad {
                    let origin = cursorOrigin ?? cursor ?? CGPoint(x: viewport.width / 2, y: viewport.height / 2)
                    cursorOrigin = origin
                    cursor = clampedCursor(
                        CGPoint(x: origin.x + value.translation.width, y: origin.y + value.translation.height),
                        in: viewport
                    )
                } else {
                    let origin = dragOrigin ?? pan
                    dragOrigin = origin
                    let moved = CGSize(width: origin.width + value.translation.width,
                                       height: origin.height + value.translation.height)
                    pan = permittedPan(moved, picture: picture, viewport: viewport)
                }
            }
            .onEnded { _ in
                dragOrigin = nil
                cursorOrigin = nil
            }
    }
}
