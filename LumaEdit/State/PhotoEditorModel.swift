import CoreGraphics
import Foundation
import Observation
import PhotosUI
import SwiftUI

@MainActor
@Observable
final class PhotoEditorModel {
    let presets = FilterPreset.trendingTikTok

    var originalPreview: CGImage?
    var renderedPreview: CGImage?
    var thumbnails: [String: CGImage] = [:]
    var photoRevision = 0

    var selectedPresetID: String = FilterPreset.original.id
    var presetIntensity: Double = 0.85
    var manualAdjustments: EditAdjustments = .identity

    var activeTool: EditorTool = .filters
    var activeControl: AdjustmentControl = .exposure
    var isComparingOriginal = false

    var isLoading = false
    var isSaving = false
    var saveFeedbackTrigger = 0
    var presetFeedbackTrigger = 0
    var statusMessage: String?
    var errorMessage: String?

    private(set) var history = EditHistory()

    private let engine = PhotoRenderEngine()
    private var renderTask: Task<Void, Never>?
    private var thumbnailTask: Task<Void, Never>?
    private var statusTask: Task<Void, Never>?
    private var pendingUndoSnapshot: EditSnapshot?

    var hasPhoto: Bool { originalPreview != nil }

    var displayedImage: CGImage? {
        isComparingOriginal ? originalPreview : (renderedPreview ?? originalPreview)
    }

    var selectedPreset: FilterPreset {
        presets.first { $0.id == selectedPresetID } ?? .original
    }

    var effectiveAdjustments: EditAdjustments {
        selectedPreset.recipe
            .scaled(by: presetIntensity)
            .combined(with: manualAdjustments)
    }

    var hasEdits: Bool {
        selectedPresetID != FilterPreset.original.id || !manualAdjustments.isIdentity
    }

    var currentSnapshot: EditSnapshot {
        EditSnapshot(
            presetID: selectedPresetID,
            presetIntensity: presetIntensity,
            manualAdjustments: manualAdjustments
        )
    }

    var activeControlValue: Double {
        get { manualAdjustments[keyPath: activeControl.keyPath] }
        set {
            let clamped = newValue.clamped(to: activeControl.range)
            guard manualAdjustments[keyPath: activeControl.keyPath] != clamped else { return }
            manualAdjustments[keyPath: activeControl.keyPath] = clamped
            schedulePreviewRender()
        }
    }

    var shareablePhoto: ShareablePhoto {
        let adjustments = effectiveAdjustments
        let presetName = selectedPreset.id
        let engine = self.engine
        return ShareablePhoto(filename: "LumaEdit-\(presetName).jpg") {
            try await engine.exportJPEG(adjustments: adjustments)
        }
    }

    // MARK: - Loading

    func loadPickedItem(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                throw PhotoRenderEngine.RenderError.invalidImageData
            }
            let preview = try await engine.loadImage(from: data)
            applyNewPhoto(preview)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadSamplePhoto() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let preview = try await engine.loadSampleImage()
            applyNewPhoto(preview)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Editing

    func selectPreset(_ preset: FilterPreset) {
        guard preset.id != selectedPresetID else { return }
        history.record(currentSnapshot)
        selectedPresetID = preset.id
        if preset.id != FilterPreset.original.id && presetIntensity < 0.05 {
            presetIntensity = 0.85
        }
        presetFeedbackTrigger += 1
        schedulePreviewRender()
    }

    func beginInteractiveEdit() {
        if pendingUndoSnapshot == nil {
            pendingUndoSnapshot = currentSnapshot
        }
    }

    func endInteractiveEdit() {
        if let snapshot = pendingUndoSnapshot, snapshot != currentSnapshot {
            history.record(snapshot)
        }
        pendingUndoSnapshot = nil
    }

    func schedulePreviewRender() {
        guard hasPhoto else { return }
        renderTask?.cancel()

        let adjustments = effectiveAdjustments
        let engine = self.engine
        renderTask = Task {
            let image = await engine.renderPreview(adjustments: adjustments)
            guard !Task.isCancelled else { return }
            self.renderedPreview = image
        }
    }

    func resetControl(_ control: AdjustmentControl) {
        guard manualAdjustments[keyPath: control.keyPath] != 0 else { return }
        history.record(currentSnapshot)
        manualAdjustments[keyPath: control.keyPath] = 0
        schedulePreviewRender()
    }

    func resetAll() {
        guard hasEdits else { return }
        history.record(currentSnapshot)
        selectedPresetID = FilterPreset.original.id
        presetIntensity = 0.85
        manualAdjustments = .identity
        schedulePreviewRender()
    }

    func undo() {
        guard let previous = history.undo(current: currentSnapshot) else { return }
        applySnapshot(previous)
    }

    func redo() {
        guard let next = history.redo(current: currentSnapshot) else { return }
        applySnapshot(next)
    }

    // MARK: - Exporting

    func saveToPhotos() async {
        guard hasPhoto, !isSaving else { return }
        isSaving = true
        defer { isSaving = false }

        let adjustments = effectiveAdjustments
        do {
            let jpeg = try await engine.exportJPEG(adjustments: adjustments)
            try await PhotoLibrarySaver.saveJPEG(jpeg)
            saveFeedbackTrigger += 1
            showTransientStatus("Đã lưu vào Ảnh")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Private

    private func applyNewPhoto(_ preview: CGImage) {
        renderTask?.cancel()
        thumbnailTask?.cancel()

        originalPreview = preview
        renderedPreview = preview
        thumbnails = [:]
        photoRevision += 1
        selectedPresetID = FilterPreset.original.id
        presetIntensity = 0.85
        manualAdjustments = .identity
        history.clear()

        let presetsToRender = presets
        let engine = self.engine
        thumbnailTask = Task {
            let rendered = await engine.renderThumbnails(for: presetsToRender)
            guard !Task.isCancelled else { return }
            self.thumbnails = rendered
        }
    }

    private func applySnapshot(_ snapshot: EditSnapshot) {
        selectedPresetID = snapshot.presetID
        presetIntensity = snapshot.presetIntensity
        manualAdjustments = snapshot.manualAdjustments
        schedulePreviewRender()
    }

    private func showTransientStatus(_ message: String) {
        statusTask?.cancel()
        statusMessage = message
        statusTask = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            statusMessage = nil
        }
    }
}
