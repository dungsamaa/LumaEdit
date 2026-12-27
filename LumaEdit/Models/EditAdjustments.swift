import Foundation

nonisolated struct EditAdjustments: Equatable, Sendable {
    var exposure: Double = 0       // -1.5 ... 1.5 EV
    var contrast: Double = 0       // -0.4 ... 0.5
    var highlights: Double = 0     // -1.0 ... 1.0 (negative recovers, positive lifts)
    var shadows: Double = 0        // -0.5 ... 0.7
    var warmth: Double = 0         // -1.0 ... 1.0 (cool to warm)
    var tint: Double = 0           // -1.0 ... 1.0 (green to magenta)
    var saturation: Double = 0     // -1.0 ... 0.6 (-1.0 = monochrome)
    var vibrance: Double = 0       // -0.5 ... 0.6
    var fade: Double = 0           //  0.0 ... 1.0 (matte lifted blacks)
    var grain: Double = 0          //  0.0 ... 1.0
    var vignette: Double = 0       //  0.0 ... 1.0

    // Split-tone RGB gain & shadow bias for authentic film / LUT character
    var redGain: Double = 1
    var greenGain: Double = 1
    var blueGain: Double = 1
    var shadowRedBias: Double = 0
    var shadowGreenBias: Double = 0
    var shadowBlueBias: Double = 0

    static let identity = EditAdjustments()

    var isIdentity: Bool {
        self == .identity
    }

    func scaled(by intensity: Double) -> EditAdjustments {
        let t = intensity.clamped(to: 0...1)
        guard t > 0 else { return .identity }
        guard t < 1 else { return self }

        return EditAdjustments(
            exposure: exposure * t,
            contrast: contrast * t,
            highlights: highlights * t,
            shadows: shadows * t,
            warmth: warmth * t,
            tint: tint * t,
            saturation: saturation * t,
            vibrance: vibrance * t,
            fade: fade * t,
            grain: grain * t,
            vignette: vignette * t,
            redGain: 1 + (redGain - 1) * t,
            greenGain: 1 + (greenGain - 1) * t,
            blueGain: 1 + (blueGain - 1) * t,
            shadowRedBias: shadowRedBias * t,
            shadowGreenBias: shadowGreenBias * t,
            shadowBlueBias: shadowBlueBias * t
        )
    }

    func combined(with manual: EditAdjustments) -> EditAdjustments {
        EditAdjustments(
            exposure: (exposure + manual.exposure).clamped(to: -2.0...2.0),
            contrast: (contrast + manual.contrast).clamped(to: -0.5...0.6),
            highlights: (highlights + manual.highlights).clamped(to: -1.0...1.0),
            shadows: (shadows + manual.shadows).clamped(to: -0.6...0.85),
            warmth: (warmth + manual.warmth).clamped(to: -1.0...1.0),
            tint: (tint + manual.tint).clamped(to: -1.0...1.0),
            saturation: (saturation + manual.saturation).clamped(to: -1.0...0.8),
            vibrance: (vibrance + manual.vibrance).clamped(to: -0.6...0.8),
            fade: (fade + manual.fade).clamped(to: 0.0...1.0),
            grain: (grain + manual.grain).clamped(to: 0.0...1.0),
            vignette: (vignette + manual.vignette).clamped(to: 0.0...1.0),
            redGain: redGain,
            greenGain: greenGain,
            blueGain: blueGain,
            shadowRedBias: shadowRedBias,
            shadowGreenBias: shadowGreenBias,
            shadowBlueBias: shadowBlueBias
        )
    }
}

nonisolated extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
