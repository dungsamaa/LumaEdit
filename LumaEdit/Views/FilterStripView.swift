import SwiftUI

struct FilterStripView: View {
    @Bindable var model: PhotoEditorModel

    private var showsIntensity: Bool {
        model.selectedPresetID != FilterPreset.original.id
    }

    var body: some View {
        VStack(spacing: 12) {
            if showsIntensity {
                VStack(spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(model.selectedPreset.name)
                            .font(.subheadline)
                            .bold()

                        Text(model.selectedPreset.subtitle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        Text("\(Int((model.presetIntensity * 100).rounded()))%")
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    Slider(
                        value: $model.presetIntensity,
                        in: 0...1,
                        onEditingChanged: { editing in
                            if editing {
                                model.beginInteractiveEdit()
                            } else {
                                model.endInteractiveEdit()
                            }
                        }
                    )
                    .tint(.primary)
                    .accessibilityLabel("Cường độ bộ lọc")
                }
                .padding(.horizontal, 16)
                .onChange(of: model.presetIntensity) {
                    model.schedulePreviewRender()
                }
            }

            ScrollView(.horizontal) {
                LazyHStack(spacing: 10) {
                    ForEach(model.presets) { preset in
                        FilterThumbnailButton(
                            preset: preset,
                            thumbnail: model.thumbnails[preset.id] ?? model.originalPreview,
                            isSelected: model.selectedPresetID == preset.id
                        ) {
                            model.selectPreset(preset)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
        }
    }
}
