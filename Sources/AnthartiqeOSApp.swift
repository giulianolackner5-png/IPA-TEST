import SwiftUI

@main
struct AnthartiqeOSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "snowflake")
                    .font(.system(size: 60))
                    .foregroundColor(.cyan)
                Text("Anthartiqe OS")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                Text("Système prêt et compilé via GitHub")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
        }
    }
}
