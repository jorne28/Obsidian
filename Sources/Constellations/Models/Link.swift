import Foundation

/// Represents a connection between two notes
struct Link: Identifiable, Hashable {
    let id: UUID
    let sourceNoteId: UUID
    let targetNoteId: UUID
    let strength: Double // For visual representation (0.0 to 1.0)

    init(
        id: UUID = UUID(),
        sourceNoteId: UUID,
        targetNoteId: UUID,
        strength: Double = 1.0
    ) {
        self.id = id
        self.sourceNoteId = sourceNoteId
        self.targetNoteId = targetNoteId
        self.strength = min(max(strength, 0.0), 1.0)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Link, rhs: Link) -> Bool {
        lhs.id == rhs.id
    }
}
