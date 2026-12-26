import Foundation
import UIKit

final class LocalProjectStore {
    private let fileManager = FileManager.default

    private var rootDirectory: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("SnapMarkProjects", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var indexURL: URL {
        rootDirectory.appendingPathComponent("projects.json")
    }

    func loadProjects() -> [SavedSnapProject] {
        guard let data = try? Data(contentsOf: indexURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([SavedSnapProject].self, from: data)) ?? []
    }

    func loadImageData(for project: SavedSnapProject) -> Data? {
        let url = rootDirectory.appendingPathComponent(project.imageFilename)
        return try? Data(contentsOf: url)
    }

    func loadImage(for project: SavedSnapProject) -> UIImage? {
        guard let data = loadImageData(for: project) else { return nil }
        return UIImage(data: data)
    }

    func saveProject(
        existingID: UUID? = nil,
        title: String,
        baseImage: UIImage,
        originalImageData: Data? = nil,
        annotations: [AnnotationItem],
        cropRect: CodableRect?
    ) -> SavedSnapProject? {
        var projects = loadProjects()
        let projectID = existingID ?? UUID()
        let encoded: (Data, String)? = originalImageData.map { ($0, "orig") }
            ?? CanvasRenderer.encodeImageData(baseImage, matchingOriginalData: nil, hasEdits: false).map { ($0.data, $0.fileExtension) }

        let imageFilename = "\(projectID.uuidString).\(encoded?.1 == "png" ? "png" : "dat")"
        let imageURL = rootDirectory.appendingPathComponent(imageFilename)

        if let rawData = encoded?.0 ?? baseImage.pngData() {
            try? rawData.write(to: imageURL, options: .atomic)
        } else {
            return nil
        }

        let updatedProject: SavedSnapProject
        if let idx = projects.firstIndex(where: { $0.id == projectID }) {
            var existing = projects[idx]
            existing.title = title
            existing.updatedAt = Date()
            existing.imageFilename = imageFilename
            existing.annotations = annotations
            existing.cropRect = cropRect
            projects[idx] = existing
            updatedProject = existing
        } else {
            let newProject = SavedSnapProject(
                id: projectID,
                title: title,
                imageFilename: imageFilename,
                annotations: annotations,
                cropRect: cropRect
            )
            projects.insert(newProject, at: 0)
            updatedProject = newProject
        }

        persist(projects)
        return updatedProject
    }

    func deleteProject(_ id: UUID) {
        var projects = loadProjects()
        if let idx = projects.firstIndex(where: { $0.id == id }) {
            let filename = projects[idx].imageFilename
            try? fileManager.removeItem(at: rootDirectory.appendingPathComponent(filename))
            projects.remove(at: idx)
            persist(projects)
        }
    }

    private func persist(_ projects: [SavedSnapProject]) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(projects) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }
}
