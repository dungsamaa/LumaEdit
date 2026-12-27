import Foundation
import Testing
@testable import LumaEdit

@Suite("LumaEdit Filter Pipeline")
struct FilterPipelineTests {
    @Test("All trending TikTok presets have unique IDs and distinct non-empty recipes")
    func presetsIntegrity() {
        let presets = FilterPreset.trendingTikTok
        let ids = Set(presets.map(\.id))

        #expect(presets.count == 10)
        #expect(ids.count == presets.count)
        #expect(presets.first == .original)

        for preset in presets.dropFirst() {
            #expect(!preset.recipe.isIdentity)
        }
    }

    @Test("Scaling adjustments interpolates parameters and RGB gains smoothly")
    func scalingAdjustments() {
        let recipe = EditAdjustments(
            exposure: 0.4,
            warmth: 0.5,
            fade: 0.2,
            redGain: 1.1,
            blueGain: 0.9,
            shadowBlueBias: 0.04
        )

        #expect(recipe.scaled(by: 0) == .identity)
        #expect(recipe.scaled(by: -0.5) == .identity)
        #expect(recipe.scaled(by: 1.5) == recipe)

        let half = recipe.scaled(by: 0.5)
        #expect(abs(half.exposure - 0.2) < 0.0001)
        #expect(abs(half.redGain - 1.05) < 0.0001)
        #expect(abs(half.blueGain - 0.95) < 0.0001)
        #expect(abs(half.shadowBlueBias - 0.02) < 0.0001)
    }

    @Test("Combining preset and manual adjustments clamps safely within bounds")
    func combiningClampsBounds() {
        let base = EditAdjustments(exposure: 1.5, saturation: -0.8, grain: 0.6)
        let manual = EditAdjustments(exposure: 1.5, saturation: -0.6, grain: 0.8)

        let combined = base.combined(with: manual)
        #expect(combined.exposure == 2.0)
        #expect(combined.saturation == -1.0)
        #expect(combined.grain == 1.0)
    }

    @Test("EditHistory supports undo, redo, and clears redo on new edit")
    func historyUndoRedo() {
        var history = EditHistory()
        let first = EditSnapshot.initial
        let second = EditSnapshot(presetID: "ccd-2004", presetIntensity: 0.85, manualAdjustments: .identity)
        let third = EditSnapshot(presetID: "tokyo-night", presetIntensity: 0.7, manualAdjustments: .identity)

        history.record(first)
        #expect(history.canUndo)
        #expect(!history.canRedo)

        let undone = history.undo(current: second)
        #expect(undone == first)
        #expect(history.canRedo)

        let redone = history.redo(current: first)
        #expect(redone == second)

        history.record(second)
        #expect(!history.canRedo)
        #expect(history.undo(current: third) == second)
    }

    @Test("Render engine loads sample photo, generates all preset thumbnails, and exports JPEG")
    func renderEngineEndToEnd() async throws {
        let engine = PhotoRenderEngine()
        let original = try await engine.loadSampleImage()
        #expect(original.width > 0)
        #expect(original.height > 0)

        let thumbs = await engine.renderThumbnails(for: FilterPreset.trendingTikTok)
        #expect(thumbs.count == FilterPreset.trendingTikTok.count)

        let ccd = try #require(FilterPreset.trendingTikTok.first { $0.id == "ccd-2004" })
        let graded = await engine.renderPreview(adjustments: ccd.recipe)
        #expect(graded != nil)

        let jpeg = try await engine.exportJPEG(adjustments: ccd.recipe)
        #expect(!jpeg.isEmpty)
        #expect(jpeg.prefix(2) == Data([0xFF, 0xD8]))
    }
}
