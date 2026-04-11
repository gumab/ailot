import SwiftUI
import SwiftData

@main
struct AilotApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [ServerProfile.self, Snippet.self, CustomCommand.self])
    }
}
