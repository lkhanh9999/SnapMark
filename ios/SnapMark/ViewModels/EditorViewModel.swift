import Combine
import Foundation
import Photos
import SwiftUI
import UIKit

@MainActor
final class EditorViewModel: ObservableObject {
    @Published var baseImage: UIImage
    @Published var annotations: [AnnotationItem] = []
    @Published var activeGroup: ToolGroup = .draw
    @Published var activeTool: AnnotationTool = .arrow
    @Published var activeColorHex: String = "#FF2D55"
    @Published var strokeWidth: CGFloat = 6.0
    @Published var strokeOpacity: Double = 1.0
    @Published var activeNibStyle: PenNibStyle = .round
    @Published var fontSize: CGFloat = 26.0
    @Published var smartAngleSnap: Bool = true
    @Published var loupeEnabled: Bool = false
    @Published var loupeZoom: CGFloat = 2.5
    @Published var showSelectionBox: Bool = false
    @Published var showMenuBars: Bool = true
    @Published var isPanMode: Bool = false
    @Published var arrowHeadScale: CGFloat = 1.0
    @Published var ruler: RulerState = RulerState()
    @Published var nextStepNumber: Int = 1
    @Published var magnifierZoom: CGFloat = 2.2

    @Published var selectedAnnotationID: UUID?
    @Published var activeDraft: AnnotationItem?
    @Published var loupeNormalizedPoint: CGPoint?
    @Published var cropRect: CodableRect?
    @Published var pendingCropDraft: CodableRect?

    @Published var privacyDetections: [PrivacyDetection] = []
    @Published var isScanningPrivacy: Bool = false
    @Published var showPrivacySheet: Bool = false

    @Published var editingTextItemID: UUID?
    @Published var textInputBuffer: String = ""
    @Published var showTextEditor: Bool = false

    @Published var toastMessage: String?
    @Published var exportedShareImage: UIImage?
    @Published var showShareSheet: Bool = false

    @Published private(set) var undoStack: [[AnnotationItem]] = []
    @Published private(set) var redoStack: [[AnnotationItem]] = []

    var projectID: UUID?
    var projectTitle: String
    let originalImageData: Data?

    private let visionEngine = VisionPrivacyEngine()
    private let projectStore = LocalProjectStore()
    private var dragStartNormalized: CGPoint?
    private var dragPreviousNormalized: CGPoint?
    private var isDraggingSelectedItem = false
    private var activeSelectionHandle: SelectionHandle?
    private var transformOriginItem: AnnotationItem?
    private var transformStartDistance: CGFloat = 0.0
    private var lastCanvasSize: CGSize = CGSize(width: 400, height: 700)
    private var activeRulerEdgeSign: CGFloat?
    private var toastTask: Task<Void, Never>?

    init(
        baseImage: UIImage,
        originalImageData: Data? = nil,
        annotations: [AnnotationItem] = [],
        cropRect: CodableRect? = nil,
        projectID: UUID? = nil,
        projectTitle: String = "Annotated Snap"
    ) {
        self.baseImage = baseImage.normalizedOrientation(maxDimension: nil)
        self.originalImageData = originalImageData
        self.annotations = annotations
        self.cropRect = cropRect
        self.projectID = projectID
        self.projectTitle = projectTitle
        let maxStep = annotations.filter { $0.tool == .stepBadge }.map(\.stepNumber).max() ?? 0
        self.nextStepNumber = maxStep + 1
    }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    var selectedAnnotation: AnnotationItem? {
        guard let id = selectedAnnotationID else { return nil }
        return annotations.first(where: { $0.id == id })
    }

    func selectTool(_ tool: AnnotationTool) {
        activeTool = tool
        activeGroup = tool.group
        if tool == .select {
            showSelectionBox = true
        } else {
            selectedAnnotationID = nil
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func toggleSelectionBox() {
        showSelectionBox.toggle()
        impactLight()
        showToast(showSelectionBox ? "Selection Box ON" : "Selection Box OFF")
    }

    func toggleMenuBars() {
        showMenuBars.toggle()
        impactLight()
    }

    func togglePanMode() {
        isPanMode.toggle()
        loupeNormalizedPoint = nil
        impactLight()
        showToast(isPanMode ? "Pan mode · 1 finger to move" : "Draw mode")
    }

    func cancelActiveDraft() {
        activeDraft = nil
        pendingCropDraft = nil
        loupeNormalizedPoint = nil
        isDraggingSelectedItem = false
        activeSelectionHandle = nil
        transformOriginItem = nil
        dragStartNormalized = nil
        dragPreviousNormalized = nil
        activeRulerEdgeSign = nil
    }

    func selectGroup(_ group: ToolGroup) {
        activeGroup = group
        if !group.tools.contains(activeTool), let first = group.tools.first {
            activeTool = first
        }
        if activeTool != .select {
            selectedAnnotationID = nil
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func toggleRuler() {
        ruler.isVisible.toggle()
        impactLight()
        showToast(ruler.isVisible ? "Ruler enabled · drag or rotate to align" : "Ruler hidden")
    }

    func setRulerAngle(_ degrees: Double) {
        ruler.angleDegrees = RulerState.snapDegrees(degrees)
    }

    // MARK: - Drag & Drawing Lifecycle

    func beginDrag(at normalized: CGPoint, canvasSize: CGSize = CGSize(width: 400, height: 700)) {
        var clamped = clampNormalized(normalized)
        dragStartNormalized = clamped
        dragPreviousNormalized = clamped
        activeRulerEdgeSign = nil

        if activeTool == .select {
            if let hit = annotations.reversed().first(where: { $0.hitTest(normalizedPoint: clamped) }) {
                selectedAnnotationID = hit.id
                isDraggingSelectedItem = true
                loupeNormalizedPoint = nil
                pushUndoSnapshot()
                impactLight()
            } else {
                selectedAnnotationID = nil
                isDraggingSelectedItem = false
            }
            return
        }

        if activeTool == .crop {
            pendingCropDraft = CodableRect(CGRect(origin: clamped, size: .zero))
            loupeNormalizedPoint = loupeEnabled ? clamped : nil
            return
        }

        if activeTool == .stepBadge {
            loupeNormalizedPoint = loupeEnabled ? clamped : nil
            activeDraft = AnnotationItem(
                tool: .stepBadge,
                start: CodablePoint(clamped),
                end: CodablePoint(clamped),
                colorHex: activeColorHex,
                stepNumber: nextStepNumber
            )
            return
        }

        if activeTool == .text {
            let newItem = AnnotationItem(
                tool: .text,
                start: CodablePoint(clamped),
                end: CodablePoint(clamped),
                colorHex: activeColorHex,
                fontSize: fontSize,
                text: "",
                opacity: strokeOpacity
            )
            pushUndoSnapshot()
            annotations.append(newItem)
            selectedAnnotationID = newItem.id
            editingTextItemID = newItem.id
            textInputBuffer = ""
            showTextEditor = true
            impactLight()
            return
        }

        if ruler.isVisible && activeTool.supportsRulerSnap {
            let projected = ruler.projectNormalizedPoint(clamped, canvasSize: canvasSize)
            clamped = projected.point
            activeRulerEdgeSign = projected.side
            dragStartNormalized = clamped
        }

        selectedAnnotationID = nil
        loupeNormalizedPoint = loupeEnabled ? clamped : nil

        var draft = AnnotationItem(
            tool: activeTool,
            start: CodablePoint(clamped),
            end: CodablePoint(clamped),
            points: (activeTool == .pen || activeTool == .highlighter) ? [CodablePoint(clamped)] : [],
            colorHex: activeColorHex,
            strokeWidth: strokeWidth,
            nibStyle: activeNibStyle,
            fontSize: fontSize,
            magnification: magnifierZoom,
            arrowHeadScale: arrowHeadScale,
            opacity: strokeOpacity
        )
        if activeTool == .magnifier {
            draft.end = CodablePoint(CGPoint(x: clamped.x + 0.14, y: clamped.y))
        }
        activeDraft = draft
    }

    func updateDrag(to normalized: CGPoint, canvasSize: CGSize = CGSize(width: 400, height: 700)) {
        var clamped = clampNormalized(normalized)

        if activeTool == .select, isDraggingSelectedItem,
           let selectedID = selectedAnnotationID,
           let prev = dragPreviousNormalized,
           let idx = annotations.firstIndex(where: { $0.id == selectedID }) {
            let dx = clamped.x - prev.x
            let dy = clamped.y - prev.y
            annotations[idx].translate(dx: dx, dy: dy)
            dragPreviousNormalized = clamped
            loupeNormalizedPoint = nil
            return
        }

        if activeTool == .crop, let start = dragStartNormalized {
            let rect = CGRect(
                x: min(start.x, clamped.x),
                y: min(start.y, clamped.y),
                width: abs(clamped.x - start.x),
                height: abs(clamped.y - start.y)
            )
            pendingCropDraft = CodableRect(rect)
            loupeNormalizedPoint = loupeEnabled ? clamped : nil
            return
        }

        guard var draft = activeDraft else { return }

        if draft.tool == .stepBadge {
            draft.start = CodablePoint(clamped)
            draft.end = CodablePoint(clamped)
            loupeNormalizedPoint = loupeEnabled ? clamped : nil
            activeDraft = draft
            return
        }

        if ruler.isVisible && draft.tool.supportsRulerSnap {
            let projected = ruler.projectNormalizedPoint(clamped, canvasSize: canvasSize, edgeSign: activeRulerEdgeSign)
            clamped = projected.point
            if draft.tool == .pen || draft.tool == .highlighter {
                // Keep straight edge clean with start & end points along ruler
                if draft.points.count <= 1 {
                    draft.points.append(CodablePoint(clamped))
                } else {
                    draft.points[draft.points.count - 1] = CodablePoint(clamped)
                }
            }
            draft.end = CodablePoint(clamped)
            loupeNormalizedPoint = loupeEnabled ? clamped : nil
            activeDraft = draft
            return
        }

        if draft.tool == .pen || draft.tool == .highlighter {
            if let last = draft.points.last?.cgPoint {
                let dist = hypot(clamped.x - last.x, clamped.y - last.y)
                if dist >= 0.004 {
                    draft.points.append(CodablePoint(clamped))
                }
            } else {
                draft.points.append(CodablePoint(clamped))
            }
            draft.end = CodablePoint(clamped)
        } else if (draft.tool == .arrow || draft.tool == .line), smartAngleSnap, let start = dragStartNormalized {
            let snapped = Self.snapPoint(from: start, to: clamped, imageAspect: baseImage.size.width / max(1, baseImage.size.height))
            draft.end = CodablePoint(snapped)
            loupeNormalizedPoint = loupeEnabled ? snapped : nil
            activeDraft = draft
            return
        } else {
            draft.end = CodablePoint(clamped)
        }

        loupeNormalizedPoint = loupeEnabled ? clamped : nil
        activeDraft = draft
    }

    func endDrag() {
        loupeNormalizedPoint = nil
        isDraggingSelectedItem = false
        dragStartNormalized = nil
        dragPreviousNormalized = nil
        activeRulerEdgeSign = nil

        if activeTool == .crop, let pending = pendingCropDraft {
            if pending.width >= 0.08 && pending.height >= 0.08 {
                cropRect = pending
                impactMedium()
                showToast("Crop region applied")
            }
            pendingCropDraft = nil
            return
        }

        guard let draft = activeDraft else { return }
        activeDraft = nil

        if draft.tool == .stepBadge {
            pushUndoSnapshot()
            annotations.append(draft)
            nextStepNumber += 1
            selectedAnnotationID = draft.id
            impactMedium()
            return
        }

        let rect = draft.normalizedBoundingRect
        let isTinyPoint = rect.width < 0.015 && rect.height < 0.015 && draft.points.count < 2
        if isTinyPoint && draft.tool != .magnifier {
            return
        }

        pushUndoSnapshot()
        annotations.append(draft)
        selectedAnnotationID = draft.id
        impactLight()
    }

    // MARK: - Selection & Style Actions

    func handleTap(at normalized: CGPoint) {
        let clamped = clampNormalized(normalized)
        if let hit = annotations.reversed().first(where: { $0.hitTest(normalizedPoint: clamped) }) {
            selectedAnnotationID = hit.id
            if hit.tool == .text {
                editingTextItemID = hit.id
                textInputBuffer = hit.text
                showTextEditor = true
            }
            impactLight()
        } else {
            selectedAnnotationID = nil
        }
    }

    func commitTextEdit() {
        guard let id = editingTextItemID,
              let idx = annotations.firstIndex(where: { $0.id == id }) else {
            showTextEditor = false
            return
        }
        let trimmed = textInputBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            annotations.remove(at: idx)
            selectedAnnotationID = nil
        } else {
            annotations[idx].text = trimmed
        }
        editingTextItemID = nil
        showTextEditor = false
    }

    func deleteSelected() {
        guard let id = selectedAnnotationID,
              let idx = annotations.firstIndex(where: { $0.id == id }) else { return }
        pushUndoSnapshot()
        annotations.remove(at: idx)
        selectedAnnotationID = nil
        impactLight()
    }

    func duplicateSelected() {
        guard let item = selectedAnnotation else { return }
        pushUndoSnapshot()
        var copy = item
        copy.id = UUID()
        copy.translate(dx: 0.04, dy: 0.04)
        if copy.tool == .stepBadge {
            copy.stepNumber = nextStepNumber
            nextStepNumber += 1
        }
        annotations.append(copy)
        selectedAnnotationID = copy.id
        impactLight()
    }

    func recolorSelected(_ hex: String) {
        activeColorHex = hex
        guard let id = selectedAnnotationID,
              let idx = annotations.firstIndex(where: { $0.id == id }) else { return }
        pushUndoSnapshot()
        annotations[idx].colorHex = hex
        impactLight()
    }

    func applyNibStyle(_ nib: PenNibStyle) {
        activeNibStyle = nib
        if let id = selectedAnnotationID,
           let idx = annotations.firstIndex(where: { $0.id == id }) {
            pushUndoSnapshot()
            annotations[idx].nibStyle = nib
        }
        impactLight()
    }

    func applyStrokeSize(_ width: CGFloat) {
        strokeWidth = width
        if let id = selectedAnnotationID,
           let idx = annotations.firstIndex(where: { $0.id == id }) {
            annotations[idx].strokeWidth = width
        }
    }

    func applyArrowHeadScale(_ scale: CGFloat) {
        let clamped = max(0.5, min(2.0, scale))
        arrowHeadScale = clamped
        if let id = selectedAnnotationID,
           let idx = annotations.firstIndex(where: { $0.id == id }) {
            annotations[idx].arrowHeadScale = clamped
        }
    }

    func applyOpacity(_ opacity: Double) {
        strokeOpacity = opacity
        if let id = selectedAnnotationID,
           let idx = annotations.firstIndex(where: { $0.id == id }) {
            annotations[idx].opacity = opacity
        }
    }

    func flipSelectedDirection() {
        guard let id = selectedAnnotationID,
              let idx = annotations.firstIndex(where: { $0.id == id }) else { return }
        pushUndoSnapshot()
        annotations[idx].reverseDirection()
        impactLight()
    }

    func rotateSelected(by degrees: Double) {
        guard let id = selectedAnnotationID,
              let idx = annotations.firstIndex(where: { $0.id == id }) else { return }
        pushUndoSnapshot()
        annotations[idx].rotateAroundCenter(degrees: degrees, canvasSize: lastCanvasSize)
        impactLight()
    }

    func scaleSelected(by factor: CGFloat) {
        guard let id = selectedAnnotationID,
              let idx = annotations.firstIndex(where: { $0.id == id }) else { return }
        pushUndoSnapshot()
        let aspect = lastCanvasSize.width / max(1, lastCanvasSize.height)
        annotations[idx].scaleAroundCenter(factor: factor, aspect: aspect, scaleStroke: true)
        impactLight()
    }

    // MARK: - Interactive Selection Box Handle Gestures

    func beginHandleDrag(handle: SelectionHandle, at normalized: CGPoint, canvasSize: CGSize) {
        lastCanvasSize = canvasSize
        guard let id = selectedAnnotationID,
              let item = annotations.first(where: { $0.id == id }) else { return }
        let clamped = clampNormalized(normalized)
        activeSelectionHandle = handle
        transformOriginItem = item
        dragStartNormalized = clamped
        dragPreviousNormalized = clamped
        let center = item.normalizedCenter
        transformStartDistance = max(0.02, hypot(
            (clamped.x - center.x) * max(1, canvasSize.width),
            (clamped.y - center.y) * max(1, canvasSize.height)
        ))
        pushUndoSnapshot()
        loupeNormalizedPoint = nil
        impactLight()
    }

    func updateHandleDrag(to normalized: CGPoint, canvasSize: CGSize) {
        lastCanvasSize = canvasSize
        guard let handle = activeSelectionHandle,
              let id = selectedAnnotationID,
              let idx = annotations.firstIndex(where: { $0.id == id }),
              let origin = transformOriginItem,
              let startDrag = dragStartNormalized else { return }

        let clamped = clampNormalized(normalized)
        var updated = origin
        loupeNormalizedPoint = nil

        switch handle {
        case .move:
            let dx = clamped.x - startDrag.x
            let dy = clamped.y - startDrag.y
            updated.translate(dx: dx, dy: dy)
            annotations[idx] = updated

        case .startPoint:
            var target = clamped
            if (origin.tool == .arrow || origin.tool == .line) && smartAngleSnap {
                let aspect = canvasSize.width / max(1, canvasSize.height)
                target = Self.snapPoint(from: origin.end.cgPoint, to: clamped, imageAspect: aspect)
            }
            updated.start = CodablePoint(target)
            annotations[idx] = updated

        case .endPoint:
            var target = clamped
            if (origin.tool == .arrow || origin.tool == .line) && smartAngleSnap {
                let aspect = canvasSize.width / max(1, canvasSize.height)
                target = Self.snapPoint(from: origin.start.cgPoint, to: clamped, imageAspect: aspect)
            }
            updated.end = CodablePoint(target)
            annotations[idx] = updated

        case .topLeft, .topRight, .bottomLeft, .bottomRight:
            if origin.tool == .arrow || origin.tool == .line || origin.tool == .pen || origin.tool == .highlighter || origin.tool == .stepBadge || origin.tool == .text || origin.tool == .magnifier {
                let center = origin.normalizedCenter
                let currDist = hypot(
                    (clamped.x - center.x) * max(1, canvasSize.width),
                    (clamped.y - center.y) * max(1, canvasSize.height)
                )
                let ratio = max(0.35, min(3.0, currDist / max(8, transformStartDistance)))
                if origin.tool == .magnifier {
                    let radius = max(0.05, min(0.38, hypot(clamped.x - origin.start.x, clamped.y - origin.start.y)))
                    updated.end = CodablePoint(CGPoint(x: min(1, origin.start.x + radius), y: origin.start.y))
                } else if origin.tool == .text {
                    updated.fontSize = max(12.0, min(72.0, origin.fontSize * ratio))
                } else {
                    let aspect = canvasSize.width / max(1, canvasSize.height)
                    updated.scaleAroundCenter(factor: ratio, aspect: aspect, scaleStroke: true)
                }
                annotations[idx] = updated
            } else {
                let rect = origin.normalizedBoundingRect
                let anchor: CGPoint
                switch handle {
                case .topLeft:
                    anchor = CGPoint(x: rect.maxX, y: rect.maxY)
                case .topRight:
                    anchor = CGPoint(x: rect.minX, y: rect.maxY)
                case .bottomLeft:
                    anchor = CGPoint(x: rect.maxX, y: rect.minY)
                default:
                    anchor = CGPoint(x: rect.minX, y: rect.minY)
                }
                let minX = min(anchor.x, clamped.x)
                let minY = min(anchor.y, clamped.y)
                let maxX = max(anchor.x, clamped.x)
                let maxY = max(anchor.y, clamped.y)
                updated.start = CodablePoint(CGPoint(x: minX, y: minY))
                updated.end = CodablePoint(CGPoint(x: max(minX + 0.03, maxX), y: max(minY + 0.03, maxY)))
                annotations[idx] = updated
            }
        }
    }

    func endHandleDrag() {
        activeSelectionHandle = nil
        transformOriginItem = nil
        dragStartNormalized = nil
        dragPreviousNormalized = nil
        loupeNormalizedPoint = nil
    }

    func resetCrop() {
        cropRect = nil
        showToast("Crop reset")
    }

    // MARK: - Undo / Redo

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(annotations)
        annotations = previous
        selectedAnnotationID = nil
        impactLight()
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(annotations)
        annotations = next
        selectedAnnotationID = nil
        impactLight()
    }

    func clearAll() {
        guard !annotations.isEmpty || cropRect != nil else { return }
        pushUndoSnapshot()
        annotations.removeAll()
        cropRect = nil
        nextStepNumber = 1
        selectedAnnotationID = nil
        impactMedium()
        showToast("Canvas cleared")
    }

    private func pushUndoSnapshot() {
        undoStack.append(annotations)
        if undoStack.count > 35 {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
    }

    // MARK: - Apple Vision Privacy Auto-Redact

    func runPrivacyScan() {
        guard !isScanningPrivacy else { return }
        isScanningPrivacy = true
        Task {
            let detections = await visionEngine.scan(image: baseImage)
            self.privacyDetections = detections
            self.isScanningPrivacy = false
            self.showPrivacySheet = true
            if detections.isEmpty {
                self.showToast("No faces or sensitive text detected")
            } else {
                self.notifySuccess()
            }
        }
    }

    func applySelectedPrivacyBlurs() {
        let enabled = privacyDetections.filter(\.isSelected)
        guard !enabled.isEmpty else {
            showPrivacySheet = false
            return
        }
        pushUndoSnapshot()
        for detection in enabled {
            let r = detection.normalizedRect
            let blurItem = AnnotationItem(
                tool: .pixelate,
                start: CodablePoint(CGPoint(x: r.minX, y: r.minY)),
                end: CodablePoint(CGPoint(x: r.maxX, y: r.maxY))
            )
            annotations.append(blurItem)
        }
        showPrivacySheet = false
        notifySuccess()
        showToast("Redacted \(enabled.count) sensitive area(s)")
    }

    // MARK: - Export, Save & Share

    func exportImage() -> UIImage {
        CanvasRenderer.renderAnnotatedImage(
            baseImage: baseImage,
            annotations: annotations,
            cropRect: cropRect
        )
    }

    func exportMatchedImageData() -> (data: Data, fileExtension: String)? {
        let rendered = exportImage()
        let hasEdits = !annotations.isEmpty || cropRect != nil
        return CanvasRenderer.encodeImageData(
            rendered,
            matchingOriginalData: originalImageData,
            hasEdits: hasEdits
        )
    }

    func copyToClipboard() {
        let rendered = exportImage()
        UIPasteboard.general.image = rendered
        notifySuccess()
        showToast("Copied full-res image")
    }

    func saveToPhotoLibrary() {
        let rendered = exportImage()
        let matched = exportMatchedImageData()
        saveProjectLocally()

        guard let exportData = matched?.data else {
            UIImageWriteToSavedPhotosAlbum(rendered, nil, nil, nil)
            notifySuccess()
            showToast("Saved to Photos & History")
            return
        }

        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async {
                    UIImageWriteToSavedPhotosAlbum(rendered, nil, nil, nil)
                    self?.notifySuccess()
                    self?.showToast("Saved to Photos & History")
                }
                return
            }

            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: exportData, options: nil)
            }) { success, _ in
                DispatchQueue.main.async {
                    if success {
                        self?.notifySuccess()
                        let sizeKB = exportData.count / 1024
                        let w = Int(rendered.size.width * rendered.scale)
                        let h = Int(rendered.size.height * rendered.scale)
                        self?.showToast("Saved \(w)×\(h) · \(sizeKB) KB")
                    } else {
                        UIImageWriteToSavedPhotosAlbum(rendered, nil, nil, nil)
                        self?.notifySuccess()
                        self?.showToast("Saved to Photos & History")
                    }
                }
            }
        }
    }

    func openShareSheet() {
        exportedShareImage = exportImage()
        saveProjectLocally()
        showShareSheet = true
    }

    func saveProjectLocally() {
        if let saved = projectStore.saveProject(
            existingID: projectID,
            title: projectTitle,
            baseImage: baseImage,
            originalImageData: originalImageData,
            annotations: annotations,
            cropRect: cropRect
        ) {
            projectID = saved.id
        }
    }

    // MARK: - Smart Geometry Helpers

    static func snapPoint(from start: CGPoint, to end: CGPoint, imageAspect: CGFloat) -> CGPoint {
        let dx = (end.x - start.x) * imageAspect
        let dy = end.y - start.y
        let dist = hypot(dx, dy)
        guard dist > 0.03 else { return end }

        let angle = atan2(dy, dx)
        let step = Double.pi / 4.0
        let nearest = (angle / step).rounded() * step
        let diff = abs(angle - nearest)
        let threshold = 6.5 * Double.pi / 180.0

        if diff <= threshold {
            let snappedDX = (cos(nearest) * dist) / max(0.01, imageAspect)
            let snappedDY = sin(nearest) * dist
            return CGPoint(
                x: min(1, max(0, start.x + snappedDX)),
                y: min(1, max(0, start.y + snappedDY))
            )
        }
        return end
    }

    private func clampNormalized(_ p: CGPoint) -> CGPoint {
        CGPoint(x: min(1.0, max(0.0, p.x)), y: min(1.0, max(0.0, p.y)))
    }

    func showToast(_ message: String) {
        toastTask?.cancel()
        toastMessage = message
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if !Task.isCancelled {
                toastMessage = nil
            }
        }
    }

    private func impactLight() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func impactMedium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func notifySuccess() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
