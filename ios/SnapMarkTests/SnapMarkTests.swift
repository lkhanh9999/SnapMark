import XCTest
@testable import SnapMark

final class SnapMarkTests: XCTestCase {
    func testSmartAngleSnapSnapsNearHorizontal() {
        let start = CGPoint(x: 0.2, y: 0.5)
        let nearHorizontal = CGPoint(x: 0.7, y: 0.515)
        let snapped = EditorViewModel.snapPoint(from: start, to: nearHorizontal, imageAspect: 1.0)
        XCTAssertEqual(snapped.y, 0.5, accuracy: 0.001)
    }

    func testRulerProjectsPointsOntoStraightEdge() {
        let ruler = RulerState(isVisible: true, center: CGPoint(x: 0.5, y: 0.5), angleDegrees: 0.0)
        let canvasSize = CGSize(width: 400, height: 800)
        let p1 = ruler.projectNormalizedPoint(CGPoint(x: 0.2, y: 0.55), canvasSize: canvasSize)
        let p2 = ruler.projectNormalizedPoint(CGPoint(x: 0.8, y: 0.62), canvasSize: canvasSize, edgeSign: p1.side)
        XCTAssertEqual(p1.point.y, p2.point.y, accuracy: 0.0001)
    }

    func testRulerAngleSnapWithinThreshold() {
        XCTAssertEqual(RulerState.snapDegrees(43.5), 45.0, accuracy: 0.001)
        XCTAssertEqual(RulerState.snapDegrees(1.5), 0.0, accuracy: 0.001)
        XCTAssertEqual(RulerState.snapDegrees(22.0), 22.0, accuracy: 0.001)
    }

    func testVisionPrivacyClassification() {
        XCTAssertEqual(VisionPrivacyEngine.classifySensitiveText("support@snapmark.app"), .email)
        XCTAssertEqual(VisionPrivacyEngine.classifySensitiveText("+1 (415) 555-0199"), .phone)
        XCTAssertEqual(VisionPrivacyEngine.classifySensitiveText("4532 8810 2291 0041"), .sensitiveNumber)
        XCTAssertNil(VisionPrivacyEngine.classifySensitiveText("Travel Expenses"))
    }

    func testAnnotationHitTestingAndTranslation() {
        var item = AnnotationItem(
            tool: .rectangle,
            start: CodablePoint(x: 0.2, y: 0.2),
            end: CodablePoint(x: 0.5, y: 0.4)
        )
        XCTAssertTrue(item.hitTest(normalizedPoint: CGPoint(x: 0.35, y: 0.3)))
        XCTAssertFalse(item.hitTest(normalizedPoint: CGPoint(x: 0.85, y: 0.85)))

        item.translate(dx: 0.1, dy: 0.1)
        XCTAssertEqual(item.start.x, 0.3, accuracy: 0.0001)
        XCTAssertEqual(item.end.y, 0.5, accuracy: 0.0001)
    }

    @MainActor
    func testUndoRedoStack() {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200))
        let dummyImage = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
        }
        let vm = EditorViewModel(baseImage: dummyImage)
        vm.selectTool(.stepBadge)
        vm.beginDrag(at: CGPoint(x: 0.4, y: 0.4))
        XCTAssertEqual(vm.annotations.count, 1)
        XCTAssertTrue(vm.canUndo)

        vm.undo()
        XCTAssertEqual(vm.annotations.count, 0)
        XCTAssertTrue(vm.canRedo)

        vm.redo()
        XCTAssertEqual(vm.annotations.count, 1)
    }

    func testCanvasRendererSupportsNibStyles() {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 800))
        let base = renderer.image { ctx in
            UIColor.systemGray6.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 400, height: 800))
        }
        let items = [
            AnnotationItem(
                tool: .pen,
                start: CodablePoint(x: 0.1, y: 0.2),
                end: CodablePoint(x: 0.8, y: 0.2),
                points: [CodablePoint(x: 0.1, y: 0.2), CodablePoint(x: 0.8, y: 0.2)],
                strokeWidth: 8,
                nibStyle: .calligraphy,
                opacity: 0.75
            ),
            AnnotationItem(
                tool: .line,
                start: CodablePoint(x: 0.1, y: 0.4),
                end: CodablePoint(x: 0.9, y: 0.4),
                strokeWidth: 5,
                nibStyle: .dashed,
                opacity: 0.9
            )
        ]
        let output = CanvasRenderer.renderAnnotatedImage(baseImage: base, annotations: items)
        XCTAssertEqual(Int(output.size.width), 400)
        XCTAssertEqual(Int(output.size.height), 800)
    }

    func testCanvasRendererPreservesHighResolutionDimensions() {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 4032, height: 3024), format: format)
        let photo12MP = renderer.image { ctx in
            UIColor.systemBlue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 4032, height: 3024))
        }
        let item = AnnotationItem(
            tool: .arrow,
            start: CodablePoint(x: 0.2, y: 0.2),
            end: CodablePoint(x: 0.8, y: 0.7)
        )
        let rendered = CanvasRenderer.renderAnnotatedImage(baseImage: photo12MP, annotations: [item])
        XCTAssertEqual(Int(rendered.size.width * rendered.scale), 4032)
        XCTAssertEqual(Int(rendered.size.height * rendered.scale), 3024)

        if let originalJpeg = photo12MP.jpegData(compressionQuality: 0.82),
           let encoded = CanvasRenderer.encodeImageData(rendered, matchingOriginalData: originalJpeg, hasEdits: true) {
            XCTAssertEqual(encoded.fileExtension, "jpg")
            XCTAssertGreaterThan(encoded.data.count, 0)
        }
    }

    func testAnnotationTransformHelpers() {
        var arrow = AnnotationItem(
            tool: .arrow,
            start: CodablePoint(x: 0.2, y: 0.5),
            end: CodablePoint(x: 0.8, y: 0.5),
            strokeWidth: 6.0
        )

        // Reverse direction swaps tail and tip
        arrow.reverseDirection()
        XCTAssertEqual(arrow.start.x, 0.8, accuracy: 0.0001)
        XCTAssertEqual(arrow.end.x, 0.2, accuracy: 0.0001)

        // Scale around center grows length and stroke width
        let prevLength = abs(arrow.end.x - arrow.start.x)
        arrow.scaleAroundCenter(factor: 1.2)
        XCTAssertGreaterThan(abs(arrow.end.x - arrow.start.x), prevLength)
        XCTAssertGreaterThan(arrow.strokeWidth, 6.0)

        // Rotate 90 degrees around center on a square canvas
        var horiz = AnnotationItem(
            tool: .arrow,
            start: CodablePoint(x: 0.3, y: 0.5),
            end: CodablePoint(x: 0.7, y: 0.5)
        )
        horiz.rotateAroundCenter(degrees: 90, canvasSize: CGSize(width: 500, height: 500))
        XCTAssertEqual(horiz.start.x, 0.5, accuracy: 0.001)
        XCTAssertEqual(horiz.end.x, 0.5, accuracy: 0.001)
        XCTAssertNotEqual(horiz.start.y, horiz.end.y, accuracy: 0.1)
    }
}
