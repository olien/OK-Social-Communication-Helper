import SwiftUI
import AppKit

// Gleicher Look wie OK Dateiverschiebesoftware: flach, max. 3 px Eckenradius,
// Farben nach VS Code „Dark Modern“.

enum UI {
    static let radius: CGFloat = 3
}

enum Theme {
    private static func ns(_ hex: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
    static let editor = Color(nsColor: ns(0x1E1E1E))       // Hauptfläche
    static let panel = Color(nsColor: ns(0x252526))        // Leisten
    static let input = Color(nsColor: ns(0x3C3C3C))
    static let button = Color(nsColor: ns(0x3A3D41))
    static let border = Color(nsColor: ns(0x454545))
    static let accent = Color(nsColor: ns(0x0078D4))
    static let blau = Color(nsColor: ns(0x007ACC))          // Kopfleisten der Bereiche
    static let text = Color(nsColor: ns(0xCCCCCC))
}

struct FlatButtonStyle: ButtonStyle {
    var prominent = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .foregroundStyle(prominent ? Color.white : Color.primary)
            .background(RoundedRectangle(cornerRadius: UI.radius)
                .fill(prominent ? Theme.accent : Theme.button))
            .overlay(RoundedRectangle(cornerRadius: UI.radius)
                .stroke(prominent ? Color.clear : Theme.border, lineWidth: 1))
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .contentShape(Rectangle())
    }
}

/// Kleiner beschrifteter Knopf für die blauen Kopfleisten (weiße Schrift, halbtransparent hinterlegt).
struct KopfButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .foregroundStyle(Color.white)
            .background(RoundedRectangle(cornerRadius: UI.radius)
                .fill(Color.white.opacity(configuration.isPressed ? 0.3 : 0.16)))
            .overlay(RoundedRectangle(cornerRadius: UI.radius).stroke(Color.white.opacity(0.35)))
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(Rectangle())
    }
}

/// Flacher Umschalter: eckige, aneinanderliegende Felder (3 px Radius außen), keine Pillen.
struct KapselAuswahl<Wert: Hashable>: View {
    let werte: [Wert]
    let titel: (Wert) -> String
    @Binding var auswahl: Wert

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(werte.enumerated()), id: \.offset) { nr, w in
                let aktiv = auswahl == w
                if nr > 0 {
                    Rectangle().fill(Theme.border).frame(width: 1)
                }
                Button { auswahl = w } label: {
                    Text(titel(w))
                        .font(.system(size: 12, weight: aktiv ? .semibold : .regular))
                        .padding(.horizontal, 11)
                        .frame(maxHeight: .infinity)
                        .foregroundStyle(aktiv ? Color.white : Theme.text)
                        .background(aktiv ? Theme.accent : Theme.button)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .ohneFokus()
            }
        }
        .frame(height: 24)
        .clipShape(RoundedRectangle(cornerRadius: UI.radius))
        .overlay(RoundedRectangle(cornerRadius: UI.radius).stroke(Theme.border))
        .fixedSize(horizontal: true, vertical: false)
    }
}

/// Reiter für die Bereiche oben: nur Text, der aktive mit blauer Linie darunter.
struct ReiterLeiste<Wert: Hashable>: View {
    let werte: [Wert]
    let titel: (Wert) -> String
    @Binding var auswahl: Wert

    var body: some View {
        HStack(spacing: 22) {
            ForEach(werte, id: \.self) { w in
                let aktiv = auswahl == w
                Button { auswahl = w } label: {
                    VStack(spacing: 6) {
                        Text(titel(w))
                            .font(.system(size: 13, weight: aktiv ? .semibold : .regular))
                            .foregroundStyle(aktiv ? Color.white : Theme.text.opacity(0.8))
                        Rectangle()
                            .fill(aktiv ? Theme.accent : Color.clear)
                            .frame(height: 2)
                    }
                    .fixedSize()
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .ohneFokus()
            }
        }
    }
}

// MARK: - Nie einen Fokus-Rahmen zeigen

extension View {
    /// Schaltet den blauen Fokus-Ring von macOS für diese Ansicht und alles darin ab.
    @ViewBuilder
    func ohneFokusRahmen() -> some View {
        if #available(macOS 14.0, *) {
            self.focusEffectDisabled()
        } else {
            self
        }
    }

    /// Für Knöpfe, Reiter, Umschalter: nehmen keinen Tastaturfokus an → kein Rahmen.
    func ohneFokus() -> some View {
        self.focusable(false).ohneFokusRahmen()
    }
}

// MARK: - Schriftgröße der Textfelder

enum Schrift {
    static let schluessel = "schriftgroesse"
    static let standard: Double = 16
    static let stufen: [Double] = [13, 15, 16, 18, 21]
    static func titel(_ g: Double) -> String {
        switch g {
        case 13: return "Klein"
        case 15: return "Normal"
        case 16: return "Mittel"
        case 18: return "Groß"
        default: return "Sehr groß"
        }
    }
    /// Nächste / vorige Stufe für ⌘+ und ⌘−
    static func groesser(_ g: Double) -> Double { stufen.first { $0 > g } ?? stufen.last! }
    static func kleiner(_ g: Double) -> Double { stufen.last { $0 < g } ?? stufen.first! }
}
