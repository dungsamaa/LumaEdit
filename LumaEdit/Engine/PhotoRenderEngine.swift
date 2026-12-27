import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO

actor PhotoRenderEngine {
    enum RenderError: LocalizedError, Sendable {
        case invalidImageData
        case noPhotoLoaded
        case exportFailed

        var errorDescription: String? {
            switch self {
            case .invalidImageData: "Không thể đọc tệp ảnh này."
            case .noPhotoLoaded: "Chưa có ảnh nào được chọn."
            case .exportFailed: "Không thể xuất ảnh ở độ phân giải gốc."
            }
        }
    }

    // Reusing one Metal-backed CIContext avoids GPU pipeline recompilation during scrubbing.
    private let context = CIContext(options: [.cacheIntermediates: true])
    private let outputColorSpace = CGColorSpace(name: CGColorSpace.displayP3) ?? CGColorSpaceCreateDeviceRGB()

    private var sourceImage: CIImage?
    private var previewImage: CIImage?
    private var thumbnailBaseImage: CIImage?

    func loadImage(from data: Data) throws -> CGImage {
        guard let raw = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
            throw RenderError.invalidImageData
        }
        return try install(raw)
    }

    func loadSampleImage() throws -> CGImage {
        let size = CGRect(x: 0, y: 0, width: 1200, height: 1500)

        let sky = CIFilter.linearGradient()
        sky.point0 = CGPoint(x: 0, y: 0)
        sky.color0 = CIColor(red: 0.14, green: 0.18, blue: 0.28)
        sky.point1 = CGPoint(x: 0, y: size.height)
        sky.color1 = CIColor(red: 0.88, green: 0.56, blue: 0.42)

        let sun = CIFilter.radialGradient()
        sun.center = CGPoint(x: size.width * 0.62, y: size.height * 0.62)
        sun.radius0 = 90
        sun.radius1 = 560
        sun.color0 = CIColor(red: 1.0, green: 0.89, blue: 0.72, alpha: 0.95)
        sun.color1 = CIColor(red: 0.95, green: 0.55, blue: 0.35, alpha: 0.0)

        let foreground = CIFilter.linearGradient()
        foreground.point0 = CGPoint(x: 0, y: 0)
        foreground.color0 = CIColor(red: 0.10, green: 0.13, blue: 0.16, alpha: 0.92)
        foreground.point1 = CGPoint(x: 0, y: size.height * 0.42)
        foreground.color1 = CIColor(red: 0.18, green: 0.24, blue: 0.28, alpha: 0.0)

        guard
            let skyImage = sky.outputImage?.cropped(to: size),
            let sunImage = sun.outputImage?.cropped(to: size),
            let groundImage = foreground.outputImage?.cropped(to: size)
        else {
            throw RenderError.invalidImageData
        }

        let composed = groundImage.composited(over: sunImage.composited(over: skyImage))
        return try install(composed)
    }

    func renderPreview(adjustments: EditAdjustments) -> CGImage? {
        guard let previewImage else { return nil }
        let graded = apply(adjustments, to: previewImage)
        return context.createCGImage(graded, from: graded.extent)
    }

    func renderThumbnails(for presets: [FilterPreset]) -> [String: CGImage] {
        guard let thumbnailBaseImage else { return [:] }
        var result: [String: CGImage] = [:]
        result.reserveCapacity(presets.count)

        for preset in presets {
            let graded = apply(preset.recipe, to: thumbnailBaseImage)
            if let cgImage = context.createCGImage(graded, from: graded.extent) {
                result[preset.id] = cgImage
            }
        }
        return result
    }

    func exportJPEG(adjustments: EditAdjustments, quality: CGFloat = 0.94) throws -> Data {
        guard let sourceImage else {
            throw RenderError.noPhotoLoaded
        }
        let graded = apply(adjustments, to: sourceImage)
        let options: [CIImageRepresentationOption: Any] = [
            kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: quality
        ]
        guard let data = context.jpegRepresentation(
            of: graded,
            colorSpace: outputColorSpace,
            options: options
        ) else {
            throw RenderError.exportFailed
        }
        return data
    }

    // MARK: - Private

    private func install(_ raw: CIImage) throws -> CGImage {
        let normalized = normalizeOrigin(raw)
        let preview = downscale(normalized, maxDimension: 1600)
        let thumb = squareCrop(normalized, side: 160)

        guard let originalPreview = context.createCGImage(preview, from: preview.extent) else {
            throw RenderError.invalidImageData
        }

        sourceImage = normalized
        previewImage = preview
        thumbnailBaseImage = thumb
        return originalPreview
    }

    private func normalizeOrigin(_ image: CIImage) -> CIImage {
        let origin = image.extent.origin
        guard origin != .zero else { return image }
        return image.transformed(by: CGAffineTransform(translationX: -origin.x, y: -origin.y))
    }

    private func downscale(_ image: CIImage, maxDimension: CGFloat) -> CIImage {
        let longest = max(image.extent.width, image.extent.height)
        guard longest > maxDimension, longest > 0 else { return image }

        let scale = maxDimension / longest
        let filter = CIFilter.lanczosScaleTransform()
        filter.inputImage = image
        filter.scale = Float(scale)
        filter.aspectRatio = 1.0
        return normalizeOrigin(filter.outputImage ?? image)
    }

    private func squareCrop(_ image: CIImage, side: CGFloat) -> CIImage {
        let width = image.extent.width
        let height = image.extent.height
        let minSide = min(width, height)
        guard minSide > 0 else { return image }

        let cropRect = CGRect(
            x: (width - minSide) / 2,
            y: (height - minSide) / 2,
            width: minSide,
            height: minSide
        )
        let cropped = normalizeOrigin(image.cropped(to: cropRect))
        return downscale(cropped, maxDimension: side)
    }

    private func apply(_ adjustments: EditAdjustments, to image: CIImage) -> CIImage {
        guard !adjustments.isIdentity else { return image }

        let extent = image.extent
        var current = image

        if abs(adjustments.exposure) > 0.001 {
            let filter = CIFilter.exposureAdjust()
            filter.inputImage = current
            filter.ev = Float(adjustments.exposure)
            current = filter.outputImage ?? current
        }

        if abs(adjustments.warmth) > 0.001 || abs(adjustments.tint) > 0.001 {
            let filter = CIFilter.temperatureAndTint()
            filter.inputImage = current
            filter.neutral = CIVector(
                x: 6500 + adjustments.warmth * 2400,
                y: adjustments.tint * 45
            )
            filter.targetNeutral = CIVector(x: 6500, y: 0)
            current = filter.outputImage ?? current
        }

        if adjustments.highlights < -0.001 || abs(adjustments.shadows) > 0.001 {
            let filter = CIFilter.highlightShadowAdjust()
            filter.inputImage = current
            filter.highlightAmount = Float((1.0 + min(0, adjustments.highlights)).clamped(to: 0.0...1.0))
            filter.shadowAmount = Float(adjustments.shadows.clamped(to: -1.0...1.0))
            current = filter.outputImage ?? current
        }

        let highlightBoost = max(0, adjustments.highlights)
        if adjustments.fade > 0.001 || highlightBoost > 0.001 {
            let lift = adjustments.fade * 0.14
            let rolloff = (1.0 - adjustments.fade * 0.04 + highlightBoost * 0.03).clamped(to: 0.85...1.0)
            let upperMid = (0.75 - adjustments.fade * 0.015 + highlightBoost * 0.12).clamped(to: 0.60...0.93)
            let filter = CIFilter.toneCurve()
            filter.inputImage = current
            filter.point0 = CGPoint(x: 0.0, y: lift)
            filter.point1 = CGPoint(x: 0.25, y: 0.25 + lift * 0.45)
            filter.point2 = CGPoint(x: 0.50, y: 0.50)
            filter.point3 = CGPoint(x: 0.75, y: upperMid)
            filter.point4 = CGPoint(x: 1.0, y: rolloff)
            current = filter.outputImage ?? current
        }

        let hasSplitTone =
            abs(adjustments.redGain - 1) > 0.001 ||
            abs(adjustments.greenGain - 1) > 0.001 ||
            abs(adjustments.blueGain - 1) > 0.001 ||
            abs(adjustments.shadowRedBias) > 0.001 ||
            abs(adjustments.shadowGreenBias) > 0.001 ||
            abs(adjustments.shadowBlueBias) > 0.001

        if hasSplitTone {
            let filter = CIFilter.colorMatrix()
            filter.inputImage = current
            filter.rVector = CIVector(x: adjustments.redGain, y: 0, z: 0, w: 0)
            filter.gVector = CIVector(x: 0, y: adjustments.greenGain, z: 0, w: 0)
            filter.bVector = CIVector(x: 0, y: 0, z: adjustments.blueGain, w: 0)
            filter.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
            filter.biasVector = CIVector(
                x: adjustments.shadowRedBias,
                y: adjustments.shadowGreenBias,
                z: adjustments.shadowBlueBias,
                w: 0
            )
            current = filter.outputImage ?? current
        }

        if abs(adjustments.contrast) > 0.001 || abs(adjustments.saturation) > 0.001 {
            let filter = CIFilter.colorControls()
            filter.inputImage = current
            filter.contrast = Float((1.0 + adjustments.contrast).clamped(to: 0.5...1.6))
            filter.saturation = Float((1.0 + adjustments.saturation).clamped(to: 0.0...1.8))
            current = filter.outputImage ?? current
        }

        if abs(adjustments.vibrance) > 0.001 && adjustments.saturation > -0.99 {
            let filter = CIFilter.vibrance()
            filter.inputImage = current
            filter.amount = Float(adjustments.vibrance.clamped(to: -1.0...1.0))
            current = filter.outputImage ?? current
        }

        if adjustments.grain > 0.001 {
            current = applyGrain(strength: adjustments.grain, to: current, extent: extent)
        }

        if adjustments.vignette > 0.001 {
            let filter = CIFilter.vignette()
            filter.inputImage = current
            filter.intensity = Float(adjustments.vignette * 1.4)
            filter.radius = 1.6
            current = filter.outputImage ?? current
        }

        return current.cropped(to: extent)
    }

    private func applyGrain(strength: Double, to image: CIImage, extent: CGRect) -> CIImage {
        guard var noise = CIFilter.randomGenerator().outputImage else {
            return image
        }

        // Scale grain proportionally above the 1600px preview size so 48MP exports match the preview.
        let longest = max(extent.width, extent.height)
        let grainScale = max(1.0, longest / 1600.0)
        if grainScale > 1.001 {
            noise = noise.transformed(by: CGAffineTransform(scaleX: grainScale, y: grainScale))
        }
        noise = noise.cropped(to: extent)

        let mono = CIFilter.colorControls()
        mono.inputImage = noise
        mono.saturation = 0

        let alpha = CIFilter.colorMatrix()
        alpha.inputImage = mono.outputImage ?? noise
        alpha.rVector = CIVector(x: 1, y: 0, z: 0, w: 0)
        alpha.gVector = CIVector(x: 0, y: 1, z: 0, w: 0)
        alpha.bVector = CIVector(x: 0, y: 0, z: 1, w: 0)
        alpha.aVector = CIVector(x: 0, y: 0, z: 0, w: strength * 0.16)

        let blend = CIFilter.softLightBlendMode()
        blend.inputImage = alpha.outputImage
        blend.backgroundImage = image
        return blend.outputImage?.cropped(to: extent) ?? image
    }
}
