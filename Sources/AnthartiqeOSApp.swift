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

// MARK: - Modèle d'Application
struct AnthartiqeAppItem: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    let icon: String
    let accent: Color
    let packageType: String
}

// MARK: - Expérience Complète Anthartiqe OS
struct AnthartiqePhoneExperience: View {
    @State private var isLocked = false
    @State private var isPoweredOff = false
    @State private var showPowerMenu = false
    @State private var showControlCenter = false
    @State private var activeApp: AnthartiqeAppItem? = nil

    @State private var systemVolume: Float = 0.55
    @State private var showVolumeHUD = false
    @State private var volumeHUDTask: Task<Void, Never>? = nil

    @State private var brightnessLevel: Double = 0.92
    @State private var wifiEnabled = true
    @State private var bluetoothEnabled = true
    @State private var airplaneMode = false

    @State private var installedPackages: [AnthartiqeAppItem] = [
        AnthartiqeAppItem(id: "system", name: "Noyau & OTA", subtitle: "Diagnostic & Mises à jour", icon: "snowflake", accent: .cyan, packageType: "core.aos"),
        AnthartiqeAppItem(id: "browser", name: "Safari Frost", subtitle: "Navigation Web", icon: "safari.fill", accent: .blue, packageType: "net.aos"),
        AnthartiqeAppItem(id: "notes", name: "Mémo Glace", subtitle: "Notes instantanées", icon: "note.text", accent: .mint, packageType: "doc.aos"),
        AnthartiqeAppItem(id: "terminal", name: "Console", subtitle: "Shell système", icon: "terminal.fill", accent: .green, packageType: "sys.aos"),
        AnthartiqeAppItem(id: "apk", name: "Sandbox APK", subtitle: "Inspecteur & Lanceur", icon: "shippingbox.fill", accent: .orange, packageType: "sandbox.apk")
    ]

    var body: some View {
        ZStack {
            // Fond Polaire Animé
            GlacialAuroraBackground()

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
                        wifiEnabled: wifiEnabled,
                        airplaneMode: airplaneMode,
                        isExpanded: $showControlCenter
                    )
                    .padding(.top, 6)
                    .padding(.bottom, 8)

                    // Zone Principale
                    if let app = activeApp {
                        OpenedAppWindow(
                            app: app,
                            wifiEnabled: $wifiEnabled,
                            bluetoothEnabled: $bluetoothEnabled,
                            airplaneMode: $airplaneMode,
                            systemVolume: $systemVolume,
                            brightnessLevel: $brightnessLevel,
                            installedPackages: $installedPackages,
                            onClose: {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                    activeApp = nil
                                }
                            },
                            onLock: lockPhone,
                            onPowerMenu: {
                                withAnimation(.spring()) { showPowerMenu = true }
                            }
                        )
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.92).combined(with: .opacity),
                            removal: .scale(scale: 0.94).combined(with: .opacity)
                        ))
                    } else {
                        SpatialHomeScreen(
                            apps: installedPackages,
                            wifiEnabled: wifiEnabled,
                            bluetoothEnabled: bluetoothEnabled,
                            airplaneMode: airplaneMode,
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

                    // Barre d'accueil gestuelle (Home Indicator)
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

                // Boutons physiques simulés sur les tranches + HUD Volume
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

                // Centre de contrôle Glassmorphism
                if showControlCenter {
                    FrostControlCenter(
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

                // Menu d'extinction façon iPhone ("Glisser pour éteindre")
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

// MARK: - Fond Aurore Polaire
struct GlacialAuroraBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.05, blue: 0.10),
                    Color(red: 0.04, green: 0.14, blue: 0.24),
                    Color(red: 0.02, green: 0.07, blue: 0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color.cyan.opacity(0.22))
                .frame(width: 280, height: 280)
                .blur(radius: 75)
                .offset(x: -110, y: -230)

            Circle()
                .fill(Color.blue.opacity(0.24))
                .frame(width: 300, height: 300)
                .blur(radius: 85)
                .offset(x: 130, y: 210)
        }
    }
}

// MARK: - Dynamic Island Interactive
struct DynamicIslandBar: View {
    let activeApp: AnthartiqeAppItem?
    let wifiEnabled: Bool
    let airplaneMode: Bool
    @Binding var isExpanded: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(Date.now, format: .dateTime.hour().minute())
                .font(.caption.bold())
                .foregroundColor(.white.opacity(0.9))
                .frame(width: 48, alignment: .leading)

            Spacer()

            // Pilule centrale Dynamic Island
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: activeApp?.icon ?? "snowflake")
                        .font(.caption.bold())
                        .foregroundColor(activeApp?.accent ?? .cyan)

                    Text(activeApp?.name ?? "Anthartiqe")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Circle()
                        .fill(Color.cyan)
                        .frame(width: 6, height: 6)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Color.black.opacity(0.88))
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )
                .shadow(color: .cyan.opacity(0.25), radius: 8, y: 2)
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
            .font(.caption2)
            .foregroundColor(.cyan)
            .frame(width: 48, alignment: .trailing)
        }
        .padding(.horizontal, 18)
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
        ZStack {
            // Gauche : Boutons Volume + / -
            HStack {
                VStack(spacing: 10) {
                    Button(action: onVolumeUp) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 5, height: 42)
                    }
                    .accessibilityLabel("Volume haut")

                    Button(action: onVolumeDown) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 5, height: 42)
                    }
                    .accessibilityLabel("Volume bas")
                }
                .padding(.leading, 2)

                if showVolumeHUD {
                    VStack(spacing: 6) {
                        GeometryReader { geo in
                            ZStack(alignment: .bottom) {
                                Capsule()
                                    .fill(Color.white.opacity(0.15))
                                Capsule()
                                    .fill(Color.cyan)
                                    .frame(height: geo.size.height * CGFloat(volume))
                            }
                        }
                        .frame(width: 10, height: 110)

                        Image(systemName: volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.caption2)
                            .foregroundColor(.cyan)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 8)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
                    .transition(.move(edge: .leading).combined(with: .opacity))
                }

                Spacer()

                // Droite : Bouton Power (appui court = veille, appui long = éteindre)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.cyan.opacity(0.38))
                    .frame(width: 5, height: 64)
                    .padding(.trailing, 2)
                    .onTapGesture(perform: onPowerShort)
                    .onLongPressGesture(minimumDuration: 0.45, perform: onPowerLong)
                    .accessibilityLabel("Bouton marche arrêt")
            }
            .offset(y: -70)
        }
    }
}

// MARK: - Écran d'accueil Spatial Glassmorphism
struct SpatialHomeScreen: View {
    let apps: [AnthartiqeAppItem]
    let wifiEnabled: Bool
    let bluetoothEnabled: Bool
    let airplaneMode: Bool
    let onOpenApp: (AnthartiqeAppItem) -> Void
    let onOpenControlCenter: () -> Void

    @State private var batteryLevel: Float = -1.0

    let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var batteryText: String {
        batteryLevel < 0 ? "100%" : "\(Int(batteryLevel * 100))%"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                // Carte Hero En-tête
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ANTHARTIQE OS")
                            .font(.caption2.bold())
                            .tracking(2)
                            .foregroundColor(.cyan)
                        Text("Bonjour, Giuliano")
                            .font(.title2.bold())
                        Text("Système prêt • iOS \(UIDevice.current.systemVersion)")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.65))
                    }
                    Spacer()
                    Button(action: onOpenControlCenter) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.title3)
                            .foregroundColor(.cyan)
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.2), lineWidth: 1))
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.16), lineWidth: 1))

                // Widgets compacts (Batterie + État Réseau)
                HStack(spacing: 12) {
                    GlassStatPill(title: "Batterie", value: batteryText, icon: "bolt.fill", color: .green)
                    GlassStatPill(
                        title: "Réseau",
                        value: airplaneMode ? "Avion" : (wifiEnabled ? "Wi-Fi Actif" : "Hors ligne"),
                        icon: airplaneMode ? "airplane" : "wifi",
                        color: .cyan
                    )
                }

                // Grille de cartes d'applications flottantes
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(apps) { app in
                        Button {
                            onOpenApp(app)
                        } label: {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    ZStack {
                                        Circle()
                                            .fill(app.accent.opacity(0.22))
                                            .frame(width: 42, height: 42)
                                        Image(systemName: app.icon)
                                            .font(.headline)
                                            .foregroundColor(app.accent)
                                    }
                                    Spacer()
                                    Image(systemName: "arrow.up.right")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.45))
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(app.name)
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                    Text(app.subtitle)
                                        .font(.caption2)
                                        .foregroundColor(.white.opacity(0.6))
                                        .lineLimit(1)
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22)
                                    .stroke(
                                        LinearGradient(
                                            colors: [app.accent.opacity(0.45), .white.opacity(0.08)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 16)
        }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            batteryLevel = UIDevice.current.batteryLevel
        }
    }
}

struct GlassStatPill: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.subheadline)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.55))
                Text(value)
                    .font(.caption.bold())
                    .foregroundColor(.white)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.14), lineWidth: 1))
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
                    .foregroundColor(.red.opacity(0.85))
                    .padding(8)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }

            Button(action: onHome) {
                Capsule()
                    .fill(hasActiveApp ? Color.cyan : Color.white.opacity(0.45))
                    .frame(width: 130, height: 5)
                    .padding(.vertical, 10)
            }

            Color.clear
                .frame(width: 28, height: 28)
        }
        .padding(.bottom, 4)
    }
}

// MARK: - Centre de Contrôle Glassmorphism
struct FrostControlCenter: View {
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
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(spacing: 16) {
                HStack {
                    Label("Centre de contrôle", systemImage: "snowflake")
                        .font(.headline)
                        .foregroundColor(.cyan)
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.white.opacity(0.7))
                    }
                }

                HStack(spacing: 10) {
                    FrostToggleTile(title: "Avion", icon: "airplane", isOn: $airplaneMode, color: .orange)
                    FrostToggleTile(title: "Wi-Fi", icon: "wifi", isOn: $wifiEnabled, color: .cyan)
                    FrostToggleTile(title: "Bluetooth", icon: "wave.3.right", isOn: $bluetoothEnabled, color: .blue)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label("Volume : \(Int(systemVolume * 100))%", systemImage: "speaker.wave.2.fill")
                        .font(.caption)
                    Slider(value: $systemVolume, in: 0...1)
                        .tint(.cyan)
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
                    .background(Color.white.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    Button(action: onPowerMenu) {
                        Label("Éteindre", systemImage: "power")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .background(Color.red.opacity(0.28))
                    .foregroundColor(.red)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(20)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.white.opacity(0.2), lineWidth: 1))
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
            .background(isOn ? color.opacity(0.28) : Color.white.opacity(0.06))
            .foregroundColor(isOn ? color : .white.opacity(0.5))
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

// MARK: - Écran "Glisser pour éteindre" façon iPhone
struct SlideToPowerOffOverlay: View {
    let onCancel: () -> Void
    let onConfirmPowerOff: () -> Void
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.86)
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Text("Anthartiqe OS")
                    .font(.title3.bold())
                    .foregroundColor(.white.opacity(0.8))

                // Rail glisser pour éteindre
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .frame(width: 270, height: 64)
                        .overlay(
                            Text("glisser pour éteindre")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.75))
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
                                        withAnimation(.spring()) {
                                            dragOffset = 0
                                        }
                                    }
                                }
                        )
                }

                Button(action: onCancel) {
                    VStack(spacing: 6) {
                        Image(systemName: "xmark")
                            .font(.title3)
                            .padding(16)
                            .background(Color.white.opacity(0.15))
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

// MARK: - Écran de Verrouillage Frost
struct FrostLockScreen: View {
    let onUnlock: () -> Void
    let onPowerMenu: () -> Void

    var body: some View {
        ZStack {
            GlacialAuroraBackground()

            VStack(spacing: 24) {
                Image(systemName: "lock.fill")
                    .font(.title2)
                    .foregroundColor(.cyan)
                    .padding(.top, 30)

                Text(Date.now, format: .dateTime.hour().minute())
                    .font(.system(size: 68, weight: .ultraLight))
                    .foregroundColor(.white)

                Text(Date.now, format: .dateTime.weekday(.wide).day().month())
                    .font(.subheadline)
                    .foregroundColor(.cyan)

                Spacer()

                Button(action: onUnlock) {
                    HStack {
                        Image(systemName: "faceid")
                        Text("Déverrouiller Anthartiqe OS")
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.cyan.opacity(0.5), lineWidth: 1))
                }
                .foregroundColor(.white)

                Button("Options d'alimentation", action: onPowerMenu)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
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
                    .font(.system(size: 42))
                    .foregroundColor(.white.opacity(0.25))
                Button("Maintenir pour allumer") {
                    onBoot()
                }
                .buttonStyle(.bordered)
                .tint(.cyan)
            }
        }
    }
}

// MARK: - Fenêtre d'Application Ouverte
struct OpenedAppWindow: View {
    let app: AnthartiqeAppItem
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
                    .foregroundColor(app.accent)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)

            switch app.id {
            case "system":
                HomeDashboardView(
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
            case "apk":
                ApkSandboxLauncherView(installedPackages: $installedPackages)
            default:
                SimulatedPackageView(app: app)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.14), lineWidth: 1))
        .padding(.horizontal, 10)
    }
}

// MARK: - 1. Écran Système & OTA
struct HomeDashboardView: View {
    let githubRepo = "giulianolackner5-png/IPA-TEST"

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
                            .background(Color.cyan.opacity(0.22))
                            .foregroundColor(.cyan)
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
                .background(Color.white.opacity(0.06))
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
        "Anthartiqe Frost Shell v2.0",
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
            .background(Color.black.opacity(0.75))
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
                    .foregroundColor(.white.opacity(0.75))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Button {
                    showFilePicker = true
                } label: {
                    Label("Importer un fichier .apk", systemImage: "doc.badge.plus")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange.opacity(0.25))
                        .foregroundColor(.orange)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                Button {
                    let num = installedPackages.count + 1
                    installedPackages.append(
                        AnthartiqeAppItem(
                            id: "sim_\(UUID().uuidString)",
                            name: "App Frost #\(num)",
                            subtitle: "Module simulé",
                            icon: "sparkles",
                            accent: .purple,
                            packageType: "sim.apk"
                        )
                    )
                    statusText = "Module 'App Frost #\(num)' ajouté à l'écran d'accueil."
                } label: {
                    Label("Ajouter une app simulée", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.cyan.opacity(0.25))
                        .foregroundColor(.cyan)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
            .padding()
        }
        .fileImporter(isPresented: $showFilePicker, allowedContentTypes: [.data]) { result in
            if case .success(let url) = result {
                let name = String(url.deletingPathExtension().lastPathComponent.prefix(16))
                installedPackages.append(
                    AnthartiqeAppItem(
                        id: "apk_\(UUID().uuidString)",
                        name: name,
                        subtitle: "Paquet APK simulé",
                        icon: "shippingbox.fill",
                        accent: .orange,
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
                .foregroundColor(app.accent)
            Text(app.name)
                .font(.title2.bold())
            Text("Instance isolée Anthartiqe Sandbox")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
            Button("Action (\(pulses))") {
                pulses += 1
            }
            .buttonStyle(.borderedProminent)
            .tint(app.accent)
            Spacer()
        }
        .padding()
    }
}
