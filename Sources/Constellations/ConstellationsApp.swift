import SwiftUI

@main
struct ConstellationsApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 800, minHeight: 600)
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Open Vault...") {
                    appState.selectVault()
                }
                .keyboardShortcut("o", modifiers: [.command])
            }

            CommandGroup(after: .sidebar) {
                Button("Shuffle Constellation") {
                    appState.shuffleRequested = true
                }
                .keyboardShortcut("r", modifiers: [.command])
            }
        }

        Settings {
            SettingsView()
                .environmentObject(appState)
        }
    }
}

/// Main app state
class AppState: ObservableObject {
    @Published var vault: Vault?
    @Published var isLoadingVault = false
    @Published var error: Error?
    @Published var shuffleRequested = false

    @AppStorage("vaultPath") var vaultPath: String = ""
    @AppStorage("colorScheme") var colorScheme: String = "folder"
    @AppStorage("soundEnabled") var soundEnabled: Bool = false
    @AppStorage("excludedFolders") var excludedFolders: String = ""

    init() {
        // Load vault from saved path if exists
        if !vaultPath.isEmpty {
            let url = URL(fileURLWithPath: vaultPath)
            loadVault(at: url)
        }
    }

    func selectVault() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Select your Obsidian vault folder"

        if panel.runModal() == .OK, let url = panel.url {
            vaultPath = url.path
            loadVault(at: url)
        }
    }

    func loadVault(at url: URL) {
        isLoadingVault = true
        error = nil

        Task {
            do {
                let loadedVault = try await VaultParser.parseVault(at: url)

                await MainActor.run {
                    self.vault = loadedVault
                    self.isLoadingVault = false
                }
            } catch {
                await MainActor.run {
                    self.error = error
                    self.isLoadingVault = false
                }
            }
        }
    }

    func reloadVault() {
        guard !vaultPath.isEmpty else { return }
        let url = URL(fileURLWithPath: vaultPath)
        loadVault(at: url)
    }
}

/// Main content view
struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack {
            if let vault = appState.vault {
                ConstellationView(vault: vault)
            } else if appState.isLoadingVault {
                ProgressView("Loading vault...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
            } else {
                WelcomeView()
            }

            // Error overlay
            if let error = appState.error {
                VStack {
                    Spacer()
                    ErrorBanner(error: error) {
                        appState.error = nil
                    }
                    .padding()
                }
            }
        }
    }
}

/// Welcome screen when no vault is loaded
struct WelcomeView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: "sparkles")
                .font(.system(size: 80))
                .foregroundStyle(.linearGradient(
                    colors: [.blue, .purple, .pink],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))

            Text("Constellations")
                .font(.system(size: 48, weight: .light))

            Text("A thinking playground for your Obsidian vault")
                .font(.title3)
                .foregroundColor(.secondary)

            Button(action: appState.selectVault) {
                Label("Open Vault", systemImage: "folder")
                    .font(.title3)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .foregroundColor(.white)
    }
}

/// Error banner
struct ErrorBanner: View {
    let error: Error
    let onDismiss: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.yellow)

            Text(error.localizedDescription)
                .font(.callout)

            Spacer()

            Button("Dismiss", action: onDismiss)
                .buttonStyle(.borderless)
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(12)
    }
}

/// Settings view
struct SettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Form {
            Section("Vault") {
                HStack {
                    Text("Path:")
                    Text(appState.vaultPath.isEmpty ? "No vault selected" : appState.vaultPath)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Spacer()

                    Button("Change...") {
                        appState.selectVault()
                    }
                }

                Button("Reload Vault") {
                    appState.reloadVault()
                }
            }

            Section("Appearance") {
                Picker("Color Scheme", selection: $appState.colorScheme) {
                    Text("By Folder").tag("folder")
                    Text("By Tag").tag("tag")
                    Text("By Date").tag("date")
                }

                Toggle("Sound Effects", isOn: $appState.soundEnabled)
            }

            Section("Advanced") {
                TextField("Excluded Folders (comma-separated)", text: $appState.excludedFolders)
            }
        }
        .padding()
        .frame(width: 450, height: 350)
    }
}
