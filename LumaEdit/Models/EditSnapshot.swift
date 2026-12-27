import Foundation

nonisolated struct EditSnapshot: Equatable, Sendable {
    var presetID: String
    var presetIntensity: Double
    var manualAdjustments: EditAdjustments

    static let initial = EditSnapshot(
        presetID: FilterPreset.original.id,
        presetIntensity: 0.85,
        manualAdjustments: .identity
    )
}
