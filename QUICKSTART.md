# OK Social Communication Helper – Schnellstart

Am einfachsten lädst du die [fertige App](https://github.com/olien/OK-Social-Communication-Helper/releases/latest), siehe [README](README.md).
Hier steht, wie du sie selbst baust.

## 1. Voraussetzungen (einmalig)
- macOS 13 oder neuer und ein Claude-Konto (Pro, Max, Team oder Enterprise)
- Xcode aus dem App Store: einmal öffnen, Lizenz bestätigen, dann im Terminal `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`
- Claude Code (falls schon installiert, z. B. für VS Code: überspringen):

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

## 2. App bauen und starten
```bash
git clone https://github.com/olien/OK-Social-Communication-Helper.git
cd OK-Social-Communication-Helper
./build.sh install
```
Die App landet in „Programme“ und startet. Sie hat kein Dock-Symbol: Klicke auf die **Sprechblase oben in der Menüleiste**.

## 3. Einrichten
1. **Unterschrift** eingeben (per Du / per Sie) oder „Ohne Namen fortfahren“.
2. Falls nötig **„Mit Claude verbinden“** klicken → Browser öffnet sich → anmelden → bestätigen. Ein API-Key ist nicht nötig.

Klappt die Anmeldung nicht? Währenddessen gibt es den Knopf **„Im Terminal anmelden“**.

## Bedienung
Text links eingeben → **Beantworten** (⌥⌘↩), **Korrigieren** (⌘↩) oder **Umformulieren** (⇧⌘↩) → Ergebnis rechts → **In Zwischenablage kopieren**.

Mehr dazu im [README](README.md).

## Probleme?
- **„Claude Code nicht gefunden“** → „Claude Code installieren“ klicken, danach „Erneut prüfen“.
- **Nicht verbunden trotz Anmeldung** → im Terminal `claude auth status` ausführen und die Ausgabe ansehen.
- **Build-Fehler mit „SwiftUIMacros“** → Es sind nur die Command Line Tools aktiv. Xcode installieren und den Befehl aus Schritt 1 ausführen.
- **Andere Build-Fehler** → `make clean && ./build.sh`, dann die Fehlermeldung ansehen.
