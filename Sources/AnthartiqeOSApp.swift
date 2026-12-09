import SwiftUI
import WebKit
import AVFoundation
import MediaPlayer
import UniformTypeIdentifiers

@main
struct AnthartiqeOSApp: App {
    var body: some Scene {
        WindowGroup {
            AnthartiqePhoneExperience()
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Thèmes de Fond d'Écran Dynamique
enum FrostWallpaper: String, CaseIterable, Identifiable {
    case aurora = "Aurore Boréale"
    case glacier = "Glacier Solaire"
    case neon = "Néon Cyber"
    case sunset = "Horizon Polaire"

    var id: String { rawValue }

    var gradientColors: [Color] {
        switch self {
        case .aurora:
            return [
                Color(red: 0.04, green: 0.16, blue: 0.34),
                Color(red: 0.06, green: 0.38, blue: 0.48),
                Color(red: 0.18, green: 0.12, blue: 0.42)
            ]
        case .glacier:
            return [
                Color(red: 0.07, green: 0.25, blue: 0.52),
                Color(red: 0.14, green: 0.56, blue: 0.72),
                Color(red: 0.42, green: 0.78, blue: 0.92)
            ]
        case .neon:
            return [
                Color(red: 0.16, green: 0.05, blue: 0.36),
                Color(red: 0.44, green: 0.08, blue: 0.48),
                Color(red: 0.06, green: 0.32, blue: 0.58)
            ]
        case .sunset:
            return [
                Color(red: 0.22, green: 0.09, blue: 0.34),
                Color(red: 0.65, green: 0.22, blue: 0.38),
                Color(red: 0.92, green: 0.48, blue: 0.26)
            ]
        }
    }

    var orbColors: (Color, Color, Color) {
        switch self {
        case .aurora:
            return (.cyan, .mint, .indigo)
        case .glacier:
            return (.white, .cyan, .blue)
        case .neon:
            return (.pink, .purple, .cyan)
        case .sunset:
            return (.orange, .pink, .yellow)
        }
    }
}

// MARK: - Modèle d'Application
struct AnthartiqeAppItem: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let icon: String
    let gradient: [Color]
    let packageType: String
}

// MARK: - Expérience Complète Anthartiqe OS
struct AnthartiqePhoneExperience: View {
    @State private var selectedWallpaper: FrostWallpaper = .aurora
    @State private var isLocked = false
    @State private var isPoweredOff = false
    @State private var showPowerMenu = false
    @State private var showControlCenter = false
    @State private var activeApp: AnthartiqeAppItem? = nil

    @State private var systemVolume: Float = 0.6
    @State private var showVolumeHUD = false
    @State private var volumeHUDTask: Task<Void, Never>? = nil

    @State private var brightnessLevel: Double = 1.0
    @State private var wifiEnabled = true
    @State private var bluetoothEnabled = true
    @State private var airplaneMode = false
    @State private var isPlayingMusic = true

    @State private var installedPackages: [AnthartiqeAppItem] = [
        AnthartiqeAppItem(id: "system", name: "Système", subtitle: "OTA & Réglages", icon: "snowflake", gradient: [.cyan, .blue], packageType: "core.aos"),
        AnthartiqeAppItem(id: "browser", name: "Safari", subtitle: "Web rapide", icon: "safari.fill", gradient: [.blue, .indigo], packageType: "net.aos"),
        AnthartiqeAppItem(id: "notes", name: "Notes", subtitle: "Blocs & idées", icon: "note.text", gradient: [.yellow, .orange], packageType: "doc.aos"),
        AnthartiqeAppItem(id: "terminal", name: "Terminal", subtitle: "Console OS", icon: "terminal.fill", gradient: [.green, .mint], packageType: "sys.aos"),
        AnthartiqeAppItem(id: "calc", name: "Calcul", subtitle: "Calculatrice", icon: "plus.forwardslash.minus", gradient: [.orange, .red], packageType: "tool.aos"),
        AnthartiqeAppItem(id: "apk", name: "Paquets", subtitle: "Sandbox APK", icon: "shippingbox.fill", gradient: [.purple, .pink], packageType: "sandbox.apk")
    ]

    var body: some View {
        ZStack {
            // Fond d'écran vivant et coloré
            AnimatedLivingWallpaper(wallpaper: selectedWallpaper)

            if isPoweredOff {
                PoweredOffScreen {
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
                        isPoweredOff = false
                        isLocked = true
                    }
                }
            } else {
                VStack(spacing: 0) {
                    // Dynamic Island Interactive
                    DynamicIslandBar(
                        activeApp: activeApp,
                        isPlayingMusic: isPlayingMusic,
                        wifiEnabled: wifiEnabled,
                        airplaneMode: airplaneMode,
                        isExpanded: $showControlCenter
                    )
                    .padding(.top, 6)
                    .padding(.bottom, 6)

                    // Contenu Principal
                    if let app = activeApp {
                        OpenedAppWindow(
                            app: app,
                            selectedWallpaper: $selectedWallpaper,
                            wifiEnabled: $wifiEnabled,
                            bluetoothEnabled: $bluetoothEnabled,
                            airplaneMode: $airplaneMode,
                            systemVolume: $systemVolume,
                            brightnessLevel: $brightnessLevel,
                            installedPackages: $installedPackages,
                            onClose: {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.84)) {
                                    activeApp = nil
                                }
                            },
                            onLock: lockPhone,
                            onPowerMenu: {
                                withAnimation(.spring()) { showPowerMenu = true }
                            }
                        )
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.9).combined(with: .opacity),
                            removal: .scale(scale: 0.94).combined(with: .opacity)
                        ))
                    } else {
                        iPhoneHomeScreen(
                            apps: installedPackages,
                            selectedWallpaper: $selectedWallpaper,
                            isPlayingMusic: $isPlayingMusic,
                            onOpenApp: { selected in
                                withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                                    activeApp = selected
                                    showControlCenter = false
                                }
                            },
                            onOpenControlCenter: {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                                    showControlCenter = true
                                }
                            }
                        )
                    }

                    // Dock Flottant style iPhone + Barre Gestuelle
                    if activeApp == nil {
                        FloatingiPhoneDock(
                            apps: Array(installedPackages.prefix(4)),
                            onOpenApp: { selected in
                                withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                                    activeApp = selected
                                }
                            }
                        )
                        .padding(.horizontal, 16)
                        .padding(.bottom, 4)
                    }

                    HomeGestureBar(
                        hasActiveApp: activeApp != nil,
                        onHome: {
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                                activeApp = nil
                                showControlCenter = false
                            }
                        },
                        onPowerMenu: {
                            withAnimation(.spring()) {
                                showPowerMenu = true
                            }
                        }
                    )
                }
                .overlay(
                    Color.black
                        .opacity(max(0, min(0.72, 1.0 - brightnessLevel)))
                        .allowsHitTesting(false)
                )

                // Boutons matériels latéraux (Volume + / - et Power)
                HardwareSideControls(
                    volume: systemVolume,
                    showVolumeHUD: showVolumeHUD,
                    onVolumeUp: { adjustVolume(by: 0.1) },
                    onVolumeDown: { adjustVolume(by: -0.1) },
                    onPowerShort: lockPhone,
                    onPowerLong: {
                        withAnimation(.spring()) { showPowerMenu = true }
                    }
                )

                // Centre de contrôle
                if showControlCenter {
                    FrostControlCenter(
                        selectedWallpaper: $selectedWallpaper,
                        wifiEnabled: $wifiEnabled,
                        bluetoothEnabled: $bluetoothEnabled,
                        airplaneMode: $airplaneMode,
                        systemVolume: $systemVolume,
                        brightnessLevel: $brightnessLevel,
                        onClose: {
                            withAnimation(.spring()) { showControlCenter = false }
                        },
                        onLock: lockPhone,
                        onPowerMenu: {
                            withAnimation(.spring()) {
                                showControlCenter = false
                                showPowerMenu = true
                            }
                        }
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Menu "Glisser pour éteindre"
                if showPowerMenu {
                    SlideToPowerOffOverlay(
                        onCancel: {
                            withAnimation(.spring()) { showPowerMenu = false }
                        },
                        onConfirmPowerOff: {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                showPowerMenu = false
                                activeApp = nil
                                isLocked = false
                                isPoweredOff = true
                            }
                        }
                    )
                    .transition(.opacity)
                }

                // Écran de verrouillage
                if isLocked {
                    FrostLockScreen(
                        wallpaper: selectedWallpaper,
                        onUnlock: {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                                isLocked = false
                            }
                        },
                        onPowerMenu: {
                            withAnimation(.spring()) {
                                isLocked = false
                                showPowerMenu = true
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
            systemVolume = session.outputVolume
        }
    }

    private func lockPhone() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.88)) {
            showControlCenter = false
            showPowerMenu = false
            isLocked = true
        }
    }

    private func adjustVolume(by delta: Float) {
        systemVolume = min(1.0, max(0.0, systemVolume + delta))
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            showVolumeHUD = true
        }
        volumeHUDTask?.cancel()
        volumeHUDTask = Task {
            try? await Task.sleep(nanoseconds: 1_600_000_000)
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

// MARK: - Fond d'écran Vivant Animé (Fini l'écran noir !)
struct AnimatedLivingWallpaper: View {
    let wallpaper: FrostWallpaper
    @State private var animateOrbs = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: wallpaper.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(wallpaper.orbColors.0.opacity(0.45))
                .frame(width: 310, height: 310)
                .blur(radius: 70)
                .offset(x: animateOrbs ? -80 : -140, y: animateOrbs ? -200 : -270)

            Circle()
                .fill(wallpaper.orbColors.1.opacity(0.40))
                .frame(width: 330, height: 330)
                .blur(radius: 80)
                .offset(x: animateOrbs ? 110 : 160, y: animateOrbs ? 40 : 120)

            Circle()
                .fill(wallpaper.orbColors.2.opacity(0.42))
                .frame(width: 280, height: 280)
                .blur(radius: 75)
                .offset(x: animateOrbs ? -60 : 20, y: animateOrbs ? 240 : 180)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 7).repeatForever(autoreverses: true)) {
                animateOrbs = true
            }
        }
    }
}

// MARK: - Dynamic Island Interactive
struct DynamicIslandBar: View {
    let activeApp: AnthartiqeAppItem?
    let isPlayingMusic: Bool
    let wifiEnabled: Bool
    let airplaneMode: Bool
    @Binding var isExpanded: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(Date.now, format: .dateTime.hour().minute())
                .font(.caption.bold())
                .foregroundColor(.white)
                .frame(width: 48, alignment: .leading)

            Spacer()

            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: activeApp?.icon ?? "snowflake")
                        .font(.caption.bold())
                        .foregroundColor(.cyan)

                    Text(activeApp?.name ?? "Anthartiqe OS")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .lineLimit(1)

                    if isPlayingMusic {
                        Image(systemName: "waveform")
                            .font(.caption2)
                            .foregroundColor(.mint)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.86))
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.25), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
            }

            Spacer()

            HStack(spacing: 6) {
                if airplaneMode {
                    Image(systemName: "airplane")
                } else if wifiEnabled {
                    Image(systemName: "wifi")
                } else {
                    Image(systemName: "wifi.slash")
                }
                Image(systemName: "battery.100")
            }
            .font(.caption2.bold())
            .foregroundColor(.white)
            .frame(width: 48, alignment: .trailing)
        }
        .padding(.horizontal, 18)
    }
}

// MARK: - Écran d'accueil style iPhone avec Widgets Vivants + Grille d'Apps
struct iPhoneHomeScreen: View {
    let apps: [AnthartiqeAppItem]
    @Binding var selectedWallpaper: FrostWallpaper
    @Binding var isPlayingMusic: Bool
    let onOpenApp: (AnthartiqeAppItem) -> Void
    let onOpenControlCenter: () -> Void

    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                // Rangée de Widgets interactifs (Horloge/Météo + Lecteur Musique)
                HStack(spacing: 14) {
                    // Widget Météo & Horloge Polaire
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: "snowflake")
                                .foregroundColor(.cyan)
                            Text("Pôle Nord")
                                .font(.caption2.bold())
                                .foregroundColor(.white.opacity(0.8))
                            Spacer()
                        }

                        Text("-4°")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundColor(.white)

                        Text("Aurore claire • \(Date.now, format: .dateTime.day().month())")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.75))
                            .lineLimit(1)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.25), lineWidth: 1))

                    // Widget Lecteur Audio Anthartiqe
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(LinearGradient(colors: [.cyan, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 30, height: 30)
                                .overlay(Image(systemName: "music.note").font(.caption).foregroundColor(.white))

                            Spacer()

                            Button {
                                withAnimation(.spring()) {
                                    isPlayingMusic.toggle()
                                }
                            } label: {
                                Image(systemName: isPlayingMusic ? "pause.circle.fill" : "play.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.white)
                            }
                        }

                        Text("Glacial Synth")
                            .font(.caption.bold())
                            .foregroundColor(.white)
                            .lineLimit(1)

                        Text(isPlayingMusic ? "Lecture en cours" : "En pause")
                            .font(.caption2)
                            .foregroundColor(.cyan)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.25), lineWidth: 1))
                }

                // Sélecteur rapide de fond d'écran en direct
                HStack(spacing: 8) {
                    Image(systemName: "paintpalette.fill")
                        .font(.caption)
                        .foregroundColor(.white)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(FrostWallpaper.allCases) { wp in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.45)) {
                                        selectedWallpaper = wp
                                    }
                                } label: {
                                    Text(wp.rawValue)
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(selectedWallpaper == wp ? Color.white.opacity(0.32) : Color.white.opacity(0.10))
                                        .foregroundColor(.white)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    Button(action: onOpenControlCenter) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.caption.bold())
                            .padding(8)
                            .background(Color.white.opacity(0.18))
                            .clipShape(Circle())
                            .foregroundColor(.white)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))

                // Grille d'icônes iOS avec dégradés vibrants et ombre
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(apps) { app in
                        Button {
                            onOpenApp(app)
                        } label: {
                            VStack(spacing: 7) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: app.gradient,
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 68, height: 68)
                                        .shadow(color: app.gradient.first?.opacity(0.45) ?? .clear, radius: 10, y: 5)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                                        )

                                    Image(systemName: app.icon)
                                        .font(.system(size: 28, weight: .semibold))
                                        .foregroundColor(.white)
                                }

                                Text(app.name)
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(.white)
                                    .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
    }
}

// MARK: - Dock Flottant style iPhone
struct FloatingiPhoneDock: View {
    let apps: [AnthartiqeAppItem]
    let onOpenApp: (AnthartiqeAppItem) -> Void

    var body: some View {
        HStack(spacing: 18) {
            ForEach(apps) { app in
                Button {
                    onOpenApp(app)
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: app.gradient,
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 54, height: 54)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color.white.opacity(0.35), lineWidth: 1)
                            )

                        Image(systemName: app.icon)
                            .font(.title3.bold())
                            .foregroundColor(.white)
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.28), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 14, y: 6)
    }
}

// MARK: - Boutons Matériels Latéraux + HUD Volume
struct HardwareSideControls: View {
    let volume: Float
    let showVolumeHUD: Bool
    let onVolumeUp: () -> Void
    let onVolumeDown: () -> Void
    let onPowerShort: () -> Void
    let onPowerLong: () -> Void

    var body: some View {
        HStack {
            VStack(spacing: 10) {
                Button(action: onVolumeUp) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 5, height: 42)
                }
                Button(action: onVolumeDown) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 5, height: 42)
                }
            }
            .padding(.leading, 2)

            if showVolumeHUD {
                VStack(spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .bottom) {
                            Capsule().fill(Color.white.opacity(0.2))
                            Capsule()
                                .fill(Color.white)
                                .frame(height: geo.size.height * CGFloat(volume))
                        }
                    }
                    .frame(width: 10, height: 110)

                    Image(systemName: volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.caption2)
                        .foregroundColor(.white)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 8)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.28), lineWidth: 1))
                .transition(.move(edge: .leading).combined(with: .opacity))
            }

            Spacer()

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white.opacity(0.42))
                .frame(width: 5, height: 64)
                .padding(.trailing, 2)
                .onTapGesture(perform: onPowerShort)
                .onLongPressGesture(minimumDuration: 0.45, perform: onPowerLong)
        }
        .offset(y: -80)
    }
}

// MARK: - Barre Gestuelle Inférieure
struct HomeGestureBar: View {
    let hasActiveApp: Bool
    let onHome: () -> Void
    let onPowerMenu: () -> Void

    var body: some View {
        HStack(spacing: 24) {
            Button(action: onPowerMenu) {
                Image(systemName: "power")
                    .font(.caption.bold())
                    .foregroundColor(.white)
                    .padding(8)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }

            Button(action: onHome) {
                Capsule()
                    .fill(Color.white.opacity(hasActiveApp ? 0.9 : 0.55))
                    .frame(width: 134, height: 5)
                    .padding(.vertical, 10)
            }

            Color.clear.frame(width: 28, height: 28)
        }
        .padding(.bottom, 2)
    }
}

// MARK: - Centre de Contrôle
struct FrostControlCenter: View {
    @Binding var selectedWallpaper: FrostWallpaper
    @Binding var wifiEnabled: Bool
    @Binding var bluetoothEnabled: Bool
    @Binding var airplaneMode: Bool
    @Binding var systemVolume: Float
    @Binding var brightnessLevel: Double
    let onClose: () -> Void
    let onLock: () -> Void
    let onPowerMenu: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(spacing: 16) {
                HStack {
                    Label("Centre de contrôle", systemImage: "snowflake")
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.white.opacity(0.8))
                    }
                }

                HStack(spacing: 10) {
                    FrostToggleTile(title: "Avion", icon: "airplane", isOn: $airplaneMode, color: .orange)
                    FrostToggleTile(title: "Wi-Fi", icon: "wifi", isOn: $wifiEnabled, color: .blue)
                    FrostToggleTile(title: "Bluetooth", icon: "wave.3.right", isOn: $bluetoothEnabled, color: .cyan)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label("Volume : \(Int(systemVolume * 100))%", systemImage: "speaker.wave.2.fill")
                        .font(.caption)
                    Slider(value: $systemVolume, in: 0...1)
                        .tint(.white)
                    HiddenSystemVolumeView()
                        .frame(height: 1)
                        .opacity(0.01)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label("Luminosité : \(Int(brightnessLevel * 100))%", systemImage: "sun.max.fill")
                        .font(.caption)
                    Slider(value: $brightnessLevel, in: 0.25...1.0)
                        .tint(.yellow)
                }

                HStack(spacing: 12) {
                    Button(action: onLock) {
                        Label("Verrouiller", systemImage: "lock.fill")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .background(Color.white.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    Button(action: onPowerMenu) {
                        Label("Éteindre", systemImage: "power")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .background(Color.red.opacity(0.35))
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(20)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.white.opacity(0.28), lineWidth: 1))
            .padding()
        }
    }
}

struct FrostToggleTile: View {
    let title: String
    let icon: String
    @Binding var isOn: Bool
    let color: Color

    var body: some View {
        Button {
            withAnimation(.spring()) { isOn.toggle() }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.caption2.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isOn ? color.opacity(0.65) : Color.white.opacity(0.12))
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }
}

struct HiddenSystemVolumeView: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: .zero)
        view.showsRouteButton = false
        return view
    }
    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}

// MARK: - Glisser pour éteindre
struct SlideToPowerOffOverlay: View {
    let onCancel: () -> Void
    let onConfirmPowerOff: () -> Void
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.75)
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Text("Anthartiqe OS")
                    .font(.title3.bold())
                    .foregroundColor(.white)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .frame(width: 270, height: 64)
                        .overlay(
                            Text("glisser pour éteindre")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.85))
                                .padding(.leading, 44)
                        )

                    Circle()
                        .fill(Color.red)
                        .frame(width: 54, height: 54)
                        .overlay(
                            Image(systemName: "power")
                                .font(.title3.bold())
                                .foregroundColor(.white)
                        )
                        .padding(.leading, 5)
                        .offset(x: dragOffset)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    dragOffset = min(206, max(0, value.translation.width))
                                }
                                .onEnded { _ in
                                    if dragOffset > 175 {
                                        onConfirmPowerOff()
                                    } else {
                                        withAnimation(.spring()) { dragOffset = 0 }
                                    }
                                }
                        )
                }

                Button(action: onCancel) {
                    VStack(spacing: 6) {
                        Image(systemName: "xmark")
                            .font(.title3)
                            .padding(16)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                        Text("Annuler")
                            .font(.caption)
                    }
                    .foregroundColor(.white)
                }
            }
        }
    }
}

// MARK: - Écran de Verrouillage
struct FrostLockScreen: View {
    let wallpaper: FrostWallpaper
    let onUnlock: () -> Void
    let onPowerMenu: () -> Void

    var body: some View {
        ZStack {
            AnimatedLivingWallpaper(wallpaper: wallpaper)

            VStack(spacing: 22) {
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundColor(.white)
                    .padding(.top, 30)

                Text(Date.now, format: .dateTime.hour().minute())
                    .font(.system(size: 74, weight: .thin))
                    .foregroundColor(.white)

                Text(Date.now, format: .dateTime.weekday(.wide).day().month())
                    .font(.headline)
                    .foregroundColor(.white.opacity(0.85))

                Spacer()

                Button(action: onUnlock) {
                    HStack {
                        Image(systemName: "faceid")
                        Text("Déverrouiller")
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                }
                .foregroundColor(.white)

                Button("Éteindre", action: onPowerMenu)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.75))
                    .padding(.bottom, 24)
            }
        }
    }
}

// MARK: - Écran Éteint
struct PoweredOffScreen: View {
    let onBoot: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "snowflake")
                    .font(.system(size: 46))
                    .foregroundColor(.cyan.opacity(0.5))
                Button("Allumer Anthartiqe OS") {
                    onBoot()
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
            }
        }
    }
}

// MARK: - Fenêtre d'Application Ouverte
struct OpenedAppWindow: View {
    let app: AnthartiqeAppItem
    @Binding var selectedWallpaper: FrostWallpaper
    @Binding var wifiEnabled: Bool
    @Binding var bluetoothEnabled: Bool
    @Binding var airplaneMode: Bool
    @Binding var systemVolume: Float
    @Binding var brightnessLevel: Double
    @Binding var installedPackages: [AnthartiqeAppItem]
    let onClose: () -> Void
    let onLock: () -> Void
    let onPowerMenu: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(app.name, systemImage: app.icon)
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.75))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)

            switch app.id {
            case "system":
                HomeDashboardView(
                    selectedWallpaper: $selectedWallpaper,
                    wifiEnabled: $wifiEnabled,
                    bluetoothEnabled: $bluetoothEnabled,
                    airplaneMode: $airplaneMode,
                    onPowerMenu: onPowerMenu,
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
            case "calc":
                FrostCalculatorView()
            case "apk":
                ApkSandboxLauncherView(installedPackages: $installedPackages)
            default:
                SimulatedPackageView(app: app)
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.white.opacity(0.24), lineWidth: 1))
        .padding(.horizontal, 10)
    }
}

// MARK: - App Calculatrice
struct FrostCalculatorView: View {
    @State private var display = "0"
    @State private var firstNumber: Double = 0
    @State private var currentOp: String? = nil
    @State private var resetNext = false

    let rows = [
        ["C", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "-"],
        ["1", "2", "3", "+"],
        ["0", ".", "="]
    ]

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            HStack {
                Spacer()
                Text(display)
                    .font(.system(size: 52, weight: .light))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(.horizontal)

            ForEach(rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { item in
                        Button {
                            tapKey(item)
                        } label: {
                            Text(item)
                                .font(.title2.bold())
                                .frame(maxWidth: item == "0" ? .infinity : .infinity, minHeight: 58)
                                .background(buttonColor(for: item))
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding()
    }

    func buttonColor(for key: String) -> Color {
        if ["÷", "×", "-", "+", "="].contains(key) { return .orange }
        if ["C", "±", "%"].contains(key) { return .white.opacity(0.25) }
        return .white.opacity(0.14)
    }

    func tapKey(_ key: String) {
        switch key {
        case "C":
            display = "0"
            firstNumber = 0
            currentOp = nil
        case "±":
            if let val = Double(display) { display = formatNumber(-val) }
        case "%":
            if let val = Double(display) { display = formatNumber(val / 100) }
        case "÷", "×", "-", "+":
            firstNumber = Double(display) ?? 0
            currentOp = key
            resetNext = true
        case "=":
            guard let op = currentOp, let second = Double(display) else { return }
            let res: Double
            switch op {
            case "+": res = firstNumber + second
            case "-": res = firstNumber - second
            case "×": res = firstNumber * second
            case "÷": res = second == 0 ? 0 : firstNumber / second
            default: res = second
            }
            display = formatNumber(res)
            currentOp = nil
            resetNext = true
        default:
            if resetNext || display == "0" {
                display = key == "." ? "0." : key
                resetNext = false
            } else if !(key == "." && display.contains(".")) {
                display += key
            }
        }
    }

    func formatNumber(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(value)
    }
}

// MARK: - 1. Écran Système & OTA
struct HomeDashboardView: View {
    let githubRepo = "giulianolackner5-png/IPA-TEST"

    @Binding var selectedWallpaper: FrostWallpaper
    @Binding var wifiEnabled: Bool
    @Binding var bluetoothEnabled: Bool
    @Binding var airplaneMode: Bool
    let onPowerMenu: () -> Void
    let onLock: () -> Void

    @State private var updateAvailable = false
    @State private var latestVersion = ""
    @State private var releaseNotes = ""
    @State private var downloadURL = ""
    @State private var statusMessage = "Prêt"

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Image(systemName: "snowflake")
                        .font(.system(size: 42))
                        .foregroundColor(.cyan)
                    Text("Anthartiqe OS v\(currentVersion)")
                        .font(.title3.bold())
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Apparence & Fond d'écran")
                        .font(.headline)
                    Picker("Thème", selection: $selectedWallpaper) {
                        ForEach(FrostWallpaper.allCases) { wp in
                            Text(wp.rawValue).tag(wp)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding()
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Connectivité & Alimentation")
                        .font(.headline)
                    Toggle("Mode Avion", isOn: $airplaneMode)
                    Toggle("Wi-Fi", isOn: $wifiEnabled)
                    Toggle("Bluetooth", isOn: $bluetoothEnabled)

                    HStack(spacing: 10) {
                        Button("Verrouiller", action: onLock)
                            .buttonStyle(.bordered)
                            .frame(maxWidth: .infinity)
                        Button("Éteindre", role: .destructive, action: onPowerMenu)
                            .buttonStyle(.borderedProminent)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Mise à jour OTA")
                        .font(.headline)
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundColor(.cyan)

                    Button(action: checkForUpdates) {
                        Label("Vérifier les mises à jour GitHub", systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.cyan.opacity(0.28))
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .padding()
        }
        .alert("Mise à jour v\(latestVersion)", isPresented: $updateAvailable) {
            Button("Télécharger") {
                if let url = URL(string: downloadURL) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Plus tard", role: .cancel) {}
        } message: {
            Text(releaseNotes.isEmpty ? "Nouvelle version disponible." : releaseNotes)
        }
    }

    func checkForUpdates() {
        statusMessage = "Connexion à GitHub..."
        guard let url = URL(string: "https://api.github.com/repos/\(githubRepo)/releases/latest") else { return }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    statusMessage = "Erreur : \(error.localizedDescription)"
                    return
                }
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode),
                      let data = data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tagName = json["tag_name"] as? String else {
                    statusMessage = "Aucune release en ligne."
                    return
                }

                let cleanTag = tagName.replacingOccurrences(of: "v", with: "")
                if cleanTag.compare(currentVersion, options: .numeric) == .orderedDescending {
                    latestVersion = cleanTag
                    releaseNotes = json["body"] as? String ?? ""
                    if let assets = json["assets"] as? [[String: Any]],
                       let firstAsset = assets.first(where: { ($0["name"] as? String)?.hasSuffix(".ipa") == true }),
                       let assetURL = firstAsset["browser_download_url"] as? String {
                        downloadURL = assetURL
                    } else {
                        downloadURL = json["html_url"] as? String ?? ""
                    }
                    statusMessage = "Version v\(cleanTag) disponible !"
                    updateAvailable = true
                } else {
                    statusMessage = "À jour (v\(currentVersion))."
                }
            }
        }.resume()
    }
}

// MARK: - 2. Navigateur
struct WebBrowserView: View {
    @State private var urlString = "https://www.google.com"
    @State private var currentURL = URL(string: "https://www.google.com")!

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                TextField("Rechercher ou URL", text: $urlString)
                    .textFieldStyle(.roundedBorder)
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

// MARK: - 3. Notes
struct NotesToolView: View {
    @AppStorage("anthartiqe_notes") private var savedNotes: String = ""

    var body: some View {
        VStack {
            TextEditor(text: $savedNotes)
                .scrollContentBackground(.hidden)
                .padding(12)
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding()

            HStack {
                Spacer()
                Button("Tout effacer", role: .destructive) {
                    savedNotes = ""
                }
                .padding(.horizontal)
                .padding(.bottom, 10)
            }
        }
    }
}

// MARK: - 4. Terminal
struct TerminalView: View {
    let wifiEnabled: Bool
    let bluetoothEnabled: Bool
    let airplaneMode: Bool
    let systemVolume: Float

    @AppStorage("anthartiqe_notes") private var savedNotes: String = ""
    @State private var commandInput: String = ""
    @State private var logs: [String] = [
        "Anthartiqe Frost Shell v2.1",
        "Tape 'help' pour afficher les commandes."
    ]

    var body: some View {
        VStack(spacing: 10) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(logs.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(.footnote, design: .monospaced))
                            .foregroundColor(line.hasPrefix(">") ? .cyan : .green)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }
            .background(Color.black.opacity(0.6))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            HStack {
                Text("$")
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.cyan)
                TextField("Commande...", text: $commandInput)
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
            logs.append("help, ver, sysinfo, state, echo <txt>, notes, clear")
        case "ver":
            let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
            logs.append("Anthartiqe OS v\(ver)")
        case "sysinfo":
            logs.append("iOS \(UIDevice.current.systemVersion) | \(UIDevice.current.model)")
        case "state":
            logs.append("Avion: \(airplaneMode) | Wi-Fi: \(wifiEnabled) | BT: \(bluetoothEnabled) | Vol: \(Int(systemVolume * 100))%")
        case "echo":
            logs.append(arg)
        case "notes":
            logs.append(savedNotes.isEmpty ? "(Vide)" : savedNotes)
        case "clear":
            logs.removeAll()
        default:
            logs.append("Inconnu : \(cmd)")
        }
    }
}

// MARK: - 5. Sandbox APK
struct ApkSandboxLauncherView: View {
    @Binding var installedPackages: [AnthartiqeAppItem]
    @State private var showFilePicker = false
    @State private var statusText = "Importez un fichier .apk pour analyser son paquet ou créez une mini-app simulée sur l'accueil."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(statusText)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.85))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Button {
                    showFilePicker = true
                } label: {
                    Label("Importer un fichier .apk", systemImage: "doc.badge.plus")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange.opacity(0.35))
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                Button {
                    let num = installedPackages.count + 1
                    installedPackages.append(
                        AnthartiqeAppItem(
                            id: "sim_\(UUID().uuidString)",
                            name: "App #\(num)",
                            subtitle: "Module simulé",
                            icon: "sparkles",
                            gradient: [.pink, .purple],
                            packageType: "sim.apk"
                        )
                    )
                    statusText = "Module 'App #\(num)' ajouté à l'écran d'accueil."
                } label: {
                    Label("Ajouter une app simulée", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.cyan.opacity(0.35))
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding()
        }
        .fileImporter(isPresented: $showFilePicker, allowedContentTypes: [.data]) { result in
            if case .success(let url) = result {
                let name = String(url.deletingPathExtension().lastPathComponent.prefix(14))
                installedPackages.append(
                    AnthartiqeAppItem(
                        id: "apk_\(UUID().uuidString)",
                        name: name,
                        subtitle: "Paquet APK simulé",
                        icon: "shippingbox.fill",
                        gradient: [.orange, .pink],
                        packageType: "sandbox.apk"
                    )
                )
                statusText = "Paquet '\(url.lastPathComponent)' monté dans le bac à sable."
            }
        }
    }
}

struct SimulatedPackageView: View {
    let app: AnthartiqeAppItem
    @State private var pulses = 0

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: app.icon)
                .font(.system(size: 54))
                .foregroundColor(.white)
            Text(app.name)
                .font(.title2.bold())
            Text("Instance isolée Anthartiqe Sandbox")
                .font(.caption)
                .foregroundColor(.white.opacity(0.75))
            Button("Action (\(pulses))") {
                pulses += 1
            }
            .buttonStyle(.borderedProminent)
            .tint(.cyan)
            Spacer()
        }
        .padding()
    }
}
