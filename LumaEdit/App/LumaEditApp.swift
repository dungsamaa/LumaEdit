import SwiftUI

@main
struct LumaEditApp: App {
    var body: some Scene {
        WindowGroup {
            EditorScreen()
                .preferredColorScheme(.dark)
        }
    }
}
