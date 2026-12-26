import SwiftUI

@main
struct SnapMarkApp: App {
    var body: some Scene {
        WindowGroup {
            HomeImportView()
                .tint(.snapAccent)
        }
    }
}
