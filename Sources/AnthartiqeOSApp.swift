import SwiftUI
import WebKit

@main
struct AnthartiqeOSApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Navigation Principale
struct MainTabView: View {
    var body: some View {
        TabView {
            HomeDashboardView()
                .tabItem {
                    Label("Système", systemImage: "snowflake")
                }
            
            WebBrowserView()
                .tabItem {
                    Label("Navigateur", systemImage: "safari")
                }
            
            NotesToolView()
                .tabItem {
                    Label("Notes", systemImage: "note.text")
                }
        }
        .accentColor(.cyan)
    }
}

// MARK: - 1. Écran Système & Mises à jour
struct HomeDashboardView: View {
    let githubRepo = "giulianolackner5-png/IPA-TEST"
    
    @State private var updateAvailable = false
    @State private var latestVersion = ""
    @State private var releaseNotes = ""
    @State private var downloadURL = ""
    @State private var statusMessage = "Prêt"
    @State private var batteryLevel: Float = 0.0

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // En-tête
                    VStack(spacing: 8) {
                        Image(systemName: "snowflake")
                            .font(.system(size: 55))
                            .foregroundColor(.cyan)
                        Text("Anthartiqe OS")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("Version \(currentVersion)")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                    .padding(.top)

                    // Cartes d'informations système
                    HStack(spacing: 15) {
                        InfoCard(title: "Batterie", value: "\(Int(batteryLevel * 100))%", icon: "battery.100", color: .green)
                        InfoCard(title: "Système", value: "iOS \(UIDevice.current.systemVersion)", icon: "iphone", color: .cyan)
                    }

                    // Module de mise à jour OTA
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Centre de mise à jour")
                            .font(.headline)
                        
                        Text(statusMessage)
                            .font(.subheadline)
                            .foregroundColor(.cyan)
                        
                        Button(action: checkForUpdates) {
                            HStack {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text("Rechercher une mise à jour")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.cyan.opacity(0.2))
                            .foregroundColor(.cyan)
                            .cornerRadius(12)
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(16)
                }
                .padding()
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            batteryLevel = max(0, UIDevice.current.batteryLevel)
            checkForUpdates()
        }
        .alert("Mise à jour v\(latestVersion) disponible", isPresented: $updateAvailable) {
            Button("Télécharger l'IPA") {
                if let url = URL(string: downloadURL) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Plus tard", role: .cancel) {}
        } message: {
            Text(releaseNotes.isEmpty ? "Une nouvelle version d'Anthartiqe OS est disponible." : releaseNotes)
        }
    }

    func checkForUpdates() {
        statusMessage = "Connexion à GitHub..."
        guard let url = URL(string: "https://github.com") else { return }

        URLSession.shared.dataTask(with: url) { data, _, error in
            DispatchQueue.main.async {
                guard let data = data, error == nil,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tagName = json["tag_name"] as? String else {
                    statusMessage = "Aucune mise à jour en ligne."
                    return
                }

                let cleanTag = tagName.replacingOccurrences(of: "v", with: "")
                if cleanTag.compare(currentVersion, options: .numeric) == .orderedDescending {
                    self.latestVersion = cleanTag
                    self.releaseNotes = json["body"] as? String ?? ""
                    
                    if let assets = json["assets"] as? [[String: Any]],
                       let firstAsset = assets.first(where: { ($0["name"] as? String)?.hasSuffix(".ipa") == true }),
                       let assetURL = firstAsset["browser_download_url"] as? String {
                        self.downloadURL = assetURL
                    } else {
                        self.downloadURL = json["html_url"] as? String ?? ""
                    }
                    
                    self.statusMessage = "Nouvelle version v\(cleanTag) prête !"
                    self.updateAvailable = true
                } else {
                    self.statusMessage = "Votre système est à jour (v\(currentVersion))."
                }
            }
        }.resume()
    }
}

struct InfoCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .foregroundColor(.gray)
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(16)
    }
}

// MARK: - 2. Navigateur Web Intégré
struct WebBrowserView: View {
    @State private var urlString = "https://google.com"
    @State private var currentURL = URL(string: "https://google.com")!

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                TextField("Rechercher ou entrer une URL", text: $urlString)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .onSubmit(loadURL)
                
                Button(action: loadURL) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title2)
                        .foregroundColor(.cyan)
                }
            }
            .padding(10)
            .background(Color(UIColor.secondarySystemBackground))

            WebViewContainer(url: currentURL)
        }
    }

    func loadURL() {
        var text = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.hasPrefix("http://") && !text.hasPrefix("https://") {
            if text.contains(".") && !text.contains(" ") {
                text = "https://" + text
            } else {
                let query = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                text = "https://google.com"
            }
        }
        if let validURL = URL(string: text) {
            currentURL = validURL
        }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView { WKWebView() }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        if uiView.url != url {
            uiView.load(URLRequest(url: url))
        }
    }
}

// MARK: - 3. Bloc-Notes Rapide
struct NotesToolView: View {
    @AppStorage("anthartiqe_notes") private var savedNotes: String = ""

    var body: some View {
        NavigationView {
            VStack {
                TextEditor(text: $savedNotes)
                    .padding(8)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding()
            }
            .navigationTitle("Notes Anthartiqe")
            .toolbar {
                Button("Effacer") {
                    savedNotes = ""
                }
                .foregroundColor(.red)
            }
        }
    }
}
