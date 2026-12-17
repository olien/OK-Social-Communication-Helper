import SwiftUI
import AppKit

/// Die Tabs oben im Fenster.
enum Bereich: String, CaseIterable, Hashable {
    case texte, regeln, meinStil, einstellungen, hilfe
    var titel: String {
        switch self {
        case .texte: return "Texte"
        case .regeln: return "Regeln"
        case .meinStil: return "Mein Stil"
        case .einstellungen: return "Einstellungen"
        case .hilfe: return "Hilfe"
        }
    }
}

// MARK: - Einstellungen

struct EinstellungenView: View {
    @ObservedObject var claude: ClaudeVerbindung
    @Binding var modell: String
    var onQuit: () -> Void

    @AppStorage(Unterschrift.duSchluessel) private var nameDu: String = ""
    @AppStorage(Unterschrift.sieSchluessel) private var nameSie: String = ""
    @AppStorage(Schrift.schluessel) private var schrift: Double = Schrift.standard

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {

                karte("Konto", symbol: "person.crop.circle") {
                    HStack(spacing: 8) {
                        Circle().fill(verbunden ? Color.green : Color.orange).frame(width: 8, height: 8)
                        Text(claude.statusText).font(.system(size: 13, weight: .semibold))
                    }
                    if !claude.hinweis.isEmpty {
                        Text(claude.hinweis).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                    }
                    Text("Die Anmeldung läuft über Claude Code mit deinem Claude-Konto – kein API-Key. Die App selbst speichert keine Zugangsdaten.")
                        .font(.caption).foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        switch claude.status {
                        case .verbunden:
                            Button("Abmelden") { claude.abmelden() }.buttonStyle(FlatButtonStyle())
                        case .nichtAngemeldet:
                            Button("Mit Claude verbinden") { claude.anmelden() }.buttonStyle(FlatButtonStyle(prominent: true))
                        case .meldeAn:
                            Button("Im Terminal anmelden") { claude.imTerminalAnmelden() }.buttonStyle(FlatButtonStyle())
                            Button("Abbrechen") { claude.anmeldungAbbrechen() }.buttonStyle(FlatButtonStyle())
                        case .claudeFehlt:
                            Button("Claude Code installieren") { claude.installieren() }.buttonStyle(FlatButtonStyle(prominent: true))
                        case .pruefe:
                            ProgressView().controlSize(.small)
                        }
                        Button("Verbindung prüfen") { claude.pruefen() }.buttonStyle(FlatButtonStyle())
                    }
                }

                karte("Modell", symbol: "cpu") {
                    KapselAuswahl(werte: ["haiku", "sonnet", "opus"],
                                  titel: { $0 == "haiku" ? "Haiku" : ($0 == "opus" ? "Opus" : "Sonnet") },
                                  auswahl: $modell)
                    zeile("Haiku", "Am schnellsten. Für reine Rechtschreib- und Grammatikkorrektur reicht es fast immer.")
                    zeile("Sonnet", "Die beste Mischung aus Tempo und Qualität. Empfehlung als Standard, gerade fürs Umformulieren.")
                    zeile("Opus", "Das stärkste Modell und am langsamsten. Lohnt sich bei anspruchsvollen Texten, wo Ton und Feinheiten wichtig sind.")
                }

                karte("Darstellung", symbol: "textformat.size") {
                    HStack(spacing: 12) {
                        Text("Schriftgröße der Textfelder").frame(width: 190, alignment: .leading)
                        KapselAuswahl(werte: Schrift.stufen, titel: { Schrift.titel($0) }, auswahl: $schrift)
                    }
                    Text("Beispieltext in dieser Größe – so sehen deine Texte in den Eingabefeldern aus.")
                        .font(.system(size: schrift))
                        .foregroundStyle(Color.white)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: UI.radius).fill(Theme.editor))
                    Text("Tastenkürzel: ⌘+ größer · ⌘− kleiner · ⌘0 Standard")
                        .font(.caption).foregroundStyle(.secondary)
                }

                karte("Unterschrift unter Antworten", symbol: "signature") {
                    HStack(spacing: 10) {
                        Text("Per Du").frame(width: 70, alignment: .leading)
                        TextField(Unterschrift.duBeispiel, text: $nameDu).flatField().frame(width: 260)
                    }
                    HStack(spacing: 10) {
                        Text("Per Sie").frame(width: 70, alignment: .leading)
                        TextField(Unterschrift.sieBeispiel, text: $nameSie).flatField().frame(width: 260)
                    }
                    Text("Bei Anrede „Wie im Text“ wird je nachdem unterschrieben, ob der Absender duzt oder siezt. Sind beide Felder leer, enden Antworten ohne Namen.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                karte("Datenschutz & Sicherheit", symbol: "lock.shield") {
                    zeile("Passwörter", "Passwörter, Tokens und Schlüssel werden vor dem Senden durch [ENTFERNT] ersetzt.")
                    zeile("Kein Zugriff", "Claude bekommt nur den Text: keine Werkzeuge, keine Connectoren, keine Hooks, leerer Arbeitsordner.")
                    zeile("Inkognito", "Kein Gesprächsverlauf, keine Eingabe-Historie, erscheint nicht in den Chats auf claude.ai.")
                    zeile("Eingaben", "Werden beim Schließen des Fensters gelöscht.")
                    zeile("Mein Stil", "Beispiele und Stilprofil bleiben auf dem Mac gespeichert. Beim Umformulieren und Beantworten gehen die aktiven Beispiele mit an Claude.")
                }

                karte("App", symbol: "info.circle") {
                    Text("\(AppInfo.name) · Version \(AppInfo.version) (Build \(AppInfo.build))")
                        .font(.system(size: 13))
                    Button("\(AppInfo.name) beenden") { onQuit() }.buttonStyle(FlatButtonStyle())
                }
            }
            .padding(20)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.editor)
    }

    private var verbunden: Bool {
        if case .verbunden = claude.status { return true }
        return false
    }

    private func karte<Inhalt: View>(_ titel: String, symbol: String, @ViewBuilder _ inhalt: () -> Inhalt) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(titel, systemImage: symbol).font(.headline)
            inhalt()
        }
        .font(.system(size: 13))
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UI.radius).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: UI.radius).stroke(Theme.border))
    }

    private func zeile(_ titel: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(titel).font(.system(size: 13, weight: .semibold)).frame(width: 100, alignment: .leading)
            Text(text).foregroundStyle(Theme.text).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Abfrage der Unterschrift beim ersten Start

struct UnterschriftAbfrage: View {
    var onFertig: () -> Void

    @AppStorage(Unterschrift.duSchluessel) private var nameDu: String = ""
    @AppStorage(Unterschrift.sieSchluessel) private var nameSie: String = ""
    // Entwürfe: gespeichert wird erst beim Klick auf „Speichern“
    @State private var entwurfDu: String = ""
    @State private var entwurfSie: String = ""

    private var leer: Bool {
        (entwurfDu + entwurfSie).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Wie möchtest du unterschreiben?", systemImage: "signature").font(.headline)
            Text("Der Name steht unter Antworten, die die App für dich schreibt. Du kannst ihn jederzeit unter „Einstellungen“ ändern.")
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Text("Per Du").frame(width: 70, alignment: .leading)
                TextField(Unterschrift.duBeispiel, text: $entwurfDu).flatField()
            }
            HStack(spacing: 10) {
                Text("Per Sie").frame(width: 70, alignment: .leading)
                TextField(Unterschrift.sieBeispiel, text: $entwurfSie).flatField()
            }
            HStack(spacing: 10) {
                Spacer()
                Button("Ohne Namen fortfahren") { onFertig() }.buttonStyle(FlatButtonStyle())
                Button("Speichern") {
                    nameDu = entwurfDu.trimmingCharacters(in: .whitespacesAndNewlines)
                    nameSie = entwurfSie.trimmingCharacters(in: .whitespacesAndNewlines)
                    onFertig()
                }
                .buttonStyle(FlatButtonStyle(prominent: true))
                .keyboardShortcut(.defaultAction)
                .disabled(leer)
            }
        }
        .font(.system(size: 13))
        .padding(20)
        .frame(width: 460)
        .background(RoundedRectangle(cornerRadius: UI.radius).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: UI.radius).stroke(Theme.border))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.editor)
    }
}

extension View {
    /// Textfeld mit 3-px-Rahmen (wie in der Dateiverschiebesoftware).
    func flatField() -> some View {
        textFieldStyle(.plain)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: UI.radius).fill(Theme.input))
            .overlay(RoundedRectangle(cornerRadius: UI.radius).stroke(Theme.border, lineWidth: 1))
    }
}

// MARK: - Hilfe (README und Changelog aus dem App-Paket)

struct HilfeView: View {
    enum Dokument: String, CaseIterable, Hashable {
        case anleitung, changelog
        var titel: String { self == .anleitung ? "Anleitung" : "Changelog" }
        var datei: String { self == .anleitung ? "README" : "CHANGELOG" }
    }
    @State private var dokument: Dokument = .anleitung

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Hilfe", systemImage: "questionmark.circle").font(.headline)
                Spacer()
                KapselAuswahl(werte: Dokument.allCases, titel: { $0.titel }, auswahl: $dokument)
            }
            .padding(.horizontal, 15)
            .frame(height: 42)
            .foregroundStyle(Color.white)
            .background(Theme.blau)

            ScrollView {
                MarkdownAnsicht(text: inhalt(dokument))
                    .padding(24)
                    .frame(maxWidth: 820, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .background(Theme.editor)
        }
    }

    private func inhalt(_ d: Dokument) -> String {
        guard let url = Bundle.main.url(forResource: d.datei, withExtension: "md"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return "# \(d.titel)\n\nDie Datei \(d.datei).md wurde im App-Paket nicht gefunden. Bitte die App mit `./build.sh install` neu bauen."
        }
        return text
    }
}

/// Einfache Markdown-Darstellung: Überschriften, Listen, Tabellen, Code-Blöcke, Fett/Kursiv/Code/Links.
struct MarkdownAnsicht: View {
    let text: String

    private enum Block {
        case ueberschrift(Int, String)
        case absatz(String)
        case liste(String)
        case code(String)
        case tabelle([[String]])
        case linie
    }

    private var bloecke: [Block] {
        var ergebnis: [Block] = []
        var zeilen = text.components(separatedBy: "\n")[...]
        while let zeile = zeilen.first {
            zeilen = zeilen.dropFirst()
            let z = zeile.trimmingCharacters(in: .whitespaces)
            if z.hasPrefix("```") {
                var code: [String] = []
                while let c = zeilen.first {
                    zeilen = zeilen.dropFirst()
                    if c.trimmingCharacters(in: .whitespaces).hasPrefix("```") { break }
                    code.append(c)
                }
                ergebnis.append(.code(code.joined(separator: "\n")))
            } else if z.hasPrefix("|") {
                var tabelle: [[String]] = [zelle(z)]
                while let t = zeilen.first, t.trimmingCharacters(in: .whitespaces).hasPrefix("|") {
                    zeilen = zeilen.dropFirst()
                    let tz = t.trimmingCharacters(in: .whitespaces)
                    if tz.replacingOccurrences(of: "|", with: "").allSatisfy({ "-: ".contains($0) }) { continue }
                    tabelle.append(zelle(tz))
                }
                ergebnis.append(.tabelle(tabelle))
            } else if z.hasPrefix("#") {
                let ebene = z.prefix(while: { $0 == "#" }).count
                ergebnis.append(.ueberschrift(ebene, z.dropFirst(ebene).trimmingCharacters(in: .whitespaces)))
            } else if z.hasPrefix("- ") || z.hasPrefix("* ") {
                ergebnis.append(.liste(String(z.dropFirst(2))))
            } else if z == "---" {
                ergebnis.append(.linie)
            } else if !z.isEmpty {
                ergebnis.append(.absatz(z))
            }
        }
        return ergebnis
    }

    private func zelle(_ z: String) -> [String] {
        z.trimmingCharacters(in: CharacterSet(charactersIn: "| "))
            .components(separatedBy: "|")
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    private func inline(_ s: String) -> Text {
        if let a = try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
            return Text(a)
        }
        return Text(s)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(bloecke.enumerated()), id: \.offset) { _, block in
                switch block {
                case .ueberschrift(let ebene, let t):
                    inline(t)
                        .font(.system(size: ebene == 1 ? 22 : (ebene == 2 ? 17 : 14), weight: .bold))
                        .padding(.top, ebene == 1 ? 0 : 10)
                case .absatz(let t):
                    inline(t).font(.system(size: 13)).foregroundStyle(Theme.text)
                case .liste(let t):
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("•")
                        inline(t)
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text)
                case .code(let c):
                    Text(c)
                        .font(.system(size: 12, design: .monospaced))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: UI.radius).fill(Theme.panel))
                case .tabelle(let zeilen):
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(zeilen.enumerated()), id: \.offset) { nr, zellen in
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(Array(zellen.enumerated()), id: \.offset) { sp, inhalt in
                                    inline(inhalt)
                                        .font(.system(size: 12, weight: nr == 0 ? .semibold : .regular))
                                        .frame(width: sp == zellen.count - 1 ? nil : 170, alignment: .leading)
                                        .frame(maxWidth: sp == zellen.count - 1 ? .infinity : nil, alignment: .leading)
                                }
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                            .background(nr == 0 ? Theme.panel : (nr % 2 == 0 ? Theme.panel.opacity(0.5) : Color.clear))
                        }
                    }
                    .overlay(RoundedRectangle(cornerRadius: UI.radius).stroke(Theme.border))
                case .linie:
                    Divider()
                }
            }
        }
    }
}
