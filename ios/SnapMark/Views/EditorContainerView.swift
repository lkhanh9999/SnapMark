import SwiftUI
import UIKit

struct EditorContainerView: View {
    @StateObject var viewModel: EditorViewModel
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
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

    private var topActionHeader: some View {
        HStack(spacing: 10) {
            Button {
                viewModel.saveProjectLocally()
                onClose()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }

            HStack(spacing: 4) {
                Button {
                    viewModel.undo()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .frame(width: 38, height: 38)
                        .opacity(viewModel.canUndo ? 1.0 : 0.35)
                }
                .disabled(!viewModel.canUndo)

                Button {
                    viewModel.redo()
                } label: {
                    Image(systemName: "arrow.uturn.forward")
                        .frame(width: 38, height: 38)
                        .opacity(viewModel.canRedo ? 1.0 : 0.35)
                }
                .disabled(!viewModel.canRedo)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 4)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Spacer()

            Button {
                viewModel.loupeEnabled.toggle()
                viewModel.showToast(viewModel.loupeEnabled ? "Touch Loupe ON" : "Touch Loupe OFF")
            } label: {
                Image(systemName: viewModel.loupeEnabled ? "magnifyingglass.circle.fill" : "magnifyingglass.circle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(viewModel.loupeEnabled ? .snapAccent : .white.opacity(0.7))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            .accessibilityLabel("Toggle touch magnifying loupe")

            Button {
                viewModel.runPrivacyScan()
            } label: {
                HStack(spacing: 5) {
                    if viewModel.isScanningPrivacy {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "eye.slash")
                    }
                    Text("Redact")
                        .font(.caption.weight(.semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .frame(height: 38)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12))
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
                HStack(spacing: 5) {
                    Image(systemName: "square.and.arrow.up")
                    Text("Export")
                        .font(.caption.weight(.semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .frame(height: 38)
                .background(Color.snapAccent)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
