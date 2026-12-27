import SwiftUI
import UIKit

struct EditorContainerView: View {
    @StateObject var viewModel: EditorViewModel
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.snapCanvasDark
                .ignoresSafeArea()

            EditorCanvasView(viewModel: viewModel)

            VStack(spacing: 0) {
                topActionHeader
                Spacer()
                if let toast = viewModel.toastMessage {
                    Text(toast)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.78))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.bottom, 10)
                        .transition(.opacity)
                }
                ThumbZoneToolbarView(viewModel: viewModel)
                    .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
