# OK Social Communication Helper – Schnellstart

## 1. Voraussetzungen (einmalig)
- macOS 13 oder neuer und ein Claude-Konto (Pro, Max, Team oder Enterprise)
- Apples Entwicklerwerkzeuge: `xcode-select --install`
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
- **Build-Fehler** → `make clean && ./build.sh`, dann die Fehlermeldung ansehen.
