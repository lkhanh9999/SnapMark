import SwiftUI

struct PrivacyScanSheet: View {
    @ObservedObject var viewModel: EditorViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.privacyDetections.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "checkmark.shield")
                            .font(.system(size: 44))
                            .foregroundColor(.green)
                        Text("No Sensitive Data Found")
                            .font(.headline)
                        Text("On-device Vision checked for faces, phone numbers, emails, links, and numeric IDs.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        Section {
                            ForEach($viewModel.privacyDetections) { $detection in
                                Toggle(isOn: $detection.isSelected) {
                                    HStack(spacing: 12) {
                                        Image(systemName: icon(for: detection.category))
                                            .foregroundColor(.snapAccent)
                                            .frame(width: 26)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(detection.category.rawValue)
                                                .font(.subheadline.weight(.semibold))
                                            Text(detection.label)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                }
                                .tint(.snapAccent)
                            }
                        } header: {
                            Text("Detected Sensitive Regions")
                        } footer: {
                            Text("All Vision recognition runs 100% locally on your iPhone Neural Engine.")
                        }
                    }
                }
            }
            .navigationTitle("Smart Privacy Guard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                if !viewModel.privacyDetections.isEmpty {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Blur Selected") {
                            viewModel.applySelectedPrivacyBlurs()
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func icon(for category: PrivacyDetection.Category) -> String {
        switch category {
        case .face: return "face.smiling"
        case .email: return "envelope"
        case .phone: return "phone"
        case .url: return "link"
        case .sensitiveNumber: return "creditcard"
        }
    }
}
