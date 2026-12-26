import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct HomeImportView: View {
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showCameraPicker = false
    @State private var clipboardHasImage = false
    @State private var recentProjects: [SavedSnapProject] = []
    @State private var activeEditorViewModel: EditorViewModel?

    private let store = LocalProjectStore()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    headerSection

                    if clipboardHasImage {
                        clipboardBanner
                    }

                    captureActionsGrid

                    recentProjectsSection
                }
                .padding(20)
            }
            .background(Color.snapCanvasDark.ignoresSafeArea())
            .preferredColorScheme(.dark)
            .onAppear {
                refreshState()
            }
            .onChange(of: selectedPhotoItem) { newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await MainActor.run {
                            openEditor(with: image, originalData: data, title: "Photo Markup")
                        }
                    }
                    selectedPhotoItem = nil
                }
            }
            .sheet(isPresented: $showCameraPicker) {
                CameraImagePicker { captured in
                    if let captured {
                        openEditor(with: captured, title: "Camera Capture")
                    }
                }
            }
            .fullScreenCover(item: editorBinding) { wrapper in
                EditorContainerView(viewModel: wrapper.viewModel) {
                    activeEditorViewModel = nil
                    refreshState()
                }
            }
        }
    }

    private var editorBinding: Binding<IdentifiableEditorWrapper?> {
        Binding(
            get: {
                activeEditorViewModel.map { IdentifiableEditorWrapper(viewModel: $0) }
            },
            set: { newValue in
                if newValue == nil {
                    activeEditorViewModel = nil
                    refreshState()
                }
            }
        )
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SnapMark")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("Fast visual markup, smart privacy redaction, and precision callouts for iPhone.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.68))
        }
    }

    private var clipboardBanner: some View {
        Button {
            let clipData = UIPasteboard.general.data(forPasteboardType: UTType.png.identifier)
                ?? UIPasteboard.general.data(forPasteboardType: UTType.jpeg.identifier)
            if let img = UIPasteboard.general.image {
                openEditor(with: img, originalData: clipData, title: "Clipboard Snap")
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "doc.on.clipboard.fill")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.snapAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Annotate Clipboard Image")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    Text("Tap to load the screenshot currently in your clipboard")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.72))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(14)
            .background(Color.snapSurfaceDark)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.snapAccent.opacity(0.5), lineWidth: 1)
            )
        }
    }

    private var captureActionsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                actionTile(
                    icon: "photo.on.rectangle.angled",
                    title: "Photo Library",
                    subtitle: "Screenshots & photos"
                )
            }

            Button {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    showCameraPicker = true
                } else {
                    openEditor(with: Self.generateSampleGridCanvas(), title: "Camera Fallback")
                }
            } label: {
                actionTile(
                    icon: "camera.fill",
                    title: "Take Photo",
                    subtitle: "Capture & mark up"
                )
            }

            Button {
                openEditor(with: Self.generateBlankCanvas(grid: false), title: "Whiteboard Note")
            } label: {
                actionTile(
                    icon: "square.and.pencil",
                    title: "Blank Canvas",
                    subtitle: "Clean sketch sheet"
                )
            }

            Button {
                openEditor(with: Self.generateBlankCanvas(grid: true), title: "Wireframe Grid")
            } label: {
                actionTile(
                    icon: "grid",
                    title: "Dot Grid Board",
                    subtitle: "UI & layout notes"
                )
            }
        }
    }

    private func actionTile(icon: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.snapAccent)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.62))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.snapSurfaceDark)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var recentProjectsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Markups")
                .font(.headline)
                .foregroundColor(.white)

            if recentProjects.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.title2)
                        .foregroundColor(.white.opacity(0.45))
                    Text("No saved markups yet")
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.white.opacity(0.75))
                    Text("Saved edits remain non-destructive so you can adjust arrows or remove blurs anytime.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(Color.snapSurfaceDark.opacity(0.7))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                ForEach(recentProjects) { project in
                    Button {
                        let rawData = store.loadImageData(for: project)
                        if let img = rawData.flatMap({ UIImage(data: $0) }) ?? store.loadImage(for: project) {
                            activeEditorViewModel = EditorViewModel(
                                baseImage: img,
                                originalImageData: rawData,
                                annotations: project.annotations,
                                cropRect: project.cropRect,
                                projectID: project.id,
                                projectTitle: project.title
                            )
                        }
                    } label: {
                        HStack(spacing: 12) {
                            if let thumb = store.loadImage(for: project) {
                                Image(uiImage: thumb)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 52, height: 52)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(project.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.white)
                                Text("\(project.annotations.count) annotations · \(project.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.6))
                            }
                            Spacer()
                            Button(role: .destructive) {
                                store.deleteProject(project.id)
                                refreshState()
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundColor(.white.opacity(0.5))
                                    .frame(width: 36, height: 36)
                            }
                        }
                        .padding(12)
                        .background(Color.snapSurfaceDark)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
        }
    }

    private func refreshState() {
        clipboardHasImage = UIPasteboard.general.hasImages
        recentProjects = store.loadProjects()
    }

    private func openEditor(with image: UIImage, originalData: Data? = nil, title: String) {
        activeEditorViewModel = EditorViewModel(
            baseImage: image,
            originalImageData: originalData,
            projectTitle: title
        )
    }

    private static func generateBlankCanvas(grid: Bool) -> UIImage {
        let size = CGSize(width: 1242, height: 2208)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor(red: 0.97, green: 0.98, blue: 0.99, alpha: 1.0).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            if grid {
                UIColor(red: 0.80, green: 0.84, blue: 0.90, alpha: 1.0).setFill()
                let spacing: CGFloat = 48
                var y: CGFloat = spacing
                while y < size.height {
                    var x: CGFloat = spacing
                    while x < size.width {
                        ctx.cgContext.fillEllipse(in: CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5))
                        x += spacing
                    }
                    y += spacing
                }
            }
        }
    }

    private static func generateSampleGridCanvas() -> UIImage {
        generateBlankCanvas(grid: true)
    }
}

private struct IdentifiableEditorWrapper: Identifiable {
    let id = UUID()
    let viewModel: EditorViewModel
}

struct CameraImagePicker: UIViewControllerRepresentable {
    let onComplete: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onComplete: onComplete)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onComplete: (UIImage?) -> Void

        init(onComplete: @escaping (UIImage?) -> Void) {
            self.onComplete = onComplete
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            let image = info[.originalImage] as? UIImage
            picker.dismiss(animated: true) {
                self.onComplete(image)
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true) {
                self.onComplete(nil)
            }
        }
    }
}
