import Foundation

/// Represents a single note in the Obsidian vault
struct Note: Identifiable, Hashable {
    let id: UUID
    let title: String
    let filePath: URL
    let content: String
    let createdDate: Date
    let modifiedDate: Date

    // Parsed metadata
    var tags: Set<String>
    var frontmatterTags: Set<String>
    var outgoingLinks: Set<String> // Note titles this note links to
    var incomingLinks: Set<String> // Note titles that link to this note

    // Visual properties
    var color: NoteColor
    var size: CGFloat // Based on connection count

    // Computed properties
    var totalConnections: Int {
        outgoingLinks.count + incomingLinks.count
    }

    var allTags: Set<String> {
        tags.union(frontmatterTags)
    }

    var folder: String {
        let pathComponents = filePath.pathComponents
        guard pathComponents.count > 1 else { return "/" }
        return pathComponents[pathComponents.count - 2]
    }

    init(
        id: UUID = UUID(),
        title: String,
        filePath: URL,
        content: String,
        createdDate: Date,
        modifiedDate: Date,
        tags: Set<String> = [],
        frontmatterTags: Set<String> = [],
        outgoingLinks: Set<String> = [],
        incomingLinks: Set<String> = []
    ) {
        self.id = id
        self.title = title
        self.filePath = filePath
        self.content = content
        self.createdDate = createdDate
        self.modifiedDate = modifiedDate
        self.tags = tags
        self.frontmatterTags = frontmatterTags
        self.outgoingLinks = outgoingLinks
        self.incomingLinks = incomingLinks

        // Default color based on folder
        self.color = NoteColor.defaultColor
        self.size = 10.0
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Note, rhs: Note) -> Bool {
        lhs.id == rhs.id
    }
}

/// Color coding for notes
struct NoteColor: Hashable {
    let hue: Double
    let saturation: Double
    let brightness: Double

    static let defaultColor = NoteColor(hue: 0.6, saturation: 0.8, brightness: 0.9)

    static func fromFolder(_ folder: String) -> NoteColor {
        // Simple hash-based color assignment
        let hash = abs(folder.hashValue)
        let hue = Double(hash % 360) / 360.0
        return NoteColor(hue: hue, saturation: 0.7, brightness: 0.85)
    }

    static func fromTag(_ tag: String) -> NoteColor {
        let hash = abs(tag.hashValue)
        let hue = Double(hash % 360) / 360.0
        return NoteColor(hue: hue, saturation: 0.8, brightness: 0.9)
    }
}
