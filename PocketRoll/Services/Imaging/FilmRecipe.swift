import CoreImage
import CoreImage.CIFilterBuiltins

enum FilmProcessingError: Error, LocalizedError {
    case invalidImage, filterFailed, renderFailed

    var errorDescription: String? {
        switch self {
        case .invalidImage: "This photo could not be opened. Your original has not been changed."
        case .filterFailed, .renderFailed: "The film could not be developed. Try again; your original is safe."
        }
    }
}

enum FilmRecipe {
    static func apply(_ stock: FilmStock, to source: CIImage) throws -> CIImage {
        let extent = source.extent
        let exposure = CIFilter.exposureAdjust()
        exposure.inputImage = source
        exposure.ev = stock == .milk ? 0.08 : 0.02

        let color = CIFilter.colorControls()
        color.inputImage = try output(exposure.outputImage)
        color.saturation = stock == .mono ? 0 : (stock == .milk ? 0.78 : 0.97)
        color.contrast = 1

        let curve = CIFilter.toneCurve()
        curve.inputImage = try output(color.outputImage)
        switch stock {
        case .p400:
            curve.point0 = CGPoint(x: 0, y: 0.015)
            curve.point1 = CGPoint(x: 0.25, y: 0.235)
            curve.point2 = CGPoint(x: 0.5, y: 0.515)
            curve.point3 = CGPoint(x: 0.75, y: 0.79)
            curve.point4 = CGPoint(x: 1, y: 0.965)
        case .milk:
            curve.point0 = CGPoint(x: 0, y: 0.055)
            curve.point1 = CGPoint(x: 0.25, y: 0.285)
            curve.point2 = CGPoint(x: 0.5, y: 0.54)
            curve.point3 = CGPoint(x: 0.75, y: 0.78)
            curve.point4 = CGPoint(x: 1, y: 0.95)
        case .mono:
            curve.point0 = CGPoint(x: 0, y: 0.008)
            curve.point1 = CGPoint(x: 0.25, y: 0.205)
            curve.point2 = CGPoint(x: 0.5, y: 0.51)
            curve.point3 = CGPoint(x: 0.75, y: 0.80)
            curve.point4 = CGPoint(x: 1, y: 0.975)
        }

        let warmth = CIFilter.colorMatrix()
        warmth.inputImage = try output(curve.outputImage)
        warmth.rVector = CIVector(x: stock == .mono ? 1 : 1.018, y: 0, z: 0, w: 0)
        warmth.gVector = CIVector(x: 0, y: 1, z: 0, w: 0)
        warmth.bVector = CIVector(x: 0, y: 0, z: stock == .mono ? 1 : 0.978, w: 0)

        let random = CIFilter.randomGenerator()
        let grain = CIFilter.colorMatrix()
        let grainSize = max(1, max(extent.width, extent.height) / 1400)
        grain.inputImage = try output(random.outputImage)
            // Random RGBA channels are independent. Premultiply before a color filter
            // unpremultiplies them, otherwise small random alpha amplifies grain into white speckles.
            .premultiplyingAlpha()
            .transformed(by: CGAffineTransform(scaleX: grainSize, y: grainSize))
            .cropped(to: extent)
        let amplitude = stock == .milk ? 0.025 : (stock == .mono ? 0.07 : 0.045)
        // Use the same noise channel for R/G/B so MONO grain stays neutral.
        let noiseVector = CIVector(x: amplitude, y: 0, z: 0, w: 0)
        grain.rVector = noiseVector
        grain.gVector = noiseVector
        grain.bVector = noiseVector
        grain.aVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        grain.biasVector = CIVector(x: 0.5 - amplitude / 2, y: 0.5 - amplitude / 2, z: 0.5 - amplitude / 2, w: 1)

        let blend = CIFilter.softLightBlendMode()
        blend.inputImage = try output(grain.outputImage)
        blend.backgroundImage = try output(warmth.outputImage)
        let clamp = CIFilter.colorClamp()
        clamp.inputImage = try output(blend.outputImage)
        clamp.minComponents = CIVector(x: 0, y: 0, z: 0, w: 1)
        clamp.maxComponents = CIVector(x: 1, y: 1, z: 1, w: 1)
        return try output(clamp.outputImage).cropped(to: extent).settingProperties([:])
    }

    private static func output(_ image: CIImage?) throws -> CIImage {
        guard let image else { throw FilmProcessingError.filterFailed }
        return image
    }
}
