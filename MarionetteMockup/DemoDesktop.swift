import SwiftUI

/// Drawn from scratch for the mockup; this is not a screenshot or a live display.
struct DemoDesktop: View {
    let wallpaper: Wallpaper
    var adaptsToWorkspace = false

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let compact = adaptsToWorkspace && (width < 600 || height < 300)
            let unit = adaptsToWorkspace ? min(width / (compact ? 460 : 640), height / 300) : width / 640
            let windowWidth = width * (compact ? 0.86 : 0.54)
            let windowHeight = adaptsToWorkspace ? min(height * 0.55, windowWidth * 0.68) : height * 0.55
            ZStack(alignment: .top) {
                LinearGradient(colors: wallpaper.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                Canvas { context, size in
                    for band in 0..<5 {
                        let y = size.height * (0.38 + Double(band) * 0.105)
                        var path = Path()
                        path.move(to: CGPoint(x: 0, y: y + size.height * 0.14))
                        path.addCurve(to: CGPoint(x: size.width, y: y - size.height * 0.14),
                                      control1: CGPoint(x: size.width * 0.56, y: y - size.height * 0.46),
                                      control2: CGPoint(x: size.width * 0.56, y: y + size.height * 0.45))
                        path.addLine(to: CGPoint(x: size.width, y: size.height))
                        path.addLine(to: CGPoint(x: 0, y: size.height))
                        path.closeSubpath()
                        context.fill(path, with: .linearGradient(
                            Gradient(colors: [wallpaper.colors[(band + 1) % 3].opacity(0.9), wallpaper.colors[0].opacity(0.55)]),
                            startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)
                        ))
                    }
                }
                HStack(spacing: 9 * unit) {
                    Image(systemName: "apple.logo")
                    Text("Finder").bold()
                    Text(compact ? "File   Edit   View" : "File   Edit   View   Go   Window   Help")
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "wifi")
                    Image(systemName: "battery.100percent")
                    Text("Mon 9:41 AM")
                }
                .font(.system(size: 10 * unit, weight: .medium))
                .padding(.horizontal, 9 * unit)
                .frame(height: 19 * unit)
                .background(.black.opacity(0.18))
                .foregroundStyle(.white)

                demoWindow(unit, showsSidebar: !compact)
                    .frame(width: windowWidth, height: windowHeight)
                    .position(x: width * 0.50, y: height * 0.46)

                HStack(spacing: 5 * unit) {
                    dockIcon("face.smiling", .blue, unit)
                    dockIcon("safari", .cyan, unit)
                    dockIcon("message.fill", .green, unit)
                    dockIcon("envelope.fill", .blue, unit)
                    dockIcon("photo", .pink, unit)
                    dockIcon("music.note", .red, unit)
                    dockIcon("gearshape.fill", .gray, unit)
                    dockIcon("trash", .secondary, unit)
                }
                .padding(5 * unit)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10 * unit))
                .position(x: width * 0.5, y: height - 23 * unit)
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
    }

    private func demoWindow(_ unit: CGFloat, showsSidebar: Bool) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 4 * unit) {
                ForEach([Color.red, .yellow, .green], id: \.self) { color in
                    Circle().fill(color).frame(width: 7 * unit, height: 7 * unit)
                }
                Spacer()
                Text("Desktop").fontWeight(.semibold)
                Spacer()
                Image(systemName: "magnifyingglass")
            }
            .font(.system(size: 10 * unit))
            .padding(.horizontal, 9 * unit)
            .frame(height: 24 * unit)
            .background(Color.white.opacity(0.38))
            HStack(alignment: .top, spacing: 0) {
                if showsSidebar {
                    VStack(alignment: .leading, spacing: 7 * unit) {
                        Text("Favorites").fontWeight(.semibold).foregroundStyle(Color.black.opacity(0.52))
                        Label("AirDrop", systemImage: "airplay.audio")
                        Label("Desktop", systemImage: "desktopcomputer")
                        Label("Documents", systemImage: "doc")
                        Label("Downloads", systemImage: "arrow.down.circle")
                        Spacer(minLength: 0)
                    }
                    .font(.system(size: 8 * unit))
                    .padding(8 * unit)
                    .frame(width: 82 * unit, alignment: .leading)
                    .background(Color.white.opacity(0.27))
                }
                HStack(alignment: .top, spacing: 15 * unit) {
                    item("Projects", "folder.fill", .cyan, unit)
                    item("Screenshots", "folder.fill", .blue, unit)
                    item("Read Me", "doc.text.fill", .gray, unit)
                }
                .padding(.top, 17 * unit)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(Color.white.opacity(0.82))
            }
        }
        .foregroundStyle(Color.black.opacity(0.78))
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 9 * unit))
        .clipShape(RoundedRectangle(cornerRadius: 9 * unit))
        .shadow(color: .black.opacity(0.30), radius: 14 * unit, y: 7 * unit)
        .environment(\.colorScheme, .light)
    }

    private func item(_ title: String, _ symbol: String, _ color: Color, _ unit: CGFloat) -> some View {
        VStack(spacing: 3 * unit) {
            Image(systemName: symbol).font(.system(size: 25 * unit)).foregroundStyle(color)
            Text(title).font(.system(size: 8 * unit))
        }
    }

    private func dockIcon(_ icon: String, _ color: Color, _ unit: CGFloat) -> some View {
        Image(systemName: icon)
            .font(.system(size: 16 * unit, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: 27 * unit, height: 27 * unit)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 6 * unit))
    }
}
