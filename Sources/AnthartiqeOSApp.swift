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
        .tint(.cyan)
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
    @State private var batteryLevel: Float = -1.0

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var batteryDisplay: String {
        if batteryLevel < 0 {
            return "N/A"
        }
        return "\(Int(batteryLevel * 100))%"
    }

    var body: some View {
        NavigationStack {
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
                        InfoCard(title: "Batterie", value: batteryDisplay, icon: "battery.100", color: .green)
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
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            batteryLevel = UIDevice.current.batteryLevel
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
        guard let url = URL(string: "https://api.github.com/repos/\(githubRepo)/releases/latest") else {
            statusMessage = "URL de dépôt invalide."
            return
        }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    statusMessage = "Erreur réseau : \(error.localizedDescription)"
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode),
                      let data = data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tagName = json["tag_name"] as? String else {
                    statusMessage = "Aucune release publiée ou limite API atteinte."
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
    @State private var urlString = "https://www.google.com"
    @State private var currentURL = URL(string: "https://www.google.com")!

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                TextField("Rechercher ou entrer une URL", text: $urlString)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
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
        guard !text.isEmpty else { return }

        if !text.hasPrefix("http://") && !text.hasPrefix("https://") {
            if text.contains(".") && !text.contains(" ") {
                text = "https://" + text
            } else {
                let query = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                text = "https://www.google.com/search?q=\(query)"
            }
        }

        if let validURL = URL(string: text) {
            currentURL = validURL
            urlString = validURL.absoluteString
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
        NavigationStack {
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
