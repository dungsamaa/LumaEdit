import Foundation

nonisolated struct FilterPreset: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let subtitle: String
    let recipe: EditAdjustments

    static let original = FilterPreset(
        id: "original",
        name: "Gốc",
        subtitle: "Nguyên bản",
        recipe: .identity
    )

    static let trendingTikTok: [FilterPreset] = [
        .original,
        FilterPreset(
            id: "ccd-2004",
            name: "CCD 04",
            subtitle: "Digicam retro",
            recipe: EditAdjustments(
                exposure: 0.06,
                contrast: 0.10,
                highlights: -0.22,
                shadows: 0.14,
                warmth: -0.14,
                tint: 0.08,
                saturation: -0.14,
                vibrance: 0.10,
                fade: 0.28,
                grain: 0.28,
                vignette: 0.22,
                redGain: 1.01,
                greenGain: 1.02,
                blueGain: 1.04,
                shadowRedBias: 0.00,
                shadowGreenBias: 0.012,
                shadowBlueBias: 0.024
            )
        ),
        FilterPreset(
            id: "portra-warm",
            name: "Portra",
            subtitle: "Phim ấm tự nhiên",
            recipe: EditAdjustments(
                exposure: 0.10,
                contrast: -0.05,
                highlights: -0.24,
                shadows: 0.22,
                warmth: 0.26,
                tint: 0.06,
                saturation: -0.06,
                vibrance: 0.14,
                fade: 0.22,
                grain: 0.16,
                vignette: 0.10,
                redGain: 1.03,
                greenGain: 1.01,
                blueGain: 0.96,
                shadowRedBias: 0.015,
                shadowGreenBias: 0.008,
                shadowBlueBias: 0.00
            )
        ),
        FilterPreset(
            id: "fuji-classic",
            name: "Fuji NC",
            subtitle: "Classic Chrome",
            recipe: EditAdjustments(
                exposure: 0.02,
                contrast: 0.12,
                highlights: -0.20,
                shadows: 0.08,
                warmth: 0.06,
                tint: -0.08,
                saturation: -0.18,
                vibrance: 0.08,
                fade: 0.18,
                grain: 0.20,
                vignette: 0.16,
                redGain: 1.02,
                greenGain: 0.99,
                blueGain: 0.97,
                shadowRedBias: 0.00,
                shadowGreenBias: 0.014,
                shadowBlueBias: 0.016
            )
        ),
        FilterPreset(
            id: "white-tea",
            name: "White Tea",
            subtitle: "Sáng trong nhẹ nhàng",
            recipe: EditAdjustments(
                exposure: 0.24,
                contrast: -0.10,
                highlights: -0.28,
                shadows: 0.32,
                warmth: 0.08,
                tint: 0.10,
                saturation: -0.12,
                vibrance: 0.12,
                fade: 0.20,
                grain: 0.06,
                vignette: 0.0,
                redGain: 1.02,
                greenGain: 1.01,
                blueGain: 1.01,
                shadowRedBias: 0.016,
                shadowGreenBias: 0.010,
                shadowBlueBias: 0.012
            )
        ),
        FilterPreset(
            id: "tokyo-night",
            name: "Tokyo",
            subtitle: "Moody điện ảnh",
            recipe: EditAdjustments(
                exposure: -0.14,
                contrast: 0.20,
                highlights: -0.32,
                shadows: -0.10,
                warmth: -0.28,
                tint: -0.06,
                saturation: -0.15,
                vibrance: 0.16,
                fade: 0.12,
                grain: 0.22,
                vignette: 0.36,
                redGain: 0.97,
                greenGain: 1.01,
                blueGain: 1.06,
                shadowRedBias: -0.006,
                shadowGreenBias: 0.010,
                shadowBlueBias: 0.028
            )
        ),
        FilterPreset(
            id: "cinema-warm",
            name: "16mm",
            subtitle: "Vlog du lịch ấm",
            recipe: EditAdjustments(
                exposure: 0.04,
                contrast: 0.14,
                highlights: -0.26,
                shadows: 0.12,
                warmth: 0.32,
                tint: 0.04,
                saturation: -0.08,
                vibrance: 0.10,
                fade: 0.30,
                grain: 0.30,
                vignette: 0.30,
                redGain: 1.05,
                greenGain: 1.00,
                blueGain: 0.93,
                shadowRedBias: 0.012,
                shadowGreenBias: 0.004,
                shadowBlueBias: 0.012
            )
        ),
        FilterPreset(
            id: "clean-girl",
            name: "Clean",
            subtitle: "Tự nhiên sắc nét",
            recipe: EditAdjustments(
                exposure: 0.12,
                contrast: 0.06,
                highlights: -0.14,
                shadows: 0.16,
                warmth: 0.05,
                tint: 0.02,
                saturation: 0.04,
                vibrance: 0.18,
                fade: 0.0,
                grain: 0.0,
                vignette: 0.0
            )
        ),
        FilterPreset(
            id: "golden-hour",
            name: "Sun Kiss",
            subtitle: "Nắng chiều vàng ấm",
            recipe: EditAdjustments(
                exposure: 0.10,
                contrast: 0.08,
                highlights: -0.24,
                shadows: 0.18,
                warmth: 0.42,
                tint: 0.10,
                saturation: 0.10,
                vibrance: 0.20,
                fade: 0.10,
                grain: 0.10,
                vignette: 0.18,
                redGain: 1.06,
                greenGain: 1.01,
                blueGain: 0.91,
                shadowRedBias: 0.020,
                shadowGreenBias: 0.008,
                shadowBlueBias: -0.004
            )
        ),
        FilterPreset(
            id: "leica-mono",
            name: "Mono",
            subtitle: "Đen trắng tương phản",
            recipe: EditAdjustments(
                exposure: 0.02,
                contrast: 0.28,
                highlights: -0.22,
                shadows: -0.06,
                warmth: 0.08,
                tint: 0.0,
                saturation: -1.0,
                vibrance: 0.0,
                fade: 0.14,
                grain: 0.26,
                vignette: 0.28,
                redGain: 1.02,
                greenGain: 1.00,
                blueGain: 0.97
            )
        )
    ]
}
