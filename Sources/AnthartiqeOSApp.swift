import SwiftUI
import WebKit
import AVFoundation
import MediaPlayer
import PhotosUI
import UniformTypeIdentifiers
import Compression

@main
struct AnthartiqeOSApp: App {
    var body: some Scene {
        WindowGroup {
            AnthartiqeAtelierOS()
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Modèle d'Application
struct AtelierAppItem: Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String
    let tint: Color
    let packageType: String
}

// MARK: - Coquille Anthartiqe OS
struct AnthartiqeAtelierOS: View {
    @State private var isLocked = false
    @State private var isPoweredOff = false
    @State private var showPowerSlider = false
    @State private var showControlPanel = false
    @State private var activeApp: AtelierAppItem? = nil

    @State private var volume: Float = 0.5
    @State private var showVolumeHUD = false
    @State private var volumeTask: Task<Void, Never>? = nil

    @State private var brightness: Double = 1.0
    @State private var wifiOn = true
    @State private var bluetoothOn = true
    @State private var airplaneOn = false

    @State private var apps: [AtelierAppItem] = [
        AtelierAppItem(id: "system", name: "Système", icon: "snowflake", tint: .cyan, packageType: "core.aos"),
        AtelierAppItem(id: "web2ipa", name: "Web IPA", icon: "arrow.up.doc", tint: .mint, packageType: "build.aos"),
        AtelierAppItem(id: "orbit", name: "Orbit", icon: "circle.dotted", tint: .cyan, packageType: "game.aos"),
        AtelierAppItem(id: "browser", name: "Web", icon: "safari", tint: .white, packageType: "net.aos"),
        AtelierAppItem(id: "notes", name: "Notes", icon: "note.text", tint: .cyan, packageType: "doc.aos"),
        AtelierAppItem(id: "terminal", name: "Shell", icon: "terminal", tint: .mint, packageType: "sys.aos"),
        AtelierAppItem(id: "calc", name: "Calcul", icon: "equal", tint: .white, packageType: "tool.aos"),
        AtelierAppItem(id: "apk", name: "Paquets", icon: "shippingbox", tint: .cyan, packageType: "sandbox.apk")
    ]

    var body: some View {
        ZStack {
            VelvetCanvasBackground()

            if isPoweredOff {
                CleanPowerOffView {
                    withAnimation(.easeInOut(duration: 0.45)) {
                        isPoweredOff = false
                        isLocked = true
                    }
                }
            } else {
                VStack(spacing: 0) {
                    TopMinimalBar(
                        activeApp: activeApp,
                        wifiOn: wifiOn,
                        airplaneOn: airplaneOn,
                        showControlPanel: $showControlPanel
                    )

                    if let current = activeApp {
                        MinimalAppHost(
                            app: current,
                            wifiOn: $wifiOn,
                            bluetoothOn: $bluetoothOn,
                            airplaneOn: $airplaneOn,
                            volume: $volume,
                            brightness: $brightness,
                            apps: $apps,
                            onDismiss: {
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                    activeApp = nil
                                }
                            },
                            onLock: lockScreen,
                            onPower: {
                                withAnimation(.easeOut(duration: 0.25)) { showPowerSlider = true }
                            }
                        )
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    } else {
                        MinimalHomeView(
                            apps: apps,
                            wifiOn: wifiOn,
                            airplaneOn: airplaneOn,
                            onSelect: { selected in
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                    activeApp = selected
                                    showControlPanel = false
                                }
                            },
                            onOpenControl: {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                    showControlPanel = true
                                }
                            }
                        )
                    }

                    BottomGesturePill(
                        hasApp: activeApp != nil,
                        onHome: {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                                activeApp = nil
                                showControlPanel = false
                            }
                        },
                        onPower: {
                            withAnimation(.easeOut(duration: 0.25)) {
                                showPowerSlider = true
                            }
                        }
                    )
                }
                .overlay(
                    Color.black
                        .opacity(max(0, min(0.75, 1.0 - brightness)))
                        .allowsHitTesting(false)
                )

                SidePhysicalButtons(
                    volume: volume,
                    showHUD: showVolumeHUD,
                    onVolUp: { changeVolume(by: 0.1) },
                    onVolDown: { changeVolume(by: -0.1) },
                    onPowerTap: lockScreen,
                    onPowerHold: {
                        withAnimation(.easeOut(duration: 0.25)) { showPowerSlider = true }
                    }
                )

                if showControlPanel {
                    MinimalControlSheet(
                        wifiOn: $wifiOn,
                        bluetoothOn: $bluetoothOn,
                        airplaneOn: $airplaneOn,
                        volume: $volume,
                        brightness: $brightness,
                        onClose: {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                showControlPanel = false
                            }
                        },
                        onLock: lockScreen,
                        onPower: {
                            withAnimation(.easeOut(duration: 0.25)) {
                                showControlPanel = false
                                showPowerSlider = true
                            }
                        }
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if showPowerSlider {
                    SlidePowerOffSheet(
                        onCancel: {
                            withAnimation(.easeOut(duration: 0.2)) { showPowerSlider = false }
                        },
                        onPowerOff: {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                showPowerSlider = false
                                activeApp = nil
                                isLocked = false
                                isPoweredOff = true
                            }
                        }
                    )
                    .transition(.opacity)
                }

                if isLocked {
                    MinimalLockView(
                        onUnlock: {
                            withAnimation(.easeOut(duration: 0.3)) { isLocked = false }
                        },
                        onPower: {
                            withAnimation(.easeOut(duration: 0.25)) {
                                isLocked = false
                                showPowerSlider = true
                            }
                        }
                    )
                    .transition(.opacity)
                }
            }
        }
        .onAppear {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient, mode: .default)
            try? session.setActive(true)
            volume = session.outputVolume
        }
    }

    private func lockScreen() {
        withAnimation(.easeOut(duration: 0.25)) {
            showControlPanel = false
            showPowerSlider = false
            isLocked = true
        }
    }

    private func changeVolume(by delta: Float) {
        volume = min(1.0, max(0.0, volume + delta))
        withAnimation(.easeOut(duration: 0.18)) {
            showVolumeHUD = true
        }
        volumeTask?.cancel()
        volumeTask = Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if !Task.isCancelled {
                await MainActor.run {
                    withAnimation(.easeOut(duration: 0.25)) {
                        showVolumeHUD = false
                    }
                }
            }
        }
    }
}

// MARK: - Fond Velours Sombre
struct VelvetCanvasBackground: View {
    var body: some View {
        ZStack {
            Color(red: 0.045, green: 0.055, blue: 0.075)
                .ignoresSafeArea()

            RadialGradient(
                colors: [Color.cyan.opacity(0.11), Color.clear],
                center: .top,
                startRadius: 10,
                endRadius: 420
            )
            .ignoresSafeArea()
        }
    }
}

// MARK: - Barre Supérieure
struct TopMinimalBar: View {
    let activeApp: AtelierAppItem?
    let wifiOn: Bool
    let airplaneOn: Bool
    @Binding var showControlPanel: Bool

    var body: some View {
        HStack {
            Text(Date.now, format: .dateTime.hour().minute())
                .font(.system(.caption, design: .monospaced).weight(.medium))
                .foregroundColor(.white.opacity(0.85))

            Spacer()

            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                    showControlPanel.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(activeApp?.tint ?? .cyan)
                        .frame(width: 6, height: 6)
                    Text(activeApp?.name.uppercased() ?? "ANTHARTIQE")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundColor(.white.opacity(0.9))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.06))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1))
            }

            Spacer()

            HStack(spacing: 8) {
                if airplaneOn {
                    Image(systemName: "airplane")
                } else {
                    Image(systemName: wifiOn ? "wifi" : "wifi.slash")
                        .foregroundColor(wifiOn ? .white.opacity(0.85) : .white.opacity(0.35))
                }
                Image(systemName: "battery.100")
                    .foregroundColor(.white.opacity(0.85))
            }
            .font(.caption2)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }
}

// MARK: - Écran d'Accueil
struct MinimalHomeView: View {
    let apps: [AtelierAppItem]
    let wifiOn: Bool
    let airplaneOn: Bool
    let onSelect: (AtelierAppItem) -> Void
    let onOpenControl: () -> Void

    @State private var battery: Float = -1.0

    let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var batteryLabel: String {
        battery < 0 ? "100%" : "\(Int(battery * 100))%"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Date.now, format: .dateTime.weekday(.wide).day().month())
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                    Text(Date.now, format: .dateTime.hour().minute())
                        .font(.system(size: 46, weight: .light, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.top, 6)

                HStack {
                    Label(batteryLabel, systemImage: "battery.100")
                    Text("•").foregroundColor(.white.opacity(0.25))
                    Label(airplaneOn ? "Avion" : (wifiOn ? "Connecté" : "Hors ligne"), systemImage: airplaneOn ? "airplane" : "wifi")
                    Spacer()
                    Button(action: onOpenControl) {
                        Text("Contrôles")
                            .font(.caption.weight(.medium))
                            .foregroundColor(.cyan)
                    }
                }
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(Color.white.opacity(0.045))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 1))

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(apps) { app in
                        Button {
                            onSelect(app)
                        } label: {
                            VStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(Color.white.opacity(0.05))
                                        .frame(height: 68)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .stroke(app.tint.opacity(0.28), lineWidth: 1)
                                        )

                                    Image(systemName: app.icon)
                                        .font(.system(size: 22, weight: .regular))
                                        .foregroundColor(app.tint)
                                }

                                Text(app.name)
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(.white.opacity(0.88))
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            battery = UIDevice.current.batteryLevel
        }
    }
}

// MARK: - Boutons Latéraux + HUD Volume
struct SidePhysicalButtons: View {
    let volume: Float
    let showHUD: Bool
    let onVolUp: () -> Void
    let onVolDown: () -> Void
    let onPowerTap: () -> Void
    let onPowerHold: () -> Void

    var body: some View {
        HStack {
            VStack(spacing: 8) {
                Button(action: onVolUp) {
                    Capsule().fill(Color.white.opacity(0.22)).frame(width: 4, height: 36)
                }
                Button(action: onVolDown) {
                    Capsule().fill(Color.white.opacity(0.22)).frame(width: 4, height: 36)
                }
            }
            .padding(.leading, 3)

            if showHUD {
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .bottom) {
                            Capsule().fill(Color.white.opacity(0.12))
                            Capsule()
                                .fill(Color.cyan)
                                .frame(height: geo.size.height * CGFloat(volume))
                        }
                    }
                    .frame(width: 6, height: 96)

                    Image(systemName: volume == 0 ? "speaker.slash" : "speaker.wave.2")
                        .font(.caption2)
                        .foregroundColor(.cyan)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 8)
                .background(Color(red: 0.08, green: 0.1, blue: 0.14).opacity(0.95))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
                .transition(.opacity)
            }

            Spacer()

            Capsule()
                .fill(Color.white.opacity(0.28))
                .frame(width: 4, height: 56)
                .padding(.trailing, 3)
                .onTapGesture(perform: onPowerTap)
                .onLongPressGesture(minimumDuration: 0.45, perform: onPowerHold)
        }
        .offset(y: -70)
    }
}

// MARK: - Barre Gestuelle du Bas
struct BottomGesturePill: View {
    let hasApp: Bool
    let onHome: () -> Void
    let onPower: () -> Void

    var body: some View {
        HStack {
            Button(action: onPower) {
                Image(systemName: "power")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.55))
            }
            .frame(width: 36)

            Spacer()

            Button(action: onHome) {
                Capsule()
                    .fill(hasApp ? Color.cyan : Color.white.opacity(0.32))
                    .frame(width: 120, height: 4)
                    .padding(.vertical, 10)
            }

            Spacer()

            Color.clear.frame(width: 36, height: 20)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
    }
}

// MARK: - Panneau de Contrôle
struct MinimalControlSheet: View {
    @Binding var wifiOn: Bool
    @Binding var bluetoothOn: Bool
    @Binding var airplaneOn: Bool
    @Binding var volume: Float
    @Binding var brightness: Double
    let onClose: () -> Void
    let onLock: () -> Void
    let onPower: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.65)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(spacing: 18) {
                HStack {
                    Text("Contrôles").font(.headline.weight(.medium))
                    Spacer()
                    Button("Fermer", action: onClose).font(.subheadline).foregroundColor(.cyan)
                }

                HStack(spacing: 10) {
                    MinimalChipToggle(title: "Avion", icon: "airplane", isOn: $airplaneOn)
                    MinimalChipToggle(title: "Wi-Fi", icon: "wifi", isOn: $wifiOn)
                    MinimalChipToggle(title: "Bluetooth", icon: "wave.3.right", isOn: $bluetoothOn)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Volume • \(Int(volume * 100))%").font(.caption).foregroundColor(.white.opacity(0.7))
                    Slider(value: $volume, in: 0...1).tint(.cyan)
                    HiddenVolumeBridge().frame(height: 1).opacity(0.01)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Luminosité • \(Int(brightness * 100))%").font(.caption).foregroundColor(.white.opacity(0.7))
                    Slider(value: $brightness, in: 0.25...1.0).tint(.white)
                }

                HStack(spacing: 12) {
                    Button("Verrouiller", action: onLock)
                        .buttonStyle(.bordered).tint(.white).frame(maxWidth: .infinity)
                    Button("Éteindre", role: .destructive, action: onPower)
                        .buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                }
            }
            .padding(22)
            .background(Color(red: 0.08, green: 0.10, blue: 0.14))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
            .padding(20)
        }
    }
}

struct MinimalChipToggle: View {
    let title: String
    let icon: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.body)
                Text(title).font(.caption2.weight(.medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isOn ? Color.cyan.opacity(0.18) : Color.white.opacity(0.04))
            .foregroundColor(isOn ? .cyan : .white.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isOn ? Color.cyan.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 1)
            )
        }
    }
}

struct HiddenVolumeBridge: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: .zero)
        view.showsVolumeSlider = false
        return view
    }
    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}

// MARK: - Glisser pour Éteindre
struct SlidePowerOffSheet: View {
    let onCancel: () -> Void
    let onPowerOff: () -> Void
    @State private var offsetX: CGFloat = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.88).ignoresSafeArea()
            VStack(spacing: 36) {
                Text("Anthartiqe OS").font(.headline.weight(.medium)).foregroundColor(.white.opacity(0.8))

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 260, height: 60)
                        .overlay(
                            Text("glisser pour éteindre")
                                .font(.footnote).foregroundColor(.white.opacity(0.6)).padding(.leading, 40)
                        )

                    Circle()
                        .fill(Color.red)
                        .frame(width: 50, height: 50)
                        .overlay(Image(systemName: "power").foregroundColor(.white))
                        .padding(.leading, 5)
                        .offset(x: offsetX)
                        .gesture(
                            DragGesture()
                                .onChanged { value in offsetX = min(200, max(0, value.translation.width)) }
                                .onEnded { _ in
                                    if offsetX > 170 { onPowerOff() }
                                    else { withAnimation(.spring()) { offsetX = 0 } }
                                }
                        )
                }

                Button("Annuler", action: onCancel).font(.subheadline).foregroundColor(.white.opacity(0.7))
            }
        }
    }
}

// MARK: - Verrouillage & Extinction
struct MinimalLockView: View {
    let onUnlock: () -> Void
    let onPower: () -> Void

    var body: some View {
        ZStack {
            VelvetCanvasBackground()
            VStack(spacing: 16) {
                Spacer()
                Text(Date.now, format: .dateTime.hour().minute()).font(.system(size: 64, weight: .ultraLight))
                Text(Date.now, format: .dateTime.weekday(.wide).day().month()).font(.subheadline).foregroundColor(.white.opacity(0.6))
                Spacer()
                Button("Déverrouiller", action: onUnlock).buttonStyle(.bordered).tint(.cyan)
                Button("Éteindre", action: onPower).font(.caption).foregroundColor(.white.opacity(0.5)).padding(.bottom, 24)
            }
        }
    }
}

struct CleanPowerOffView: View {
    let onBoot: () -> Void
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Button("Allumer", action: onBoot).font(.footnote.weight(.medium)).foregroundColor(.white.opacity(0.45))
        }
    }
}

// MARK: - Conteneur d'App
struct MinimalAppHost: View {
    let app: AtelierAppItem
    @Binding var wifiOn: Bool
    @Binding var bluetoothOn: Bool
    @Binding var airplaneOn: Bool
    @Binding var volume: Float
    @Binding var brightness: Double
    @Binding var apps: [AtelierAppItem]
    let onDismiss: () -> Void
    let onLock: () -> Void
    let onPower: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(app.name, systemImage: app.icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(app.tint)
                Spacer()
                Button("Fermer", action: onDismiss)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.white.opacity(0.65))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.04))

            switch app.id {
            case "system":
                SystemAtelierView(wifiOn: $wifiOn, bluetoothOn: $bluetoothOn, airplaneOn: $airplaneOn, onLock: onLock, onPower: onPower)
            case "web2ipa":
                WebToIPAView()
            case "orbit":
                NeonOrbitGameView()
            case "browser":
                WebBrowserView()
            case "notes":
                NotesToolView()
            case "terminal":
                TerminalView(wifiOn: wifiOn, bluetoothOn: bluetoothOn, airplaneOn: airplaneOn, volume: volume)
            case "calc":
                MinimalCalculatorView()
            case "apk":
                ApkSandboxView(apps: $apps)
            default:
                SimulatedAppView(app: app)
            }
        }
        .background(Color.white.opacity(0.03))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.09), lineWidth: 1))
        .padding(.horizontal, 14)
    }
}

// MARK: - App Intégrée : Web (.html) -> IPA
struct WebToIPAView: View {
    @State private var appName = "AnthartiqeWebApp"
    @State private var bundleID = "com.anthartiqeos.webapp\(Int.random(in: 100...999))"
    @State private var selectedHTMLURL: URL? = nil
    @State private var showHTMLPicker = false

    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var iconImage: UIImage? = nil

    @State private var generatedIPA: URL? = nil
    @State private var showShare = false
    @State private var status = "Choisis un fichier .html pour générer l'archive .ipa."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    showHTMLPicker = true
                } label: {
                    HStack {
                        Image(systemName: "doc.text")
                        Text(selectedHTMLURL?.lastPathComponent ?? "Choisir un fichier .html")
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .tint(.cyan)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Nom de l'app").font(.caption).foregroundColor(.white.opacity(0.6))
                    TextField("Nom", text: $appName).textFieldStyle(.roundedBorder)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Bundle ID").font(.caption).foregroundColor(.white.opacity(0.6))
                    TextField("com.anthartiqeos.app", text: $bundleID)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                }

                HStack(spacing: 12) {
                    if let iconImage {
                        Image(uiImage: iconImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.06))
                            .frame(width: 48, height: 48)
                            .overlay(Image(systemName: "photo").foregroundColor(.white.opacity(0.5)))
                    }

                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Text(iconImage == nil ? "Choisir une icône" : "Changer l'icône")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.white)
                }

                Button {
                    buildIPAFile()
                } label: {
                    Text("Générer l'IPA")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(.mint)
                .foregroundColor(.black)
                .disabled(selectedHTMLURL == nil)

                if let ipa = generatedIPA {
                    ShareLink(item: ipa) {
                        Label("Partager vers KSign / Fichiers", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.cyan)
                }

                Text(status)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding()
        }
        .fileImporter(isPresented: $showHTMLPicker, allowedContentTypes: [.html], allowsMultipleSelection: false) { res in
            if case .success(let urls) = res, let url = urls.first {
                selectedHTMLURL = url
                status = "Prêt : \(url.lastPathComponent)"
            }
        }
        .onChange(of: selectedPhoto) { item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    await MainActor.run { iconImage = img }
                }
            }
        }
        .sheet(isPresented: $showShare) {
            if let ipa = generatedIPA {
                ShareSheetView(items: [ipa])
            }
        }
    }

    private func buildIPAFile() {
        guard let htmlURL = selectedHTMLURL else { return }
        let fm = FileManager.default
        let cleanName = appName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "AnthartiqeWebApp" : appName.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeFileName = cleanName.replacingOccurrences(of: "[^A-Za-z0-9_-]", with: "_", options: .regularExpression)

        do {
            let workDir = fm.temporaryDirectory.appendingPathComponent("AnthartiqeIPA", isDirectory: true)
            if fm.fileExists(atPath: workDir.path) { try fm.removeItem(at: workDir) }
            try fm.createDirectory(at: workDir, withIntermediateDirectories: true)

            let payloadRoot = workDir.appendingPathComponent("Payload", isDirectory: true)
            let appBundle = payloadRoot.appendingPathComponent("\(safeFileName).app", isDirectory: true)
            try fm.createDirectory(at: appBundle, withIntermediateDirectories: true)

            let accessing = htmlURL.startAccessingSecurityScopedResource()
            defer { if accessing { htmlURL.stopAccessingSecurityScopedResource() } }

            let htmlData = try Data(contentsOf: htmlURL)
            try htmlData.write(to: appBundle.appendingPathComponent("index.html"))

            var plist: [String: Any] = [
                "CFBundleDisplayName": cleanName,
                "CFBundleName": safeFileName,
                "CFBundleExecutable": safeFileName,
                "CFBundleIdentifier": bundleID.isEmpty ? "com.anthartiqeos.webapp" : bundleID,
                "CFBundleShortVersionString": "1.0",
                "CFBundleVersion": "1",
                "CFBundlePackageType": "APPL",
                "MinimumOSVersion": "15.0"
            ]

            if let iconImage {
                for (px, filename) in [(120, "AppIcon60x60@2x.png"), (180, "AppIcon60x60@3x.png")] {
                    let renderer = UIGraphicsImageRenderer(size: CGSize(width: px, height: px))
                    let png = renderer.image { _ in iconImage.draw(in: CGRect(x: 0, y: 0, width: px, height: px)) }.pngData()
                    if let png { try png.write(to: appBundle.appendingPathComponent(filename)) }
                }
                plist["CFBundleIcons"] = [
                    "CFBundlePrimaryIcon": [
                        "CFBundleIconName": "AppIcon",
                        "CFBundleIconFiles": ["AppIcon60x60"]
                    ]
                ]
            }

            let plistData = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try plistData.write(to: appBundle.appendingPathComponent("Info.plist"))

            let docsDir = try fm.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            let finalIPA = docsDir.appendingPathComponent("\(safeFileName).ipa")
            if fm.fileExists(atPath: finalIPA.path) { try fm.removeItem(at: finalIPA) }

            let zipData = try StoredZipArchiveBuilder.buildZip(fromRoot: payloadRoot, baseDirectory: workDir)
            try zipData.write(to: finalIPA, options: .atomic)

            generatedIPA = finalIPA
            status = "Fichier généré : \(finalIPA.lastPathComponent) (prêt pour KSign)"
            showShare = true
        } catch {
            status = "Erreur : \(error.localizedDescription)"
        }
    }
}

private struct ShareSheetView: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

private enum StoredZipArchiveBuilder {
    private struct ZipEntry {
        let path: String
        let data: Data
        let crc32: UInt32
        var localHeaderOffset: UInt32 = 0
    }

    static func buildZip(fromRoot rootURL: URL, baseDirectory: URL) throws -> Data {
        let fm = FileManager.default
        let enumerator = fm.enumerator(at: rootURL, includingPropertiesForKeys: [.isDirectoryKey])
        var entries: [ZipEntry] = []

        while let fileURL = enumerator?.nextObject() as? URL {
            let values = try fileURL.resourceValues(forKeys: [.isDirectoryKey])
            if values.isDirectory == true { continue }

            let fullPath = fileURL.standardizedFileURL.path
            let basePath = baseDirectory.standardizedFileURL.path
            var relPath = String(fullPath.dropFirst(basePath.count))
            if relPath.hasPrefix("/") { relPath.removeFirst() }

            let data = try Data(contentsOf: fileURL)
            entries.append(ZipEntry(path: relPath, data: data, crc32: computeCRC32(data)))
        }

        var archive = Data()
        var centralDirectory = Data()

        for index in entries.indices {
            entries[index].localHeaderOffset = UInt32(archive.count)
            let entry = entries[index]
            let nameData = Data(entry.path.utf8)

            appendUInt32(&archive, 0x04034b50)
            appendUInt16(&archive, 20)
            appendUInt16(&archive, 0x0800)
            appendUInt16(&archive, 0)
            appendUInt16(&archive, 0)
            appendUInt16(&archive, 0x0021)
            appendUInt32(&archive, entry.crc32)
            appendUInt32(&archive, UInt32(entry.data.count))
            appendUInt32(&archive, UInt32(entry.data.count))
            appendUInt16(&archive, UInt16(nameData.count))
            appendUInt16(&archive, 0)
            archive.append(nameData)
            archive.append(entry.data)

            appendUInt32(¢ralDirectory, 0x02014b50)
            appendUInt16(¢ralDirectory, 20)
            appendUInt16(¢ralDirectory, 20)
            appendUInt16(¢ralDirectory, 0x0800)
            appendUInt16(¢ralDirectory, 0)
            appendUInt16(¢ralDirectory, 0)
            appendUInt16(¢ralDirectory, 0x0021)
            appendUInt32(¢ralDirectory, entry.crc32)
            appendUInt32(¢ralDirectory, UInt32(entry.data.count))
            appendUInt32(¢ralDirectory, UInt32(entry.data.count))
            appendUInt16(¢ralDirectory, UInt16(nameData.count))
            appendUInt16(¢ralDirectory, 0)
            appendUInt16(¢ralDirectory, 0)
            appendUInt16(¢ralDirectory, 0)
            appendUInt16(¢ralDirectory, 0)
            appendUInt32(¢ralDirectory, 0)
            appendUInt32(¢ralDirectory, entry.localHeaderOffset)
            centralDirectory.append(nameData)
        }

        let centralDirOffset = UInt32(archive.count)
        let centralDirSize = UInt32(centralDirectory.count)
        archive.append(centralDirectory)

        appendUInt32(&archive, 0x06054b50)
        appendUInt16(&archive, 0)
        appendUInt16(&archive, 0)
        appendUInt16(&archive, UInt16(entries.count))
        appendUInt16(&archive, UInt16(entries.count))
        appendUInt32(&archive, centralDirSize)
        appendUInt32(&archive, centralDirOffset)
        appendUInt16(&archive, 0)

        return archive
    }

    private static func appendUInt16(_ data: inout Data, _ value: UInt16) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }

    private static func appendUInt32(_ data: inout Data, _ value: UInt32) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }

    private static func computeCRC32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                let mask = (crc & 1) == 0 ? UInt32(0) : UInt32(0xEDB8_8320)
                crc = (crc >> 1) ^ mask
            }
        }
        return ~crc
    }
}

// MARK: - Jeu Minimaliste : Neon Orbit
struct NeonOrbitGameView: View {
    struct Hazard: Identifiable {
        let id = UUID()
        var angle: Double
        var radius: CGFloat
    }

    @AppStorage("orbit_best_score") private var bestScore: Int = 0
    @State private var playerAngle: Double = 270
    @State private var hazards: [Hazard] = []
    @State private var score: Int = 0
    @State private var playing: Bool = false
    @State private var gameOver: Bool = false

    let orbitRadius: CGFloat = 95

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("SCORE \(score)").font(.system(.caption, design: .monospaced).weight(.semibold)).foregroundColor(.mint)
                Spacer()
                Text("RECORD \(bestScore)").font(.system(.caption, design: .monospaced).weight(.semibold)).foregroundColor(.white.opacity(0.65))
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)

            GeometryReader { geo in
                let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.14), lineWidth: 1.5)
                        .frame(width: orbitRadius * 2, height: orbitRadius * 2)
                        .position(center)

                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 10, height: 10)
                        .position(center)

                    ForEach(hazards) { h in
                        let rad = h.angle * .pi / 180
                        Circle()
                            .fill(Color.cyan)
                            .frame(width: 12, height: 12)
                            .position(x: center.x + cos(rad) * h.radius, y: center.y + sin(rad) * h.radius)
                    }

                    let pRad = playerAngle * .pi / 180
                    Circle()
                        .fill(Color.mint)
                        .frame(width: 18, height: 18)
                        .position(x: center.x + cos(pRad) * orbitRadius, y: center.y + sin(pRad) * orbitRadius)

                    if !playing {
                        VStack(spacing: 12) {
                            Text(gameOver ? "TOUCHÉ" : "NEON ORBIT")
                                .font(.system(.headline, design: .monospaced)).tracking(2)
                            Text(gameOver ? "Score : \(score)" : "Glisse pour tourner autour de l'anneau")
                                .font(.caption).foregroundColor(.white.opacity(0.65))
                            Button(gameOver ? "Rejouer" : "Jouer") { start() }
                                .buttonStyle(.borderedProminent).tint(.mint)
                        }
                        .padding(24)
                        .background(Color(red: 0.07, green: 0.09, blue: 0.13))
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.1), lineWidth: 1))
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture().onChanged { value in
                        guard playing else { return }
                        playerAngle += Double(value.velocity.width) * 0.004
                    }
                )
                .task(id: playing) {
                    guard playing else { return }
                    var frame = 0
                    while playing && !Task.isCancelled {
                        try? await Task.sleep(nanoseconds: 25_000_000)
                        guard playing else { break }
                        frame += 1

                        let speed: CGFloat = min(5.5, 2.4 + CGFloat(score) * 0.06)
                        var next: [Hazard] = []

                        for var h in hazards {
                            h.radius -= speed
                            let diff = abs(normalizeAngle(h.angle - playerAngle))
                            if abs(h.radius - orbitRadius) < 12 && diff < 14 {
                                playing = false
                                gameOver = true
                                return
                            }
                            if h.radius > 10 {
                                next.append(h)
                            } else {
                                score += 1
                                if score > bestScore { bestScore = score }
                            }
                        }

                        let interval = max(22, 46 - score / 2)
                        if frame % interval == 0 {
                            next.append(Hazard(angle: Double.random(in: 0..<360), radius: min(center.x, center.y) - 16))
                        }

                        hazards = next
                    }
                }
            }

            HStack(spacing: 12) {
                Button("Tourner gauche") { if playing { playerAngle -= 24 } }
                    .buttonStyle(.bordered).tint(.white).frame(maxWidth: .infinity)
                Button("Tourner droite") { if playing { playerAngle += 24 } }
                    .buttonStyle(.bordered).tint(.white).frame(maxWidth: .infinity)
            }
            .font(.caption.weight(.medium)).padding(.horizontal, 20).padding(.bottom, 16)
        }
    }

    private func start() {
        score = 0; playerAngle = 270; hazards = []; gameOver = false; playing = true
    }

    private func normalizeAngle(_ deg: Double) -> Double {
        var a = deg.truncatingRemainder(dividingBy: 360)
        if a > 180 { a -= 360 }
        if a < -180 { a += 360 }
        return a
    }
}

// MARK: - Système & OTA
struct SystemAtelierView: View {
    let githubRepo = "giulianolackner5-png/IPA-TEST"

    @Binding var wifiOn: Bool
    @Binding var bluetoothOn: Bool
    @Binding var airplaneOn: Bool
    let onLock: () -> Void
    let onPower: () -> Void

    @State private var updateAvailable = false
    @State private var latestVersion = ""
    @State private var releaseNotes = ""
    @State private var downloadURL = ""
    @State private var status = "Prêt"

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("Anthartiqe OS").font(.title3.weight(.semibold))
                    Text("Version \(currentVersion)").font(.caption).foregroundColor(.white.opacity(0.55))
                }
                .padding(.top, 12)

                VStack(spacing: 12) {
                    Toggle("Mode Avion", isOn: $airplaneOn)
                    Toggle("Wi-Fi", isOn: $wifiOn)
                    Toggle("Bluetooth", isOn: $bluetoothOn)
                }
                .padding().background(Color.white.opacity(0.04)).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Mises à jour").font(.subheadline.weight(.semibold))
                    Text(status).font(.caption).foregroundColor(.cyan)
                    Button("Vérifier sur GitHub", action: checkUpdates).buttonStyle(.bordered).tint(.cyan)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding().background(Color.white.opacity(0.04)).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                HStack(spacing: 12) {
                    Button("Verrouiller", action: onLock).buttonStyle(.bordered).frame(maxWidth: .infinity)
                    Button("Éteindre", role: .destructive, action: onPower).buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                }
            }
            .padding()
        }
        .alert("Mise à jour v\(latestVersion)", isPresented: $updateAvailable) {
            Button("Télécharger") {
                if let url = URL(string: downloadURL) { UIApplication.shared.open(url) }
            }
            Button("Fermer", role: .cancel) {}
        } message: {
            Text(releaseNotes.isEmpty ? "Nouvelle version disponible." : releaseNotes)
        }
    }

    func checkUpdates() {
        status = "Vérification..."
        guard let url = URL(string: "https://api.github.com/repos/\(githubRepo)/releases/latest") else { return }
        var req = URLRequest(url: url)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: req) { data, response, error in
            DispatchQueue.main.async {
                if let error = error { status = "Erreur : \(error.localizedDescription)"; return }
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                      let data = data, let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tag = json["tag_name"] as? String else {
                    status = "Aucune release publiée."; return
                }
                let clean = tag.replacingOccurrences(of: "v", with: "")
                if clean.compare(currentVersion, options: .numeric) == .orderedDescending {
                    latestVersion = clean
                    releaseNotes = json["body"] as? String ?? ""
                    if let assets = json["assets"] as? [[String: Any]],
                       let ipa = assets.first(where: { ($0["name"] as? String)?.hasSuffix(".ipa") == true }),
                       let link = ipa["browser_download_url"] as? String {
                        downloadURL = link
                    } else {
                        downloadURL = json["html_url"] as? String ?? ""
                    }
                    status = "Version v\(clean) disponible."
                    updateAvailable = true
                } else {
                    status = "À jour (v\(currentVersion))."
                }
            }
        }.resume()
    }
}

// MARK: - Calculatrice
struct MinimalCalculatorView: View {
    @State private var display = "0"
    @State private var firstValue: Double = 0
    @State private var op: String? = nil
    @State private var clearNext = false

    let grid = [
        ["C", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "-"],
        ["1", "2", "3", "+"],
        ["0", ".", "="]
    ]

    var body: some View {
        VStack(spacing: 10) {
            Spacer()
            HStack {
                Spacer()
                Text(display).font(.system(size: 46, weight: .light, design: .rounded)).lineLimit(1).minimumScaleFactor(0.5)
            }
            .padding(.horizontal)

            ForEach(grid, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { key in
                        Button { press(key) } label: {
                            Text(key)
                                .font(.title3.weight(.medium))
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(["÷", "×", "-", "+", "="].contains(key) ? Color.cyan.opacity(0.25) : Color.white.opacity(0.06))
                                .foregroundColor(["÷", "×", "-", "+", "="].contains(key) ? .cyan : .white)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
            }
        }
        .padding()
    }

    func press(_ key: String) {
        switch key {
        case "C": display = "0"; firstValue = 0; op = nil
        case "±": if let v = Double(display) { display = fmt(-v) }
        case "%": if let v = Double(display) { display = fmt(v / 100) }
        case "÷", "×", "-", "+": firstValue = Double(display) ?? 0; op = key; clearNext = true
        case "=":
            guard let activeOp = op, let second = Double(display) else { return }
            let result: Double
            switch activeOp {
            case "+": result = firstValue + second
            case "-": result = firstValue - second
            case "×": result = firstValue * second
            case "÷": result = second == 0 ? 0 : firstValue / second
            default: result = second
            }
            display = fmt(result); op = nil; clearNext = true
        default:
            if clearNext || display == "0" { display = key == "." ? "0." : key; clearNext = false }
            else if !(key == "." && display.contains(".")) { display += key }
        }
    }

    func fmt(_ n: Double) -> String {
        n.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(n)) : String(n)
    }
}

// MARK: - Navigateur
struct WebBrowserView: View {
    @State private var urlText = "https://www.google.com"
    @State private var currentURL = URL(string: "https://www.google.com")!

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                TextField("URL ou recherche", text: $urlText)
                    .textFieldStyle(.roundedBorder).textInputAutocapitalization(.never).autocorrectionDisabled(true).onSubmit(go)
                Button("Aller", action: go).font(.caption.weight(.semibold)).foregroundColor(.cyan)
            }
            .padding(10)
            WebViewContainer(url: currentURL)
        }
    }

    func go() {
        var raw = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return }
        if !raw.hasPrefix("http://") && !raw.hasPrefix("https://") {
            if raw.contains(".") && !raw.contains(" ") { raw = "https://" + raw }
            else {
                let q = raw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                raw = "https://www.google.com/search?q=\(q)"
            }
        }
        if let u = URL(string: raw) { currentURL = u; urlText = u.absoluteString }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView { WKWebView() }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        if uiView.url != url { uiView.load(URLRequest(url: url)) }
    }
}

// MARK: - Notes
struct NotesToolView: View {
    @AppStorage("anthartiqe_notes") private var notes: String = ""
    var body: some View {
        VStack {
            TextEditor(text: $notes)
                .scrollContentBackground(.hidden).padding(10)
                .background(Color.white.opacity(0.05)).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous)).padding()
            HStack {
                Spacer()
                Button("Effacer", role: .destructive) { notes = "" }.font(.caption).padding(.horizontal).padding(.bottom, 10)
            }
        }
    }
}

// MARK: - Terminal
struct TerminalView: View {
    let wifiOn: Bool; let bluetoothOn: Bool; let airplaneOn: Bool; let volume: Float
    @AppStorage("anthartiqe_notes") private var notes: String = ""
    @State private var input = ""
    @State private var lines: [String] = ["Anthartiqe Shell — tape 'help'"]

    var body: some View {
        VStack(spacing: 10) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line).font(.system(.caption, design: .monospaced))
                            .foregroundColor(line.hasPrefix(">") ? .cyan : .white.opacity(0.85))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }
            .background(Color.black.opacity(0.5)).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            HStack {
                Text("$").font(.system(.body, design: .monospaced)).foregroundColor(.cyan)
                TextField("Commande", text: $input)
                    .font(.system(.body, design: .monospaced)).textInputAutocapitalization(.never).autocorrectionDisabled(true).onSubmit(run)
                Button("OK", action: run).buttonStyle(.bordered).tint(.cyan)
            }
        }
        .padding()
    }

    func run() {
        let cmdLine = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cmdLine.isEmpty else { return }
        lines.append("> \(cmdLine)"); input = ""
        let parts = cmdLine.split(separator: " ", maxSplits: 1).map(String.init)
        let cmd = parts[0].lowercased(); let arg = parts.count > 1 ? parts[1] : ""

        switch cmd {
        case "help": lines.append("help, ver, sysinfo, state, echo <txt>, notes, clear")
        case "ver":
            let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
            lines.append("Anthartiqe OS v\(v)")
        case "sysinfo": lines.append("\(UIDevice.current.model) • iOS \(UIDevice.current.systemVersion)")
        case "state": lines.append("Avion:\(airplaneOn) WiFi:\(wifiOn) BT:\(bluetoothOn) Vol:\(Int(volume * 100))%")
        case "echo": lines.append(arg)
        case "notes": lines.append(notes.isEmpty ? "(Vide)" : notes)
        case "clear": lines.removeAll()
        default: lines.append("Inconnu : \(cmd)")
        }
    }
}

// MARK: - Paquets / Sandbox APK
struct ApkSandboxView: View {
    @Binding var apps: [AtelierAppItem]
    @State private var pickerOpen = false
    @State private var info = "Importe un fichier .apk ou ajoute une app simulée sur l'accueil."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(info).font(.caption).foregroundColor(.white.opacity(0.75)).padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.05)).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                Button("Importer un .apk") { pickerOpen = true }
                    .buttonStyle(.bordered).tint(.cyan).frame(maxWidth: .infinity)

                Button("Ajouter une app simulée") {
                    let idx = apps.count + 1
                    apps.append(AtelierAppItem(id: "sim_\(UUID().uuidString)", name: "Module \(idx)", icon: "app", tint: .mint, packageType: "sim.apk"))
                    info = "Module \(idx) ajouté à l'accueil."
                }
                .buttonStyle(.bordered).tint(.white).frame(maxWidth: .infinity)
            }
            .padding()
        }
        .fileImporter(isPresented: $pickerOpen, allowedContentTypes: [.data]) { result in
            if case .success(let url) = result {
                let name = String(url.deletingPathExtension().lastPathComponent.prefix(14))
                apps.append(AtelierAppItem(id: "apk_\(UUID().uuidString)", name: name, icon: "shippingbox", tint: .cyan, packageType: "sandbox.apk"))
                info = "Paquet '\(url.lastPathComponent)' ajouté."
            }
        }
    }
}

struct SimulatedAppView: View {
    let app: AtelierAppItem
    @State private var count = 0

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: app.icon).font(.system(size: 44)).foregroundColor(app.tint)
            Text(app.name).font(.title3.weight(.semibold))
            Text(app.packageType).font(.caption).foregroundColor(.white.opacity(0.5))
            Button("Tester (\(count))") { count += 1 }.buttonStyle(.bordered).tint(app.tint)
            Spacer()
        }
    }
}
