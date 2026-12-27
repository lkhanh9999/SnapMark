import SwiftUI

struct ThumbZoneToolbarView: View {
    @ObservedObject var viewModel: EditorViewModel
    @State private var showStyleDrawer = false

    var body: some View {
        VStack(spacing: 8) {
            // 1. Contextual Floating Bars (Ruler Controls / Selected Item / Nib & Opacity Drawer)
            if viewModel.ruler.isVisible {
                rulerControlsStrip
            }

            if let selected = viewModel.selectedAnnotation {
                selectedActionBar(for: selected)
            } else if showStyleDrawer {
                nibAndStyleDrawer
            }

            // 2. Scientific 4-Category Dock optimized for iPhone 11 Pro Max+ Thumb Reach
            VStack(spacing: 6) {
                // Top Row: 4 Clean Tool Category Tabs + Quick Loupe & Ruler Toggles
                HStack(spacing: 5) {
                    ForEach(ToolGroup.allCases) { group in
                        let active = viewModel.activeGroup == group
                        Button {
                            withAnimation(.easeOut(duration: 0.16)) {
                                viewModel.selectGroup(group)
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: group.systemImage)
                                    .font(.system(size: 11, weight: .semibold))
                                Text(group.title)
                                    .font(.system(size: 11, weight: .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            .foregroundColor(active ? .white : .white.opacity(0.62))
                            .frame(maxWidth: .infinity, minHeight: 32)
                            .background(active ? Color.white.opacity(0.16) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                    }

                    Button {
                        withAnimation(.easeOut(duration: 0.16)) {
                            viewModel.loupeEnabled.toggle()
                            if !viewModel.loupeEnabled {
                                viewModel.loupeNormalizedPoint = nil
                            }
                            viewModel.showToast(viewModel.loupeEnabled ? "Loupe ON" : "Loupe OFF")
                        }
                    } label: {
                        ZStack {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(viewModel.loupeEnabled ? .white : .white.opacity(0.45))
                            if !viewModel.loupeEnabled {
                                Rectangle()
                                    .fill(Color.white.opacity(0.7))
                                    .frame(width: 17, height: 1.5)
                                    .rotationEffect(.degrees(-45))
                            }
                        }
                        .frame(width: 34, height: 32)
                        .background(viewModel.loupeEnabled ? Color.snapAccent : Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .accessibilityLabel(viewModel.loupeEnabled ? "Turn off magnifying loupe" : "Turn on magnifying loupe")

                    Button {
                        withAnimation(.easeOut(duration: 0.16)) {
                            viewModel.toggleRuler()
                        }
                    } label: {
                        Image(systemName: "ruler")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(viewModel.ruler.isVisible ? .white : .white.opacity(0.72))
                            .frame(width: 34, height: 32)
                            .background(viewModel.ruler.isVisible ? Color.snapAccent : Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .accessibilityLabel("Toggle straightedge ruler")
                }

                Divider()
                    .background(Color.white.opacity(0.1))

                // Bottom Row: Active Group Tools (Evenly Spaced, Zero Crowding) + Nib/Color Button
                HStack(spacing: 6) {
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) {
                            showStyleDrawer.toggle()
                        }
                    } label: {
                        VStack(spacing: 2) {
                            Circle()
                                .fill(Color(hex: viewModel.activeColorHex).opacity(viewModel.strokeOpacity))
                                .frame(width: 22, height: 22)
                                .overlay(Circle().stroke(Color.white, lineWidth: 1.8))
                            Text("\(Int(viewModel.strokeWidth))pt")
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.8))
                        }
                        .frame(width: 48, height: 48)
                        .background(showStyleDrawer ? Color.white.opacity(0.18) : Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .accessibilityLabel("Nib style, size, opacity, and color")

                    HStack(spacing: 6) {
                        ForEach(viewModel.activeGroup.tools) { tool in
                            toolButton(tool)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
            .padding(.horizontal, 12)
        }
    }

    private func toolButton(_ tool: AnnotationTool) -> some View {
        let isActive = viewModel.activeTool == tool
        return Button {
            viewModel.selectTool(tool)
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tool.systemImage)
                    .font(.system(size: 16, weight: .semibold))
                Text(tool.displayName)
                    .font(.system(size: 10, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundColor(isActive ? .white : .white.opacity(0.76))
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(isActive ? Color.snapAccent : Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var rulerControlsStrip: some View {
        HStack(spacing: 8) {
            Image(systemName: "ruler")
                .font(.caption.weight(.semibold))
                .foregroundColor(.snapAccent)

            Slider(
                value: Binding(
                    get: { viewModel.ruler.angleDegrees },
                    set: { viewModel.setRulerAngle($0) }
                ),
                in: -90...90,
                step: 1
            )
            .tint(.snapAccent)

            ForEach([0.0, 45.0, 90.0], id: \.self) { deg in
                Button("\(Int(deg))°") {
                    viewModel.setRulerAngle(deg)
                }
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(abs(viewModel.ruler.angleDegrees - deg) < 1 ? .white : .white.opacity(0.75))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(abs(viewModel.ruler.angleDegrees - deg) < 1 ? Color.snapAccent : Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 12)
    }

    private func selectedActionBar(for item: AnnotationItem) -> some View {
        VStack(spacing: 8) {
            // Arrow / Line Thickness (bề ngang) & Arrowhead Width sliders
            if item.tool == .arrow || item.tool == .line {
                HStack(spacing: 10) {
                    Text("Width \(Int(item.strokeWidth.rounded()))")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.82))
                        .frame(width: 58, alignment: .leading)

                    Slider(
                        value: Binding(
                            get: { item.strokeWidth },
                            set: { viewModel.applyStrokeSize($0) }
                        ),
                        in: 2.0...28.0,
                        step: 0.5
                    )
                    .tint(.snapAccent)

                    if item.tool == .arrow {
                        Text("Head \(String(format: "%.1f×", item.arrowHeadScale))")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.82))
                            .frame(width: 60, alignment: .leading)

                        Slider(
                            value: Binding(
                                get: { item.arrowHeadScale },
                                set: { viewModel.applyArrowHeadScale($0) }
                            ),
                            in: 0.5...2.0,
                            step: 0.1
                        )
                        .tint(.snapAccent)
                    }
                }
            }

            HStack(spacing: 5) {
                Text(item.tool.displayName)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.88))
                    .lineLimit(1)

                Spacer(minLength: 4)

                if item.tool == .text {
                    Button {
                        viewModel.editingTextItemID = item.id
                        viewModel.textInputBuffer = item.text
                        viewModel.showTextEditor = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .frame(height: 32)
                            .background(Color.white.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }

                if item.tool == .arrow || item.tool == .line {
                    actionIconButton(systemImage: "arrow.left.arrow.right", label: "Reverse direction") {
                        viewModel.flipSelectedDirection()
                    }
                    actionIconButton(systemImage: "rotate.left", label: "Rotate counter-clockwise") {
                        viewModel.rotateSelected(by: -15)
                    }
                    actionIconButton(systemImage: "rotate.right", label: "Rotate clockwise") {
                        viewModel.rotateSelected(by: 15)
                    }
                }

                if item.tool != .crop {
                    actionIconButton(systemImage: "minus.magnifyingglass", label: "Make smaller") {
                        viewModel.scaleSelected(by: 0.85)
                    }
                    actionIconButton(systemImage: "plus.magnifyingglass", label: "Make larger") {
                        viewModel.scaleSelected(by: 1.18)
                    }
                }

                Button {
                    withAnimation(.easeOut(duration: 0.16)) {
                        viewModel.toggleSelectionBox()
                    }
                } label: {
                    ZStack {
                        Image(systemName: "square.dashed")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(viewModel.showSelectionBox ? .white : .white.opacity(0.45))
                        if !viewModel.showSelectionBox {
                            Rectangle()
                                .fill(Color.white.opacity(0.75))
                                .frame(width: 17, height: 1.5)
                                .rotationEffect(.degrees(-45))
                        }
                    }
                    .frame(width: 32, height: 32)
                    .background(viewModel.showSelectionBox ? Color.snapAccent : Color.white.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .accessibilityLabel(viewModel.showSelectionBox ? "Hide dashed selection box" : "Show dashed selection box")

                Rectangle()
                    .fill(Color.white.opacity(0.14))
                    .frame(width: 1, height: 18)
                    .padding(.horizontal, 1)

                actionIconButton(systemImage: "plus.square.on.square", label: "Duplicate") {
                    viewModel.duplicateSelected()
                }

                Button(role: .destructive) {
                    viewModel.deleteSelected()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.red)
                        .frame(width: 32, height: 32)
                        .background(Color.red.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .accessibilityLabel("Delete")
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .padding(.horizontal, 12)
    }

    private func actionIconButton(systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 32, height: 32)
                .background(Color.white.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .accessibilityLabel(label)
    }

    private var nibAndStyleDrawer: some View {
        VStack(spacing: 10) {
            // 1. Nib Styles (Round, Fountain, Chisel, Dashed, Fine)
            HStack(spacing: 6) {
                ForEach(PenNibStyle.allCases) { nib in
                    let active = viewModel.activeNibStyle == nib
                    Button {
                        viewModel.applyNibStyle(nib)
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: nib.systemImage)
                                .font(.system(size: 13, weight: .semibold))
                            Text(nib.displayName)
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundColor(active ? .white : .white.opacity(0.72))
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(active ? Color.snapAccent : Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }
            }

            // 2. Stroke Width Presets (XS - XL) + Fine Slider
            HStack(spacing: 8) {
                ForEach(StrokeSizePreset.presets) { preset in
                    let active = abs(viewModel.strokeWidth - preset.width) < 1.2
                    Button {
                        viewModel.applyStrokeSize(preset.width)
                    } label: {
                        Text(preset.label)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(active ? .white : .white.opacity(0.75))
                            .frame(width: 30, height: 28)
                            .background(active ? Color.snapAccent : Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                    }
                }

                Slider(
                    value: Binding(
                        get: { viewModel.strokeWidth },
                        set: { viewModel.applyStrokeSize($0) }
                    ),
                    in: 1.5...20,
                    step: 0.5
                )
                .tint(.snapAccent)
            }

            // 3. Ink Density / Opacity (Light - Bold)
            HStack(spacing: 10) {
                Text("Ink \(Int(viewModel.strokeOpacity * 100))%")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.8))
                    .frame(width: 58, alignment: .leading)

                Slider(
                    value: Binding(
                        get: { viewModel.strokeOpacity },
                        set: { viewModel.applyOpacity($0) }
                    ),
                    in: 0.2...1.0,
                    step: 0.05
                )
                .tint(.snapAccent)

                Toggle(isOn: $viewModel.smartAngleSnap) {
                    Text("Snap")
                        .font(.caption2.weight(.semibold))
                }
                .toggleStyle(.button)
                .tint(viewModel.smartAngleSnap ? .snapAccent : .gray)

                Toggle(isOn: $viewModel.loupeEnabled) {
                    Text("Loupe")
                        .font(.caption2.weight(.semibold))
                }
                .toggleStyle(.button)
                .tint(viewModel.loupeEnabled ? .snapAccent : .gray)
            }

            // 3b. Dashed Selection Box Switch
            HStack(spacing: 8) {
                Image(systemName: "square.dashed")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(viewModel.showSelectionBox ? .snapAccent : .white.opacity(0.55))
                Text("Selection Box")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
                Spacer()
                Toggle("", isOn: $viewModel.showSelectionBox)
                    .labelsHidden()
                    .tint(.snapAccent)
            }
            .padding(.horizontal, 4)

            // 4. Color Swatches
            HStack(spacing: 10) {
                ForEach(ColorPreset.presets) { preset in
                    Button {
                        viewModel.recolorSelected(preset.hex)
                    } label: {
                        Circle()
                            .fill(Color(hex: preset.hex))
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle()
                                    .stroke(Color.white, lineWidth: viewModel.activeColorHex == preset.hex ? 2.5 : 0.8)
                            )
                            .frame(width: 32, height: 32)
                    }
                }
                Spacer()
            }

            if viewModel.cropRect != nil {
                HStack {
                    Text("Crop applied")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.75))
                    Spacer()
                    Button("Reset Crop") {
                        viewModel.resetCrop()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.snapAccent)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .padding(.horizontal, 12)
    }
}
