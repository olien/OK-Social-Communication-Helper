import SwiftUI
import AppKit

// MARK: - Mein Stil: echte Beispiele und Stilprofil

/// Ein selbst geschriebener Text, an dem sich Claude beim Formulieren orientiert.
struct StilBeispiel: Codable, Identifiable, Hashable {
    static let eigen = "eigen"
    static let korrektur = "korrektur"

    var id: UUID
    var titel: String        // z. B. „Kunde per Sie – Terminbestätigung“
    var text: String
    var quelle: String       // "eigen" (selbst eingefügt) oder "korrektur" (aus „Als Beispiel merken“)
    var datum: Date
    var aktiv: Bool          // nur aktive Beispiele gehen an Claude

    /// Titel aus der ersten nicht leeren Zeile, höchstens 50 Zeichen.
    static func titel(aus text: String) -> String {
        let zeile = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? "Neues Beispiel"
        return String(zeile.prefix(50))
    }
}

/// Lädt und speichert `Beispiele.json` und `Stilprofil.md` (im selben Ordner wie die Regeln).
/// Die Entwürfe liegen hier und nicht in der Ansicht, damit beim Wechsel des Reiters nichts verloren geht.
final class StilSpeicher: ObservableObject {
    static let maxAktive = 6
    static let maxZeichen = 1500

    @Published private(set) var beispiele: [StilBeispiel] = []   // neueste zuerst
    @Published private(set) var stilprofil: String = ""

    @Published private(set) var auswahl: UUID?
    @Published var entwurfTitel: String = ""
    @Published var entwurfText: String = ""
    @Published var profilEntwurf: String = ""
    @Published var leitetAb = false
    @Published var meldung: String = ""

    private let beispielDatei: URL
    private let profilDatei: URL

    init(ordner: URL = RegelSpeicher.ordner) {
        beispielDatei = ordner.appendingPathComponent("Beispiele.json")
        profilDatei = ordner.appendingPathComponent("Stilprofil.md")
        laden()
    }

    // MARK: Laden und Speichern

    func laden() {
        beispiele = []
        if FileManager.default.fileExists(atPath: beispielDatei.path) {
            do {
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                beispiele = try decoder.decode([StilBeispiel].self, from: Data(contentsOf: beispielDatei))
                    .sorted { $0.datum > $1.datum }
            } catch {
                // Leer starten, die defekte Datei aber aufheben statt sie später zu überschreiben
                let name = "Beispiele-defekt-\(Int(Date().timeIntervalSince1970)).json"
                let ziel = beispielDatei.deletingLastPathComponent().appendingPathComponent(name)
                try? FileManager.default.moveItem(at: beispielDatei, to: ziel)
                meldung = "Beispiele.json war nicht lesbar und liegt jetzt als \(name) im selben Ordner."
            }
        }
        stilprofil = (try? String(contentsOf: profilDatei, encoding: .utf8)) ?? ""
        profilEntwurf = stilprofil
        zeige(beispiele.first)
    }

    /// Schreibt zuerst die Datei; nur wenn das klappt, ändert sich auch die Liste.
    @discardableResult
    private func uebernehmen(_ neu: [StilBeispiel]) -> Bool {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(neu).write(to: beispielDatei, options: .atomic)
            beispiele = neu
            return true
        } catch {
            meldung = "Speichern fehlgeschlagen: \(error.localizedDescription)"
            return false
        }
    }

    @discardableResult
    func profilSpeichern() -> Bool {
        do {
            try profilEntwurf.write(to: profilDatei, atomically: true, encoding: .utf8)
            stilprofil = profilEntwurf
            meldung = "Stilprofil gespeichert – gilt ab der nächsten Anfrage."
            return true
        } catch {
            meldung = "Speichern fehlgeschlagen: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: Beispiele bearbeiten

    private var gewaehlt: StilBeispiel? { beispiele.first { $0.id == auswahl } }
    var entwurfGeaendert: Bool {
        guard let b = gewaehlt else { return false }
        return b.titel != entwurfTitel || b.text != entwurfText
    }
    var profilGeaendert: Bool { profilEntwurf != stilprofil }
    var anzahlAktiv: Int { beispiele.filter(\.aktiv).count }

    private func zeige(_ b: StilBeispiel?) {
        auswahl = b?.id
        entwurfTitel = b?.titel ?? ""
        entwurfText = b?.text ?? ""
    }

    /// Wechselt das Beispiel. Offene Änderungen werden vorher gespeichert; klappt das nicht, bleibt die Auswahl.
    func waehle(_ b: StilBeispiel) {
        guard b.id != auswahl else { return }
        if entwurfGeaendert && !entwurfSpeichern() { return }
        meldung = ""
        zeige(b)
    }

    @discardableResult
    func entwurfSpeichern() -> Bool {
        guard let i = beispiele.firstIndex(where: { $0.id == auswahl }) else { return false }
        var neu = beispiele
        let titel = entwurfTitel.trimmingCharacters(in: .whitespacesAndNewlines)
        neu[i].titel = titel.isEmpty ? StilBeispiel.titel(aus: entwurfText) : titel
        neu[i].text = entwurfText
        guard uebernehmen(neu) else { return false }
        entwurfTitel = neu[i].titel
        meldung = "Beispiel gespeichert – gilt ab der nächsten Anfrage."
        return true
    }

    /// Legt ein leeres Beispiel an und öffnet es im Editor.
    func neuesBeispiel() {
        if entwurfGeaendert && !entwurfSpeichern() { return }
        let b = StilBeispiel(id: UUID(), titel: "Neues Beispiel", text: "", quelle: StilBeispiel.eigen,
                             datum: Date(), aktiv: true)
        if uebernehmen([b] + beispiele) { meldung = ""; zeige(b) }
    }

    /// „Als Beispiel merken“: die von Hand geänderte Fassung. Der offene Entwurf bleibt unberührt.
    func merken(_ text: String) -> Bool {
        let b = StilBeispiel(id: UUID(), titel: StilBeispiel.titel(aus: text), text: text,
                             quelle: StilBeispiel.korrektur, datum: Date(), aktiv: true)
        guard uebernehmen([b] + beispiele) else { return false }
        if auswahl == nil { zeige(b) }
        return true
    }

    func auswahlLoeschen() {
        guard let i = beispiele.firstIndex(where: { $0.id == auswahl }) else { return }
        var neu = beispiele
        neu.remove(at: i)
        if uebernehmen(neu) {
            meldung = "Beispiel gelöscht."
            zeige(neu.isEmpty ? nil : neu[min(i, neu.count - 1)])
        }
    }

    func setzeAktiv(_ id: UUID, _ aktiv: Bool) {
        guard let i = beispiele.firstIndex(where: { $0.id == id }) else { return }
        var neu = beispiele
        neu[i].aktiv = aktiv
        uebernehmen(neu)
    }

    // MARK: Inhalt für Claude

    /// Die neuesten aktiven Beispiele. WICHTIG: erst Geheimnisse entfernen, dann kürzen –
    /// ein halb abgeschnittener Schlüssel würde vom Filter sonst nicht mehr erkannt.
    var beispieleFuerClaude: [String] {
        beispiele
            .filter { $0.aktiv && !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { $0.datum > $1.datum }
            .prefix(Self.maxAktive)
            .map { b in
                let sauber = GeheimnisFilter.bereinige(b.text.trimmingCharacters(in: .whitespacesAndNewlines)).text
                return String(sauber.prefix(Self.maxZeichen))
            }
    }

    /// Lässt Claude aus den aktiven Beispielen ein Stilprofil schreiben. Es landet nur im Entwurf.
    func stilAbleiten(mit claude: ClaudeVerbindung) {
        if entwurfGeaendert && !entwurfSpeichern() { return }
        let texte = beispieleFuerClaude
        guard !leitetAb, !profilGeaendert, !texte.isEmpty else { return }
        leitetAb = true
        meldung = "Stil wird aus \(texte.count) Beispiel(en) abgeleitet …"
        claude.ausfuehren(prompt: Auftrag.stilprofilPrompt(beispiele: texte),
                          systemPrompt: Auftrag.stilprofilSystemPrompt,
                          modell: "sonnet", effort: "medium", teilText: { _ in }) { [weak self] ergebnis in
            guard let self else { return }
            self.leitetAb = false
            switch ergebnis {
            case .success(let text) where !text.isEmpty:
                self.profilEntwurf = text
                self.meldung = "Vorschlag fertig – bitte prüfen und mit „Stilprofil speichern“ übernehmen."
            case .success:
                self.meldung = "Claude hat kein Stilprofil geliefert. Bitte nochmal versuchen."
            case .failure(let fehler):
                self.meldung = "Fehler: \(fehler.localizedDescription)"
            }
        }
    }
}

// MARK: - Reiter „Mein Stil“

struct MeinStilView: View {
    @ObservedObject var speicher: StilSpeicher
    @ObservedObject var claude: ClaudeVerbindung
    @State private var loeschenBestaetigen = false
    @AppStorage(Schrift.schluessel) private var schrift: Double = Schrift.standard

    private var verbunden: Bool {
        if case .verbunden = claude.status { return true }
        return false
    }

    private static let datumFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "dd.MM.yyyy"
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            kopf
            HStack(spacing: 0) {
                liste.frame(width: 300)
                Rectangle().fill(Color.black).frame(width: 1)
                beispielEditor
            }
            .frame(maxHeight: .infinity)
            profilBereich
        }
        .onChange(of: speicher.auswahl) { _ in loeschenBestaetigen = false }
    }

    private var kopf: some View {
        HStack(spacing: 10) {
            Label("Mein Stil", systemImage: "signature").font(.headline)
            Text("\(speicher.beispiele.count) Beispiele · \(speicher.anzahlAktiv) aktiv")
                .font(.caption)
                .foregroundStyle(Color.white.opacity(0.85))
                .monospacedDigit()
            Spacer()
        }
        .padding(.horizontal, 15)
        .frame(height: 42)
        .foregroundStyle(Color.white)
        .background(Theme.blau)
    }

    // MARK: Liste

    private var liste: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(spacing: 0) {
                    if speicher.beispiele.isEmpty {
                        Text("Noch keine Beispiele. Füge Texte ein, die du selbst geschrieben hast.")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(15)
                    }
                    ForEach(speicher.beispiele) { zeile($0) }
                }
            }
            .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Button("Neues Beispiel") { speicher.neuesBeispiel() }
                        .buttonStyle(FlatButtonStyle())
                        .ohneFokus()
                    Button(loeschenBestaetigen ? "Wirklich löschen?" : "Löschen") {
                        if loeschenBestaetigen { speicher.auswahlLoeschen() }
                        loeschenBestaetigen.toggle()
                    }
                    .buttonStyle(FlatButtonStyle())
                    .ohneFokus()
                    .disabled(speicher.auswahl == nil)
                }
                .font(.system(size: 13))
                Text("Namen und Kundendaten vorher anonymisieren (z. B. „Herr X“). Höchstens \(StilSpeicher.maxAktive) aktive Beispiele werden mitgeschickt.")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel)
        }
        .background(Theme.editor)
    }

    private func zeile(_ b: StilBeispiel) -> some View {
        let gewaehlt = b.id == speicher.auswahl
        return HStack(spacing: 10) {
            Toggle("", isOn: Binding(get: { b.aktiv }, set: { speicher.setzeAktiv(b.id, $0) }))
                .toggleStyle(.checkbox)
                .labelsHidden()
                .ohneFokus()
                .help("Aktiv: wird bei Umformulieren und Beantworten mitgeschickt")
                .accessibilityLabel("\(b.titel) aktiv")
            Button { speicher.waehle(b) } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(b.titel)
                        .font(.system(size: 13, weight: gewaehlt ? .semibold : .regular))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                    Text("\(Self.datumFormat.string(from: b.datum)) · \(b.quelle == StilBeispiel.korrektur ? "aus Korrektur" : "eigenes")")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.text)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .ohneFokus()
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 8)
        .background(gewaehlt ? Theme.button : Color.clear)
        .overlay(Rectangle().fill(gewaehlt ? Theme.accent : Color.clear).frame(width: 3), alignment: .leading)
    }

    // MARK: Editor für das gewählte Beispiel

    private var beispielEditor: some View {
        VStack(spacing: 0) {
            if speicher.auswahl == nil {
                Text("Links „Neues Beispiel“ anklicken und einen eigenen Text einfügen.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HStack(spacing: 10) {
                    TextField("Titel, z. B. „Kunde per Sie – Terminbestätigung“", text: $speicher.entwurfTitel)
                        .flatField()
                    Button("Speichern") { speicher.entwurfSpeichern() }
                        .buttonStyle(FlatButtonStyle(prominent: true))
                        .ohneFokus()
                        .keyboardShortcut("s", modifiers: .command)
                        .disabled(!speicher.entwurfGeaendert)
                        .help("Beispiel speichern (⌘S)")
                }
                .font(.system(size: 13))
                .padding(12)
                .background(Theme.panel)
                editor($speicher.entwurfText)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.editor)
    }

    // MARK: Stilprofil

    private var profilBereich: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "text.quote")
                Text("Stilprofil").font(.system(size: 12, weight: .semibold))
                Text(speicher.profilGeaendert ? "nicht gespeichert" : "beschreibt, wie du schreibst")
                    .font(.caption).foregroundStyle(Theme.text)
                Spacer()
            }
            .padding(.horizontal, 15)
            .frame(height: 30)
            .background(Theme.panel)
            .overlay(Rectangle().fill(Theme.border).frame(height: 1), alignment: .top)

            editor($speicher.profilEntwurf)
                .frame(height: 130)
                .disabled(speicher.leitetAb)

            HStack(spacing: 10) {
                if speicher.leitetAb { ProgressView().controlSize(.small) }
                Text(speicher.meldung)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text)
                    .lineLimit(2)
                    .help(speicher.meldung)
                Spacer()
                Button("Stil aus Beispielen ableiten") { speicher.stilAbleiten(mit: claude) }
                    .buttonStyle(FlatButtonStyle(prominent: true))
                    .ohneFokus()
                    .disabled(!verbunden || speicher.leitetAb || speicher.profilGeaendert || speicher.anzahlAktiv == 0)
                    .help(!verbunden ? "Dafür muss Claude verbunden sein"
                          : speicher.profilGeaendert ? "Erst das geänderte Stilprofil speichern oder verwerfen"
                          : "Claude beschreibt deinen Stil anhand der aktiven Beispiele")
                Button("Verwerfen") { speicher.profilEntwurf = speicher.stilprofil; speicher.meldung = "" }
                    .buttonStyle(FlatButtonStyle())
                    .ohneFokus()
                    .disabled(!speicher.profilGeaendert || speicher.leitetAb)
                    .help("Zurück zum gespeicherten Stilprofil")
                Button("Stilprofil speichern") { speicher.profilSpeichern() }
                    .buttonStyle(FlatButtonStyle())
                    .ohneFokus()
                    .disabled(!speicher.profilGeaendert || speicher.leitetAb)
            }
            .font(.system(size: 13))
            .fixedSize(horizontal: false, vertical: true)
            .padding(12)
            .background(Theme.panel)
        }
    }

    private func editor(_ text: Binding<String>) -> some View {
        TextEditor(text: text)
            .font(.system(size: schrift))
            .lineSpacing(schrift * 0.3)
            .foregroundStyle(Color.white)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Theme.editor)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
