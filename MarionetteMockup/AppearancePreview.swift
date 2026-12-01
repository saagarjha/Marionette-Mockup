import SwiftUI
import UIKit

struct AppearancePreview: View {
    static let sampleComputer = SampleData.saved[1]

    @Environment(\.verticalSizeClass) private var verticalSizeClass
    let snapshot: UIImage?
    let onOpen: () -> Void

    var body: some View {
        let maxHeight: CGFloat = verticalSizeClass == .compact ? 138 : 230
        let aspect = snapshot.map { $0.size.width / max(1, $0.size.height) } ?? 0.64

        GeometryReader { proxy in
            let width = min(proxy.size.width, maxHeight * aspect)
            Button(action: onOpen) {
                thumbnail
                    .frame(width: width, height: width / aspect)
                    .clipShape(.rect(cornerRadius: 16))
                    .contentShape(.rect(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Live Session Preview")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: maxHeight)
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let snapshot {
            Image(uiImage: snapshot)
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)
        } else {
            ProgressView()
                .accessibilityHidden(true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.fill.tertiary)
        }
    }
}
