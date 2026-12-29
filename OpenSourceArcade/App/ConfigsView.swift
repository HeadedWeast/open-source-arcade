import SwiftUI
import UniformTypeIdentifiers

/// The row in a game's settings that opens its configs.
struct ConfigsSection<Settings: GameSettings>: View {
    @Binding var settings: Settings

    var body: some View {
        Section {
            NavigationLink {
                ConfigsView(settings: $settings)
            } label: {
                Label("Configs", systemImage: "slider.horizontal.3")
            }
        } footer: {
            Text("Save all of these settings together, and share them with other players.")
        }
    }
}

/// Lists a game's configs: the one that comes with the app, then the player's own.
struct ConfigsView<Settings: GameSettings>: View {
    /// The game's current settings.
    @Binding var settings: Settings

    /// A config that the player is asked whether to use.
    private struct Question {
        let config: GameConfig<Settings>
        let isNew: Bool
    }

    private let weast = GameConfig<Settings>.weast
    @State private var saved = Self.load()
    @State private var question: Question?
    @State private var naming = false
    @State private var name = ""
    @State private var importing = false
    @State private var problem: String?

    var body: some View {
        Form {
            Section {
                row(weast)
                ForEach(saved) { config in row(config) }
                    .onDelete { rows in
                        saved.remove(atOffsets: rows)
                        store()
                    }
            } footer: {
                Text("Tap a config to use it, which can start a new game. Tap the share button to send it to someone. Swipe left on one of yours to delete it.")
            }
            Section {
                Button("Save Current Settings", systemImage: "plus") {
                    name = ""
                    naming = true
                }
                Button("Import a Config", systemImage: "square.and.arrow.down") { importing = true }
            } footer: {
                Text("Configs include everything in this game's settings except the theme. To import one, save its file to the Files app first.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Configs")
        .toolbarTitleDisplayMode(.inline)
        .alert("Name This Config", isPresented: $naming) {
            TextField("My Config", text: $name)
            Button("Save") { add(GameConfig(name: name, settings: settings)) }
            Button("Cancel", role: .cancel) {}
        }
        .alert(
            question.map { $0.isNew ? "Added “\($0.config.name)”" : "Use “\($0.config.name)”?" } ?? "",
            isPresented: Binding { question != nil } set: { if !$0 { question = nil } },
            presenting: question
        ) { question in
            if isUnsaved {
                Button("Save Mine, Then Use It") {
                    add(GameConfig(name: "My Settings", settings: settings))
                    settings = question.config.settings
                }
                Button("Replace Mine", role: .destructive) { settings = question.config.settings }
            } else {
                Button("Use It") { settings = question.config.settings }
            }
            Button("Not Now", role: .cancel) {}
        } message: { _ in
            if isUnsaved { Text("Your current settings aren't saved as a config, and this replaces them. It can also start a new game.") }
        }
        .alert(
            "Couldn't Import", isPresented: Binding { problem != nil } set: { if !$0 { problem = nil } },
            presenting: problem
        ) { _ in
        } message: { Text($0) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json], onCompletion: read)
    }

    private func row(_ config: GameConfig<Settings>) -> some View {
        HStack {
            Button {
                use(config)
            } label: {
                HStack {
                    Text(config.name).foregroundStyle(Color.primary)
                    Spacer()
                    if config.settings == settings {
                        Image(systemName: "checkmark").fontWeight(.semibold).accessibilityLabel("In use")
                    }
                }
                .contentShape(.rect)
            }
            ShareLink(item: ConfigFile(config), preview: SharePreview(config.name)) {
                Image(systemName: "square.and.arrow.up")
                    .frame(width: 44, height: 32)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Share \(config.name)")
        }
        .buttonStyle(.borderless)
    }

    // MARK: Actions

    private var isUnsaved: Bool {
        settings != Settings() && settings != weast.settings && !saved.contains { $0.settings == settings }
    }

    private func use(_ config: GameConfig<Settings>) {
        guard config.settings != settings else { return }
        if isUnsaved {
            question = Question(config: config, isNew: false)
        } else {
            settings = config.settings
        }
    }

    private func read(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let isAllowed = url.startAccessingSecurityScopedResource()
        defer { if isAllowed { url.stopAccessingSecurityScopedResource() } }
        do {
            let file = try FileHandle(forReadingFrom: url)
            defer { try? file.close() }
            // Never reads much more than a config could need, however big the file is.
            let data = try file.read(upToCount: GameConfig<Settings>.biggestFile + 1) ?? Data()
            let config = try GameConfig<Settings>(file: data)
            add(config)
            question = Question(config: config, isNew: true)
        } catch ConfigError.otherGame {
            problem = "That config is for a different game. Import it from that game's settings."
        } catch {
            problem = "That file isn't a config from Open Source Arcade."
        }
    }

    // MARK: Saving

    private static var key: String { "\(Settings.gameID)-configs" }

    private static func load() -> [GameConfig<Settings>] {
        UserDefaults.standard.data(forKey: key)
            .flatMap { try? JSONDecoder().decode([GameConfig<Settings>].self, from: $0) } ?? []
    }

    private func add(_ config: GameConfig<Settings>) {
        // Importing the same file twice shouldn't fill up the list.
        guard !saved.contains(where: { $0.name == config.name && $0.settings == config.settings }) else { return }
        saved.append(config)
        store()
    }

    private func store() {
        UserDefaults.standard.set(try? JSONEncoder().encode(saved), forKey: Self.key)
    }
}

/// A config as a file, for the share sheet.
private struct ConfigFile: Transferable {
    let data: Data
    let name: String

    init(_ config: GameConfig<some GameSettings>) {
        data = config.file
        name = config.fileName
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName { $0.name }
    }
}
