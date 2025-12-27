import SwiftUI

/// Collision Mode - Gamified connection discovery
struct CollisionModeView: View {
    @ObservedObject var vault: Vault
    @StateObject private var collisionState = CollisionState()
    let onDismiss: () -> Void
    let onCreate: (UUID, UUID) -> Void

    var body: some View {
        ZStack {
            // Dark background
            Color.black.opacity(0.9)
                .ignoresSafeArea()

            VStack(spacing: 30) {
                // Title
                Text("Collision Mode")
                    .font(.largeTitle)
                    .fontWeight(.light)

                Text("Find a connection between these ideas")
                    .font(.title3)
                    .foregroundColor(.secondary)

                if let collision = collisionState.currentCollision {
                    HStack(spacing: 40) {
                        // Left note
                        CollisionNoteCard(
                            note: collision.noteA,
                            highlight: collision.highlightA
                        )

                        // Connection visualization
                        VStack {
                            Image(systemName: "arrow.left.and.right")
                                .font(.system(size: 40))
                                .foregroundColor(.blue)

                            Text("vs")
                                .font(.title)
                                .foregroundColor(.secondary)
                        }

                        // Right note
                        CollisionNoteCard(
                            note: collision.noteB,
                            highlight: collision.highlightB
                        )
                    }
                    .padding(.horizontal)

                    // Connection input
                    VStack(spacing: 16) {
                        TextField("What connects these ideas?", text: $collisionState.connectionIdea)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 600)

                        HStack(spacing: 16) {
                            Button("Skip") {
                                collisionState.generateCollision(from: vault)
                            }
                            .buttonStyle(.bordered)

                            Button("Connect") {
                                if collisionState.createConnection() {
                                    onCreate(collision.noteA.id, collision.noteB.id)
                                    collisionState.generateCollision(from: vault)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(collisionState.connectionIdea.isEmpty)
                        }
                    }

                    // Stats
                    HStack(spacing: 40) {
                        StatBadge(
                            label: "Connections Made",
                            value: "\(collisionState.connectionsCreated)"
                        )

                        StatBadge(
                            label: "Collisions Explored",
                            value: "\(collisionState.collisionsExplored)"
                        )
                    }
                    .padding(.top)
                } else {
                    ProgressView()
                }

                Button("Exit Collision Mode") {
                    onDismiss()
                }
                .buttonStyle(.borderless)
                .padding(.top)
            }
            .padding()
        }
        .onAppear {
            collisionState.generateCollision(from: vault)
        }
    }
}

/// State management for collision mode
class CollisionState: ObservableObject {
    @Published var currentCollision: NoteCollision?
    @Published var connectionIdea: String = ""
    @Published var connectionsCreated: Int = 0
    @Published var collisionsExplored: Int = 0

    func generateCollision(from vault: Vault) {
        connectionIdea = ""
        collisionsExplored += 1

        // Find two unconnected notes
        let notes = vault.notes
        guard notes.count >= 2 else { return }

        var attempts = 0
        while attempts < 100 {
            let noteA = notes.randomElement()!
            let noteB = notes.randomElement()!

            // Make sure they're different and not connected
            guard noteA.id != noteB.id,
                  !noteA.outgoingLinks.contains(noteB.title),
                  !noteB.outgoingLinks.contains(noteA.title) else {
                attempts += 1
                continue
            }

            // Extract interesting snippets
            let highlightA = extractHighlight(from: noteA)
            let highlightB = extractHighlight(from: noteB)

            currentCollision = NoteCollision(
                noteA: noteA,
                noteB: noteB,
                highlightA: highlightA,
                highlightB: highlightB
            )
            return
        }

        // If we can't find unconnected notes, pick any two
        if let noteA = notes.randomElement(), let noteB = notes.randomElement() {
            let highlightA = extractHighlight(from: noteA)
            let highlightB = extractHighlight(from: noteB)

            currentCollision = NoteCollision(
                noteA: noteA,
                noteB: noteB,
                highlightA: highlightA,
                highlightB: highlightB
            )
        }
    }

    func extractHighlight(from note: Note) -> String {
        // Extract a meaningful snippet from the note
        let content = note.content
        let lines = content.components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .filter { !$0.hasPrefix("#") } // Skip headers
            .filter { !$0.hasPrefix("---") } // Skip frontmatter

        // Get first few sentences
        let preview = lines.prefix(3).joined(separator: " ")
        let maxLength = 200
        if preview.count > maxLength {
            let index = preview.index(preview.startIndex, offsetBy: maxLength)
            return String(preview[..<index]) + "..."
        }
        return preview
    }

    func createConnection() -> Bool {
        guard !connectionIdea.isEmpty else { return false }
        connectionsCreated += 1
        return true
    }
}

struct NoteCollision {
    let noteA: Note
    let noteB: Note
    let highlightA: String
    let highlightB: String
}

/// Card showing a note in collision mode
struct CollisionNoteCard: View {
    let note: Note
    let highlight: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Title
            Text(note.title)
                .font(.title2)
                .fontWeight(.semibold)

            // Tags
            if !note.allTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(Array(note.allTags.prefix(5)), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.2))
                                .cornerRadius(8)
                        }
                    }
                }
            }

            Divider()

            // Highlight
            Text(highlight)
                .font(.body)
                .foregroundColor(.secondary)
                .lineLimit(6)

            Spacer()

            // Metadata
            HStack {
                Image(systemName: "link")
                Text("\(note.totalConnections) connections")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text(note.createdDate.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(width: 350, height: 400)
        .background(.ultraThinMaterial)
        .cornerRadius(16)
    }
}

/// Stat badge display
struct StatBadge: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.blue)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}
