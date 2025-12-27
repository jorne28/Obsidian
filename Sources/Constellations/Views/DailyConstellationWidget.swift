import SwiftUI
import AppKit

/// Menu bar widget showing daily constellation
class DailyConstellationWidget {
    private var statusItem: NSStatusItem?
    private var vault: Vault?
    private var dailyNotes: [Note] = []
    private var lastUpdateDate: Date = Date.distantPast

    init() {
        setupStatusItem()
    }

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "Constellations")
            button.action = #selector(statusItemClicked)
            button.target = self
        }
    }

    @objc func statusItemClicked() {
        guard let vault = vault else { return }

        // Update daily notes if needed
        updateDailyNotesIfNeeded()

        // Show menu
        let menu = NSMenu()

        menu.addItem(NSMenuItem(title: "Daily Constellation", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())

        if dailyNotes.isEmpty {
            menu.addItem(NSMenuItem(title: "No notes available", action: nil, keyEquivalent: ""))
        } else {
            for note in dailyNotes {
                let item = NSMenuItem(
                    title: note.title,
                    action: #selector(openNote(_:)),
                    keyEquivalent: ""
                )
                item.representedObject = note
                item.target = self
                menu.addItem(item)
            }
        }

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Open Constellations", action: #selector(openMainWindow), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Refresh Daily Notes", action: #selector(refreshDailyNotes), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    @objc func openNote(_ sender: NSMenuItem) {
        guard let note = sender.representedObject as? Note else { return }
        openInObsidian(note: note)
    }

    @objc func openMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func refreshDailyNotes() {
        lastUpdateDate = Date.distantPast
        updateDailyNotesIfNeeded()
    }

    func setVault(_ vault: Vault) {
        self.vault = vault
        updateDailyNotesIfNeeded()
    }

    private func updateDailyNotesIfNeeded() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let lastUpdate = calendar.startOfDay(for: lastUpdateDate)

        guard today != lastUpdate else { return }

        // Select 2-3 random notes
        if let vault = vault {
            let noteCount = min(3, vault.notes.count)
            dailyNotes = Array(vault.notes.shuffled().prefix(noteCount))
            lastUpdateDate = Date()

            // Check for unused notes (not modified in 30+ days)
            checkForUnusedNotes()
        }
    }

    private func checkForUnusedNotes() {
        guard let vault = vault else { return }

        let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        let unusedNotes = vault.notes.filter { $0.modifiedDate < thirtyDaysAgo }

        if !unusedNotes.isEmpty && unusedNotes.count > 5 {
            // Show notification
            let notification = NSUserNotification()
            notification.title = "Forgotten Ideas"
            notification.informativeText = "You have \(unusedNotes.count) notes untouched for over 30 days"
            notification.soundName = NSUserNotificationDefaultSoundName

            NSUserNotificationCenter.default.deliver(notification)
        }
    }

    private func openInObsidian(note: Note) {
        let notePath = note.filePath.path
        if let encodedPath = notePath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
           let url = URL(string: "obsidian://open?path=\(encodedPath)") {
            NSWorkspace.shared.open(url)
        }
    }
}

/// SwiftUI wrapper for menu bar widget management
class MenuBarManager: ObservableObject {
    private var widget: DailyConstellationWidget?

    func setupWidget(with vault: Vault) {
        if widget == nil {
            widget = DailyConstellationWidget()
        }
        widget?.setVault(vault)
    }

    func removeWidget() {
        widget = nil
    }
}
