import Foundation

/// Represents an Obsidian vault with all its notes and connections
class Vault: ObservableObject {
    @Published var notes: [Note] = []
    @Published var links: [Link] = []
    @Published var isLoading: Bool = false
    @Published var error: VaultError?

    let vaultPath: URL
    private var notesByTitle: [String: Note] = [:]
    private var notesById: [UUID: Note] = [:]

    init(vaultPath: URL) {
        self.vaultPath = vaultPath
    }

    /// Update the internal lookup dictionaries
    func rebuildIndexes() {
        notesByTitle = Dictionary(uniqueKeysWithValues: notes.map { ($0.title, $0) })
        notesById = Dictionary(uniqueKeysWithValues: notes.map { ($0.id, $0) })
    }

    /// Find a note by its title
    func note(withTitle title: String) -> Note? {
        notesByTitle[title]
    }

    /// Find a note by its ID
    func note(withId id: UUID) -> Note? {
        notesById[id]
    }

    /// Get all tags in the vault
    var allTags: Set<String> {
        Set(notes.flatMap { $0.allTags })
    }

    /// Get all folders in the vault
    var allFolders: Set<String> {
        Set(notes.map { $0.folder })
    }

    /// Calculate incoming links for all notes
    func calculateIncomingLinks() {
        // Reset incoming links
        for i in 0..<notes.count {
            notes[i].incomingLinks.removeAll()
        }

        // Build incoming links from outgoing links
        for note in notes {
            for linkedTitle in note.outgoingLinks {
                if let targetIndex = notes.firstIndex(where: { $0.title == linkedTitle }) {
                    notes[targetIndex].incomingLinks.insert(note.title)
                }
            }
        }
    }

    /// Build Link objects from note connections
    func buildLinks() {
        links.removeAll()

        for note in notes {
            for linkedTitle in note.outgoingLinks {
                if let targetNote = note(withTitle: linkedTitle) {
                    let link = Link(
                        sourceNoteId: note.id,
                        targetNoteId: targetNote.id
                    )
                    links.append(link)
                }
            }
        }
    }

    /// Update note sizes based on connection count
    func calculateNoteSizes() {
        guard !notes.isEmpty else { return }

        let maxConnections = notes.map { $0.totalConnections }.max() ?? 1

        for i in 0..<notes.count {
            let connectionCount = notes[i].totalConnections
            // Size range from 8 to 32 points
            let normalizedSize = Double(connectionCount) / Double(maxConnections)
            notes[i].size = 8.0 + (normalizedSize * 24.0)
        }
    }
}

enum VaultError: LocalizedError {
    case invalidPath
    case accessDenied
    case parsingError(String)

    var errorDescription: String? {
        switch self {
        case .invalidPath:
            return "Invalid vault path"
        case .accessDenied:
            return "Access denied to vault folder"
        case .parsingError(let message):
            return "Parsing error: \(message)"
        }
    }
}
