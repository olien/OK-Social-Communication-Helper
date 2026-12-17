import AppKit
import SwiftUI

/// Menüleisten-App wie OK Farbeimer: kein Dock-Symbol, Klick auf das Symbol öffnet das Fenster.
@main
final class AppDelegate: NSObject, NSApplicationDelegate {

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)   // kein Dock-Symbol, nur Menüleiste
        app.run()
    }

    private let claude = ClaudeVerbindung()
    private var statusItem: NSStatusItem!
    private var fenster: SchwebeFenster!
    private let rahmenName = "OKSCH-Hauptfenster"

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Ohne Dock-Symbol hat die App kein sichtbares Menü – die Tastenkürzel
        // ⌘C / ⌘V / ⌘X / ⌘A / ⌘Z laufen aber über das Bearbeiten-Menü.
        baueBearbeitenMenue()

        // Symbol in der Menüleiste (einfarbig, passt sich hell/dunkel an)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            let bild = NSImage(systemSymbolName: "text.bubble", accessibilityDescription: AppInfo.name)
            bild?.isTemplate = true
            button.image = bild
            button.toolTip = AppInfo.name
            button.action = #selector(statusItemClicked(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        baueFenster()
        claude.pruefen()
    }

    // MARK: Fenster (frei vergrößerbar, merkt sich Größe und Position)

    private func baueFenster() {
        let f = SchwebeFenster(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 760),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered, defer: false)
        // Normale Titelleiste mit Name und Version – wie OK Dateiverschiebesoftware
        f.title = "\(AppInfo.name) \(AppInfo.version)"
        f.appearance = NSAppearance(named: .darkAqua)
        f.standardWindowButton(.miniaturizeButton)?.isEnabled = false   // ohne Dock gäbe es keinen Weg zurück
        f.minSize = NSSize(width: 900, height: 600)
        f.isReleasedWhenClosed = false
        f.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]

        let host = NSHostingController(rootView:
            ContentView(claude: claude,
                        onClose: { [weak f] in f?.orderOut(nil) },
                        onQuit: { NSApp.terminate(nil) })
        )
        host.sizingOptions = []          // Größe bestimmt das Fenster, nicht SwiftUI
        f.contentViewController = host
        f.setContentSize(NSSize(width: 1200, height: 760))
        f.setFrameAutosaveName(rahmenName)   // Größe und Position werden gespeichert
        fenster = f
    }

    private var hatGespeichertePosition: Bool {
        UserDefaults.standard.string(forKey: "NSWindow Frame \(rahmenName)") != nil
    }

    private func zeigeFenster() {
        if !fenster.isVisible && !hatGespeichertePosition, let button = statusItem.button,
           let knopfFenster = button.window, let bildschirm = knopfFenster.screen {
            // Erstes Öffnen: direkt unter dem Menüleisten-Symbol
            let knopf = knopfFenster.convertToScreen(button.convert(button.bounds, to: nil))
            let sichtbar = bildschirm.visibleFrame
            var rahmen = fenster.frame
            rahmen.origin.x = min(max(knopf.midX - rahmen.width / 2, sichtbar.minX + 8), sichtbar.maxX - rahmen.width - 8)
            rahmen.origin.y = knopf.minY - rahmen.height - 6
            rahmen.origin.y = max(rahmen.origin.y, sichtbar.minY + 8)
            fenster.setFrame(rahmen, display: false)
        }
        NSApp.activate(ignoringOtherApps: true)
        fenster.makeKeyAndOrderFront(nil)
    }

    private func toggleFenster() {
        if fenster.isVisible && fenster.isKeyWindow {
            fenster.orderOut(nil)
        } else {
            zeigeFenster()
        }
    }

    // MARK: Menüleisten-Symbol

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let rechtsklick = event?.type == .rightMouseUp
            || (event?.modifierFlags.contains(.control) ?? false)

        if rechtsklick {
            let menue = NSMenu()
            menue.addItem(withTitle: "Öffnen", action: #selector(oeffnen), keyEquivalent: "").target = self
            menue.addItem(.separator())
            menue.addItem(withTitle: "\(AppInfo.name) beenden", action: #selector(beenden), keyEquivalent: "q").target = self
            statusItem.menu = menue
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            toggleFenster()
        }
    }

    @objc private func oeffnen() { zeigeFenster() }
    @objc private func beenden() { NSApp.terminate(nil) }

    // MARK: Unsichtbares Hauptmenü (für Kopieren / Einfügen)

    private func baueBearbeitenMenue() {
        let hauptMenue = NSMenu()

        let appEintrag = NSMenuItem()
        let appMenue = NSMenu()
        appMenue.addItem(withTitle: "Fenster schließen", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        appMenue.addItem(withTitle: "\(AppInfo.name) beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appEintrag.submenu = appMenue
        hauptMenue.addItem(appEintrag)

        let bearbeitenEintrag = NSMenuItem()
        let bearbeiten = NSMenu(title: "Bearbeiten")
        bearbeiten.addItem(withTitle: "Widerrufen", action: Selector(("undo:")), keyEquivalent: "z")
        let wiederholen = bearbeiten.addItem(withTitle: "Wiederholen", action: Selector(("redo:")), keyEquivalent: "z")
        wiederholen.keyEquivalentModifierMask = [.command, .shift]
        bearbeiten.addItem(.separator())
        bearbeiten.addItem(withTitle: "Ausschneiden", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        bearbeiten.addItem(withTitle: "Kopieren", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        bearbeiten.addItem(withTitle: "Einsetzen", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        bearbeiten.addItem(withTitle: "Alles auswählen", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        bearbeitenEintrag.submenu = bearbeiten
        hauptMenue.addItem(bearbeitenEintrag)

        NSApp.mainMenu = hauptMenue
    }
}

/// Fenster ohne Titelleiste, das trotzdem Tastatureingaben annimmt.
final class SchwebeFenster: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }   // Esc blendet aus
    override func performClose(_ sender: Any?) { orderOut(nil) }      // ⌘W blendet aus

    /// Egal wie das Fenster geschlossen wird (Esc, ⌘W, Menüleisten-Symbol, Zahnrad):
    /// danach werden alle Eingaben gelöscht.
    override func orderOut(_ sender: Any?) {
        let warSichtbar = isVisible
        super.orderOut(sender)
        if warSichtbar {
            NotificationCenter.default.post(name: .eingabenLoeschen, object: nil)
        }
    }
}

extension Notification.Name {
    static let eingabenLoeschen = Notification.Name("OKSCH.eingabenLoeschen")
}

enum AppInfo {
    static let name = (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
        ?? "OK Social Communication Helper"
    static let version = (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "–"
    static let build = (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "–"
}
