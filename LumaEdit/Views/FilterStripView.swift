import SwiftUI

struct FilterStripView: View {
    @Bindable var model: PhotoEditorModel

    private var showsIntensity: Bool {
        model.selectedPresetID != FilterPreset.original.id
    }

    var body: some View {
        VStack(spacing: 14) {
            if showsIntensity {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.selectedPreset.name)
                            .font(.subheadline)
                            .bold()
                        Text(model.selectedPreset.subtitle)
                            .font(.footnote)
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

                    Text("\(Int((model.presetIntensity * 100).rounded()))%")
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 40, alignment: .trailing)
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
