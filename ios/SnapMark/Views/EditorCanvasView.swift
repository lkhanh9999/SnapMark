import SwiftUI

struct EditorCanvasView: View {
    @ObservedObject var viewModel: EditorViewModel
    @Binding var zoomScale: CGFloat
    @Binding var panOffset: CGSize

    @State private var lastZoomScale: CGFloat = 1.0
    @State private var lastPanOffset: CGSize = .zero
    @State private var isPinching: Bool = false
    @State private var isDrawingDrag: Bool = false
    @State private var wasZoomedBeforePinch: Bool = false
    @State private var rulerDragStartCenter: CGPoint?
    @State private var rulerBaseAngle: Double?

    private var isOneFingerPanActive: Bool {
        zoomScale > 1.02 && viewModel.isPanMode
    }

    var body: some View {
        GeometryReader { outerGeo in
            let fittedSize = fitSize(imageSize: viewModel.baseImage.size, in: outerGeo.size)

            ZStack {
                Color.snapCanvasDark
                    .ignoresSafeArea()

                ZStack {
                    // 1. Base Image
                    Image(uiImage: viewModel.baseImage)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: fittedSize.width, height: fittedSize.height)

                    // 2. Live Blur / Pixelate / Magnifier Layers
                    ForEach(allRenderableItems) { item in
                        if item.tool == .blur || item.tool == .pixelate {
                            liveRedactionOverlay(for: item, in: fittedSize)
                        } else if item.tool == .magnifier {
                            liveMagnifierOverlay(for: item, in: fittedSize)
                        }
                    }

                    // 3. Vector Canvas Layer (Spotlight, Arrows, Nib Strokes, Shapes, Steps, Text)
                    Canvas { context, size in
                        drawSpotlightLayer(in: &context, size: size)

                        for item in allRenderableItems {
                            drawVectorItem(item, in: &context, size: size)
                        }
                    }
                    .frame(width: fittedSize.width, height: fittedSize.height)
                    .allowsHitTesting(false)

                    // 4. Crop Mask Overlay
                    if let activeCrop = viewModel.pendingCropDraft ?? viewModel.cropRect {
                        cropMaskOverlay(crop: activeCrop, in: fittedSize)
                    }

                    // 5. Interactive Selection Transform Box (Move, Scale Corners, Arrow Head/Tail Direction)
                    if viewModel.showSelectionBox, let selected = viewModel.selectedAnnotation {
                        selectionTransformOverlay(for: selected, in: fittedSize)
                    }

                    // 6. Interactive Precision Ruler Overlay (drag to move, 2-finger or knob to rotate)
                    if viewModel.ruler.isVisible {
                        rulerOverlay(in: fittedSize)
                    }

                    // 7. Finger-Offset Precision Loupe
                    if let loupePt = viewModel.loupeNormalizedPoint {
                        precisionLoupeView(at: loupePt, in: fittedSize)
                    }
                }
                .coordinateSpace(name: "snapCanvas")
                .frame(width: fittedSize.width, height: fittedSize.height)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard !isPinching, !isOneFingerPanActive else { return }
                            let norm = CGPoint(
                                x: value.location.x / max(1, fittedSize.width),
                                y: value.location.y / max(1, fittedSize.height)
                            )
                            if !isDrawingDrag {
                                isDrawingDrag = true
                                viewModel.beginDrag(at: norm, canvasSize: fittedSize)
                            } else {
                                viewModel.updateDrag(to: norm, canvasSize: fittedSize)
                            }
                        }
                        .onEnded { value in
                            let wasDrawing = isDrawingDrag
                            isDrawingDrag = false
                            guard !isPinching, !isOneFingerPanActive else {
                                viewModel.cancelActiveDraft()
                                return
                            }
                            let travel = hypot(value.translation.width, value.translation.height)
                            if travel < 4 && viewModel.activeTool == .select {
                                let norm = CGPoint(
                                    x: value.location.x / max(1, fittedSize.width),
                                    y: value.location.y / max(1, fittedSize.height)
                                )
                                viewModel.handleTap(at: norm)
                            }
                            if wasDrawing {
                                viewModel.endDrag()
                            }
                        }
                )
                .allowsHitTesting(!isOneFingerPanActive)
                .scaleEffect(zoomScale)
                .offset(panOffset)

                // Dedicated 1-finger Pan overlay — only mounted while zoomed in + Move mode.
                // Avoids putting GestureMask.none on the parent container (which blocks all child gestures).
                if isOneFingerPanActive {
                    Color.white.opacity(0.001)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 1, coordinateSpace: .named("snapOuter"))
                                .onChanged { value in
                                    guard !isPinching else { return }
                                    let proposed = CGSize(
                                        width: lastPanOffset.width + value.translation.width,
                                        height: lastPanOffset.height + value.translation.height
                                    )
                                    panOffset = clampedPanOffset(
                                        raw: proposed,
                                        zoom: zoomScale,
                                        imageSize: fittedSize,
                                        containerSize: outerGeo.size
                                    )
                                }
                                .onEnded { _ in
                                    lastPanOffset = panOffset
                                }
                        )
                }
            }
            .coordinateSpace(name: "snapOuter")
            .frame(width: outerGeo.size.width, height: outerGeo.size.height)
            .simultaneousGesture(
                MagnificationGesture()
                    .onChanged { val in
                        if !isPinching {
                            isPinching = true
                            isDrawingDrag = false
                            wasZoomedBeforePinch = lastZoomScale > 1.05
                            lastPanOffset = panOffset
                            viewModel.cancelActiveDraft()
                        }
                        let next = min(5.0, max(1.0, lastZoomScale * val))
                        zoomScale = next
                        if next <= 1.02 {
                            panOffset = .zero
                        } else {
                            panOffset = clampedPanOffset(
                                raw: panOffset,
                                zoom: next,
                                imageSize: fittedSize,
                                containerSize: outerGeo.size
                            )
                        }
                    }
                    .onEnded { _ in
                        isPinching = false
                        isDrawingDrag = false
                        if zoomScale <= 1.05 {
                            withAnimation(.easeOut(duration: 0.2)) {
                                zoomScale = 1.0
                                panOffset = .zero
                            }
                            lastZoomScale = 1.0
                            lastPanOffset = .zero
                            viewModel.isPanMode = false
                        } else {
                            lastZoomScale = zoomScale
                            let clamped = clampedPanOffset(
                                raw: panOffset,
                                zoom: zoomScale,
                                imageSize: fittedSize,
                                containerSize: outerGeo.size
                            )
                            panOffset = clamped
                            lastPanOffset = clamped
                            if !wasZoomedBeforePinch && !viewModel.isPanMode {
                                viewModel.isPanMode = true
                                viewModel.showToast("Pan mode · 1 finger to move")
                            }
                        }
                    }
            )
            .onChange(of: zoomScale) { newScale in
                if newScale <= 1.01 {
                    lastZoomScale = 1.0
                    lastPanOffset = .zero
                    if panOffset != .zero {
                        panOffset = .zero
                    }
                }
            }
        }
    }

    private func clampedPanOffset(
        raw: CGSize,
        zoom: CGFloat,
        imageSize: CGSize,
        containerSize: CGSize
    ) -> CGSize {
        guard zoom > 1.01 else { return .zero }
        let scaledW = imageSize.width * zoom
        let scaledH = imageSize.height * zoom
        let extraX = min(44, containerSize.width * 0.1)
        let extraY = min(110, containerSize.height * 0.16)
        let maxX = max(0, (scaledW - containerSize.width) * 0.5) + extraX
        let maxY = max(0, (scaledH - containerSize.height) * 0.5) + extraY
        return CGSize(
            width: min(maxX, max(-maxX, raw.width)),
            height: min(maxY, max(-maxY, raw.height))
        )
    }

    private var allRenderableItems: [AnnotationItem] {
        if let draft = viewModel.activeDraft {
            return viewModel.annotations + [draft]
        }
        return viewModel.annotations
    }

    // MARK: - Interactive Precision Ruler

    @ViewBuilder
    private func rulerOverlay(in size: CGSize) -> some View {
        let rulerLength = max(size.width, size.height) * 1.45
        let rulerHeight = RulerState.halfThicknessPt * 2
        let centerPx = CGPoint(
            x: viewModel.ruler.center.x * size.width,
            y: viewModel.ruler.center.y * size.height
        )

        ZStack {
            // Translucent precision ruler body with millimeter ticks
            Canvas { ctx, box in
                let bg = Path(roundedRect: CGRect(origin: .zero, size: box), cornerRadius: 8)
                ctx.fill(bg, with: .color(Color.white.opacity(0.22)))
                ctx.stroke(bg, with: .color(Color.white.opacity(0.75)), lineWidth: 1.5)

                let step: CGFloat = 10
                var x: CGFloat = 16
                var idx = 0
                while x < box.width - 16 {
                    let isMajor = idx % 5 == 0
                    let tickH: CGFloat = isMajor ? 12 : 6
                    var topTick = Path()
                    topTick.move(to: CGPoint(x: x, y: 0))
                    topTick.addLine(to: CGPoint(x: x, y: tickH))
                    ctx.stroke(topTick, with: .color(.white.opacity(isMajor ? 0.95 : 0.6)), lineWidth: isMajor ? 1.5 : 1)

                    var botTick = Path()
                    botTick.move(to: CGPoint(x: x, y: box.height))
                    botTick.addLine(to: CGPoint(x: x, y: box.height - tickH))
                    ctx.stroke(botTick, with: .color(.white.opacity(isMajor ? 0.95 : 0.6)), lineWidth: isMajor ? 1.5 : 1)

                    x += step
                    idx += 1
                }
            }
            .frame(width: rulerLength, height: rulerHeight)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))

            // Center Angle Readout Badge (drag to move ruler)
            HStack(spacing: 6) {
                Image(systemName: "ruler")
                    .font(.caption2.weight(.bold))
                Text("\(Int(viewModel.ruler.angleDegrees.rounded()))°")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.snapAccent.opacity(0.92))
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
        }
        .rotationEffect(.degrees(viewModel.ruler.angleDegrees))
        .position(centerPx)
        .gesture(
            DragGesture()
                .onChanged { value in
                    if rulerDragStartCenter == nil {
                        rulerDragStartCenter = viewModel.ruler.center
                    }
                    if let startCenter = rulerDragStartCenter {
                        let nextX = startCenter.x + value.translation.width / max(1, size.width)
                        let nextY = startCenter.y + value.translation.height / max(1, size.height)
                        viewModel.ruler.center = CGPoint(
                            x: min(0.95, max(0.05, nextX)),
                            y: min(0.95, max(0.05, nextY))
                        )
                    }
                }
                .onEnded { _ in
                    rulerDragStartCenter = nil
                }
        )
        .simultaneousGesture(
            RotationGesture()
                .onChanged { angle in
                    if rulerBaseAngle == nil {
                        rulerBaseAngle = viewModel.ruler.angleDegrees
                    }
                    if let base = rulerBaseAngle {
                        viewModel.setRulerAngle(base + angle.degrees)
                    }
                }
                .onEnded { _ in
                    rulerBaseAngle = nil
                }
        )
    }

    // MARK: - Interactive Selection Transform Box (Move / Resize / Redirect Arrow)

    @ViewBuilder
    private func selectionTransformOverlay(for item: AnnotationItem, in size: CGSize) -> some View {
        let baseRect = denormalize(item.normalizedBoundingRect, in: size)
        let boxRect = baseRect.insetBy(dx: -8, dy: -8)
        let w = max(1, size.width)
        let h = max(1, size.height)

        ZStack {
            // Dashed selection box — drag anywhere inside to move freely
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.001))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.white.opacity(0.95), style: StrokeStyle(lineWidth: 1.6, dash: [6, 4]))
                        .shadow(color: .black.opacity(0.5), radius: 2)
                )
                .frame(width: max(28, boxRect.width), height: max(28, boxRect.height))
                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .position(x: boxRect.midX, y: boxRect.midY)
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .named("snapCanvas"))
                        .onChanged { value in
                            let norm = CGPoint(x: value.location.x / w, y: value.location.y / h)
                            if value.translation == .zero {
                                viewModel.beginHandleDrag(handle: .move, at: norm, canvasSize: size)
                            } else {
                                viewModel.updateHandleDrag(to: norm, canvasSize: size)
                            }
                        }
                        .onEnded { value in
                            let travel = hypot(value.translation.width, value.translation.height)
                            viewModel.endHandleDrag()
                            if travel < 4 && item.tool == .text {
                                viewModel.editingTextItemID = item.id
                                viewModel.textInputBuffer = item.text
                                viewModel.showTextEditor = true
                            }
                        }
                )

            // 4 Corner Scale Handles (Phóng to / Thu nhỏ)
            cornerHandleKnob(handle: .topLeft, at: CGPoint(x: boxRect.minX, y: boxRect.minY), canvasSize: size)
            cornerHandleKnob(handle: .topRight, at: CGPoint(x: boxRect.maxX, y: boxRect.minY), canvasSize: size)
            cornerHandleKnob(handle: .bottomLeft, at: CGPoint(x: boxRect.minX, y: boxRect.maxY), canvasSize: size)
            cornerHandleKnob(handle: .bottomRight, at: CGPoint(x: boxRect.maxX, y: boxRect.maxY), canvasSize: size)

            // Direct Arrow / Line Head & Tail Handles (Đổi hướng & kéo dài/thu ngắn)
            if item.tool == .arrow || item.tool == .line {
                let startPt = CGPoint(x: item.start.x * w, y: item.start.y * h)
                let endPt = CGPoint(x: item.end.x * w, y: item.end.y * h)
                let itemColor = Color(hex: item.colorHex)

                endpointHandleKnob(
                    handle: .startPoint,
                    at: startPt,
                    ringColor: itemColor,
                    isHead: false,
                    canvasSize: size
                )
                endpointHandleKnob(
                    handle: .endPoint,
                    at: endPt,
                    ringColor: itemColor,
                    isHead: item.tool == .arrow,
                    canvasSize: size
                )
            }
        }
    }

    private func cornerHandleKnob(
        handle: SelectionHandle,
        at point: CGPoint,
        canvasSize: CGSize
    ) -> some View {
        let w = max(1, canvasSize.width)
        let h = max(1, canvasSize.height)
        return ZStack {
            Color.clear
                .frame(width: 34, height: 34)
                .contentShape(Circle())
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.white)
                .frame(width: 12, height: 12)
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(Color.snapAccent, lineWidth: 1.8)
                )
                .shadow(color: .black.opacity(0.45), radius: 3, y: 1)
        }
        .position(point)
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("snapCanvas"))
                .onChanged { value in
                    let norm = CGPoint(x: value.location.x / w, y: value.location.y / h)
                    if value.translation == .zero {
                        viewModel.beginHandleDrag(handle: handle, at: norm, canvasSize: canvasSize)
                    } else {
                        viewModel.updateHandleDrag(to: norm, canvasSize: canvasSize)
                    }
                }
                .onEnded { _ in
                    viewModel.endHandleDrag()
                }
        )
    }

    private func endpointHandleKnob(
        handle: SelectionHandle,
        at point: CGPoint,
        ringColor: Color,
        isHead: Bool,
        canvasSize: CGSize
    ) -> some View {
        let w = max(1, canvasSize.width)
        let h = max(1, canvasSize.height)
        return ZStack {
            Color.clear
                .frame(width: 42, height: 42)
                .contentShape(Circle())
            Circle()
                .fill(Color.white)
                .frame(width: isHead ? 18 : 15, height: isHead ? 18 : 15)
                .overlay(
                    Circle()
                        .stroke(ringColor, lineWidth: 3)
                )
                .overlay {
                    if isHead {
                        Circle()
                            .fill(ringColor)
                            .frame(width: 5, height: 5)
                    }
                }
                .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
        }
        .position(point)
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("snapCanvas"))
                .onChanged { value in
                    let norm = CGPoint(x: value.location.x / w, y: value.location.y / h)
                    if value.translation == .zero {
                        viewModel.beginHandleDrag(handle: handle, at: norm, canvasSize: canvasSize)
                    } else {
                        viewModel.updateHandleDrag(to: norm, canvasSize: canvasSize)
                    }
                }
                .onEnded { _ in
                    viewModel.endHandleDrag()
                }
        )
    }

    // MARK: - Live Overlays

    @ViewBuilder
    private func liveRedactionOverlay(for item: AnnotationItem, in size: CGSize) -> some View {
        let rect = denormalize(item.normalizedBoundingRect, in: size)
        if item.tool == .pixelate {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    Canvas { ctx, boxSize in
                        let tile: CGFloat = 8
                        var y: CGFloat = 0
                        while y < boxSize.height {
                            var x: CGFloat = 0
                            while x < boxSize.width {
                                let shade = ((Int(x / tile) + Int(y / tile)) % 2 == 0) ? Color.white.opacity(0.22) : Color.black.opacity(0.22)
                                ctx.fill(Path(CGRect(x: x, y: y, width: tile, height: tile)), with: .color(shade))
                                x += tile
                            }
                            y += tile
                        }
                    }
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .allowsHitTesting(false)
        } else {
            Rectangle()
                .fill(.regularMaterial)
                .blur(radius: 1.5)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func liveMagnifierOverlay(for item: AnnotationItem, in size: CGSize) -> some View {
        let center = CGPoint(x: item.start.x * size.width, y: item.start.y * size.height)
        let edge = CGPoint(x: item.end.x * size.width, y: item.end.y * size.height)
        let radius = max(36, hypot(edge.x - center.x, edge.y - center.y))
        let diameter = radius * 2
        let zoom = item.magnification

        Image(uiImage: viewModel.baseImage)
            .resizable()
            .frame(width: size.width * zoom, height: size.height * zoom)
            .position(
                x: radius + (size.width * zoom * 0.5 - center.x * zoom),
                y: radius + (size.height * zoom * 0.5 - center.y * zoom)
            )
            .frame(width: diameter, height: diameter)
            .clipShape(Circle())
            .overlay(
                Circle()
                    .stroke(Color(hex: item.colorHex), lineWidth: 3.5)
            )
            .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
            .position(x: center.x, y: center.y)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private func precisionLoupeView(at normalized: CGPoint, in size: CGSize) -> some View {
        let pt = CGPoint(x: normalized.x * size.width, y: normalized.y * size.height)
        let loupeDiameter: CGFloat = 116
        let loupeZoom: CGFloat = viewModel.loupeZoom
        let yOffset: CGFloat = pt.y < 145 ? 96 : -96

        ZStack {
            Image(uiImage: viewModel.baseImage)
                .resizable()
                .frame(width: size.width * loupeZoom, height: size.height * loupeZoom)
                .position(
                    x: loupeDiameter * 0.5 + (size.width * loupeZoom * 0.5 - pt.x * loupeZoom),
                    y: loupeDiameter * 0.5 + (size.height * loupeZoom * 0.5 - pt.y * loupeZoom)
                )
                .frame(width: loupeDiameter, height: loupeDiameter)
                .clipShape(Circle())

            // Live stroke nib preview dot at center
            if viewModel.activeTool.supportsColor {
                Circle()
                    .fill(Color(hex: viewModel.activeColorHex).opacity(viewModel.strokeOpacity))
                    .frame(
                        width: max(6, min(26, viewModel.strokeWidth * 1.4)),
                        height: max(6, min(26, viewModel.strokeWidth * 1.4))
                    )
                    .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 1))
            }

            // Precision crosshair reticle
            Path { path in
                path.move(to: CGPoint(x: loupeDiameter * 0.5 - 14, y: loupeDiameter * 0.5))
                path.addLine(to: CGPoint(x: loupeDiameter * 0.5 + 14, y: loupeDiameter * 0.5))
                path.move(to: CGPoint(x: loupeDiameter * 0.5, y: loupeDiameter * 0.5 - 14))
                path.addLine(to: CGPoint(x: loupeDiameter * 0.5, y: loupeDiameter * 0.5 + 14))
            }
            .stroke(Color.white.opacity(0.85), lineWidth: 1.2)

            // Zoom factor label
            VStack {
                Spacer()
                Text(String(format: "%.1f×", loupeZoom))
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.black.opacity(0.65))
                    .clipShape(Capsule())
                    .padding(.bottom, 6)
            }
        }
        .frame(width: loupeDiameter, height: loupeDiameter)
        .overlay(
            Circle()
                .stroke(Color.white, lineWidth: 2.5)
                .overlay(Circle().stroke(Color.snapAccent.opacity(0.85), lineWidth: 1))
        )
        .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
        .position(
            x: min(max(loupeDiameter * 0.5 + 8, pt.x), size.width - loupeDiameter * 0.5 - 8),
            y: min(max(loupeDiameter * 0.5 + 8, pt.y + yOffset), size.height - loupeDiameter * 0.5 - 8)
        )
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func cropMaskOverlay(crop: CodableRect, in size: CGSize) -> some View {
        let rect = denormalize(crop.cgRect, in: size)
        ZStack {
            Path { path in
                path.addRect(CGRect(origin: .zero, size: size))
                path.addRect(rect)
            }
            .fill(Color.black.opacity(0.55), style: FillStyle(eoFill: true))

            Rectangle()
                .stroke(Color.white, lineWidth: 2)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
        }
        .allowsHitTesting(false)
    }

    // MARK: - SwiftUI Canvas Vector Drawing

    private func drawSpotlightLayer(in context: inout GraphicsContext, size: CGSize) {
        let spots = allRenderableItems.filter { $0.tool == .spotlight }
        guard !spots.isEmpty else { return }

        var maskPath = Path(CGRect(origin: .zero, size: size))
        for spot in spots {
            let r = denormalize(spot.normalizedBoundingRect, in: size)
            maskPath.addRoundedRect(in: r, cornerSize: CGSize(width: 12, height: 12))
        }
        context.fill(maskPath, with: .color(.black.opacity(0.56)), style: FillStyle(eoFill: true))

        for spot in spots {
            let r = denormalize(spot.normalizedBoundingRect, in: size)
            let border = Path(roundedRect: r, cornerRadius: 12)
            context.stroke(border, with: .color(.white.opacity(0.9)), lineWidth: 2)
        }
    }

    private func drawVectorItem(_ item: AnnotationItem, in context: inout GraphicsContext, size: CGSize) {
        let scaleFactor = max(0.5, size.width / 420.0)
        let color = Color(hex: item.colorHex).opacity(item.opacity)

        switch item.tool {
        case .arrow:
            let p1 = CGPoint(x: item.start.x * size.width, y: item.start.y * size.height)
            let p2 = CGPoint(x: item.end.x * size.width, y: item.end.y * size.height)
            let path = arrowPath(from: p1, to: p2, width: item.strokeWidth * scaleFactor, headScale: item.arrowHeadScale)
            context.fill(path, with: .color(color))
        case .line:
            let p1 = CGPoint(x: item.start.x * size.width, y: item.start.y * size.height)
            let p2 = CGPoint(x: item.end.x * size.width, y: item.end.y * size.height)
            var path = Path()
            path.move(to: p1)
            path.addLine(to: p2)
            let w = item.strokeWidth * scaleFactor
            let dash: [CGFloat] = item.nibStyle == .dashed ? [w * 2.4, w * 1.6] : []
            context.stroke(
                path,
                with: .color(color),
                style: StrokeStyle(
                    lineWidth: w,
                    lineCap: item.nibStyle == .chisel ? .square : .round,
                    dash: dash
                )
            )
        case .rectangle:
            let rect = denormalize(item.normalizedBoundingRect, in: size)
            context.stroke(Path(rect), with: .color(color), lineWidth: item.strokeWidth * scaleFactor)
        case .roundedRect:
            let rect = denormalize(item.normalizedBoundingRect, in: size)
            context.stroke(Path(roundedRect: rect, cornerRadius: 12 * scaleFactor), with: .color(color), lineWidth: item.strokeWidth * scaleFactor)
        case .circle:
            let rect = denormalize(item.normalizedBoundingRect, in: size)
            context.stroke(Path(ellipseIn: rect), with: .color(color), lineWidth: item.strokeWidth * scaleFactor)
        case .pen, .highlighter:
            drawFreehandVector(item, in: &context, size: size, scaleFactor: scaleFactor)
        case .stepBadge:
            let center = CGPoint(x: item.start.x * size.width, y: item.start.y * size.height)
            let radius: CGFloat = 15 * scaleFactor
            let circleRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            let circlePath = Path(ellipseIn: circleRect)
            context.fill(circlePath, with: .color(Color(hex: item.colorHex)))
            context.stroke(circlePath, with: .color(.white), lineWidth: 2 * scaleFactor)
            let txtColor: Color = item.colorHex.uppercased() == "#FFFFFF" ? .black : .white
            let text = Text("\(item.stepNumber)").font(.system(size: radius * 1.1, weight: .bold)).foregroundColor(txtColor)
            context.draw(text, at: center, anchor: .center)
        case .text:
            let center = CGPoint(x: item.start.x * size.width, y: item.start.y * size.height)
            let display = item.text.isEmpty ? "Tap to edit" : item.text
            let text = Text(display)
                .font(.system(size: item.fontSize * 0.72 * scaleFactor, weight: .bold))
                .foregroundColor(Color(hex: item.colorHex).opacity(item.opacity))
            let resolved = context.resolve(text)
            let textSize = resolved.measure(in: size)
            let pill = CGRect(
                x: center.x - textSize.width * 0.5 - 8,
                y: center.y - textSize.height * 0.5 - 4,
                width: textSize.width + 16,
                height: textSize.height + 8
            )
            context.fill(Path(roundedRect: pill, cornerRadius: 8), with: .color(.black.opacity(0.55)))
            context.draw(resolved, at: center, anchor: .center)
        default:
            break
        }
    }

    private func drawFreehandVector(
        _ item: AnnotationItem,
        in context: inout GraphicsContext,
        size: CGSize,
        scaleFactor: CGFloat
    ) {
        guard item.points.count > 1 else { return }
        let pts = item.points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
        let alpha = item.tool == .highlighter ? min(0.45, item.opacity * 0.45) : item.opacity
        let strokeColor = Color(hex: item.colorHex).opacity(alpha)
        let baseWidth = (item.tool == .highlighter ? item.strokeWidth * 2.8 : item.strokeWidth) * scaleFactor

        if item.nibStyle == .calligraphy {
            let nibAngle = CGFloat.pi / 4.5
            for i in 1..<pts.count {
                let p0 = pts[i - 1]
                let p1 = pts[i]
                let segAngle = atan2(p1.y - p0.y, p1.x - p0.x)
                let factor = 0.35 + 0.85 * abs(sin(segAngle - nibAngle))
                var seg = Path()
                seg.move(to: p0)
                seg.addLine(to: p1)
                context.stroke(seg, with: .color(strokeColor), style: StrokeStyle(lineWidth: max(1.5, baseWidth * factor), lineCap: .round))
            }
            return
        }

        var path = Path()
        path.move(to: pts[0])
        for i in 1..<pts.count {
            let prev = pts[i - 1]
            let curr = pts[i]
            let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
            path.addQuadCurve(to: mid, control: prev)
        }
        if let last = pts.last {
            path.addLine(to: last)
        }

        let effectiveWidth: CGFloat
        let cap: CGLineCap
        let dash: [CGFloat]

        switch item.nibStyle {
        case .fineliner:
            effectiveWidth = max(1.5 * scaleFactor, baseWidth * 0.45)
            cap = .round
            dash = []
        case .chisel:
            effectiveWidth = baseWidth * 1.25
            cap = .square
            dash = []
        case .dashed:
            effectiveWidth = baseWidth
            cap = .round
            dash = [baseWidth * 2.4, baseWidth * 1.7]
        default:
            effectiveWidth = baseWidth
            cap = .round
            dash = []
        }

        context.stroke(
            path,
            with: .color(strokeColor),
            style: StrokeStyle(lineWidth: effectiveWidth, lineCap: cap, lineJoin: .round, dash: dash)
        )
    }

    private func arrowPath(from start: CGPoint, to end: CGPoint, width: CGFloat, headScale: CGFloat = 1.0) -> Path {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let length = hypot(dx, dy)
        guard length > 4 else { return Path() }

        let clampedHead = max(0.5, min(2.0, headScale))
        let angle = atan2(dy, dx)
        let headLength = min(length * 0.48, max(16, width * 3.8 * clampedHead))
        let headWidth = headLength * 0.88 * max(0.75, min(1.35, 0.7 + 0.3 * clampedHead))
        let tailWidth = max(2.0, width * 0.55)
        let shaftEndWidth = width * 1.25

        let ux = cos(angle)
        let uy = sin(angle)
        let px = -uy
        let py = ux

        let neckDist = length - headLength * 0.72
        let neckCenter = CGPoint(x: start.x + ux * neckDist, y: start.y + uy * neckDist)

        var path = Path()
        path.move(to: CGPoint(x: start.x + px * tailWidth * 0.5, y: start.y + py * tailWidth * 0.5))
        path.addLine(to: CGPoint(x: neckCenter.x + px * shaftEndWidth * 0.5, y: neckCenter.y + py * shaftEndWidth * 0.5))
        path.addLine(to: CGPoint(x: neckCenter.x + px * headWidth * 0.5, y: neckCenter.y + py * headWidth * 0.5))
        path.addLine(to: end)
        path.addLine(to: CGPoint(x: neckCenter.x - px * headWidth * 0.5, y: neckCenter.y - py * headWidth * 0.5))
        path.addLine(to: CGPoint(x: neckCenter.x - px * shaftEndWidth * 0.5, y: neckCenter.y - py * shaftEndWidth * 0.5))
        path.addLine(to: CGPoint(x: start.x - px * tailWidth * 0.5, y: start.y - py * tailWidth * 0.5))
        path.closeSubpath()
        return path
    }

    private func denormalize(_ rect: CGRect, in size: CGSize) -> CGRect {
        CGRect(
            x: rect.origin.x * size.width,
            y: rect.origin.y * size.height,
            width: rect.size.width * size.width,
            height: rect.size.height * size.height
        )
    }

    private func fitSize(imageSize: CGSize, in container: CGSize) -> CGSize {
        guard imageSize.width > 0 && imageSize.height > 0 && container.width > 0 && container.height > 0 else {
            return container
        }
        let padding: CGFloat = 12
        let availW = max(50, container.width - padding)
        let availH = max(50, container.height - padding)
        let scale = min(availW / imageSize.width, availH / imageSize.height)
        return CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
    }
}
