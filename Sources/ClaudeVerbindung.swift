import SwiftUI
import AppKit

// MARK: - Verbindung zu Claude über die Claude-Code-Anmeldung (ohne API-Key)

enum VerbindungsStatus: Equatable {
    case pruefe
    case claudeFehlt
    case nichtAngemeldet
    case meldeAn
    case verbunden(String)
}

struct ClaudeFehler: LocalizedError {
    let meldung: String
    var errorDescription: String? { meldung }
}

/// Kleiner Behälter, damit Werte zwischen Hintergrund-Threads geteilt werden können.
final class Kiste<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var _wert: T
    init(_ wert: T) { _wert = wert }
    var wert: T {
        get { lock.lock(); defer { lock.unlock() }; return _wert }
        set { lock.lock(); _wert = newValue; lock.unlock() }
    }
}

struct ProzessErgebnis {
    let exitCode: Int32
    let stdout: String
    let stderr: String
}

/// Die App ruft das lokal installierte Claude Code (`claude`) auf.
/// Die Anmeldung läuft wie in VS Code über den Browser mit dem eigenen Claude-Konto.
/// Die App selbst sieht und speichert keine Zugangsdaten.
final class ClaudeVerbindung: ObservableObject {
    @Published var status: VerbindungsStatus = .pruefe
    @Published var hinweis: String = ""

    private var claudePfad: String?
    private var letzteKaputte: [String] = []
    private var loginProzess: Process?
    private var anmeldungLaeuft = false
    private let anmeldeRunde = Kiste(0)
    private let warteschlange = DispatchQueue(label: "claude.verbindung", qos: .userInitiated)

    /// Leerer Arbeitsordner für alle `claude`-Aufrufe (liegt in den temporären Dateien der App).
    static let arbeitsOrdner: URL = {
        let ordner = FileManager.default.temporaryDirectory.appendingPathComponent("OKSocialCommunicationHelper", isDirectory: true)
        try? FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        return ordner
    }()

    var statusText: String {
        switch status {
        case .pruefe: return "Verbindung zu Claude wird geprüft …"
        case .claudeFehlt: return "Kein funktionierendes Claude Code gefunden"
        case .nichtAngemeldet: return "Nicht mit Claude verbunden"
        case .meldeAn: return "Anmeldung läuft – bitte im Browser bestätigen"
        case .verbunden(let wer): return wer.isEmpty ? "Mit Claude verbunden" : "Mit Claude verbunden: \(wer)"
        }
    }

    // MARK: Status prüfen

    func pruefen() {
        setze(.pruefe, hinweis: "")
        warteschlange.async {
            guard let pfad = self.findeClaude() else {
                let text = self.letzteKaputte.isEmpty
                    ? "Klick auf „Claude Code installieren“ – danach „Erneut prüfen“."
                    : "Gefunden, aber defekt: \(self.letzteKaputte.joined(separator: ", ")). Klick auf „Claude Code installieren“ – danach „Erneut prüfen“."
                self.setze(.claudeFehlt, hinweis: text)
                return
            }
            self.claudePfad = pfad
            let (angemeldet, wer, methode) = self.anmeldeStatus()
            if angemeldet {
                let extra = (methode == "api_key") ? "Achtung: Claude Code nutzt gerade einen API-Key statt deines Claude-Kontos." : ""
                self.setze(.verbunden(wer), hinweis: extra)
            } else {
                self.setze(.nichtAngemeldet, hinweis: "Beim Verbinden öffnet sich der Browser. Dort meldest du dich mit deinem Claude-Konto an und bestätigst.")
            }
        }
    }

    // MARK: Anmelden (öffnet den Browser)

    func anmelden() {
        guard let pfad = claudePfad else { pruefen(); return }
        anmeldungLaeuft = true
        setze(.meldeAn, hinweis: "Der Browser sollte sich gleich öffnen …")

        warteschlange.async {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: pfad)
            p.arguments = ["auth", "login"]
            p.environment = self.umgebung()
            p.currentDirectoryURL = ClaudeVerbindung.arbeitsOrdner
            let ausgabe = Pipe()
            let eingabe = Pipe()
            p.standardOutput = ausgabe
            p.standardError = ausgabe
            p.standardInput = eingabe

            let urlGeoeffnet = Kiste(false)
            ausgabe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
                // Falls Claude Code den Browser nicht selbst öffnet: Link aus der Ausgabe öffnen
                if !urlGeoeffnet.wert, let url = self.ersteURL(in: text) {
                    urlGeoeffnet.wert = true
                    DispatchQueue.main.async {
                        self.hinweis = "Falls sich kein Browser öffnet: \(url.absoluteString)"
                        NSWorkspace.shared.open(url)
                    }
                }
            }

            do {
                try p.run()
            } catch {
                self.anmeldungLaeuft = false
                self.setze(.nichtAngemeldet, hinweis: "Anmeldung konnte nicht gestartet werden: \(error.localizedDescription)")
                return
            }
            self.loginProzess = p
            self.anmeldeRunde.wert += 1
            self.warteAufAnmeldung(loginProzess: p, runde: self.anmeldeRunde.wert)
            ausgabe.fileHandleForReading.readabilityHandler = nil
        }
    }

    /// Ausweg, falls die Anmeldung ohne Terminal nicht klappt:
    /// öffnet ein Terminal-Fenster mit `claude auth login`.
    func imTerminalAnmelden() {
        guard let pfad = claudePfad else { return }
        anmeldeRunde.wert += 1          // alte Warte-Schleife beenden
        loginProzess?.terminate()
        loginProzess = nil
        anmeldungLaeuft = true

        let skript = FileManager.default.temporaryDirectory.appendingPathComponent("claude-anmelden.command")
        let inhalt = """
        #!/bin/zsh -l
        echo "Anmeldung bei Claude – der Browser öffnet sich gleich."
        '\(pfad)' auth login
        echo ""
        echo "Fertig. Dieses Fenster kannst du schließen."
        """
        do {
            try inhalt.write(to: skript, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: skript.path)
            NSWorkspace.shared.open(skript)
        } catch {
            setze(.nichtAngemeldet, hinweis: "Terminal konnte nicht geöffnet werden: \(error.localizedDescription)")
            return
        }
        setze(.meldeAn, hinweis: "Bitte im Terminal-Fenster bzw. im Browser bestätigen.")
        let runde = anmeldeRunde.wert
        DispatchQueue.global(qos: .userInitiated).async { self.warteAufAnmeldung(loginProzess: nil, runde: runde) }
    }

    func anmeldungAbbrechen() {
        anmeldungLaeuft = false
        anmeldeRunde.wert += 1
        loginProzess?.terminate()
        loginProzess = nil
        pruefen()
    }

    func abmelden() {
        guard let pfad = claudePfad else { return }
        warteschlange.async {
            _ = try? self.starteProzess(pfad, ["auth", "logout"], timeout: 30)
            DispatchQueue.main.async { self.pruefen() }
        }
    }

    /// Fragt alle 2 Sekunden `claude auth status` ab, bis die Anmeldung durch ist (max. 5 Minuten).
    private func warteAufAnmeldung(loginProzess: Process?, runde: Int) {
        let ende = Date().addingTimeInterval(300)
        while Date() < ende && anmeldungLaeuft {
            Thread.sleep(forTimeInterval: 2)
            if runde != anmeldeRunde.wert { return }   // eine neuere Anmeldung hat übernommen
            let (angemeldet, wer, _) = anmeldeStatus()
            if angemeldet {
                anmeldungLaeuft = false
                if let p = loginProzess, p.isRunning { p.terminate() }
                self.loginProzess = nil
                setze(.verbunden(wer), hinweis: "")
                return
            }
            // Login-Prozess beendet, aber nicht angemeldet → abgebrochen oder fehlgeschlagen
            if let p = loginProzess, !p.isRunning {
                Thread.sleep(forTimeInterval: 1)
                if anmeldeStatus().0 { continue }
                anmeldungLaeuft = false
                self.loginProzess = nil
                setze(.nichtAngemeldet, hinweis: "Anmeldung nicht abgeschlossen. Nochmal versuchen – oder über „Im Terminal anmelden“.")
                return
            }
        }
        if anmeldungLaeuft && runde == anmeldeRunde.wert {
            anmeldungLaeuft = false
            loginProzess?.terminate()
            self.loginProzess = nil
            setze(.nichtAngemeldet, hinweis: "Zeit abgelaufen. Bitte erneut verbinden.")
        }
    }

    /// Ergebnis: (angemeldet, E-Mail/Name, authMethod)
    private func anmeldeStatus() -> (Bool, String, String) {
        guard let pfad = claudePfad,
              let r = try? starteProzess(pfad, ["auth", "status"], timeout: 20) else {
            return (false, "", "")
        }
        var wer = ""
        var methode = ""
        if let data = r.stdout.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) {
            wer = sucheWert(in: json, schluessel: ["email", "emailAddress"]) ?? ""
            methode = sucheWert(in: json, schluessel: ["authMethod"]) ?? ""
        }
        let angemeldet = r.exitCode == 0 && methode != "none"
        return (angemeldet, wer, methode)
    }

    // MARK: Text bearbeiten lassen

    /// Schickt einen fertigen Auftrag an Claude.
    /// Vorher wird der Text IMMER durch den Geheimnis-Filter geschickt (Passwörter, Tokens …).
    func ausfuehren(prompt: String, systemPrompt: String, modell: String, effort: String = "low",
                    teilText: @escaping (String) -> Void,
                    completion: @escaping (Result<String, Error>) -> Void) {
        guard let pfad = claudePfad else {
            completion(.failure(ClaudeFehler(meldung: "Claude Code wurde nicht gefunden.")))
            return
        }
        // Zweite Sicherung: egal woher der Auftrag kommt – Geheimnisse gehen nie raus
        let prompt = GeheimnisFilter.bereinige(prompt).text
        let systemPrompt = GeheimnisFilter.bereinige(systemPrompt).text   // auch die eigenen Regeln

        warteschlange.async {
            // Eigener leerer Arbeitsordner, damit keine Projekt-Einstellungen (CLAUDE.md, Hooks) geladen werden
            let ordner = ClaudeVerbindung.arbeitsOrdner

            func argumente(mitEffort: Bool) -> [String] {
                var args = [
                    "-p",
                    "--output-format", "stream-json",   // Antwort kommt Stück für Stück
                    "--verbose",
                    "--include-partial-messages",
                    "--model", modell,
                    "--tools", "",                      // keine Werkzeuge: nur Text rein, Text raus
                    "--disallowedTools", "*",           // zur Sicherheit: alle Werkzeuge verbieten
                    "--permission-mode", "dontAsk",     // alles, was fragen müsste, wird abgelehnt
                    "--strict-mcp-config",              // keine MCP-Server / Connectoren laden
                    "--settings", #"{"disableAllHooks": true}"#,   // keine Hooks ausführen
                    "--no-session-persistence",         // Inkognito: kein Gesprächsverlauf
                    "--system-prompt", systemPrompt
                ]
                if mitEffort { args += ["--effort", effort] }   // low fürs Lektorat, medium fürs Antworten
                return args
            }

            let ergebnis: Result<String, Error>
            do {
                var r = try self.starteStream(pfad, argumente(mitEffort: true), eingabe: prompt,
                                              verzeichnis: ordner, timeout: 180, aufText: teilText)
                // Falls das Modell die Denkstufe nicht kennt: ohne --effort nochmal
                if r.ergebnis == nil && r.roh.stderr.lowercased().contains("effort") {
                    r = try self.starteStream(pfad, argumente(mitEffort: false), eingabe: prompt,
                                              verzeichnis: ordner, timeout: 180, aufText: teilText)
                }
                ergebnis = self.werteAus(r.roh, objekt: r.ergebnis)
            } catch {
                ergebnis = .failure(error)
            }

            DispatchQueue.main.async {
                if case .failure(let f) = ergebnis,
                   f.localizedDescription.lowercased().contains("not logged in") ||
                   f.localizedDescription.contains("/login") {
                    // z. B. „Not logged in“ → Status neu prüfen
                    self.pruefen()
                }
                completion(ergebnis)
            }
        }
    }

    private func werteAus(_ r: ProzessErgebnis, objekt: [String: Any]? = nil) -> Result<String, Error> {
        if let json = objekt ?? ergebnisObjekt(aus: r.stdout) {
            let istFehler = (json["is_error"] as? Bool) ?? false
            let text = (json["result"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if istFehler || r.exitCode != 0 {
                return .failure(ClaudeFehler(meldung: text.isEmpty ? "Claude hat einen Fehler gemeldet." : text))
            }
            return .success(text)
        }
        let meldung = [r.stderr, r.stdout]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? "Unbekannter Fehler (Exit-Code \(r.exitCode))"
        return .failure(ClaudeFehler(meldung: meldung))
    }

    /// Startet `claude` im stream-json-Modus, reicht jedes Textstück sofort an `aufText` weiter
    /// und liefert am Ende das "result"-Objekt.
    private func starteStream(_ pfad: String, _ args: [String], eingabe: String, verzeichnis: URL,
                              timeout: TimeInterval, aufText: @escaping (String) -> Void)
        throws -> (roh: ProzessErgebnis, ergebnis: [String: Any]?) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: pfad)
        p.arguments = args
        p.environment = umgebung()
        p.currentDirectoryURL = verzeichnis

        let outPipe = Pipe()
        let errPipe = Pipe()
        let inPipe = Pipe()
        p.standardOutput = outPipe
        p.standardError = errPipe
        p.standardInput = inPipe

        try p.run()

        let schreiber = inPipe.fileHandleForWriting
        DispatchQueue.global().async {
            if let d = eingabe.data(using: .utf8) { schreiber.write(d) }
            try? schreiber.close()
        }

        let errData = Kiste(Data())
        let gruppe = DispatchGroup()
        gruppe.enter()
        DispatchQueue.global().async {
            errData.wert = errPipe.fileHandleForReading.readDataToEndOfFile()
            gruppe.leave()
        }

        let zeitlimit = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: zeitlimit)

        // stdout Zeile für Zeile lesen (jede Zeile ist ein JSON-Ereignis)
        var ergebnis: [String: Any]?
        var sonstiges = ""
        var puffer = Data()
        let leser = outPipe.fileHandleForReading

        func verarbeite(_ zeile: Data) {
            guard !zeile.isEmpty else { return }
            guard let objekt = try? JSONSerialization.jsonObject(with: zeile) as? [String: Any] else {
                sonstiges += (String(data: zeile, encoding: .utf8) ?? "") + "\n"
                return
            }
            switch objekt["type"] as? String {
            case "stream_event":
                if let ev = objekt["event"] as? [String: Any],
                   (ev["type"] as? String) == "content_block_delta",
                   let delta = ev["delta"] as? [String: Any],
                   (delta["type"] as? String) == "text_delta",
                   let stueck = delta["text"] as? String {
                    DispatchQueue.main.async { aufText(stueck) }
                }
            case "result":
                ergebnis = objekt
            default:
                break
            }
        }

        while true {
            let d = leser.availableData
            if d.isEmpty { break }          // Ende der Ausgabe
            puffer.append(d)
            while let i = puffer.firstIndex(of: 0x0A) {
                let zeile = puffer.subdata(in: puffer.startIndex..<i)
                puffer.removeSubrange(puffer.startIndex...i)
                verarbeite(zeile)
            }
        }
        verarbeite(puffer)

        gruppe.wait()
        p.waitUntilExit()
        zeitlimit.cancel()

        if p.terminationReason == .uncaughtSignal && p.terminationStatus == SIGTERM {
            throw ClaudeFehler(meldung: "Zeitüberschreitung – Claude hat nicht rechtzeitig geantwortet.")
        }

        let roh = ProzessErgebnis(exitCode: p.terminationStatus,
                                  stdout: sonstiges,
                                  stderr: String(data: errData.wert, encoding: .utf8) ?? "")
        return (roh, ergebnis)
    }

    /// Holt das Ergebnis-Objekt aus der Ausgabe von `claude -p --output-format json`.
    /// Je nach Einstellung („verbose“) ist das ein einzelnes Objekt oder eine Liste aller
    /// Nachrichten – dann zählt der Eintrag mit "type": "result" (der letzte davon).
    private func ergebnisObjekt(aus ausgabe: String) -> [String: Any]? {
        let text = ausgabe.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = text.data(using: .utf8) else { return nil }

        if let json = try? JSONSerialization.jsonObject(with: data) {
            if let objekt = json as? [String: Any] { return objekt }
            if let liste = json as? [[String: Any]] {
                return liste.last { ($0["type"] as? String) == "result" }
            }
        }
        // Falls zeilenweise JSON kommt: letzte Zeile mit "type":"result"
        for zeile in text.split(separator: "\n").reversed() {
            if let d = zeile.data(using: .utf8),
               let objekt = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
               (objekt["type"] as? String) == "result" {
                return objekt
            }
        }
        return nil
    }

    // MARK: Hilfsfunktionen

    /// Sucht das `claude`-Programm. Aus dem Finder gestartete Apps kennen den Terminal-PATH nicht,
    /// deshalb werden die üblichen Installationsorte direkt geprüft.
    private func findeClaude() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        var kandidaten = [
            "\(home)/.local/bin/claude",          // offizieller Installer (empfohlen)
            "\(home)/.claude/local/claude",
            "/opt/homebrew/bin/claude",
            "/usr/local/bin/claude",
            "\(home)/.npm-global/bin/claude",
            "\(home)/.bun/bin/claude"
        ]
        // Über die Login-Shell des Nutzers suchen
        if let r = try? starteProzess("/bin/zsh", ["-l", "-c", "command -v claude"], timeout: 15) {
            for zeile in r.stdout.split(separator: "\n") {
                let z = zeile.trimmingCharacters(in: .whitespaces)
                if z.hasPrefix("/") && !kandidaten.contains(z) { kandidaten.append(z) }
            }
        }
        // Das Claude, das die VS-Code-Erweiterung mitbringt (auch Cursor / Windsurf)
        kandidaten += editorClaudeKandidaten(home: home)

        var kaputt: [String] = []
        for k in kandidaten where FileManager.default.isExecutableFile(atPath: k) {
            if funktioniert(k) { return k }
            kaputt.append(k)
        }
        letzteKaputte = kaputt
        return nil
    }

    /// Startet `claude --version` und prüft, ob das Programm wirklich läuft.
    /// (Eine abgebrochene npm-Installation liefert z. B. „Exec format error“ oder
    /// „claude native binary not installed“.)
    private func funktioniert(_ pfad: String) -> Bool {
        guard let r = try? starteProzess(pfad, ["--version"], timeout: 20) else { return false }
        return r.exitCode == 0 && !r.stdout.lowercased().contains("error")
    }

    private func editorClaudeKandidaten(home: String) -> [String] {
        let fm = FileManager.default
        var treffer: [String] = []
        for editor in [".vscode", ".vscode-insiders", ".cursor", ".windsurf"] {
            let basis = "\(home)/\(editor)/extensions"
            guard let ordner = try? fm.contentsOfDirectory(atPath: basis) else { continue }
            let erweiterungen = ordner
                .filter { $0.lowercased().hasPrefix("anthropic.claude-code") }
                .sorted { $0.compare($1, options: .numeric) == .orderedDescending }   // neueste zuerst
            for erw in erweiterungen {
                let wurzel = "\(basis)/\(erw)"
                guard let e = fm.enumerator(atPath: wurzel) else { continue }
                while let rel = e.nextObject() as? String {
                    if e.level > 5 { e.skipDescendants(); continue }
                    if rel.contains("node_modules") { e.skipDescendants(); continue }
                    if (rel as NSString).lastPathComponent == "claude" {
                        let voll = "\(wurzel)/\(rel)"
                        var istOrdner: ObjCBool = false
                        if fm.fileExists(atPath: voll, isDirectory: &istOrdner), !istOrdner.boolValue,
                           fm.isExecutableFile(atPath: voll) {
                            treffer.append(voll)
                        }
                    }
                }
            }
        }
        return treffer
    }

    /// Öffnet ein Terminal-Fenster mit dem offiziellen Installer von Claude Code.
    func installieren() {
        let skript = FileManager.default.temporaryDirectory.appendingPathComponent("claude-installieren.command")
        let inhalt = """
        #!/bin/zsh -l
        echo "Claude Code wird installiert …"
        curl -fsSL https://claude.ai/install.sh | bash
        echo ""
        echo "Fertig. Zurück in der App auf „Erneut prüfen“ klicken. Dieses Fenster kannst du schließen."
        """
        do {
            try inhalt.write(to: skript, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: skript.path)
            NSWorkspace.shared.open(skript)
        } catch {
            hinweis = "Terminal konnte nicht geöffnet werden: \(error.localizedDescription)"
        }
    }

    /// Umgebung für `claude`: erweiterter PATH (für npm-Installationen braucht es node),
    /// und keine API-Key-Variablen – damit wirklich das Claude-Konto genutzt wird.
    private func umgebung() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        var pfade = ["\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]
        if let c = claudePfad {
            pfade.insert((c as NSString).deletingLastPathComponent, at: 0)
        }
        if let alt = env["PATH"] { pfade.append(alt) }
        env["PATH"] = pfade.joined(separator: ":")
        env.removeValue(forKey: "ANTHROPIC_API_KEY")
        env.removeValue(forKey: "CLAUDE_API_KEY")
        env.removeValue(forKey: "ANTHROPIC_AUTH_TOKEN")
        env["NO_COLOR"] = "1"
        env["ENABLE_CLAUDEAI_MCP_SERVERS"] = "false"   // claude.ai-Connectoren nicht laden
        env["CLAUDE_CODE_SKIP_PROMPT_HISTORY"] = "1"   // Inkognito: keine Eingabe-Historie speichern
        return env
    }

    @discardableResult
    private func starteProzess(_ pfad: String, _ args: [String], eingabe: String? = nil,
                               verzeichnis: URL? = nil, timeout: TimeInterval) throws -> ProzessErgebnis {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: pfad)
        p.arguments = args
        p.environment = umgebung()
        // Immer in einem eigenen, leeren Ordner starten – nie im Schreibtisch, Dokumente o. ä.
        // (sonst fragt macOS nach Zugriff auf geschützte Ordner)
        p.currentDirectoryURL = verzeichnis ?? ClaudeVerbindung.arbeitsOrdner

        let outPipe = Pipe()
        let errPipe = Pipe()
        let inPipe = Pipe()
        p.standardOutput = outPipe
        p.standardError = errPipe
        p.standardInput = inPipe

        try p.run()

        // Eingabe im Hintergrund schreiben, Ausgaben parallel lesen (verhindert Hänger bei langen Texten)
        let schreiber = inPipe.fileHandleForWriting
        DispatchQueue.global().async {
            if let e = eingabe, let d = e.data(using: .utf8) { schreiber.write(d) }
            try? schreiber.close()
        }

        let errData = Kiste(Data())
        let gruppe = DispatchGroup()
        gruppe.enter()
        DispatchQueue.global().async {
            errData.wert = errPipe.fileHandleForReading.readDataToEndOfFile()
            gruppe.leave()
        }

        let zeitlimit = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: zeitlimit)

        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        gruppe.wait()
        p.waitUntilExit()
        zeitlimit.cancel()

        if p.terminationReason == .uncaughtSignal && p.terminationStatus == SIGTERM {
            throw ClaudeFehler(meldung: "Zeitüberschreitung – Claude hat nicht rechtzeitig geantwortet.")
        }

        return ProzessErgebnis(
            exitCode: p.terminationStatus,
            stdout: String(data: outData, encoding: .utf8) ?? "",
            stderr: String(data: errData.wert, encoding: .utf8) ?? ""
        )
    }

    private func sucheWert(in objekt: Any, schluessel: [String]) -> String? {
        if let dict = objekt as? [String: Any] {
            for s in schluessel {
                if let wert = dict[s] as? String, !wert.isEmpty { return wert }
            }
            for wert in dict.values {
                if let gefunden = sucheWert(in: wert, schluessel: schluessel) { return gefunden }
            }
        } else if let liste = objekt as? [Any] {
            for wert in liste {
                if let gefunden = sucheWert(in: wert, schluessel: schluessel) { return gefunden }
            }
        }
        return nil
    }

    private func ersteURL(in text: String) -> URL? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return nil }
        let bereich = NSRange(text.startIndex..., in: text)
        for treffer in detector.matches(in: text, options: [], range: bereich) {
            if let url = treffer.url, url.scheme == "https" { return url }
        }
        return nil
    }

    private func setze(_ neu: VerbindungsStatus, hinweis: String) {
        DispatchQueue.main.async {
            self.status = neu
            self.hinweis = hinweis
        }
    }
}
