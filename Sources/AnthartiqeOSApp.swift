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
    // ⚠️ REMPLACEZ PAR VOTRE PSEUDO ET NOM DE DÉPÔT GITHUB :
    let githubRepo = "giulianolackner5-png/IPA-TEST"
    
    @State private var updateAvailable = false
    @State private var latestVersion = ""
    @State private var releaseNotes = ""
    @State private var downloadURL = ""
    @State private var statusMessage = "Recherche de mises à jour..."

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 25) {
                Image(systemName: "snowflake")
                    .font(.system(size: 65))
                    .foregroundColor(.cyan)
                
                Text("Anthartiqe OS")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Version actuelle : v\(currentVersion)")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.cyan.opacity(0.8))
                    .padding(.top, 10)
                
                Button(action: checkForUpdates) {
                    Label("Vérifier les mises à jour", systemImage: "arrow.triangle.2.circlepath")
                        .padding()
                        .background(Color.cyan.opacity(0.2))
                        .foregroundColor(.cyan)
                        .cornerRadius(12)
                }
            }
            .padding()
        }
        .onAppear(perform: checkForUpdates)
        .alert("Mise à jour disponible (v\(latestVersion))", isPresented: $updateAvailable) {
            Button("Télécharger l'IPA") {
                if let url = URL(string: downloadURL) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Plus tard", role: .cancel) {}
        } message: {
            Text(releaseNotes.isEmpty ? "Une nouvelle version d'Anthartiqe OS est prête." : releaseNotes)
        }
    }

    func checkForUpdates() {
        statusMessage = "Vérification en cours..."
        guard let url = URL(string: "https://github.com") else { return }

        URLSession.shared.dataTask(with: url) { data, _, error in
            DispatchQueue.main.async {
                guard let data = data, error == nil,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tagName = json["tag_name"] as? String else {
                    statusMessage = "Aucune mise à jour publiée."
                    return
                }

                let cleanTag = tagName.replacingOccurrences(of: "v", with: "")
                if cleanTag.compare(currentVersion, options: .numeric) == .orderedDescending {
                    self.latestVersion = cleanTag
                    self.releaseNotes = json["body"] as? String ?? ""
                    
                    // Récupère le lien direct du .ipa s'il est attaché à la Release, sinon la page web
                    if let assets = json["assets"] as? [[String: Any]],
                       let firstAsset = assets.first(where: { ($0["name"] as? String)?.hasSuffix(".ipa") == true }),
                       let assetURL = firstAsset["browser_download_url"] as? String {
                        self.downloadURL = assetURL
                    } else {
                        self.downloadURL = json["html_url"] as? String ?? ""
                    }
                    
                    self.statusMessage = "Nouvelle version v\(cleanTag) disponible !"
                    self.updateAvailable = true
                } else {
                    self.statusMessage = "Anthartiqe OS est à jour."
                }
            }
        }.resume()
    }
}
