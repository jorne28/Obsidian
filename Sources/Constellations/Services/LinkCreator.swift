import Foundation

/// Service for creating links between notes
class LinkCreator {
    /// Create a bidirectional link between two notes
    static func createLink(from sourceNote: Note, to targetNote: Note) async throws {
        try VaultParser.createBidirectionalLink(
            from: sourceNote.filePath,
            to: targetNote.filePath
        )
    }

    /// Create a link with a custom connection note
    static func createLinkWithNote(
        from sourceNote: Note,
        to targetNote: Note,
        connectionIdea: String,
        vault: Vault
    ) async throws {
        // Create bidirectional link
        try await createLink(from: sourceNote, to: targetNote)

        // Optionally create a connection note
        if !connectionIdea.isEmpty {
            let connectionNoteContent = """
            # Connection: \(sourceNote.title) ↔ \(targetNote.title)

            \(connectionIdea)

            ## Related Notes
            - [[\(sourceNote.title)]]
            - [[\(targetNote.title)]]

            ---
            *Created via Collision Mode on \(Date().formatted())*
            """

            let fileName = "Connection - \(sourceNote.title) & \(targetNote.title).md"
            let filePath = vault.vaultPath.appendingPathComponent(fileName)

            try connectionNoteContent.write(to: filePath, atomically: true, encoding: .utf8)
        }
    }
}
