import SwiftUI
import UIKit

struct EditorContainerView: View {
    @StateObject var viewModel: EditorViewModel
    let onClose: () -> Void

    @State private var zoomScale: CGFloat = 1.0
    @State private var panOffset: CGSize = .zero

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.snapCanvasDark
                .ignoresSafeArea()

            EditorCanvasView(
                viewModel: viewModel,
                zoomScale: $zoomScale,
                panOffset: $panOffset
            )

            VStack(spacing: 0) {
                topActionHeader
                    .opacity(viewModel.showMenuBars ? 1 : 0)
                    .offset(y: viewModel.showMenuBars ? 0 : -110)
                    .allowsHitTesting(viewModel.showMenuBars)

                Spacer()

                if let toast = viewModel.toastMessage {
                    Text(toast)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.78))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.bottom, 8)
                        .transition(.opacity)
                }

                // Floating quick strip: Zoom/Pan controls (when zoomed) + Hide/Show Bars toggle
                floatingEdgeControls
                    .padding(.horizontal, 12)
                    .padding(.bottom, viewModel.showMenuBars ? 6 : 12)

                if viewModel.showMenuBars {
                    ThumbZoneToolbarView(viewModel: viewModel)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.22), value: viewModel.showMenuBars)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $viewModel.showPrivacySheet) {
            PrivacyScanSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let img = viewModel.exportedShareImage {
                ActivityShareSheet(items: [img])
            }
        }
        .alert("Annotation Text", isPresented: $viewModel.showTextEditor) {
            TextField("Type callout note...", text: $viewModel.textInputBuffer)
            Button("Apply") {
                viewModel.commitTextEdit()
            }
            Button("Cancel", role: .cancel) {
                viewModel.commitTextEdit()
            }
        } message: {
            Text("Enter concise callout text for this region.")
        }
    }

    private let headerControlHeight: CGFloat = 36
    private let headerCornerRadius: CGFloat = 11

    private var floatingEdgeControls: some View {
        HStack(spacing: 8) {
            Spacer()

            if zoomScale > 1.02 {
                // Toggle 1-finger Pan vs Draw mode while zoomed
                Button {
                    viewModel.togglePanMode()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: viewModel.isPanMode ? "hand.raised.fill" : "pencil.tip")
                            .font(.system(size: 12.5, weight: .semibold))
                        Text(viewModel.isPanMode ? "Move" : "Draw")
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 11)
                    .frame(height: 36)
                    .background(viewModel.isPanMode ? Color.snapAccent : Color.black.opacity(0.68))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.22), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.32), radius: 6, y: 2)
                }
                .accessibilityLabel(viewModel.isPanMode ? "Switch to draw mode" : "Switch to pan mode")

                // Reset Zoom back to 1.0x
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        zoomScale = 1.0
                        panOffset = .zero
                        viewModel.isPanMode = false
                    }
                } label: {
                    Text(String(format: "%.1f×", zoomScale))
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                        .background(Color.black.opacity(0.68))
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(0.22), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.32), radius: 6, y: 2)
                }
                .accessibilityLabel("Reset zoom to 1x")
            }

            // Toggle Hide / Show both top & bottom menu bars
            Button {
                viewModel.toggleMenuBars()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: viewModel.showMenuBars ? "eye.slash" : "eye")
                        .font(.system(size: 13, weight: .semibold))
                    if !viewModel.showMenuBars {
                        Text("Menus")
                            .font(.system(size: 11.5, weight: .semibold))
                            .lineLimit(1)
                    }
                }
                .foregroundColor(.white)
                .padding(.horizontal, viewModel.showMenuBars ? 0 : 12)
                .frame(minWidth: 36, minHeight: 36)
                .background(Color.black.opacity(0.68))
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.22), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.32), radius: 6, y: 2)
            }
            .accessibilityLabel(viewModel.showMenuBars ? "Hide top and bottom menus" : "Show top and bottom menus")
        }
    }

    private var topActionHeader: some View {
        HStack(spacing: 0) {
            // Left cluster: Back + Segmented Undo/Redo
            HStack(spacing: 5) {
                Button {
                    viewModel.saveProjectLocally()
                    onClose()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: headerControlHeight, height: headerControlHeight)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous)
                                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                        )
                }
                .accessibilityLabel("Back to gallery")

                HStack(spacing: 0) {
                    Button {
                        viewModel.undo()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 13.5, weight: .semibold))
                            .frame(width: 34, height: headerControlHeight)
                            .opacity(viewModel.canUndo ? 1.0 : 0.32)
                    }
                    .disabled(!viewModel.canUndo)
                    .accessibilityLabel("Undo")

                    Rectangle()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 1, height: 18)

                    Button {
                        viewModel.redo()
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                            .font(.system(size: 13.5, weight: .semibold))
                            .frame(width: 34, height: headerControlHeight)
                            .opacity(viewModel.canRedo ? 1.0 : 0.32)
                    }
                    .disabled(!viewModel.canRedo)
                    .accessibilityLabel("Redo")
                }
                .foregroundColor(.white)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
            }

            Spacer(minLength: 6)

            // Right cluster: Selection Box + Loupe + Equal-Width Redact & Export
            HStack(spacing: 5) {
                Button {
                    withAnimation(.easeOut(duration: 0.16)) {
                        viewModel.toggleSelectionBox()
                    }
                } label: {
                    ZStack {
                        Image(systemName: "square.dashed")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundColor(viewModel.showSelectionBox ? .white : .white.opacity(0.45))
                        if !viewModel.showSelectionBox {
                            Rectangle()
                                .fill(Color.white.opacity(0.75))
                                .frame(width: 18, height: 1.6)
                                .rotationEffect(.degrees(-45))
                        }
                    }
                    .frame(width: headerControlHeight, height: headerControlHeight)
                    .background {
                        if viewModel.showSelectionBox {
                            Color.snapAccent
                        } else {
                            Rectangle().fill(.ultraThinMaterial)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous)
                            .stroke(
                                viewModel.showSelectionBox ? Color.white.opacity(0.18) : Color.white.opacity(0.12),
                                lineWidth: 1
                            )
                    )
                }
                .accessibilityLabel(viewModel.showSelectionBox ? "Hide dashed selection box" : "Show dashed selection box")

                Button {
                    viewModel.loupeEnabled.toggle()
                    if !viewModel.loupeEnabled {
                        viewModel.loupeNormalizedPoint = nil
                    }
                    viewModel.showToast(viewModel.loupeEnabled ? "Loupe ON" : "Loupe OFF")
                } label: {
                    ZStack {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundColor(viewModel.loupeEnabled ? .white : .white.opacity(0.45))
                        if !viewModel.loupeEnabled {
                            Rectangle()
                                .fill(Color.white.opacity(0.75))
                                .frame(width: 18, height: 1.6)
                                .rotationEffect(.degrees(-45))
                        }
                    }
                    .frame(width: headerControlHeight, height: headerControlHeight)
                    .background {
                        if viewModel.loupeEnabled {
                            Color.snapAccent
                        } else {
                            Rectangle().fill(.ultraThinMaterial)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous)
                            .stroke(
                                viewModel.loupeEnabled ? Color.white.opacity(0.18) : Color.white.opacity(0.12),
                                lineWidth: 1
                            )
                    )
                }
                .accessibilityLabel(viewModel.loupeEnabled ? "Turn off magnifying loupe" : "Turn on magnifying loupe")

                Button {
                    viewModel.runPrivacyScan()
                } label: {
                    HStack(spacing: 4) {
                        if viewModel.isScanningPrivacy {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.72)
                                .frame(width: 13, height: 13)
                        } else {
                            Image(systemName: "eye.slash")
                                .font(.system(size: 12.5, weight: .semibold))
                                .frame(width: 13, height: 13)
                        }
                        Text("Redact")
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .foregroundColor(.white)
                    .frame(width: 78, height: headerControlHeight)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
                }

                Menu {
                    Button {
                        viewModel.copyToClipboard()
                    } label: {
                        Label("Copy Image", systemImage: "doc.on.doc")
                    }

                    Button {
                        viewModel.saveToPhotoLibrary()
                    } label: {
                        Label("Save to Photos", systemImage: "square.and.arrow.down")
                    }

                    Button {
                        viewModel.openShareSheet()
                    } label: {
                        Label("Share...", systemImage: "square.and.arrow.up")
                    }

                    Divider()

                    Button(role: .destructive) {
                        viewModel.clearAll()
                    } label: {
                        Label("Clear All Markup", systemImage: "trash")
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 12.5, weight: .semibold))
                            .frame(width: 13, height: 13)
                        Text("Export")
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .foregroundColor(.white)
                    .frame(width: 78, height: headerControlHeight)
                    .background(Color.snapAccent)
                    .clipShape(RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: headerCornerRadius, style: .continuous)
                            .stroke(Color.white.opacity(0.18), lineWidth: 1)
                    )
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color.snapCanvasDark, Color.snapCanvasDark.opacity(0.92), Color.clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        )
    }
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
