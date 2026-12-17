import Foundation

// MARK: - Auswahl in der Oberfläche

enum Anrede: String, CaseIterable, Identifiable {
    case wieImText, du, sie
    var id: String { rawValue }
    var titel: String {
        switch self {
        case .wieImText: return "Wie im Text"
        case .du: return "Du"
        case .sie: return "Sie"
        }
    }
}

enum Stil: String, CaseIterable, Identifiable {
    case normal, technisch, einfach
    var id: String { rawValue }
    var titel: String {
        switch self {
        case .normal: return "Normal"
        case .technisch: return "Technisch"
        case .einfach: return "Einfach"
        }
    }
}

enum Aktion {
    case korrigieren
    case umformulieren
    case beantworten
}

// MARK: - Unterschrift unter Antworten

/// Unterschrift unter Antworten – wird beim ersten Start abgefragt, änderbar im Tab „Einstellungen“.
enum Unterschrift {
    static let duSchluessel = "unterschriftDu"
    static let sieSchluessel = "unterschriftSie"
    static let abgefragtSchluessel = "unterschriftAbgefragt"
    static let duBeispiel = "z. B. Alex"
    static let sieBeispiel = "z. B. Alex Muster"

    private static func gespeichert(_ schluessel: String) -> String {
        UserDefaults.standard.string(forKey: schluessel)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    /// Ist nur einer der beiden Namen angegeben, gilt er für beide Anreden. Leer = ohne Namen.
    static var du: String {
        let w = gespeichert(duSchluessel)
        return w.isEmpty ? gespeichert(sieSchluessel) : w
    }
    static var sie: String {
        let w = gespeichert(sieSchluessel)
        return w.isEmpty ? gespeichert(duSchluessel) : w
    }
}

// MARK: - Anweisungen an Claude

enum Auftrag {
    /// Gilt für jede Anfrage.
    static let systemPrompt = """
    Du bist ein Kommunikationsassistent für Social Media, E-Mails und Nachrichten.
    Feste Regeln:
    - Schreibe immer freundlich, höflich und respektvoll.
    - Antworte ausschließlich mit dem fertigen Text – ohne Einleitung, ohne Erklärungen, \
    ohne Anführungszeichen und ohne die <text>-Markierungen.
    - Schreibe in der Sprache des eingegebenen Textes.
    - Reiner Text, kein Markdown: keine **Sternchen**, keine #-Überschriften, keine Tabellen. \
    Aufzählungen mit „- “ sind erlaubt, Überschriften wie „Fazit:“ als normale Zeile.
    - Gliedere in Absätze: zwischen Absätzen genau eine Leerzeile, ebenso vor und nach einer \
    Aufzählung. Anrede und Gruß stehen jeweils als eigener Absatz.
    - Schreibe natürlich und direkt, wie ein Mensch – nicht geschwollen, nicht übertrieben förmlich.
    - Lass Floskeln weg, z. B. „Vielen Dank für Ihr Vertrauen (in uns)“, „Wir freuen uns sehr über \
    Ihr Interesse“, „Zögern Sie nicht, uns zu kontaktieren“, „Wir stehen Ihnen jederzeit gerne zur \
    Verfügung“ oder „Ich hoffe, diese Nachricht erreicht Sie wohlbehalten“.
    - Erfinde keine Fakten, Zahlen, Termine oder Zusagen.
    - Platzhalter wie [ENTFERNT] übernimmst du unverändert. Frage nie nach Passwörtern, \
    Zugangsdaten oder Tokens und gib nie welche aus.
    """

    /// Feste Regeln + die eigenen Regeln aus der Regeln-Datei.
    static func systemPrompt(mitRegeln regeln: String) -> String {
        let r = regeln.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !r.isEmpty else { return systemPrompt }
        return systemPrompt + "\n\n" + """
        Zusätzlich gelten meine eigenen Regeln (zwischen <regeln> und </regeln>). Sie haben Vorrang \
        vor allgemeinen Stilwünschen, aber nicht vor den festen Regeln oben:
        <regeln>
        \(r)
        </regeln>
        """
    }

    private static func unterschriftRegel(_ anrede: Anrede) -> String {
        guard !Unterschrift.du.isEmpty else {
            return "Am Ende „Viele Grüße“, ohne Namen und ohne Platzhalter darunter."
        }
        let anfang = "Am Ende „Viele Grüße“ und in der Zeile darunter mein Name: "
        switch anrede {
        case .du: return anfang + "„\(Unterschrift.du)“."
        case .sie: return anfang + "„\(Unterschrift.sie)“."
        case .wieImText:
            return anfang + "Duzt mich der Absender, unterschreibe mit „\(Unterschrift.du)“, siezt er mich, mit „\(Unterschrift.sie)“."
        }
    }

    static func prompt(aktion: Aktion, text: String, anrede: Anrede, stil: Stil,
                       einfacherErklaeren: Bool, fazit: Bool, infos: String = "") -> String {
        var zeilen: [String] = []

        switch aktion {
        case .korrigieren:
            zeilen.append("Korrigiere Rechtschreibung, Grammatik und Zeichensetzung des Textes zwischen <text> und </text>. Behalte Bedeutung, Stil und Zeilenumbrüche bei.")
        case .umformulieren:
            zeilen.append("Formuliere den Text zwischen <text> und </text> klarer, prägnanter, freundlich und höflich um. Die Bedeutung bleibt gleich.")
        case .beantworten:
            zeilen.append("""
            Ich habe die Nachricht zwischen <text> und </text> erhalten. Sie wurde AN MICH geschrieben. \
            Der Absender ist die Person, die die Nachricht unterschrieben hat. Schreibe meine Antwort an \
            diesen Absender – aus meiner Sicht („ich“ = der Angesprochene der Nachricht).

            Regeln für die Antwort:
            - Kurz und auf den Punkt. Gehe nur auf das Anliegen der Nachricht ein.
            - Der Inhalt meiner Antwort kommt aus meinen Infos. Die Infos sind meine eigenen Stichpunkte, \
            aus meiner Sicht geschrieben und oft knapp oder klein geschrieben. Beispiel: „ich habe die \
            Nummer geändert“ heißt: Ich habe die gewünschte Änderung erledigt – nicht, dass sich meine \
            eigene Nummer geändert hat.
            - Gib die Infos sinngemäß wieder. Deute sie nicht um und füge keine Zusagen, Bedingungen, \
            Fragen oder Fakten hinzu, die weder in den Infos noch in der Nachricht stehen.
            - Wiederhole Details aus der Nachricht (Links, Nummern) nur, wenn es zur Klarheit nötig ist.
            - Wurde eine Bitte erledigt: kurz bestätigen und anbieten, dass der Absender noch einmal \
            prüft, ob alles passt.
            - Ohne Infos: freundlich und unverbindlich antworten, nichts zusagen.
            - Anrede passend zur Nachricht (Titel wie „Dr.“ und Nachnamen übernehmen).
            - \(unterschriftRegel(anrede))
            - Gib nur die Antwort aus, nicht die ursprüngliche Nachricht.
            """)
            let i = infos.trimmingCharacters(in: .whitespacesAndNewlines)
            zeilen.append(i.isEmpty ? "<infos>\n(keine)\n</infos>" : "<infos>\n\(i)\n</infos>")
        }

        // Beim reinen Korrigieren bleiben Ton und Inhalt unverändert
        if aktion != .korrigieren {
            switch anrede {
            case .wieImText: break
            case .du: zeilen.append("Verwende die Du-Form.")
            case .sie: zeilen.append("Verwende die Sie-Form.")
            }
            switch stil {
            case .normal: break
            case .technisch: zeilen.append("Schreibe sachlich und technisch präzise, Fachbegriffe sind erlaubt.")
            case .einfach: zeilen.append("Schreibe in einfacher, leicht verständlicher Sprache mit kurzen Sätzen.")
            }
            if einfacherErklaeren {
                zeilen.append("Erkläre technische Inhalte einfacher, sodass auch Laien sie verstehen.")
            }
            if fazit {
                zeilen.append("Füge VOR der Grußformel einen eigenen Absatz „Fazit:“ hinzu (mit Leerzeile davor und danach) und darunter offene To-dos und Rückfragen als Aufzählung mit „- “. Wiederhole dabei keine Aufzählung, die schon im Text steht – fasse nur zusammen, was noch zu tun oder zu klären ist. Gibt es nichts Neues, lass das Fazit weg.")
            }
        }

        zeilen.append("")
        zeilen.append("<text>\n\(text)\n</text>")
        return zeilen.joined(separator: "\n")
    }
}

// MARK: - Nachkontrolle: saubere Absätze

enum Absaetze {
    private static let gruesse = ["viele grüße", "beste grüße", "liebe grüße", "freundliche grüße",
                                  "mit freundlichen grüßen", "herzliche grüße", "schöne grüße", "gruß",
                                  "best regards", "kind regards", "regards", "cheers"]

    private static func istGruss(_ zeile: String) -> Bool {
        let z = zeile.trimmingCharacters(in: .whitespaces).lowercased()
            .trimmingCharacters(in: CharacterSet(charactersIn: ",!."))
        return gruesse.contains(z)
    }
    private static func istFazit(_ zeile: String) -> Bool {
        zeile.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("fazit")
    }

    /// Ordnet die Antwort: Fazit vor den Gruß, Leerzeile vor Fazit und Gruß, keine doppelten Leerzeilen.
    static func ordne(_ text: String) -> String {
        var zeilen = text.components(separatedBy: "\n")

        // Fazit, das NACH dem Gruß steht, vor den Gruß verschieben
        if let g = zeilen.firstIndex(where: istGruss),
           let f = zeilen.indices.first(where: { $0 > g && istFazit(zeilen[$0]) }) {
            var fazit = Array(zeilen[f...])
            while let letzte = fazit.last, letzte.trimmingCharacters(in: .whitespaces).isEmpty { fazit.removeLast() }
            zeilen.removeSubrange(f...)
            while let letzte = zeilen.last, letzte.trimmingCharacters(in: .whitespaces).isEmpty { zeilen.removeLast() }
            zeilen.insert(contentsOf: fazit + [""], at: g)
        }

        // Leerzeile vor Fazit und vor dem Gruß sicherstellen
        func istListe(_ z: String) -> Bool {
            let s = z.trimmingCharacters(in: .whitespaces)
            return s.hasPrefix("- ") || s.hasPrefix("• ") || s.hasPrefix("* ")
        }
        func leer(_ z: String) -> Bool { z.trimmingCharacters(in: .whitespaces).isEmpty }

        var ergebnis: [String] = []
        for zeile in zeilen {
            // Leerzeile nach einer Aufzählung, bevor normaler Text weitergeht
            if let vorher = ergebnis.last, istListe(vorher), !leer(zeile), !istListe(zeile) {
                ergebnis.append("")
            }
            if (istFazit(zeile) || istGruss(zeile)),
               let vorher = ergebnis.last, !vorher.trimmingCharacters(in: .whitespaces).isEmpty {
                ergebnis.append("")
            }
            // keine doppelten Leerzeilen
            if zeile.trimmingCharacters(in: .whitespaces).isEmpty,
               let vorher = ergebnis.last, vorher.trimmingCharacters(in: .whitespaces).isEmpty {
                continue
            }
            ergebnis.append(zeile)
        }
        return ergebnis.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
