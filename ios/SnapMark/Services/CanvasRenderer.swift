import CoreImage
import CoreImage.CIFilterBuiltins
import ImageIO
import UIKit
import UniformTypeIdentifiers

final class CanvasRenderer {
    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    static func renderAnnotatedImage(
        baseImage: UIImage,
        annotations: [AnnotationItem],
        cropRect: CodableRect? = nil
    ) -> UIImage {
        let normalizedBase = baseImage.normalizedOrientation(maxDimension: nil)
        let size = normalizedBase.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let fullAnnotated = renderer.image { ctx in
            let cgContext = ctx.cgContext
            let fullRect = CGRect(origin: .zero, size: size)
            normalizedBase.draw(in: fullRect)

            let scaleFactor = max(1.0, size.width / 1000.0)

            // 1. Privacy blur & pixelate layers
            for item in annotations where item.tool == .blur || item.tool == .pixelate {
                let targetRect = denormalize(item.normalizedBoundingRect, in: size)
                drawFilteredRegion(
                    in: cgContext,
                    baseImage: normalizedBase,
                    rect: targetRect,
                    isPixelate: item.tool == .pixelate,
                    scaleFactor: scaleFactor
                )
            }

            // 2. Spotlight dim layer
            let spotlights = annotations.filter { $0.tool == .spotlight }
            if !spotlights.isEmpty {
                cgContext.saveGState()
                let path = UIBezierPath(rect: fullRect)
                for spot in spotlights {
                    let spotRect = denormalize(spot.normalizedBoundingRect, in: size)
                    let cutout = UIBezierPath(roundedRect: spotRect, cornerRadius: 16 * scaleFactor)
                    path.append(cutout)
                }
                path.usesEvenOddFillRule = true
                UIColor.black.withAlphaComponent(0.56).setFill()
                path.fill()
                cgContext.restoreGState()

                for spot in spotlights {
                    let spotRect = denormalize(spot.normalizedBoundingRect, in: size)
                    let border = UIBezierPath(roundedRect: spotRect, cornerRadius: 16 * scaleFactor)
                    UIColor.white.withAlphaComponent(0.85).setStroke()
                    border.lineWidth = 3.0 * scaleFactor
                    border.stroke()
                }
            }

            // 3. Vector annotations, nib strokes, step badges, text, and magnifiers
            for item in annotations {
                switch item.tool {
                case .blur, .pixelate, .spotlight, .select, .crop:
                    continue
                case .arrow:
                    let p1 = denormalize(item.start.cgPoint, in: size)
                    let p2 = denormalize(item.end.cgPoint, in: size)
                    drawArrow(
                        in: cgContext,
                        from: p1,
                        to: p2,
                        color: UIColor(hex: item.colorHex).withAlphaComponent(item.opacity),
                        width: item.strokeWidth * scaleFactor,
                        headScale: item.arrowHeadScale
                    )
                case .line:
                    let p1 = denormalize(item.start.cgPoint, in: size)
                    let p2 = denormalize(item.end.cgPoint, in: size)
                    cgContext.saveGState()
                    cgContext.setStrokeColor(UIColor(hex: item.colorHex).withAlphaComponent(item.opacity).cgColor)
                    cgContext.setLineWidth(item.strokeWidth * scaleFactor)
                    cgContext.setLineCap(item.nibStyle == .chisel ? .square : .round)
                    if item.nibStyle == .dashed {
                        let w = item.strokeWidth * scaleFactor
                        cgContext.setLineDash(phase: 0, lengths: [w * 2.4, w * 1.6])
                    }
                    cgContext.move(to: p1)
                    cgContext.addLine(to: p2)
                    cgContext.strokePath()
                    cgContext.restoreGState()
                case .rectangle:
                    let rect = denormalize(item.normalizedBoundingRect, in: size)
                    let path = UIBezierPath(rect: rect)
                    UIColor(hex: item.colorHex).withAlphaComponent(item.opacity).setStroke()
                    path.lineWidth = item.strokeWidth * scaleFactor
                    path.stroke()
                case .roundedRect:
                    let rect = denormalize(item.normalizedBoundingRect, in: size)
                    let path = UIBezierPath(roundedRect: rect, cornerRadius: 18 * scaleFactor)
                    UIColor(hex: item.colorHex).withAlphaComponent(item.opacity).setStroke()
                    path.lineWidth = item.strokeWidth * scaleFactor
                    path.stroke()
                case .circle:
                    let rect = denormalize(item.normalizedBoundingRect, in: size)
                    let path = UIBezierPath(ovalIn: rect)
                    UIColor(hex: item.colorHex).withAlphaComponent(item.opacity).setStroke()
                    path.lineWidth = item.strokeWidth * scaleFactor
                    path.stroke()
                case .pen, .highlighter:
                    drawFreehandStroke(item, in: cgContext, size: size, scaleFactor: scaleFactor)
                case .stepBadge:
                    let center = denormalize(item.start.cgPoint, in: size)
                    let radius = 26.0 * scaleFactor
                    drawStepBadge(
                        in: cgContext,
                        center: center,
                        radius: radius,
                        number: item.stepNumber,
                        color: UIColor(hex: item.colorHex),
                        isWhiteText: item.colorHex.uppercased() != "#FFFFFF",
                        scaleFactor: scaleFactor
                    )
                case .text:
                    let center = denormalize(item.start.cgPoint, in: size)
                    drawCalloutText(
                        item.text,
                        at: center,
                        fontSize: item.fontSize * scaleFactor,
                        color: UIColor(hex: item.colorHex).withAlphaComponent(item.opacity),
                        scaleFactor: scaleFactor
                    )
                case .magnifier:
                    let center = denormalize(item.start.cgPoint, in: size)
                    let edge = denormalize(item.end.cgPoint, in: size)
                    let radius = max(55 * scaleFactor, hypot(edge.x - center.x, edge.y - center.y))
                    drawMagnifierLens(
                        in: cgContext,
                        baseImage: normalizedBase,
                        center: center,
                        radius: radius,
                        zoom: item.magnification,
                        borderColor: UIColor(hex: item.colorHex),
                        scaleFactor: scaleFactor
                    )
                }
            }
        }

        if let cropRect = cropRect?.cgRect, cropRect.width > 0.05, cropRect.height > 0.05,
           let cgImage = fullAnnotated.cgImage {
            let pixelRect = CGRect(
                x: max(0, cropRect.origin.x * size.width),
                y: max(0, cropRect.origin.y * size.height),
                width: min(size.width, cropRect.size.width * size.width),
                height: min(size.height, cropRect.size.height * size.height)
            ).integral
            if let cropped = cgImage.cropping(to: pixelRect) {
                return UIImage(cgImage: cropped, scale: 1.0, orientation: .up)
            }
        }

        return fullAnnotated
    }

    private static func drawFreehandStroke(
        _ item: AnnotationItem,
        in cgContext: CGContext,
        size: CGSize,
        scaleFactor: CGFloat
    ) {
        guard item.points.count > 1 else { return }
        let cgPoints = item.points.map { denormalize($0.cgPoint, in: size) }
        let baseAlpha = item.tool == .highlighter ? min(0.45, item.opacity * 0.45) : item.opacity
        let baseWidth = (item.tool == .highlighter ? item.strokeWidth * 2.8 : item.strokeWidth) * scaleFactor
        let strokeColor = UIColor(hex: item.colorHex).withAlphaComponent(baseAlpha)

        cgContext.saveGState()

        switch item.nibStyle {
        case .calligraphy:
            cgContext.setStrokeColor(strokeColor.cgColor)
            cgContext.setLineCap(.round)
            let nibAngle = CGFloat.pi / 4.5
            for i in 1..<cgPoints.count {
                let p0 = cgPoints[i - 1]
                let p1 = cgPoints[i]
                let segAngle = atan2(p1.y - p0.y, p1.x - p0.x)
                let factor = 0.35 + 0.85 * abs(sin(segAngle - nibAngle))
                cgContext.setLineWidth(max(1.5, baseWidth * factor))
                cgContext.move(to: p0)
                cgContext.addLine(to: p1)
                cgContext.strokePath()
            }
        case .chisel:
            cgContext.setStrokeColor(strokeColor.cgColor)
            cgContext.setLineWidth(baseWidth * 1.25)
            cgContext.setLineCap(.square)
            cgContext.setLineJoin(.miter)
            cgContext.move(to: cgPoints[0])
            for pt in cgPoints.dropFirst() {
                cgContext.addLine(to: pt)
            }
            cgContext.strokePath()
        case .dashed:
            cgContext.setStrokeColor(strokeColor.cgColor)
            cgContext.setLineWidth(baseWidth)
            cgContext.setLineCap(.round)
            cgContext.setLineDash(phase: 0, lengths: [baseWidth * 2.4, baseWidth * 1.7])
            cgContext.move(to: cgPoints[0])
            for pt in cgPoints.dropFirst() {
                cgContext.addLine(to: pt)
            }
            cgContext.strokePath()
        case .fineliner:
            cgContext.setStrokeColor(strokeColor.cgColor)
            cgContext.setLineWidth(max(1.5 * scaleFactor, baseWidth * 0.45))
            cgContext.setLineCap(.round)
            cgContext.setLineJoin(.round)
            cgContext.move(to: cgPoints[0])
            for i in 1..<cgPoints.count {
                let prev = cgPoints[i - 1]
                let curr = cgPoints[i]
                let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
                cgContext.addQuadCurve(to: mid, control: prev)
            }
            if let last = cgPoints.last {
                cgContext.addLine(to: last)
            }
            cgContext.strokePath()
        case .round:
            cgContext.setStrokeColor(strokeColor.cgColor)
            cgContext.setLineWidth(baseWidth)
            cgContext.setLineCap(.round)
            cgContext.setLineJoin(.round)
            cgContext.move(to: cgPoints[0])
            for i in 1..<cgPoints.count {
                let prev = cgPoints[i - 1]
                let curr = cgPoints[i]
                let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
                cgContext.addQuadCurve(to: mid, control: prev)
            }
            if let last = cgPoints.last {
                cgContext.addLine(to: last)
            }
            cgContext.strokePath()
        }

        cgContext.restoreGState()
    }

    static func denormalize(_ point: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: point.x * size.width, y: point.y * size.height)
    }

    static func denormalize(_ rect: CGRect, in size: CGSize) -> CGRect {
        CGRect(
            x: rect.origin.x * size.width,
            y: rect.origin.y * size.height,
            width: rect.size.width * size.width,
            height: rect.size.height * size.height
        )
    }

    static func drawArrow(
        in context: CGContext,
        from start: CGPoint,
        to end: CGPoint,
        color: UIColor,
        width: CGFloat,
        headScale: CGFloat = 1.0
    ) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 4 else { return }

        let clampedHead = max(0.5, min(2.0, headScale))
        let angle = atan2(dy, dx)
        let headLength = min(length * 0.48, max(20, width * 4.4 * clampedHead))
        let headWidth = headLength * 0.88 * max(0.75, min(1.35, 0.7 + 0.3 * clampedHead))
        let tailWidth = max(2.0, width * 0.55)
        let shaftEndWidth = width * 1.25

        let ux = cos(angle)
        let uy = sin(angle)
        let px = -uy
        let py = ux

        let neckDist = length - headLength * 0.72
        let neckCenter = CGPoint(x: start.x + ux * neckDist, y: start.y + uy * neckDist)

        let p1 = CGPoint(x: start.x + px * tailWidth * 0.5, y: start.y + py * tailWidth * 0.5)
        let p2 = CGPoint(x: neckCenter.x + px * shaftEndWidth * 0.5, y: neckCenter.y + py * shaftEndWidth * 0.5)
        let p3 = CGPoint(x: neckCenter.x + px * headWidth * 0.5, y: neckCenter.y + py * headWidth * 0.5)
        let p4 = end
        let p5 = CGPoint(x: neckCenter.x - px * headWidth * 0.5, y: neckCenter.y - py * headWidth * 0.5)
        let p6 = CGPoint(x: neckCenter.x - px * shaftEndWidth * 0.5, y: neckCenter.y - py * shaftEndWidth * 0.5)
        let p7 = CGPoint(x: start.x - px * tailWidth * 0.5, y: start.y - py * tailWidth * 0.5)

        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: 2), blur: 6, color: UIColor.black.withAlphaComponent(0.28).cgColor)
        let path = UIBezierPath()
        path.move(to: p1)
        path.addLine(to: p2)
        path.addLine(to: p3)
        path.addLine(to: p4)
        path.addLine(to: p5)
        path.addLine(to: p6)
        path.addLine(to: p7)
        path.close()

        color.setFill()
        path.fill()
        context.restoreGState()
    }

    private static func drawStepBadge(
        in context: CGContext,
        center: CGPoint,
        radius: CGFloat,
        number: Int,
        color: UIColor,
        isWhiteText: Bool,
        scaleFactor: CGFloat
    ) {
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: 3 * scaleFactor), blur: 8 * scaleFactor, color: UIColor.black.withAlphaComponent(0.32).cgColor)
        let circle = UIBezierPath(ovalIn: rect)
        color.setFill()
        circle.fill()
        context.restoreGState()

        let ring = UIBezierPath(ovalIn: rect)
        UIColor.white.setStroke()
        ring.lineWidth = 3.0 * scaleFactor
        ring.stroke()

        let text = "\(number)" as NSString
        let font = UIFont.systemFont(ofSize: radius * 1.15, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: isWhiteText ? UIColor.white : UIColor.black
        ]
        let textSize = text.size(withAttributes: attrs)
        let textRect = CGRect(
            x: center.x - textSize.width * 0.5,
            y: center.y - textSize.height * 0.5,
            width: textSize.width,
            height: textSize.height
        )
        text.draw(in: textRect, withAttributes: attrs)
    }

    private static func drawCalloutText(
        _ rawText: String,
        at center: CGPoint,
        fontSize: CGFloat,
        color: UIColor,
        scaleFactor: CGFloat
    ) {
        let display = rawText.isEmpty ? "Note" : rawText
        let font = UIFont.systemFont(ofSize: fontSize, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .strokeColor: UIColor.black.withAlphaComponent(0.65),
            .strokeWidth: -2.5
        ]
        let nsText = display as NSString
        let textSize = nsText.size(withAttributes: attrs)
        let pillRect = CGRect(
            x: center.x - textSize.width * 0.5 - 14 * scaleFactor,
            y: center.y - textSize.height * 0.5 - 8 * scaleFactor,
            width: textSize.width + 28 * scaleFactor,
            height: textSize.height + 16 * scaleFactor
        )
        let bgPath = UIBezierPath(roundedRect: pillRect, cornerRadius: 10 * scaleFactor)
        UIColor.black.withAlphaComponent(0.45).setFill()
        bgPath.fill()

        let textRect = CGRect(
            x: center.x - textSize.width * 0.5,
            y: center.y - textSize.height * 0.5,
            width: textSize.width,
            height: textSize.height
        )
        nsText.draw(in: textRect, withAttributes: attrs)
    }

    private static func drawFilteredRegion(
        in context: CGContext,
        baseImage: UIImage,
        rect: CGRect,
        isPixelate: Bool,
        scaleFactor: CGFloat
    ) {
        guard let cgImage = baseImage.cgImage else { return }
        let clipped = rect.intersection(CGRect(origin: .zero, size: baseImage.size))
        guard !clipped.isEmpty else { return }

        let ciImage = CIImage(cgImage: cgImage)
        let outputCI: CIImage?

        if isPixelate {
            let filter = CIFilter.pixellate()
            filter.inputImage = ciImage
            filter.scale = Float(max(18.0, 22.0 * scaleFactor))
            outputCI = filter.outputImage
        } else {
            let filter = CIFilter.gaussianBlur()
            filter.inputImage = ciImage.clampedToExtent()
            filter.radius = Float(max(14.0, 18.0 * scaleFactor))
            outputCI = filter.outputImage?.cropped(to: ciImage.extent)
        }

        guard let out = outputCI,
              let filteredCG = ciContext.createCGImage(out, from: ciImage.extent) else {
            return
        }

        context.saveGState()
        let path = UIBezierPath(roundedRect: clipped, cornerRadius: 8 * scaleFactor)
        path.addClip()
        UIImage(cgImage: filteredCG).draw(in: CGRect(origin: .zero, size: baseImage.size))
        context.restoreGState()
    }

    private static func drawMagnifierLens(
        in context: CGContext,
        baseImage: UIImage,
        center: CGPoint,
        radius: CGFloat,
        zoom: CGFloat,
        borderColor: UIColor,
        scaleFactor: CGFloat
    ) {
        let lensRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: 6 * scaleFactor), blur: 16 * scaleFactor, color: UIColor.black.withAlphaComponent(0.35).cgColor)
        let shadowCircle = UIBezierPath(ovalIn: lensRect)
        UIColor.white.setFill()
        shadowCircle.fill()
        context.restoreGState()

        context.saveGState()
        let clipPath = UIBezierPath(ovalIn: lensRect)
        clipPath.addClip()

        let zoomedWidth = baseImage.size.width * zoom
        let zoomedHeight = baseImage.size.height * zoom
        let drawOrigin = CGPoint(
            x: center.x - center.x * zoom,
            y: center.y - center.y * zoom
        )
        baseImage.draw(in: CGRect(x: drawOrigin.x, y: drawOrigin.y, width: zoomedWidth, height: zoomedHeight))
        context.restoreGState()

        let border = UIBezierPath(ovalIn: lensRect)
        borderColor.setStroke()
        border.lineWidth = 5.0 * scaleFactor
        border.stroke()
    }

    static func encodeImageData(
        _ renderedImage: UIImage,
        matchingOriginalData originalData: Data?,
        hasEdits: Bool
    ) -> (data: Data, fileExtension: String)? {
        if !hasEdits, let originalData {
            let ext = detectFileExtension(from: originalData)
            return (originalData, ext)
        }

        let normalized = renderedImage.normalizedOrientation(maxDimension: nil)
        guard let cgImage = normalized.cgImage else { return nil }

        let targetType = detectUTType(from: originalData) ?? .jpeg
        if targetType == .png {
            if let png = normalized.pngData() {
                return (png, "png")
            }
        }

        let resolvedType: UTType = (targetType == .heic) ? .heic : .jpeg
        let fileExt = (resolvedType == .heic) ? "heic" : "jpg"

        guard let targetBytes = originalData?.count, targetBytes > 0 else {
            if let data = encodeCGImage(cgImage, type: resolvedType, quality: 0.90) {
                return (data, fileExt)
            }
            return normalized.jpegData(compressionQuality: 0.90).map { ($0, "jpg") }
        }

        // Binary search compression quality to closely match the original file size
        var low: CGFloat = 0.25
        var high: CGFloat = 0.99
        var bestData: Data?
        var bestDiff = Int.max

        for _ in 0..<7 {
            let mid = (low + high) * 0.5
            guard let candidate = encodeCGImage(cgImage, type: resolvedType, quality: mid) else {
                break
            }
            let diff = abs(candidate.count - targetBytes)
            if diff < bestDiff {
                bestDiff = diff
                bestData = candidate
            }
            if candidate.count > targetBytes {
                high = mid
            } else {
                low = mid
            }
        }

        if let bestData {
            return (bestData, fileExt)
        }
        return normalized.jpegData(compressionQuality: 0.90).map { ($0, "jpg") }
    }

    private static func detectUTType(from data: Data?) -> UTType? {
        guard let data,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let typeID = CGImageSourceGetType(source) as String? else {
            return nil
        }
        return UTType(typeID)
    }

    private static func detectFileExtension(from data: Data) -> String {
        if let utType = detectUTType(from: data) {
            if utType == .png { return "png" }
            if utType == .heic { return "heic" }
        }
        return "jpg"
    }

    private static func encodeCGImage(_ cgImage: CGImage, type: UTType, quality: CGFloat) -> Data? {
        let mutableData = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            mutableData,
            type.identifier as CFString,
            1,
            nil
        ) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality,
            kCGImagePropertyOrientation: 1
        ]
        CGImageDestinationAddImage(destination, cgImage, options as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            return nil
        }
        return mutableData as Data
    }
}

extension UIImage {
    func normalizedOrientation(maxDimension: CGFloat? = nil) -> UIImage {
        let pixelWidth = size.width * scale
        let pixelHeight = size.height * scale
        let targetScale: CGFloat
        if let maxDim = maxDimension {
            let longest = max(pixelWidth, pixelHeight)
            targetScale = longest > maxDim ? (maxDim / longest) : 1.0
        } else {
            targetScale = 1.0
        }

        if imageOrientation == .up && scale == 1.0 && targetScale == 1.0 {
            return self
        }

        let targetSize = CGSize(
            width: round(pixelWidth * targetScale),
            height: round(pixelHeight * targetScale)
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
}
