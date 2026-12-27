import SwiftUI

struct AdjustmentPanelView: View {
    @Bindable var model: PhotoEditorModel

    private var displayValue: Int {
        model.activeControl.displayValue(for: model.manualAdjustments)
    }

    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 4) {
                HStack(alignment: .center) {
                    Text(model.activeControl.title)
                        .font(.subheadline)
                        .bold()

                    Spacer(minLength: 8)

                    Button {
                        model.resetControl(model.activeControl)
                    } label: {
                        Text(displayValue > 0 ? "+\(displayValue)" : "\(displayValue)")
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(displayValue == 0 ? .secondary : .primary)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .disabled(displayValue == 0)
                    .accessibilityLabel("Đặt lại \(model.activeControl.title)")
                }

                Slider(
                    value: $model.activeControlValue,
                    in: model.activeControl.range,
                    onEditingChanged: { editing in
                        if editing {
                            model.beginInteractiveEdit()
                        } else {
                            model.endInteractiveEdit()
                        }
                    }
                )
                .tint(.primary)
                .accessibilityLabel(model.activeControl.title)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal) {
                LazyHStack(spacing: 8) {
                    ForEach(AdjustmentControl.allCases) { control in
                        let isSelected = model.activeControl == control
                        let isModified = control.displayValue(for: model.manualAdjustments) != 0

                        Button {
                            model.activeControl = control
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: control.systemImage)
                                    .font(.body)
                                    .frame(width: 44, height: 44)
                                    .foregroundStyle(isSelected ? .primary : .secondary)
                                    .background(
                                        isSelected ? Color.white.opacity(0.16) : Color.clear,
                                        in: .circle
                                    )

                                Text(control.title)
                                    .font(.footnote)
                                    .foregroundStyle(isSelected ? .primary : .secondary)
                                    .lineLimit(1)

                                Circle()
                                    .fill(isModified ? Color.white : Color.clear)
                                    .frame(width: 4, height: 4)
                            }
                            .frame(minWidth: 58)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(control.title)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
        }
    }
}
