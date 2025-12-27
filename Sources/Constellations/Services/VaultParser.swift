import Foundation
import Yams

/// Service for parsing Obsidian vault files
class VaultParser {

    /// Parse an entire vault at the given path
    static func parseVault(at url: URL) async throws -> Vault {
        let vault = Vault(vaultPath: url)

        // Find all markdown files
        let markdownFiles = try findMarkdownFiles(in: url)

        // Parse each file
        var notes: [Note] = []
        for fileURL in markdownFiles {
            if let note = try? parseNote(at: fileURL) {
                notes.append(note)
            }
        }

        vault.notes = notes
        vault.rebuildIndexes()
        vault.calculateIncomingLinks()
        vault.buildLinks()
        vault.calculateNoteSizes()

        return vault
    }

    /// Find all markdown files in the vault directory
    private static func findMarkdownFiles(in directory: URL) throws -> [URL] {
        let fileManager = FileManager.default
        guard let enumerator = fileManager.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            throw VaultError.invalidPath
        }

        var markdownFiles: [URL] = []
        for case let fileURL as URL in enumerator {
            guard fileURL.pathExtension == "md" else { continue }
            markdownFiles.append(fileURL)
        }

        return markdownFiles
    }

    /// Parse a single note file
    static func parseNote(at url: URL) throws -> Note {
        let content = try String(contentsOf: url, encoding: .utf8)
        let fileManager = FileManager.default
        let attributes = try fileManager.attributesOfItem(atPath: url.path)

        let createdDate = attributes[.creationDate] as? Date ?? Date()
        let modifiedDate = attributes[.modificationDate] as? Date ?? Date()

        // Extract title from filename
        let title = url.deletingPathExtension().lastPathComponent

        // Parse frontmatter
        let frontmatterTags = parseFrontmatter(from: content)

        // Parse inline tags
        let inlineTags = parseInlineTags(from: content)

        // Parse wikilinks
        let wikilinks = parseWikilinks(from: content)

        var note = Note(
            title: title,
            filePath: url,
            content: content,
            createdDate: createdDate,
            modifiedDate: modifiedDate,
            tags: inlineTags,
            frontmatterTags: frontmatterTags,
            outgoingLinks: wikilinks
        )

        // Set color based on folder
        note.color = NoteColor.fromFolder(note.folder)

        return note
    }

    /// Parse YAML frontmatter and extract tags
    private static func parseFrontmatter(from content: String) -> Set<String> {
        var tags = Set<String>()

        // Check if content starts with frontmatter
        guard content.hasPrefix("---") else { return tags }

        // Extract frontmatter block
        let lines = content.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.count > 2 else { return tags }

        var frontmatterLines: [String] = []
        var inFrontmatter = false
        var frontmatterEndIndex = 0

        for (index, line) in lines.enumerated() {
            if index == 0 && line == "---" {
                inFrontmatter = true
                continue
            }

            if inFrontmatter {
                if line == "---" {
                    frontmatterEndIndex = index
                    break
                }
                frontmatterLines.append(String(line))
            }
        }

        guard frontmatterEndIndex > 0 else { return tags }

        // Parse YAML
        let frontmatterString = frontmatterLines.joined(separator: "\n")

        do {
            if let yaml = try Yams.load(yaml: frontmatterString) as? [String: Any] {
                // Extract tags
                if let tagValue = yaml["tags"] {
                    if let tagArray = tagValue as? [String] {
                        tags.formUnion(tagArray)
                    } else if let tagString = tagValue as? String {
                        tags.insert(tagString)
                    }
                }

                // Also check for "tag" (singular)
                if let tagValue = yaml["tag"] {
                    if let tagArray = tagValue as? [String] {
                        tags.formUnion(tagArray)
                    } else if let tagString = tagValue as? String {
                        tags.insert(tagString)
                    }
                }
            }
        } catch {
            // If YAML parsing fails, continue without frontmatter tags
        }

        return tags
    }

    /// Parse inline hashtags from markdown content
    private static func parseInlineTags(from content: String) -> Set<String> {
        var tags = Set<String>()

        // Regex for hashtags: #word or #word/subtag
        let pattern = #"#([a-zA-Z0-9_/-]+)"#

        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return tags
        }

        let range = NSRange(content.startIndex..., in: content)
        let matches = regex.matches(in: content, range: range)

        for match in matches {
            if let tagRange = Range(match.range(at: 1), in: content) {
                let tag = String(content[tagRange])
                tags.insert(tag)
            }
        }

        return tags
    }

    /// Parse wikilinks from markdown content
    static func parseWikilinks(from content: String) -> Set<String> {
        var links = Set<String>()

        // Regex for wikilinks: [[note]] or [[note|display text]]
        let pattern = #"\[\[([^\]|]+)(?:\|[^\]]*)?\]\]"#

        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return links
        }

        let range = NSRange(content.startIndex..., in: content)
        let matches = regex.matches(in: content, range: range)

        for match in matches {
            if let linkRange = Range(match.range(at: 1), in: content) {
                let link = String(content[linkRange]).trimmingCharacters(in: .whitespaces)
                links.insert(link)
            }
        }

        return links
    }

    /// Add a wikilink to a note file
    static func addWikilink(from sourceURL: URL, to targetTitle: String) throws {
        var content = try String(contentsOf: sourceURL, encoding: .utf8)

        // Add the wikilink at the end of the file
        let wikilinkText = "\n\n[[" + targetTitle + "]]"
        content.append(wikilinkText)

        try content.write(to: sourceURL, atomically: true, encoding: .utf8)
    }

    /// Create a bidirectional link between two notes
    static func createBidirectionalLink(from sourceURL: URL, to targetURL: URL) throws {
        let sourceTitle = sourceURL.deletingPathExtension().lastPathComponent
        let targetTitle = targetURL.deletingPathExtension().lastPathComponent

        // Add link from source to target
        try addWikilink(from: sourceURL, to: targetTitle)

        // Add link from target to source
        try addWikilink(from: targetURL, to: sourceTitle)
    }
}
