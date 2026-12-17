import SwiftUI
import AppKit

struct ContentView: View {
    @ObservedObject var claude: ClaudeVerbindung
    var onClose: () -> Void
    var onQuit: () -> Void

    @State private var inputText: String = ""
    @State private var outputText: String = ""
    @State private var infoText: String = ""
    @State private var statusMessage: String = "Bereit"
    @State private var statusColor: Color = .primary
    @State private var isLoading: Bool = false
    @State private var letztesErgebnis: String = ""   // zuletzt von Claude geliefert, für „Als Beispiel merken“
    @StateObject private var regeln = RegelSpeicher()
    @StateObject private var stilSpeicher = StilSpeicher()
    @State private var bereich: Bereich = .texte
    @AppStorage(Schrift.schluessel) private var schrift: Double = Schrift.standard
    @State private var anfrageNummer: Int = 0     // verwirft Antworten, die nach „Alles löschen“ noch eintreffen

    @AppStorage("modell") private var modell: String = "sonnet"
    @AppStorage("anrede") private var anrede: Anrede = .wieImText
    @AppStorage("stil") private var stil: Stil = .normal
    @AppStorage("einfacherErklaeren") private var einfacherErklaeren: Bool = false
    @AppStorage("fazit") private var fazit: Bool = false
    @AppStorage(Unterschrift.abgefragtSchluessel) private var unterschriftAbgefragt: Bool = false
    @AppStorage(Unterschrift.duSchluessel) private var nameDu: String = ""
    @AppStorage(Unterschrift.sieSchluessel) private var nameSie: String = ""
    @State private var beantworten: Bool = false   // true = Infofeld offen, Knopf „Antwort schreiben“

    private var verbunden: Bool {
        if case .verbunden = claude.status { return true }
        return false
    }
    /// Erster Start: noch nicht gefragt und noch kein Name hinterlegt.
    private var unterschriftFehlt: Bool { !unterschriftAbgefragt && nameDu.isEmpty && nameSie.isEmpty }
    private var kannArbeiten: Bool { verbunden && !isLoading && !inputText.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            werkzeugleiste
            Divider()
            switch bereich {
            case .texte where unterschriftFehlt:
                UnterschriftAbfrage { unterschriftAbgefragt = true }
            case .texte:
                if !verbunden { verbindungsHinweis }
                optionenLeiste
                Divider()
                HStack(spacing: 0) {
                    linkerBereich
                    Rectangle().fill(Color.black).frame(width: 1)
                    rechterBereich
                }
                .frame(maxHeight: .infinity)
            case .regeln:
                RegelnView(speicher: regeln)
            case .meinStil:
                MeinStilView(speicher: stilSpeicher, claude: claude)
            case .einstellungen:
                EinstellungenView(claude: claude, modell: $modell, onQuit: onQuit)
            case .hilfe:
                HilfeView()
            }
            Divider()
            statusLeiste
        }
        .background(Theme.editor)
        .ohneFokusRahmen()                      // nie einen blauen Rahmen
        .frame(minWidth: 900, minHeight: 600)
        .onReceive(NotificationCenter.default.publisher(for: .eingabenLoeschen)) { _ in
            allesLoeschen()
        }

    }

    // MARK: Werkzeugleiste – wie „kreischer.de (GN2) 2026 … Trennen“

    private var werkzeugleiste: some View {
        HStack(spacing: 10) {
            Image(systemName: "text.bubble")
                .font(.title2)
                .foregroundStyle(verbunden ? Theme.accent : Color.secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text("Claude · \(modellName)")
                    .font(.headline)
                    .lineLimit(1)
                Text(unterzeile)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(minWidth: 200, alignment: .leading)

            Spacer()

            // Tabs
            ReiterLeiste(werte: Bereich.allCases, titel: { $0.titel }, auswahl: $bereich)

            Spacer()

            // Modell nur auf der Arbeitsfläche – feste Breite, damit die Tabs nicht springen
            ZStack(alignment: .trailing) {
                if bereich == .texte && verbunden {
                    KapselAuswahl(werte: ["haiku", "sonnet", "opus"],
                                  titel: { $0 == "haiku" ? "Haiku" : ($0 == "opus" ? "Opus" : "Sonnet") },
                                  auswahl: $modell)
                        .help("Haiku: am schnellsten · Sonnet: Standard · Opus: beste Qualität, langsam")
                }
            }
            .frame(minWidth: 200, alignment: .trailing)

            // unsichtbare Tastenkürzel für die Tabs (ZStack: sonst kostet jeder Knopf Abstand in der Leiste)
            ZStack {
                Button("") { bereich = .texte }.keyboardShortcut("1", modifiers: .command)
                Button("") { bereich = .regeln }.keyboardShortcut("2", modifiers: .command)
                Button("") { bereich = .meinStil }.keyboardShortcut("3", modifiers: .command)
                Button("") { bereich = .einstellungen }.keyboardShortcut(",", modifiers: .command)
                Button("") { bereich = .hilfe }.keyboardShortcut("?", modifiers: .command)
                Button("") { schrift = Schrift.groesser(schrift) }.keyboardShortcut("+", modifiers: .command)
                Button("") { schrift = Schrift.groesser(schrift) }.keyboardShortcut("=", modifiers: .command)
                Button("") { schrift = Schrift.kleiner(schrift) }.keyboardShortcut("-", modifiers: .command)
                Button("") { schrift = Schrift.standard }.keyboardShortcut("0", modifiers: .command)
            }
            .frame(width: 0, height: 0)
            .opacity(0)
            .ohneFokus()
        }
        .padding(17)
    }

    private var modellName: String {
        switch modell {
        case "haiku": return "Haiku"
        case "opus": return "Opus"
        default: return "Sonnet"
        }
    }

    private var unterzeile: String {
        switch claude.status {
        case .pruefe: return "Verbindung wird geprüft …"
        case .claudeFehlt: return "Claude Code nicht gefunden"
        case .nichtAngemeldet: return "Nicht verbunden"
        case .meldeAn: return "Anmeldung läuft – bitte im Browser bestätigen"
        case .verbunden(let wer): return wer.isEmpty ? "Claude-Konto · Inkognito" : "\(wer) · Inkognito"
        }
    }

    // Nur sichtbar, solange keine Verbindung besteht
    private var verbindungsHinweis: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle").foregroundStyle(Color.orange)
            VStack(alignment: .leading, spacing: 3) {
                Text(claude.statusText).font(.system(size: 13, weight: .semibold))
                if !claude.hinweis.isEmpty {
                    Text(claude.hinweis)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            Spacer()
            switch claude.status {
            case .pruefe:
                ProgressView().controlSize(.small)
            case .claudeFehlt:
                Button("Claude Code installieren") { claude.installieren() }
                    .buttonStyle(FlatButtonStyle(prominent: true))
                Button("Erneut prüfen") { claude.pruefen() }
                    .buttonStyle(FlatButtonStyle())
            case .meldeAn:
                ProgressView().controlSize(.small)
                Button("Im Terminal anmelden") { claude.imTerminalAnmelden() }
                    .buttonStyle(FlatButtonStyle())
                Button("Abbrechen") { claude.anmeldungAbbrechen() }
                    .buttonStyle(FlatButtonStyle())
            case .nichtAngemeldet:
                Button { claude.anmelden() } label: { Label("Mit Claude verbinden", systemImage: "link") }
                    .buttonStyle(FlatButtonStyle(prominent: true))
            case .verbunden:
                EmptyView()
            }
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 10)
        .background(Theme.panel)
        .overlay(Rectangle().fill(Color.orange).frame(height: 2), alignment: .top)
    }

    // MARK: Optionen-Leiste

    private var optionenLeiste: some View {
        HStack(spacing: 22) {
            HStack(spacing: 8) {
                Text("Anrede").font(.system(size: 12, weight: .semibold)).fixedSize()
                KapselAuswahl(werte: Anrede.allCases, titel: { $0.titel }, auswahl: $anrede)
            }
            HStack(spacing: 8) {
                Text("Stil").font(.system(size: 12, weight: .semibold)).fixedSize()
                KapselAuswahl(werte: Stil.allCases, titel: { $0.titel }, auswahl: $stil)
            }
            Rectangle().fill(Theme.border).frame(width: 1, height: 20)
            Toggle("Technisches einfacher erklären", isOn: $einfacherErklaeren)
            Toggle("Fazit mit To-dos / Fragen", isOn: $fazit)
            Spacer(minLength: 12)
            Button { allesLoeschen() } label: {
                Label("Alles löschen", systemImage: "trash")
            }
            .buttonStyle(FlatButtonStyle())
            .keyboardShortcut("n", modifiers: .command)
            .disabled(inputText.isEmpty && infoText.isEmpty && outputText.isEmpty)
            .help("Nachricht, Infos und Ergebnis löschen (⌘N). Passiert auch automatisch beim Schließen des Fensters.")
        }
        .toggleStyle(.checkbox)
        .ohneFokus()
        .font(.system(size: 12))
        .lineLimit(1)
        .padding(.horizontal, 17)
        .frame(height: 44)
        .background(Theme.panel)
    }

    // MARK: Linker Bereich – Eingabe

    private var linkerBereich: some View {
        VStack(spacing: 0) {
            bereichsKopf(titel: beantworten ? "Erhaltene Nachricht" : "Originaltext",
                         symbol: beantworten ? "envelope.open" : "square.and.pencil",
                         zusatz: zaehler(inputText)) { _ in
                Button { einfuegen() } label: { Label("Einfügen", systemImage: "doc.on.clipboard") }
                    .buttonStyle(KopfButtonStyle())
                    .help("Text aus der Zwischenablage einfügen")
                Button { inputText = ""; infoText = "" } label: { Label("Leeren", systemImage: "xmark") }
                    .buttonStyle(KopfButtonStyle())
                    .disabled(inputText.isEmpty && infoText.isEmpty)
                    .help("Linkes Feld leeren")
            }

            editor($inputText)

            if beantworten {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                    Text("Infos für die Antwort").font(.system(size: 12, weight: .semibold))
                    Text("z. B. „Termin passt, Angebot kommt bis Freitag“").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button { beantworten = false } label: { Label("Schließen", systemImage: "xmark") }
                        .buttonStyle(FlatButtonStyle())
                        .font(.system(size: 11))
                        .ohneFokus()
                }
                .padding(.horizontal, 15)
                .frame(height: 34)
                .background(Theme.panel)
                .overlay(Rectangle().fill(Theme.border).frame(height: 1), alignment: .top)
                editor($infoText)
                    .frame(height: 110)
            }

            HStack(spacing: 10) {
                // 1. Klick: Infofeld öffnen · 2. Klick: Antwort schreiben
                Button {
                    if beantworten { starte(.beantworten) } else { beantworten = true }
                } label: {
                    Label(beantworten ? "Antwort schreiben" : "Beantworten", systemImage: "arrowshape.turn.up.left")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(FlatButtonStyle(prominent: beantworten))
                .keyboardShortcut(.return, modifiers: [.command, .option])
                .disabled(beantworten && !kannArbeiten)
                .help(beantworten ? "Antwort schreiben (⌥⌘↩)" : "Infofeld öffnen und Antwort vorbereiten (⌥⌘↩)")

                Button { beantworten = false; starte(.korrigieren) } label: {
                    Label("Korrigieren", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .buttonStyle(FlatButtonStyle())
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(!kannArbeiten)
                .help("Rechtschreibung und Grammatik (⌘↩)")

                Button { beantworten = false; starte(.umformulieren) } label: {
                    Label("Umformulieren", systemImage: "arrow.triangle.2.circlepath").frame(maxWidth: .infinity)
                }
                .buttonStyle(FlatButtonStyle(prominent: !beantworten))
                .keyboardShortcut(.return, modifiers: [.command, .shift])
                .disabled(!kannArbeiten)
                .help("Klarer und prägnanter (⇧⌘↩)")
            }
            .font(.system(size: 13, weight: .semibold))
            .ohneFokus()
            .padding(12)
            .background(Theme.panel)
        }
        .frame(minWidth: 0, maxWidth: .infinity)     // beide Hälften immer gleich breit
    }

    // MARK: Rechter Bereich – Ergebnis

    private var rechterBereich: some View {
        VStack(spacing: 0) {
            bereichsKopf(titel: beantworten ? "Antwort" : "Ergebnis",
                         symbol: beantworten ? "arrowshape.turn.up.left" : "text.badge.checkmark",
                         zusatz: zaehler(outputText)) { kompakt in
                Button { alsBeispielMerken() } label: {
                    Label(kompakt ? "Merken" : "Als Beispiel merken", systemImage: "star")
                }
                .buttonStyle(KopfButtonStyle())
                .disabled(!kannMerken)
                .help("Als Beispiel merken: speichert deine von Hand geänderte Fassung unter „Mein Stil“")
                .accessibilityLabel("Als Beispiel merken")
                Button { kopieren() } label: { Label("Kopieren", systemImage: "doc.on.doc") }
                    .buttonStyle(KopfButtonStyle())
                    .disabled(outputText.isEmpty)
                    .help("Ergebnis in die Zwischenablage kopieren")
                Button { outputText = "" } label: { Label("Leeren", systemImage: "xmark") }
                    .buttonStyle(KopfButtonStyle())
                    .disabled(outputText.isEmpty)
                    .help("Rechtes Feld leeren")
            }

            editor($outputText)

            HStack {
                Button { kopieren() } label: {
                    Label("In Zwischenablage kopieren", systemImage: "doc.on.doc").frame(maxWidth: .infinity)
                }
                .buttonStyle(FlatButtonStyle(prominent: true))
                .font(.system(size: 13, weight: .semibold))
                .disabled(outputText.isEmpty)
            }
            .padding(12)
            .background(Theme.panel)
        }
        .frame(minWidth: 0, maxWidth: .infinity)     // beide Hälften immer gleich breit
    }

    // MARK: Bausteine

    /// Blaue Kopfleiste wie „Auf diesem Mac“ / „Auf dem Server“.
    /// Wird es eng, fällt zuerst der Zähler weg, dann werden Knöpfe kürzer (`kompakt`).
    private func bereichsKopf<Knoepfe: View>(titel: String, symbol: String, zusatz: String,
                                            @ViewBuilder knoepfe: @escaping (Bool) -> Knoepfe) -> some View {
        func zeile(mitZaehler: Bool, kompakt: Bool) -> some View {
            HStack(spacing: 10) {
                Label(titel, systemImage: symbol).font(.headline)
                if mitZaehler {
                    Text(zusatz)
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.8))
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
                knoepfe(kompakt)
            }
            .lineLimit(1)
        }
        return ViewThatFits(in: .horizontal) {
            zeile(mitZaehler: true, kompakt: false)
            zeile(mitZaehler: false, kompakt: false)
            zeile(mitZaehler: false, kompakt: true)
        }
        .padding(.horizontal, 15)
        .frame(height: 42)
        .foregroundStyle(Color.white)
        .background(Theme.blau)
    }

    private func unterKopf(_ titel: String, hilfe: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
            Text(titel).font(.system(size: 12, weight: .semibold))
            Text(hilfe).font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 15)
        .frame(height: 30)
        .background(Theme.panel)
        .overlay(Rectangle().fill(Theme.border).frame(height: 1), alignment: .top)
    }

    private func editor(_ text: Binding<String>) -> some View {
        TextEditor(text: text)
            .font(.system(size: schrift))
            .lineSpacing(schrift * 0.3)          // etwas mehr Luft zwischen den Zeilen
            .foregroundStyle(Color.white)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Theme.editor)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func zaehler(_ text: String) -> String {
        let woerter = text.split { $0.isWhitespace || $0.isNewline }.count
        return "\(text.count) Zeichen · \(woerter) Wörter"
    }

    // MARK: Statusleiste

    private var statusLeiste: some View {
        HStack(spacing: 8) {
            if isLoading { ProgressView().controlSize(.small) }
            Circle()
                .fill(verbunden ? Color.green : Color.secondary.opacity(0.5))
                .frame(width: 7, height: 7)
            Text(statusMessage)
                .foregroundStyle(statusColor)
                .lineLimit(1)
            Spacer()
            Text("⌥⌘↩ Beantworten · ⌘↩ Korrigieren · ⇧⌘↩ Umformulieren · ⌘N leert alles")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .font(.system(size: 13))
        .padding(.horizontal, 15)
        .frame(height: 32)
        .background(Theme.panel)
    }

    // MARK: Aktionen

    private func starte(_ aktion: Aktion) {
        guard !inputText.isEmpty else {
            updateStatus("Bitte gib einen Text ein.", color: .red)
            return
        }

        // WICHTIG: Passwörter, Tokens usw. entfernen, bevor irgendetwas an Claude geht
        let gefiltert = GeheimnisFilter.bereinige(inputText)
        let infosGefiltert = GeheimnisFilter.bereinige(aktion == .beantworten ? infoText : "")
        let alleFunde = gefiltert.funde + infosGefiltert.funde
        let filterHinweis = alleFunde.isEmpty ? "" :
            "  –  \(alleFunde.count) vertrauliche Angabe(n) vor dem Senden entfernt (\(Set(alleFunde).sorted().joined(separator: ", ")))"

        let prompt = Auftrag.prompt(aktion: aktion, text: gefiltert.text, anrede: anrede, stil: stil,
                                    einfacherErklaeren: einfacherErklaeren, fazit: fazit,
                                    infos: infosGefiltert.text)

        isLoading = true
        switch aktion {
        case .korrigieren: updateStatus("Text wird korrigiert …" + filterHinweis, color: .primary)
        case .umformulieren: updateStatus("Text wird umformuliert …" + filterHinweis, color: .primary)
        case .beantworten: updateStatus("Antwort wird geschrieben …" + filterHinweis, color: .primary)
        }

        outputText = ""
        letztesErgebnis = ""
        anfrageNummer += 1
        let meineNummer = anfrageNummer
        claude.ausfuehren(prompt: prompt, systemPrompt: Auftrag.systemPrompt(mitRegeln: regeln.fuerClaude, stilprofil: stilSpeicher.stilprofil,
                                                              beispiele: stilSpeicher.beispieleFuerClaude, aktion: aktion),
                          modell: modell,
                          effort: aktion == .beantworten ? "medium" : "low",
                          teilText: { stueck in
                              if meineNummer == anfrageNummer { outputText += stueck }
                          }) { result in
            guard meineNummer == anfrageNummer else { return }   // inzwischen gelöscht
            isLoading = false
            switch result {
            case .success(let text):
                outputText = aktion == .korrigieren ? text : Absaetze.ordne(text)
                letztesErgebnis = outputText
                updateStatus("Fertig." + filterHinweis, color: alleFunde.isEmpty ? .green : .orange)
            case .failure(let error):
                updateStatus("Fehler: \(error.localizedDescription)", color: .red)
            }
        }
    }

    /// Löscht Nachricht, Infos und Ergebnis. Einstellungen (Anrede, Stil, Häkchen, Modell) bleiben.
    private func allesLoeschen() {
        anfrageNummer += 1          // laufende Antwort nicht mehr anzeigen
        inputText = ""
        infoText = ""
        outputText = ""
        letztesErgebnis = ""
        isLoading = false
        updateStatus("Bereit", color: .primary)
    }

    /// Nur wenn das Ergebnis von Claude stammt und von Hand geändert wurde, ist es wirklich die eigene Fassung.
    private var kannMerken: Bool {
        !isLoading && !letztesErgebnis.isEmpty && outputText != letztesErgebnis
            && !outputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func alsBeispielMerken() {
        guard kannMerken else { return }
        if stilSpeicher.merken(outputText) {
            letztesErgebnis = outputText      // dieselbe Fassung nicht doppelt speichern
            updateStatus("Als Beispiel gespeichert – gilt ab der nächsten Anfrage.", color: .green)
        } else {
            updateStatus(stilSpeicher.meldung, color: .red)
        }
    }

    private func einfuegen() {
        if let text = NSPasteboard.general.string(forType: .string) {
            inputText = text
        }
    }

    private func kopieren() {
        guard !outputText.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(outputText, forType: .string)
        updateStatus("In die Zwischenablage kopiert.", color: .green)
    }

    private func updateStatus(_ message: String, color: Color) {
        statusMessage = message
        statusColor = color
    }
}
