import Foundation

nonisolated enum AdjustmentControl: String, CaseIterable, Identifiable, Sendable {
    case exposure
    case contrast
    case warmth
    case saturation
    case highlights
    case shadows
    case fade
    case grain
    case vignette

    var id: Self { self }

    var title: String {
        switch self {
        case .exposure: "Sáng"
        case .contrast: "Tương phản"
        case .warmth: "Ấm áp"
        case .saturation: "Bão hòa"
        case .highlights: "Vùng sáng"
        case .shadows: "Vùng tối"
        case .fade: "Phai màu"
        case .grain: "Hạt phim"
        case .vignette: "Viền tối"
        }
    }

    var systemImage: String {
        switch self {
        case .exposure: "sun.max"
        case .contrast: "circle.lefthalf.filled"
        case .warmth: "thermometer.medium"
        case .saturation: "drop.halffull"
        case .highlights: "sun.horizon"
        case .shadows: "shadow"
        case .fade: "aqi.low"
        case .grain: "sparkles"
        case .vignette: "circle.dashed"
        }
    }

    var range: ClosedRange<Double> {
        switch self {
        case .exposure: -1.5...1.5
        case .contrast: -0.4...0.5
        case .warmth: -1.0...1.0
        case .saturation: -1.0...0.6
        case .highlights: -1.0...0.0
        case .shadows: -0.5...0.7
        case .fade: 0.0...1.0
        case .grain: 0.0...1.0
        case .vignette: 0.0...1.0
        }
    }

    var keyPath: WritableKeyPath<EditAdjustments, Double> {
        switch self {
        case .exposure: \.exposure
        case .contrast: \.contrast
        case .warmth: \.warmth
        case .saturation: \.saturation
        case .highlights: \.highlights
        case .shadows: \.shadows
        case .fade: \.fade
        case .grain: \.grain
        case .vignette: \.vignette
        }
    }

    func displayValue(for adjustments: EditAdjustments) -> Int {
        let value = adjustments[keyPath: keyPath]
        let span = max(abs(range.lowerBound), abs(range.upperBound))
        return Int((value / span * 100).rounded())
    }
}
