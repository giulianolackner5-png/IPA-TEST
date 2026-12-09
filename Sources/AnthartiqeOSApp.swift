import SwiftUI
import WebKit
import AVFoundation
import MediaPlayer
import UniformTypeIdentifiers

@main
struct AnthartiqeOSApp: App {
    var body: some Scene {
        WindowGroup {
            PhoneShellView()
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Modèle d'Application Anthartiqe
struct AnthartiqeAppItem: Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String
    let color: Color
    let packageType: String
}

// MARK: - Coquille Téléphone (Verrouillage / Extinction simulée + Accueil)
struct PhoneShellView: View {
    @State private var isLocked = false
    @State private var isPoweredOff = false
    @State private var showControlCenter = false
    @State private var activeApp: AnthartiqeAppItem? = nil

    @State private var systemVolume: Float = 0.5
    @State private var brightnessLevel: Double = 0.85
    @State private var wifiEnabled = true
    @State private var bluetoothEnabled = true
    @State private var airplaneMode = false

    @State private var installedPackages: [AnthartiqeAppItem] = [
        AnthartiqeAppItem(id: "system", name: "Système", icon: "snowflake", color: .cyan, packageType: "core.aos"),
        AnthartiqeAppItem(id: "browser", name: "Navigateur", icon: "safari", color: .blue, packageType: "net.aos"),
        AnthartiqeAppItem(id: "notes", name: "Notes", icon: "note.text", color: .yellow, packageType: "doc.aos"),
        AnthartiqeAppItem(id: "terminal", name: "Terminal", icon: "terminal", color: .green, packageType: "sys.aos"),
        AnthartiqeAppItem(id: "apk", name: "Lanceur APK", icon: "shippingbox.fill", color: .orange, packageType: "sandbox.apk")
    ]

    var body: some View {
        ZStack {
            if isPoweredOff {
                PoweredOffView {
                    withAnimation {
                        isPoweredOff = false
                        isLocked = true
                    }
                }
            } else {
                VStack(spacing: 0) {
                    StatusBarView(
                        wifiEnabled: wifiEnabled,
                        bluetoothEnabled: bluetoothEnabled,
                        airplaneMode: airplaneMode,
                        onOpenControlCenter: {
                            withAnimation { showControlCenter.toggle() }
                        }
                    )

                    if let app = activeApp {
                        AppContainerView(
                            app: app,
                            wifiEnabled: $wifiEnabled,
                            bluetoothEnabled: $bluetoothEnabled,
                            airplaneMode: $airplaneMode,
                            systemVolume: $systemVolume,
                            brightnessLevel: $brightnessLevel,
                            installedPackages: $installedPackages,
                            onPowerOff: {
                                withAnimation {
                                    activeApp = nil
                                    showControlCenter = false
                                    isPoweredOff = true
                                }
                            },
                            onLock: {
                                withAnimation {
                                    activeApp = nil
                                    showControlCenter = false
                                    isLocked = true
                                }
                            }
                        )
                    } else {
                        HomeSpringboardView(
                            apps: installedPackages,
                            onSelectApp: { selected in
                                activeApp = selected
                            }
                        )
                    }

                    DockBarView(
                        hasActiveApp: activeApp != nil,
                        onHomeTap: {
                            withAnimation {
                                activeApp = nil
                                showControlCenter = false
                            }
                        },
                        onLockTap: {
                            withAnimation {
                                showControlCenter = false
                                isLocked = true
                            }
                        }
                    )
                }
                .overlay(
                    Color.black
                        .opacity(max(0, min(0.75, 1.0 - brightnessLevel)))
                        .allowsHitTesting(false)
                )

                if showControlCenter {
                    ControlCenterOverlayView(
                        wifiEnabled: $wifiEnabled,
                        bluetoothEnabled: $bluetoothEnabled,
                        airplaneMode: $airplaneMode,
                        systemVolume: $systemVolume,
                        brightnessLevel: $brightnessLevel,
                        onClose: {
                            withAnimation { showControlCenter = false }
                        },
                        onLock: {
                            withAnimation {
                                showControlCenter = false
                                isLocked = true
                            }
                        },
                        onPowerOff: {
                            withAnimation {
                                showControlCenter = false
                                isPoweredOff = true
                            }
                        }
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if isLocked {
                    LockScreenView(
                        onUnlock: {
                            withAnimation { isLocked = false }
                        },
                        onPowerOff: {
                            withAnimation {
                                isLocked = false
                                isPoweredOff = true
                            }
                        }
                    )
                    .transition(.opacity)
                }
            }
        }
        .onAppear {
            configureAudioSession()
        }
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default)
        try? session.setActive(true)
        systemVolume = session.outputVolume
    }
}

// MARK: - Barre d'état supérieure
struct StatusBarView: View {
    let wifiEnabled: Bool
    let bluetoothEnabled: Bool
    let airplaneMode: Bool
    let onOpenControlCenter: () -> Void

    var body: some View {
        HStack {
            Text(Date.now, format: .dateTime.hour().minute())
                .font(.caption.bold())

            Spacer()

            HStack(spacing: 8) {
                if airplaneMode {
                    Image(systemName: "airplane")
                } else {
                    if wifiEnabled { Image(systemName: "wifi") }
                    if bluetoothEnabled { Image(systemName: "wave.3.right") }
                }
                Image(systemName: "slider.horizontal.3")
            }
            .font(.caption)
            .foregroundColor(.cyan)
            .onTapGesture(perform: onOpenControlCenter)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(UIColor.secondarySystemBackground).opacity(0.9))
    }
}

// MARK: - Écran d'accueil (Grille d'icônes)
struct HomeSpringboardView: View {
    let apps: [AnthartiqeAppItem]
    let onSelectApp: (AnthartiqeAppItem) -> Void

    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Anthartiqe OS")
                        .font(.title2.bold())
                    Text("Environnement téléphone simulé")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(.top, 12)

                LazyVGrid(columns: columns, spacing: 24) {
                    ForEach(apps) { app in
                        Button {
                            onSelectApp(app)
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 18)
                                        .fill(app.color.opacity(0.22))
                                        .frame(width: 66, height: 66)
                                    Image(systemName: app.icon)
                                        .font(.title2)
                                        .foregroundColor(app.color)
                                }
                                Text(app.name)
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Barre inférieure (Accueil + Verrouillage)
struct DockBarView: View {
    let hasActiveApp: Bool
    let onHomeTap: () -> Void
    let onLockTap: () -> Void

    var body: some View {
        HStack(spacing: 32) {
            Button(action: onHomeTap) {
                VStack(spacing: 3) {
                    Image(systemName: "circle.inset.filled")
                        .font(.title2)
                    Text("Accueil")
                        .font(.caption2)
                }
                .foregroundColor(hasActiveApp ? .cyan : .gray)
            }

            Button(action: onLockTap) {
                VStack(spacing: 3) {
                    Image(systemName: "lock.fill")
                        .font(.title3)
                    Text("Veille")
                        .font(.caption2)
                }
                .foregroundColor(.gray)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(UIColor.secondarySystemBackground))
    }
}

// MARK: - Écran de verrouillage
struct LockScreenView: View {
    let onUnlock: () -> Void
    let onPowerOff: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.95).ignoresSafeArea()

            VStack(spacing: 28) {
                Image(systemName: "lock.fill")
                    .font(.largeTitle)
                    .foregroundColor(.cyan)

                Text(Date.now, format: .dateTime.hour().minute())
                    .font(.system(size: 54, weight: .thin))

                Text("Anthartiqe OS Verrouillé")
                    .font(.subheadline)
                    .foregroundColor(.gray)

                Button("Déverrouiller") {
                    onUnlock()
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)

                Button("Éteindre le téléphone", role: .destructive) {
                    onPowerOff()
                }
                .font(.caption)
            }
        }
    }
}

// MARK: - Écran éteint simulé
struct PoweredOffView: View {
    let onBoot: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "power")
                    .font(.system(size: 44))
                    .foregroundColor(.gray)
                Text("Système éteint")
                    .foregroundColor(.gray)
                Button("Démarrer Anthartiqe OS") {
                    onBoot()
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
            }
        }
    }
}

// MARK: - Centre de contrôle (Volume réel + Menus système simulés)
struct ControlCenterOverlayView: View {
    @Binding var wifiEnabled: Bool
    @Binding var bluetoothEnabled: Bool
    @Binding var airplaneMode: Bool
    @Binding var systemVolume: Float
    @Binding var brightnessLevel: Double
    let onClose: () -> Void
    let onLock: () -> Void
    let onPowerOff: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.75)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(spacing: 16) {
                HStack {
                    Text("Centre de contrôle")
                        .font(.headline)
                    Spacer()
                    Button("Fermer", action: onClose)
                        .foregroundColor(.cyan)
                }

                HStack(spacing: 12) {
                    ToggleMenuButton(title: "Avion", icon: "airplane", isOn: $airplaneMode)
                    ToggleMenuButton(title: "Wi-Fi", icon: "wifi", isOn: $wifiEnabled)
                    ToggleMenuButton(title: "Bluetooth", icon: "wave.3.right", isOn: $bluetoothEnabled)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label("Volume système : \(Int(systemVolume * 100))%", systemImage: "speaker.wave.2.fill")
                        .font(.caption)
                    Slider(value: $systemVolume, in: 0...1)
                        .tint(.cyan)
                    SystemVolumeProxyView()
                        .frame(height: 2)
                        .opacity(0.01)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label("Luminosité simulée : \(Int(brightnessLevel * 100))%", systemImage: "sun.max.fill")
                        .font(.caption)
                    Slider(value: $brightnessLevel, in: 0.25...1.0)
                        .tint(.yellow)
                }

                HStack(spacing: 12) {
                    Button(action: onLock) {
                        Label("Verrouiller", systemImage: "lock")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button(role: .destructive, action: onPowerOff) {
                        Label("Éteindre", systemImage: "power")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(20)
            .padding()
        }
    }
}

struct ToggleMenuButton: View {
    let title: String
    let icon: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isOn ? Color.cyan.opacity(0.25) : Color.black.opacity(0.35))
            .foregroundColor(isOn ? .cyan : .gray)
            .cornerRadius(12)
        }
    }
}

struct SystemVolumeProxyView: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: .zero)
        view.showsRouteButton = false
        return view
    }
    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}

// MARK: - Conteneur d'application ouverte
struct AppContainerView: View {
    let app: AnthartiqeAppItem
    @Binding var wifiEnabled: Bool
    @Binding var bluetoothEnabled: Bool
    @Binding var airplaneMode: Bool
    @Binding var systemVolume: Float
    @Binding var brightnessLevel: Double
    @Binding var installedPackages: [AnthartiqeAppItem]
    let onPowerOff: () -> Void
    let onLock: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(app.name, systemImage: app.icon)
                    .font(.headline)
                    .foregroundColor(app.color)
                Spacer()
                Text(app.packageType)
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color(UIColor.secondarySystemBackground))

            switch app.id {
            case "system":
                HomeDashboardView(
                    wifiEnabled: $wifiEnabled,
                    bluetoothEnabled: $bluetoothEnabled,
                    airplaneMode: $airplaneMode,
                    onPowerOff: onPowerOff,
                    onLock: onLock
                )
            case "browser":
                WebBrowserView()
            case "notes":
                NotesToolView()
            case "terminal":
                TerminalView(
                    wifiEnabled: wifiEnabled,
                    bluetoothEnabled: bluetoothEnabled,
                    airplaneMode: airplaneMode,
                    systemVolume: systemVolume
                )
            case "apk":
                ApkSandboxLauncherView(installedPackages: $installedPackages)
            default:
                SimulatedPackageView(app: app)
            }
        }
    }
}

// MARK: - 1. Écran Système, Menus & Mises à jour
struct HomeDashboardView: View {
    let githubRepo = "giulianolackner5-png/IPA-TEST"

    @Binding var wifiEnabled: Bool
    @Binding var bluetoothEnabled: Bool
    @Binding var airplaneMode: Bool
    let onPowerOff: () -> Void
    let onLock: () -> Void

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
        batteryLevel < 0 ? "N/A" : "\(Int(batteryLevel * 100))%"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 6) {
                    Image(systemName: "snowflake")
                        .font(.system(size: 46))
                        .foregroundColor(.cyan)
                    Text("Anthartiqe OS")
                        .font(.title.bold())
                    Text("Version \(currentVersion)")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(.top, 8)

                HStack(spacing: 12) {
                    InfoCard(title: "Batterie", value: batteryDisplay, icon: "battery.100", color: .green)
                    InfoCard(title: "Système", value: "iOS \(UIDevice.current.systemVersion)", icon: "iphone", color: .cyan)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Menus système")
                        .font(.headline)
                    Toggle("Mode Avion", isOn: $airplaneMode)
                    Toggle("Wi-Fi", isOn: $wifiEnabled)
                    Toggle("Bluetooth", isOn: $bluetoothEnabled)

                    HStack(spacing: 12) {
                        Button("Verrouiller", action: onLock)
                            .buttonStyle(.bordered)
                            .frame(maxWidth: .infinity)
                        Button("Éteindre", role: .destructive, action: onPowerOff)
                            .buttonStyle(.borderedProminent)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.top, 4)
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(16)

                VStack(alignment: .leading, spacing: 10) {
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
                .font(.title3.bold())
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
        VStack {
            TextEditor(text: $savedNotes)
                .padding(8)
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(12)
                .padding()

            HStack {
                Spacer()
                Button("Effacer", role: .destructive) {
                    savedNotes = ""
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
        }
    }
}

// MARK: - 4. Terminal Anthartiqe
struct TerminalView: View {
    let wifiEnabled: Bool
    let bluetoothEnabled: Bool
    let airplaneMode: Bool
    let systemVolume: Float

    @AppStorage("anthartiqe_notes") private var savedNotes: String = ""
    @State private var commandInput: String = ""
    @State private var logs: [String] = [
        "Anthartiqe OS Shell v1.1",
        "Tape 'help' pour voir les commandes disponibles."
    ]

    var body: some View {
        VStack(spacing: 10) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(logs.enumerated()), id: \.offset) { index, line in
                            Text(line)
                                .font(.system(.footnote, design: .monospaced))
                                .foregroundColor(line.hasPrefix(">") ? .cyan : .green)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(index)
                        }
                    }
                    .padding()
                }
                .background(Color.black)
                .cornerRadius(12)
                .onChange(of: logs.count) { _ in
                    if let lastIndex = logs.indices.last {
                        withAnimation {
                            proxy.scrollTo(lastIndex, anchor: .bottom)
                        }
                    }
                }
            }

            HStack {
                Text("$")
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.cyan)

                TextField("Entrer une commande...", text: $commandInput)
                    .font(.system(.body, design: .monospaced))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .onSubmit(runCommand)

                Button("OK", action: runCommand)
                    .buttonStyle(.borderedProminent)
                    .tint(.cyan)
            }
        }
        .padding()
    }

    func runCommand() {
        let trimmed = commandInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        logs.append("> \(trimmed)")
        commandInput = ""

        let parts = trimmed.split(separator: " ", maxSplits: 1).map(String.init)
        let cmd = parts[0].lowercased()
        let arg = parts.count > 1 ? parts[1] : ""

        switch cmd {
        case "help":
            logs.append("Commandes : help, ver, sysinfo, state, echo <texte>, notes, clear")
        case "ver":
            let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
            logs.append("Anthartiqe OS v\(ver)")
        case "sysinfo":
            let device = UIDevice.current
            device.isBatteryMonitoringEnabled = true
            let bat = device.batteryLevel < 0 ? "N/A" : "\(Int(device.batteryLevel * 100))%"
            logs.append("Modèle : \(device.model) | iOS \(device.systemVersion) | Batterie : \(bat)")
        case "state":
            logs.append("Avion: \(airplaneMode) | Wi-Fi: \(wifiEnabled) | BT: \(bluetoothEnabled) | Vol: \(Int(systemVolume * 100))%")
        case "echo":
            logs.append(arg.isEmpty ? "" : arg)
        case "notes":
            logs.append(savedNotes.isEmpty ? "(Aucune note enregistrée)" : savedNotes)
        case "clear":
            logs.removeAll()
        default:
            logs.append("Commande inconnue : \(cmd). Tape 'help'.")
        }
    }
}

// MARK: - 5. Lanceur & Inspecteur de Paquets / APK (Mode Bac à Sable)
struct ApkSandboxLauncherView: View {
    @Binding var installedPackages: [AnthartiqeAppItem]
    @State private var showFilePicker = false
    @State private var lastInspectionReport = "Aucun fichier .apk inspecté. iOS ne peut pas exécuter de code Android natif, mais vous pouvez inspecter un .apk et créer une app simulée sur l'écran d'accueil."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Lanceur d'apps & Inspecteur APK")
                    .font(.headline)

                Text(lastInspectionReport)
                    .font(.footnote)
                    .foregroundColor(.gray)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)

                Button {
                    showFilePicker = true
                } label: {
                    HStack {
                        Image(systemName: "doc.badge.plus")
                        Text("Importer un fichier .apk (Bac à sable)")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange.opacity(0.2))
                    .foregroundColor(.orange)
                    .cornerRadius(12)
                }

                Button {
                    let customName = "APK Demo \(installedPackages.count + 1)"
                    let pkg = AnthartiqeAppItem(
                        id: "apk_\(UUID().uuidString)",
                        name: customName,
                        icon: "app.badge.fill",
                        color: .orange,
                        packageType: "sim.apk"
                    )
                    installedPackages.append(pkg)
                    lastInspectionReport = "Package simulé '\(customName)' ajouté sur l'écran d'accueil."
                } label: {
                    HStack {
                        Image(systemName: "plus.app.fill")
                        Text("Créer une app simulée sur l'accueil")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.cyan.opacity(0.2))
                    .foregroundColor(.cyan)
                    .cornerRadius(12)
                }
            }
            .padding()
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.data],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let fileName = url.lastPathComponent
                let sizeBytes = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
                let cleanAppName = url.deletingPathExtension().lastPathComponent
                let newApp = AnthartiqeAppItem(
                    id: "pkg_\(UUID().uuidString)",
                    name: String(cleanAppName.prefix(14)),
                    icon: "shippingbox.fill",
                    color: .orange,
                    packageType: "sandbox.apk"
                )
                installedPackages.append(newApp)
                lastInspectionReport = "Fichier : \(fileName) (\(sizeBytes) octets). Exécution Android native impossible sur iOS ; entrée simulée ajoutée à l'accueil."
            case .failure(let error):
                lastInspectionReport = "Erreur d'import : \(error.localizedDescription)"
            }
        }
    }
}

// MARK: - Vue d'application simulée
struct SimulatedPackageView: View {
    let app: AnthartiqeAppItem
    @State private var counter = 0

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: app.icon)
                .font(.system(size: 52))
                .foregroundColor(app.color)
            Text(app.name)
                .font(.title2.bold())
            Text("Exécution simulée dans le bac à sable Anthartiqe OS")
                .font(.caption)
                .foregroundColor(.gray)

            Button("Tester l'interaction (\(counter))") {
                counter += 1
            }
            .buttonStyle(.borderedProminent)
            .tint(app.color)
        }
        .padding()
    }
}
