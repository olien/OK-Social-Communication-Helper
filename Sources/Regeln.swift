import SwiftUI
import AppKit

/// Eigene Text- und Verhaltensregeln – wie eine CLAUDE.md, nur für diese App.
/// Gespeichert als Markdown-Datei unter
/// ~/Library/Application Support/OK Social Communication Helper/Regeln.md
final class RegelSpeicher: ObservableObject {
    @Published private(set) var text: String = ""

    static let ordner: URL = {
        let basis = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let ordner = basis.appendingPathComponent("OK Social Communication Helper", isDirectory: true)
        try? FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        return ordner
    }()
    static let datei = ordner.appendingPathComponent("Regeln.md")

    static let vorlage = """
    # Meine Regeln für Texte

    Diese Regeln gelten bei jeder Anfrage: Korrigieren, Umformulieren und Antworten.
    Am besten jede Regel als eigene Zeile mit „- “ davor. Zeilen mit # sind Überschriften.

    ## Ton
    - Freundlich und höflich, aber natürlich und direkt – nicht geschwollen.
    - Keine Floskeln wie „Vielen Dank für Ihr Vertrauen in uns“ oder „Zögern Sie nicht, uns zu kontaktieren“.
    - Lieber kurz als lang.

    ## Schreibweise
    - Keine Ausrufezeichen-Ketten, keine Emojis.

    ## Eigene Regeln
    - 
    """

    init() { laden() }

    func laden() {
        if let inhalt = try? String(contentsOf: Self.datei, encoding: .utf8) {
            text = inhalt
        } else {
            text = Self.vorlage
            try? Self.vorlage.write(to: Self.datei, atomically: true, encoding: .utf8)
        }
    }

    func speichern(_ neu: String) throws {
        try neu.write(to: Self.datei, atomically: true, encoding: .utf8)
        text = neu
    }

    /// Inhalt für Claude: leere Zeilen und reine Platzhalter („- “) fallen weg.
    var fuerClaude: String {
        text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { String($0) }
            .filter { zeile in
                let z = zeile.trimmingCharacters(in: .whitespaces)
                return !z.isEmpty && z != "-"
            }
            .joined(separator: "\n")
    }
}

/// Tab „Regeln“: Editor für die eigenen Regeln.
struct RegelnView: View {
    @ObservedObject var speicher: RegelSpeicher
    @State private var entwurf: String = ""
    @State private var meldung: String = ""
    @State private var geladen = false
    @AppStorage(Schrift.schluessel) private var schrift: Double = Schrift.standard

    private var geaendert: Bool { geladen && entwurf != speicher.text }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Label("Regeln für Texte", systemImage: "list.bullet.rectangle").font(.headline)
                Text(geaendert ? "nicht gespeichert" : "gelten bei jeder Anfrage · wie eine CLAUDE.md")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.85))
                Spacer()
                Button { NSWorkspace.shared.activateFileViewerSelecting([RegelSpeicher.datei]) } label: {
                    Label("Im Finder zeigen", systemImage: "folder")
                }
                .buttonStyle(KopfButtonStyle())
            }
            .padding(.horizontal, 15)
            .frame(height: 42)
            .foregroundStyle(Color.white)
            .background(Theme.blau)

            TextEditor(text: $entwurf)
                .font(.system(size: schrift, design: .monospaced))
                .foregroundStyle(Color.white)
                .scrollContentBackground(.hidden)
                .padding(12)
                .background(Theme.editor)
                .frame(maxHeight: .infinity)

            HStack(spacing: 10) {
                Text(meldung.isEmpty ? RegelSpeicher.datei.path : meldung)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                Spacer()
                Button("Vorlage einsetzen") { entwurf = RegelSpeicher.vorlage; meldung = "" }
                    .buttonStyle(FlatButtonStyle())
                    .help("Ersetzt den Text im Editor durch die Vorlage – gespeichert wird erst mit „Speichern“")
                Button("Änderungen verwerfen") { speicher.laden(); entwurf = speicher.text; meldung = "" }
                    .buttonStyle(FlatButtonStyle())
                    .disabled(!geaendert)
                Button("Speichern") {
                    do {
                        try speicher.speichern(entwurf)
                        meldung = "Gespeichert – gilt ab der nächsten Anfrage."
                    } catch {
                        meldung = "Speichern fehlgeschlagen: \(error.localizedDescription)"
                    }
                }
                .buttonStyle(FlatButtonStyle(prominent: true))
                .keyboardShortcut("s", modifiers: .command)
                .disabled(!geaendert)
            }
            .font(.system(size: 13))
            .padding(12)
            .background(Theme.panel)
        }
        .onAppear {
            if !geaendert {
                speicher.laden()          // falls die Datei außerhalb geändert wurde
                entwurf = speicher.text
            }
            geladen = true
        }
    }
}
