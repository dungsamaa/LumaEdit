import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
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
        let base = EditAdjustments(exposure: 1.5, highlights: 0.7, saturation: -0.8, grain: 0.6)
        let manual = EditAdjustments(exposure: 1.5, highlights: 0.8, saturation: -0.6, grain: 0.8)

        let combined = base.combined(with: manual)
        #expect(combined.exposure == 2.0)
        #expect(combined.highlights == 1.0)
        #expect(combined.saturation == -1.0)
        #expect(combined.grain == 1.0)
    }

    @Test("EditHistory supports undo, redo, clearing redo on edit, and enforces 40-entry limit")
    func historyUndoRedoAndLimit() {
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

        history.clear()
        for step in 0..<50 {
            history.record(EditSnapshot(presetID: "step-\(step)", presetIntensity: 0.5, manualAdjustments: .identity))
        }
        var poppedCount = 0
        var cursor = third
        while let previous = history.undo(current: cursor) {
            cursor = previous
            poppedCount += 1
        }
        #expect(poppedCount == 40)
        #expect(cursor.presetID == "step-10")
    }

    @Test("Render engine throws explicit errors for empty data and exporting before load")
    func renderEngineErrorPaths() async {
        let engine = PhotoRenderEngine()

        await #expect(throws: PhotoRenderEngine.RenderError.noPhotoLoaded) {
            try await engine.exportJPEG(adjustments: .identity)
        }

        await #expect(throws: PhotoRenderEngine.RenderError.invalidImageData) {
            try await engine.loadImage(from: Data())
        }
    }

    @Test("Render engine normalizes EXIF orientation 6 (90° CW) upright")
    func renderEngineEXIFOrientation() async throws {
        let orientedJPEG = try makeTestJPEG(width: 200, height: 100, exifOrientation: 6)
        let engine = PhotoRenderEngine()
        let loaded = try await engine.loadImage(from: orientedJPEG)

        #expect(loaded.width == 100)
        #expect(loaded.height == 200)
    }

    @Test("Render engine loads sample photo, generates all thumbnails, handles positive highlights, and exports JPEG")
    func renderEngineEndToEnd() async throws {
        let engine = PhotoRenderEngine()
        let original = try await engine.loadSampleImage()
        #expect(original.width > 0)
        #expect(original.height > 0)

        let thumbs = await engine.renderThumbnails(for: FilterPreset.trendingTikTok)
        #expect(thumbs.count == FilterPreset.trendingTikTok.count)

        let ccd = try #require(FilterPreset.trendingTikTok.first { $0.id == "ccd-2004" })
        let boosted = ccd.recipe.combined(with: EditAdjustments(highlights: 0.6, grain: 0.4, vignette: 0.2))
        let graded = await engine.renderPreview(adjustments: boosted)
        #expect(graded != nil)

        let jpeg = try await engine.exportJPEG(adjustments: boosted)
        #expect(!jpeg.isEmpty)
        #expect(jpeg.prefix(2) == Data([0xFF, 0xD8]))
    }

    @Test("PhotoEditorModel manages presets, interrupted drags, compare reset, and undo/redo cleanly")
    func editorModelStateMachine() async throws {
        let model = PhotoEditorModel()
        await model.loadSamplePhoto()

        #expect(model.hasPhoto)
        #expect(!model.hasEdits)
        #expect(!model.isComparingOriginal)

        let portra = try #require(model.presets.first { $0.id == "portra-warm" })
        let tokyo = try #require(model.presets.first { $0.id == "tokyo-night" })

        model.presetIntensity = 0.0
        model.selectPreset(portra)
        #expect(model.selectedPresetID == portra.id)
        #expect(model.presetIntensity == 0.85)
        #expect(model.hasEdits)

        // Start a slider drag, interrupt it with resetAll(), then finish drag: stale snapshot must not leak.
        model.isComparingOriginal = true
        model.beginInteractiveEdit()
        model.activeControl = .exposure
        model.activeControlValue = 0.75
        model.resetAll()
        model.endInteractiveEdit()

        #expect(!model.hasEdits)
        #expect(!model.isComparingOriginal)
        #expect(model.manualAdjustments == .identity)

        // Undoing resetAll restores the pre-reset state (Portra + 0.75 exposure).
        model.undo()
        #expect(model.selectedPresetID == portra.id)
        #expect(model.manualAdjustments.exposure == 0.75)

        model.resetControl(.exposure)
        #expect(model.manualAdjustments.exposure == 0)

        model.selectPreset(tokyo)
        #expect(model.selectedPresetID == tokyo.id)

        model.undo()
        #expect(model.selectedPresetID == portra.id)
        model.redo()
        #expect(model.selectedPresetID == tokyo.id)
    }

    // MARK: - Helpers

    private func makeTestJPEG(width: Int, height: Int, exifOrientation: Int) throws -> Data {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let cgContext = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw PhotoRenderEngine.RenderError.invalidImageData
        }
        cgContext.setFillColor(red: 0.4, green: 0.6, blue: 0.8, alpha: 1.0)
        cgContext.fill(CGRect(x: 0, y: 0, width: width, height: height))

        guard let cgImage = cgContext.makeImage() else {
            throw PhotoRenderEngine.RenderError.invalidImageData
        }

        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            throw PhotoRenderEngine.RenderError.exportFailed
        }
        let properties: [CFString: Any] = [
            kCGImagePropertyOrientation: exifOrientation
        ]
        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw PhotoRenderEngine.RenderError.exportFailed
        }
        return data as Data
    }
}
