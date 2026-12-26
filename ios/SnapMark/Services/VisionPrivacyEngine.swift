import Foundation
import UIKit
import Vision

final class VisionPrivacyEngine {
    func scan(image: UIImage) async -> [PrivacyDetection] {
        guard let cgImage = image.cgImage else { return [] }

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var results: [PrivacyDetection] = []
                let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])

                let faceRequest = VNDetectFaceRectanglesRequest()
                let textRequest = VNRecognizeTextRequest()
                textRequest.recognitionLevel = .accurate
                textRequest.usesLanguageCorrection = false

                do {
                    try handler.perform([faceRequest, textRequest])

                    if let faces = faceRequest.results {
                        for (index, face) in faces.enumerated() {
                            let converted = Self.convertVisionBoundingBox(face.boundingBox)
                            results.append(
                                PrivacyDetection(
                                    category: .face,
                                    label: "Face #\(index + 1)",
                                    normalizedRect: converted
                                )
                            )
                        }
                    }

                    if let textObservations = textRequest.results {
                        for observation in textObservations {
                            guard let candidate = observation.topCandidates(1).first else { continue }
                            if let category = Self.classifySensitiveText(candidate.string) {
                                let converted = Self.convertVisionBoundingBox(observation.boundingBox)
                                results.append(
                                    PrivacyDetection(
                                        category: category,
                                        label: Self.maskedPreview(candidate.string),
                                        normalizedRect: converted
                                    )
                                )
                            }
                        }
                    }
                } catch {
                    // Gracefully return any partial detections on failure
                }

                continuation.resume(returning: results)
            }
        }
    }

    /// Converts Vision's bottom-left normalized rect to SwiftUI top-left normalized rect
    static func convertVisionBoundingBox(_ box: CGRect) -> CGRect {
        let padding: CGFloat = 0.008
        let x = max(0, box.origin.x - padding)
        let y = max(0, 1.0 - box.origin.y - box.size.height - padding)
        let width = min(1.0 - x, box.size.width + padding * 2)
        let height = min(1.0 - y, box.size.height + padding * 2)
        return CGRect(x: x, y: y, width: width, height: height)
    }

    static func classifySensitiveText(_ text: String) -> PrivacyDetection.Category? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Email check
        let emailPattern = #"[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}"#
        if trimmed.range(of: emailPattern, options: .regularExpression) != nil {
            return .email
        }

        // Phone or URL via NSDataDetector
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.phoneNumber.rawValue | NSTextCheckingResult.CheckingType.link.rawValue) {
            let nsRange = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
            let matches = detector.matches(in: trimmed, options: [], range: nsRange)
            for match in matches {
                if match.resultType == .phoneNumber {
                    return .phone
                }
                if match.resultType == .link {
                    return .url
                }
            }
        }

        // Long digit sequences (cards, IDs, OTPs, account numbers)
        let digitsOnly = trimmed.filter { $0.isNumber }
        if digitsOnly.count >= 8 {
            return .sensitiveNumber
        }

        return nil
    }

    static func maskedPreview(_ value: String) -> String {
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count > 6 else { return String(repeating: "•", count: max(3, clean.count)) }
        let prefix = clean.prefix(2)
        let suffix = clean.suffix(2)
        return "\(prefix)••••\(suffix)"
    }
}
