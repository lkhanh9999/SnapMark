import SwiftUI
import UIKit

enum ToolGroup: String, CaseIterable, Identifiable {
    case draw
    case shapes
    case focus
    case edit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .draw: return "Draw"
        case .shapes: return "Shapes"
        case .focus: return "Focus"
        case .edit: return "Edit"
        }
    }

    var systemImage: String {
        switch self {
        case .draw: return "pencil.and.outline"
        case .shapes: return "square.on.circle"
        case .focus: return "eye.slash"
        case .edit: return "slider.horizontal.3"
        }
    }

    var tools: [AnnotationTool] {
        switch self {
        case .draw: return [.pen, .highlighter, .arrow, .line]
        case .shapes: return [.rectangle, .roundedRect, .circle, .text, .stepBadge]
        case .focus: return [.spotlight, .magnifier, .pixelate, .blur]
        case .edit: return [.select, .crop]
        }
    }
}

enum PenNibStyle: String, CaseIterable, Identifiable, Codable {
    case round
    case calligraphy
    case chisel
    case dashed
    case fineliner

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .round: return "Round"
        case .calligraphy: return "Fountain"
        case .chisel: return "Chisel"
        case .dashed: return "Dashed"
        case .fineliner: return "Fine"
        }
    }

    var systemImage: String {
        switch self {
        case .round: return "pencil.tip"
        case .calligraphy: return "scribble.variable"
        case .chisel: return "highlighter"
        case .dashed: return "line.3.horizontal"
        case .fineliner: return "pencil.line"
        }
    }
}

enum AnnotationTool: String, CaseIterable, Identifiable, Codable {
    case select
    case arrow
    case rectangle
    case roundedRect
    case circle
    case line
    case pen
    case highlighter
    case text
    case stepBadge
    case spotlight
    case magnifier
    case pixelate
    case blur
    case crop

    var id: String { rawValue }

    var group: ToolGroup {
        switch self {
        case .pen, .highlighter, .arrow, .line:
            return .draw
        case .rectangle, .roundedRect, .circle, .text, .stepBadge:
            return .shapes
        case .spotlight, .magnifier, .pixelate, .blur:
            return .focus
        case .select, .crop:
            return .edit
        }
    }

    var displayName: String {
        switch self {
        case .select: return "Select"
        case .arrow: return "Arrow"
        case .rectangle: return "Box"
        case .roundedRect: return "Card"
        case .circle: return "Oval"
        case .line: return "Line"
        case .pen: return "Pen"
        case .highlighter: return "Marker"
        case .text: return "Text"
        case .stepBadge: return "Steps"
        case .spotlight: return "Focus"
        case .magnifier: return "Zoom"
        case .pixelate: return "Mosaic"
        case .blur: return "Blur"
        case .crop: return "Crop"
        }
    }

    var systemImage: String {
        switch self {
        case .select: return "cursorarrow"
        case .arrow: return "arrow.up.right"
        case .rectangle: return "rectangle"
        case .roundedRect: return "app"
        case .circle: return "circle"
        case .line: return "line.diagonal"
        case .pen: return "pencil.tip"
        case .highlighter: return "highlighter"
        case .text: return "textformat"
        case .stepBadge: return "1.circle.fill"
        case .spotlight: return "scope"
        case .magnifier: return "plus.magnifyingglass"
        case .pixelate: return "squareshape.split.3x3"
        case .blur: return "drop.halffull"
        case .crop: return "crop"
        }
    }

    var supportsRulerSnap: Bool {
        switch self {
        case .pen, .highlighter, .line, .arrow:
            return true
        default:
            return false
        }
    }

    var supportsColor: Bool {
        switch self {
        case .pixelate, .blur, .crop, .spotlight:
            return false
        default:
            return true
        }
    }

    var supportsStroke: Bool {
        switch self {
        case .select, .pixelate, .blur, .crop, .stepBadge, .spotlight:
            return false
        default:
            return true
        }
    }
}

struct RulerState: Equatable {
    var isVisible: Bool = false
    var center: CGPoint = CGPoint(x: 0.5, y: 0.5)
    var angleDegrees: Double = 0.0
    /// Half-thickness of the visual ruler in canvas points
    static let halfThicknessPt: CGFloat = 24.0

    func projectNormalizedPoint(_ norm: CGPoint, canvasSize: CGSize, edgeSign: CGFloat? = nil) -> (point: CGPoint, side: CGFloat) {
        let w = max(1, canvasSize.width)
        let h = max(1, canvasSize.height)
        let p = CGPoint(x: norm.x * w, y: norm.y * h)
        let c = CGPoint(x: center.x * w, y: center.y * h)

        let rad = angleDegrees * Double.pi / 180.0
        let ux = CGFloat(cos(rad))
        let uy = CGFloat(sin(rad))
        let nx = -uy
        let ny = ux

        let vx = p.x - c.x
        let vy = p.y - c.y
        let along = vx * ux + vy * uy
        let perp = vx * nx + vy * ny

        let chosenSide = edgeSign ?? (perp >= 0 ? 1.0 : -1.0)
        let projectedPx = CGPoint(
            x: c.x + along * ux + chosenSide * Self.halfThicknessPt * nx,
            y: c.y + along * uy + chosenSide * Self.halfThicknessPt * ny
        )
        let clamped = CGPoint(
            x: min(1.0, max(0.0, projectedPx.x / w)),
            y: min(1.0, max(0.0, projectedPx.y / h))
        )
        return (clamped, chosenSide)
    }

    static func snapDegrees(_ rawDegrees: Double) -> Double {
        let normalized = rawDegrees.truncatingRemainder(dividingBy: 360.0)
        let anchors: [Double] = [-180, -135, -90, -45, 0, 45, 90, 135, 180]
        for anchor in anchors {
            if abs(normalized - anchor) <= 3.0 {
                return anchor == -180 ? 180 : anchor
            }
        }
        return normalized
    }
}

struct ColorPreset: Identifiable, Equatable {
    let id: String
    let name: String
    let hex: String

    static let presets: [ColorPreset] = [
        ColorPreset(id: "crimson", name: "Crimson", hex: "#FF2D55"),
        ColorPreset(id: "amber", name: "Amber", hex: "#FF9F0A"),
        ColorPreset(id: "azure", name: "Azure", hex: "#0A84FF"),
        ColorPreset(id: "emerald", name: "Emerald", hex: "#30D158"),
        ColorPreset(id: "violet", name: "Violet", hex: "#BF5AF2"),
        ColorPreset(id: "white", name: "White", hex: "#FFFFFF"),
        ColorPreset(id: "carbon", name: "Carbon", hex: "#1C1C1E")
    ]
}

struct StrokeSizePreset: Identifiable, Equatable {
    let id: String
    let label: String
    let width: CGFloat

    static let presets: [StrokeSizePreset] = [
        StrokeSizePreset(id: "xs", label: "XS", width: 2.0),
        StrokeSizePreset(id: "s", label: "S", width: 4.5),
        StrokeSizePreset(id: "m", label: "M", width: 7.5),
        StrokeSizePreset(id: "l", label: "L", width: 12.0),
        StrokeSizePreset(id: "xl", label: "XL", width: 18.0)
    ]
}

struct CodablePoint: Codable, Equatable {
    var x: CGFloat
    var y: CGFloat

    init(_ point: CGPoint) {
        self.x = point.x
        self.y = point.y
    }

    init(x: CGFloat, y: CGFloat) {
        self.x = x
        self.y = y
    }

    var cgPoint: CGPoint {
        CGPoint(x: x, y: y)
    }
}

struct CodableRect: Codable, Equatable {
    var x: CGFloat
    var y: CGFloat
    var width: CGFloat
    var height: CGFloat

    init(_ rect: CGRect) {
        let standardized = rect.standardized
        self.x = standardized.origin.x
        self.y = standardized.origin.y
        self.width = standardized.size.width
        self.height = standardized.size.height
    }

    var cgRect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }
}

struct AnnotationItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var tool: AnnotationTool
    var start: CodablePoint
    var end: CodablePoint
    var points: [CodablePoint] = []
    var colorHex: String = "#FF2D55"
    var strokeWidth: CGFloat = 5.0
    var nibStyle: PenNibStyle = .round
    var fontSize: CGFloat = 24.0
    var text: String = ""
    var stepNumber: Int = 1
    var magnification: CGFloat = 2.2
    var arrowHeadScale: CGFloat = 1.0
    var opacity: Double = 1.0

    init(
        id: UUID = UUID(),
        tool: AnnotationTool,
        start: CodablePoint,
        end: CodablePoint,
        points: [CodablePoint] = [],
        colorHex: String = "#FF2D55",
        strokeWidth: CGFloat = 5.0,
        nibStyle: PenNibStyle = .round,
        fontSize: CGFloat = 24.0,
        text: String = "",
        stepNumber: Int = 1,
        magnification: CGFloat = 2.2,
        arrowHeadScale: CGFloat = 1.0,
        opacity: Double = 1.0
    ) {
        self.id = id
        self.tool = tool
        self.start = start
        self.end = end
        self.points = points
        self.colorHex = colorHex
        self.strokeWidth = strokeWidth
        self.nibStyle = nibStyle
        self.fontSize = fontSize
        self.text = text
        self.stepNumber = stepNumber
        self.magnification = magnification
        self.arrowHeadScale = arrowHeadScale
        self.opacity = opacity
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        tool = try c.decode(AnnotationTool.self, forKey: .tool)
        start = try c.decode(CodablePoint.self, forKey: .start)
        end = try c.decode(CodablePoint.self, forKey: .end)
        points = try c.decodeIfPresent([CodablePoint].self, forKey: .points) ?? []
        colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? "#FF2D55"
        strokeWidth = try c.decodeIfPresent(CGFloat.self, forKey: .strokeWidth) ?? 5.0
        nibStyle = try c.decodeIfPresent(PenNibStyle.self, forKey: .nibStyle) ?? .round
        fontSize = try c.decodeIfPresent(CGFloat.self, forKey: .fontSize) ?? 24.0
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        stepNumber = try c.decodeIfPresent(Int.self, forKey: .stepNumber) ?? 1
        magnification = try c.decodeIfPresent(CGFloat.self, forKey: .magnification) ?? 2.2
        arrowHeadScale = try c.decodeIfPresent(CGFloat.self, forKey: .arrowHeadScale) ?? 1.0
        opacity = try c.decodeIfPresent(Double.self, forKey: .opacity) ?? 1.0
    }

    var normalizedBoundingRect: CGRect {
        switch tool {
        case .pen, .highlighter:
            guard !points.isEmpty else {
                return CGRect(x: start.x, y: start.y, width: 0.02, height: 0.02)
            }
            var minX = points[0].x
            var maxX = points[0].x
            var minY = points[0].y
            var maxY = points[0].y
            for pt in points {
                minX = min(minX, pt.x)
                maxX = max(maxX, pt.x)
                minY = min(minY, pt.y)
                maxY = max(maxY, pt.y)
            }
            return CGRect(x: minX, y: minY, width: max(0.02, maxX - minX), height: max(0.02, maxY - minY))
        case .stepBadge:
            let radius: CGFloat = 0.036
            return CGRect(x: start.x - radius, y: start.y - radius, width: radius * 2, height: radius * 2)
        case .text:
            let estimatedW = max(0.14, CGFloat(max(4, text.count)) * 0.018)
            let estimatedH: CGFloat = 0.06
            return CGRect(x: start.x - estimatedW * 0.5, y: start.y - estimatedH * 0.5, width: estimatedW, height: estimatedH)
        case .magnifier:
            let radius = max(0.07, hypot(end.x - start.x, end.y - start.y))
            return CGRect(x: start.x - radius, y: start.y - radius, width: radius * 2, height: radius * 2)
        default:
            let minX = min(start.x, end.x)
            let minY = min(start.y, end.y)
            let w = max(0.02, abs(end.x - start.x))
            let h = max(0.02, abs(end.y - start.y))
            return CGRect(x: minX, y: minY, width: w, height: h)
        }
    }

    func hitTest(normalizedPoint: CGPoint, tolerance: CGFloat = 0.035) -> Bool {
        switch tool {
        case .arrow, .line:
            return Self.distanceFromPoint(normalizedPoint, toSegmentStart: start.cgPoint, end: end.cgPoint) <= tolerance
        case .pen, .highlighter:
            guard points.count > 1 else {
                return hypot(normalizedPoint.x - start.x, normalizedPoint.y - start.y) <= tolerance
            }
            for i in 0..<(points.count - 1) {
                let d = Self.distanceFromPoint(normalizedPoint, toSegmentStart: points[i].cgPoint, end: points[i + 1].cgPoint)
                if d <= tolerance {
                    return true
                }
            }
            return false
        case .stepBadge, .magnifier, .text:
            return normalizedBoundingRect.insetBy(dx: -tolerance, dy: -tolerance).contains(normalizedPoint)
        default:
            return normalizedBoundingRect.insetBy(dx: -tolerance, dy: -tolerance).contains(normalizedPoint)
        }
    }

    mutating func translate(dx: CGFloat, dy: CGFloat) {
        start.x += dx
        start.y += dy
        end.x += dx
        end.y += dy
        for index in points.indices {
            points[index].x += dx
            points[index].y += dy
        }
    }

    var normalizedCenter: CGPoint {
        let rect = normalizedBoundingRect
        return CGPoint(x: rect.midX, y: rect.midY)
    }

    mutating func reverseDirection() {
        let temp = start
        start = end
        end = temp
        if !points.isEmpty {
            points.reverse()
        }
    }

    mutating func scaleAroundCenter(factor: CGFloat, aspect: CGFloat = 1.0, scaleStroke: Bool = true) {
        let safeFactor = max(0.35, min(3.0, factor))
        let center: CGPoint
        if tool == .arrow || tool == .line {
            center = CGPoint(x: (start.x + end.x) * 0.5, y: (start.y + end.y) * 0.5)
        } else {
            center = normalizedCenter
        }

        func scalePt(_ p: CodablePoint) -> CodablePoint {
            let nx = center.x + (p.x - center.x) * safeFactor
            let ny = center.y + (p.y - center.y) * safeFactor
            return CodablePoint(
                x: min(1.0, max(0.0, nx)),
                y: min(1.0, max(0.0, ny))
            )
        }

        _ = aspect
        start = scalePt(start)
        end = scalePt(end)
        for idx in points.indices {
            points[idx] = scalePt(points[idx])
        }
        if scaleStroke {
            strokeWidth = max(2.0, min(28.0, strokeWidth * safeFactor))
            fontSize = max(12.0, min(72.0, fontSize * safeFactor))
        }
    }

    mutating func rotateAroundCenter(degrees: Double, canvasSize: CGSize) {
        let w = max(1.0, canvasSize.width)
        let h = max(1.0, canvasSize.height)
        let rad = degrees * Double.pi / 180.0
        let cosA = CGFloat(cos(rad))
        let sinA = CGFloat(sin(rad))

        let centerNorm: CGPoint
        if tool == .arrow || tool == .line {
            centerNorm = CGPoint(x: (start.x + end.x) * 0.5, y: (start.y + end.y) * 0.5)
        } else {
            centerNorm = normalizedCenter
        }
        let cx = centerNorm.x * w
        let cy = centerNorm.y * h

        func rot(_ p: CodablePoint) -> CodablePoint {
            let dx = p.x * w - cx
            let dy = p.y * h - cy
            let rx = cx + dx * cosA - dy * sinA
            let ry = cy + dx * sinA + dy * cosA
            return CodablePoint(
                x: min(1.0, max(0.0, rx / w)),
                y: min(1.0, max(0.0, ry / h))
            )
        }

        start = rot(start)
        end = rot(end)
        for idx in points.indices {
            points[idx] = rot(points[idx])
        }
    }

    mutating func clampInsideBounds() {
        start.x = min(1.0, max(0.0, start.x))
        start.y = min(1.0, max(0.0, start.y))
        end.x = min(1.0, max(0.0, end.x))
        end.y = min(1.0, max(0.0, end.y))
        for idx in points.indices {
            points[idx].x = min(1.0, max(0.0, points[idx].x))
            points[idx].y = min(1.0, max(0.0, points[idx].y))
        }
    }

    private static func distanceFromPoint(_ p: CGPoint, toSegmentStart a: CGPoint, end b: CGPoint) -> CGFloat {
        let abx = b.x - a.x
        let aby = b.y - a.y
        let lenSq = abx * abx + aby * aby
        if lenSq == 0 {
            return hypot(p.x - a.x, p.y - a.y)
        }
        let t = max(0, min(1, ((p.x - a.x) * abx + (p.y - a.y) * aby) / lenSq))
        let proj = CGPoint(x: a.x + t * abx, y: a.y + t * aby)
        return hypot(p.x - proj.x, p.y - proj.y)
    }
}

enum SelectionHandle: Equatable {
    case move
    case startPoint
    case endPoint
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
}

struct PrivacyDetection: Identifiable, Equatable {
    enum Category: String, Codable {
        case face = "Face"
        case email = "Email"
        case phone = "Phone"
        case url = "URL"
        case sensitiveNumber = "ID / Card"
    }

    let id: UUID = UUID()
    let category: Category
    let label: String
    let normalizedRect: CGRect
    var isSelected: Bool = true
}

struct SavedSnapProject: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var imageFilename: String
    var annotations: [AnnotationItem]
    var cropRect: CodableRect?
}

extension Color {
    static let snapAccent = Color(hex: "#FF2D55")
    static let snapCanvasDark = Color(red: 0.06, green: 0.07, blue: 0.09)
    static let snapSurfaceDark = Color(red: 0.11, green: 0.12, blue: 0.15)

    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (255, 45, 85)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}

extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
