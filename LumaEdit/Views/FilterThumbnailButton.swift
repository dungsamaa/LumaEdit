import CoreGraphics
import SwiftUI

struct FilterThumbnailButton: View {
    let preset: FilterPreset
    let thumbnail: CGImage?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    if let thumbnail {
                        Image(decorative: thumbnail, scale: 1)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Rectangle()
                            .fill(.quaternary)
                    }
                }
                .frame(width: 62, height: 62)
                .clipShape(.rect(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(isSelected ? Color.white : Color.white.opacity(0.14), lineWidth: isSelected ? 2 : 1)
                }

                Text(preset.name)
                    .font(.footnote)
                    .bold(isSelected)
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .lineLimit(1)
            }
            .frame(minWidth: 62, minHeight: 84)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(preset.name), \(preset.subtitle)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
