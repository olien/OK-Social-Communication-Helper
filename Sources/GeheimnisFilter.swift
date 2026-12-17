import Foundation

/// Entfernt Passwörter, Tokens, Schlüssel usw. aus dem Text, BEVOR er an Claude geht.
/// Gefundene Stellen werden durch [ENTFERNT] ersetzt.
enum GeheimnisFilter {

    struct Ergebnis {
        let text: String
        let funde: [String]          // Art der Funde, z. B. "Passwort", "GitHub-Token"
    }

    private struct Muster {
        let art: String
        let regex: NSRegularExpression
        let gruppe: Int              // 0 = ganzer Treffer, sonst nur diese Gruppe (der Wert)
    }

    private static func m(_ art: String, _ pattern: String, _ gruppe: Int = 0) -> Muster {
        Muster(art: art, regex: try! NSRegularExpression(pattern: pattern, options: []), gruppe: gruppe)
    }

    private static let muster: [Muster] = [
        m("Privater Schlüssel", #"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----[\s\S]*?-----END [A-Z0-9 ]*PRIVATE KEY-----"#),
        m("API-Key", #"\bsk-ant-[A-Za-z0-9_\-]{10,}"#),
        m("API-Key", #"\bsk-[A-Za-z0-9_\-]{20,}"#),
        m("GitHub-Token", #"\bgh[pousr]_[A-Za-z0-9]{20,}"#),
        m("GitHub-Token", #"\bgithub_pat_[A-Za-z0-9_]{20,}"#),
        m("GitLab-Token", #"\bglpat-[A-Za-z0-9_\-]{20,}"#),
        m("AWS-Schlüssel", #"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b"#),
        m("Google-API-Key", #"\bAIza[0-9A-Za-z_\-]{35}"#),
        m("Slack-Token", #"\bxox[abprs]-[A-Za-z0-9\-]{10,}"#),
        m("Stripe-Key", #"\b(?:sk|rk|pk)_(?:live|test)_[A-Za-z0-9]{16,}"#),
        m("JWT-Token", #"\beyJ[A-Za-z0-9_\-]{8,}\.[A-Za-z0-9_\-]{8,}\.[A-Za-z0-9_\-]{8,}"#),
        m("Bearer-Token", #"(?i)\bbearer\s+([A-Za-z0-9\-._~+/]{12,}=*)"#, 1),
        // Zugangsdaten in URLs: https://benutzer:passwort@host
        m("Passwort in URL", #"[A-Za-z][A-Za-z0-9+.\-]*://[^\s:/@]+:([^\s/@]+)@"#, 1),
        // passwort: xyz / password=xyz / token: xyz / api_key = "xyz"
        m("Passwort/Token", #"(?i)\b(?:pass(?:wort|wd|word)?|pwd|kennwort|secret|geheimnis|token|api[_\- ]?key|apikey|access[_\- ]?key|client[_\- ]?secret|auth[_\- ]?token|pin)\b\s*[:=]\s*["']?([^\s"',;]{3,})"#, 1),
        // „mein Passwort ist xyz“ / „the password is xyz“
        m("Passwort", #"(?i)\b(?:pass(?:wort|word)|kennwort|pin|token)\s+(?:ist|lautet|is|=)\s*:?\s*["']?([^\s"',;]{3,})"#, 1),
        // Sonstige lange Zufalls-Zeichenketten (mind. 32 Zeichen am Stück, Buchstaben UND Ziffern gemischt;
        // ohne „/“, damit normale Links und Pfade erhalten bleiben)
        m("Langer Schlüssel", #"\b(?=[A-Za-z0-9_\-+]*[0-9])(?=[A-Za-z0-9_\-+]*[A-Za-z])[A-Za-z0-9_\-+]{32,}={0,2}"#),
    ]

    static let platzhalter = "[ENTFERNT]"

    static func bereinige(_ eingabe: String) -> Ergebnis {
        var text = eingabe
        var funde: [String] = []

        for mu in muster {
            let ns = text as NSString
            let treffer = mu.regex.matches(in: text, options: [], range: NSRange(location: 0, length: ns.length))
            guard !treffer.isEmpty else { continue }

            var neu = text as NSString
            // von hinten nach vorne ersetzen, damit die Positionen stimmen
            for t in treffer.reversed() {
                let bereich = mu.gruppe == 0 ? t.range : t.range(at: mu.gruppe)
                guard bereich.location != NSNotFound else { continue }
                let alt = neu.substring(with: bereich)
                if alt == platzhalter { continue }
                neu = neu.replacingCharacters(in: bereich, with: platzhalter) as NSString
                funde.append(mu.art)
            }
            text = neu as String
        }
        return Ergebnis(text: text, funde: funde)
    }
}
