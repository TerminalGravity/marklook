import SwiftUI

@main
struct MarkLookApp: App {
    var body: some Scene {
        WindowGroup("MarkLook") {
            VStack(alignment: .leading, spacing: 10) {
                Text("MarkLook").font(.title.bold())
                Text("Select a Markdown file in Finder and press Space. Jira wiki markup and Markdown both render.")
                Text("You can close this window. The preview works without the app open.")
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(width: 460)
        }
        .windowResizability(.contentSize)
    }
}
