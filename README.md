# OK Social Communication Helper

Aktuelle Version: **1.10.0** (Build 17). Änderungen stehen im [Changelog](CHANGELOG.md).

Menüleisten-App für macOS (wie OK Farbeimer): Texte für Social Media, E-Mails und Nachrichten
korrigieren, umformulieren oder beantworten lassen – mit Claude, **ohne API-Key**.

## Installieren

**Das brauchst du**

- macOS 13 (Ventura) oder neuer, Apple Silicon oder Intel
- ein Claude-Konto (Pro, Max, Team oder Enterprise), ein API-Key ist nicht nötig
- Claude Code. Fehlt es, bietet die App „Claude Code installieren“ an. Das `claude` aus der VS-Code-Erweiterung findet sie auch.

### Fertige App laden (am einfachsten)

1. Auf der [Download-Seite](https://github.com/olien/OK-Social-Communication-Helper/releases/latest) unter „Assets“ die ZIP-Datei laden und per Doppelklick entpacken.
2. Die App in den Ordner „Programme“ ziehen und öffnen.
3. macOS blockiert den ersten Start, weil die App nicht von Apple beglaubigt ist. Öffne **Systemeinstellungen → Datenschutz & Sicherheit**, klicke weiter unten auf **Dennoch öffnen** und bestätige.

Danach weiter mit „Einrichten“. Für ein Update lädst du die neue ZIP-Datei und ersetzt die App.

### Einrichten

1. Klicke oben in der Menüleiste auf die **Sprechblase**. Ein Dock-Symbol gibt es nicht.
2. Gib deine Unterschrift ein oder wähle „Ohne Namen fortfahren“.
3. Falls nötig: **Mit Claude verbinden** anklicken und im Browser bestätigen.

### App selbst erstellen

Dafür brauchst du zusätzlich **Xcode**, kostenlos im App Store. Die kleineren „Command Line Tools“ allein reichen nicht.
Das aktuelle Xcode kann ein neueres macOS verlangen als die App selbst.

**Schritt 1: Xcode einrichten** (einmalig)

Installiere Xcode aus dem App Store, öffne es einmal und bestätige die Lizenz. Öffne dann das Programm
„Terminal“ und führe diesen Befehl aus. Er fragt nach deinem Mac-Passwort:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

**Schritt 2: App laden, bauen und installieren**

```bash
git clone https://github.com/olien/OK-Social-Communication-Helper.git
cd OK-Social-Communication-Helper
./build.sh install
```

Das Skript baut die App, kopiert sie nach „Programme“ und startet sie.

**Später aktualisieren:** im Terminal in den Ordner `OK-Social-Communication-Helper` wechseln und ausführen:

```bash
git pull
./build.sh install
```

Nur bauen, ohne zu installieren: `./build.sh`. Die App liegt dann im Ordner `build`.
Hilfe bei Problemen steht im [Schnellstart](https://github.com/olien/OK-Social-Communication-Helper/blob/main/QUICKSTART.md).

## Bedienung

- **Klick** auf das Sprechblasen-Symbol oben in der Menüleiste öffnet das Fenster, nochmal klicken blendet es aus.
- Das Fenster ist **frei vergrößerbar** und merkt sich Größe und Position. Verschieben: am Hintergrund ziehen.
- **Esc** oder **⌘W** schließt das Fenster. Dabei werden **alle Eingaben gelöscht** (Nachricht, Infos, Ergebnis). Einstellungen bleiben.
- **Alles löschen** (⌘N) rechts in der Optionen-Leiste leert alle Felder sofort.
- In den blauen Kopfleisten: links **Einfügen** und **Leeren**, rechts **Kopieren** und **Leeren**.
- **Reiter** oben: **Texte** (⌘1), **Regeln** (⌘2), **Mein Stil** (⌘3), **Einstellungen** (⌘,), **Hilfe** (⌘?).
- **Einstellungen**: Konto (Abmelden / Verbinden), Modell, Unterschrift per Du / per Sie, Datenschutz, Version, Beenden.
- **Hilfe**: diese Anleitung und das Changelog.
- **Schriftgröße** der Textfelder: Einstellungen → Darstellung (Klein bis Sehr groß) oder ⌘+ / ⌘− / ⌘0.
- **Rechtsklick** auf das Menüleisten-Symbol: Öffnen / Beenden.
- Kein Dock-Symbol. ⌘C / ⌘V / ⌘X / ⌘A / ⌘Z funktionieren in beiden Textfeldern.

### Aktionen

Unten links stehen drei Knöpfe:

| Knopf | Tastenkürzel | Was passiert |
| --- | --- | --- |
| **Beantworten** | ⌥⌘↩ | 1. Klick öffnet das Feld **Infos für die Antwort**, der Knopf heißt dann **Antwort schreiben**. 2. Klick schreibt die Antwort auf die eingegebene Nachricht. Stichpunkte aus dem Infofeld (z. B. „Termin passt, Angebot kommt bis Freitag“) fließen ein. |
| **Korrigieren** | ⌘↩ | Rechtschreibung, Grammatik, Zeichensetzung. Inhalt und Ton bleiben gleich. |
| **Umformulieren** | ⇧⌘↩ | Klarer, prägnanter, freundlich und höflich. |

Korrigieren oder Umformulieren schließt das Infofeld wieder (oder „Schließen“ im Infofeld).
Rechts: **Als Beispiel merken**, **Kopieren** und **Leeren** in der Kopfleiste, unten **In Zwischenablage kopieren**.

Antworten sind **immer freundlich und höflich**, aber natürlich – ohne geschwollene Floskeln wie „Vielen Dank für Ihr Vertrauen in uns“. Ausgegeben wird reiner Text ohne Markdown.

### Optionen

| Option | Auswahl | Wirkung |
| --- | --- | --- |
| **Anrede** | Wie im Text / Du / Sie | Erzwingt Du- oder Sie-Form. Beim Antworten bestimmt sie auch die Unterschrift: Du → z. B. „Alex“, Sie → z. B. „Alex Muster“, Wie im Text → je nachdem, ob der Absender duzt oder siezt. Die Namen fragt die App beim ersten Start ab, ändern lassen sie sich unter **Einstellungen**. Ohne Angabe enden Antworten ohne Namen. |
| **Stil** | Normal / Technisch / Einfach | Sachlich mit Fachbegriffen oder leicht verständlich mit kurzen Sätzen. |
| **Technische Inhalte einfacher erklären** | Checkbox | Fachliches so erklären, dass Laien es verstehen. |
| **Fazit mit To-dos / Fragen am Ende** | Checkbox | Hängt einen Abschnitt „Fazit“ mit offenen To-dos und Rückfragen an. |

Anrede, Stil und die Checkboxen gelten für „Umformulieren“ und „Beantworten“.
„Korrigieren“ ändert bewusst nur Fehler. Alle Einstellungen bleiben nach einem Neustart erhalten.

### Welches Modell für Text?

| Modell | Wann |
| --- | --- |
| **Haiku** | Am schnellsten. Für reine Rechtschreib- und Grammatikkorrektur reicht es fast immer. |
| **Sonnet** | Die beste Mischung aus Tempo und Qualität. Empfehlung als Standard, gerade fürs Umformulieren. |
| **Opus** | Das stärkste Modell und am langsamsten. Lohnt sich nur bei anspruchsvollen Texten, wo Ton und Feinheiten wichtig sind. |

## Eigene Regeln (wie eine CLAUDE.md)

Im Reiter **Regeln** (⌘2) gibt es einen Editor für
eigene Text- und Verhaltensregeln. Sie gelten bei **jeder** Anfrage – Korrigieren, Umformulieren, Antworten.

- Gespeichert als Markdown-Datei: `~/Library/Application Support/OK Social Communication Helper/Regeln.md`
  („Im Finder zeigen“ im Editor). Die Datei kann auch mit jedem anderen Editor bearbeitet oder gesichert werden.
- Beim ersten Start wird eine Vorlage angelegt; „Vorlage einsetzen“ holt sie zurück.
- Am besten eine Regel pro Zeile mit „- “ davor, Überschriften mit `#`.
- Die eigenen Regeln haben Vorrang vor allgemeinen Stilwünschen, können aber die festen Regeln nicht aushebeln
  (nur fertigen Text ausgeben, nichts erfinden, nie nach Passwörtern fragen).
- Auch die Regeln laufen vor dem Senden durch den Passwort-Filter.

Beispiele:

```markdown
- Bei Kunden aus dem Gesundheitsbereich immer per Sie.
- Termine immer als „Mo., 12.01.“ schreiben.
- „REDAXO“ immer in Großbuchstaben.
- Keine Anglizismen, wenn es ein gutes deutsches Wort gibt.
```

## Mein Stil

Damit Texte nach dir klingen und nicht nach KI, bekommt Claude im Reiter **Mein Stil** (⌘3) echte Beispiele
von dir. Das Modell wird dabei nicht trainiert: Die Beispiele gehen bei jeder passenden Anfrage mit.

1. **Neues Beispiel** anklicken, einen selbst geschriebenen Text einfügen, Titel vergeben, speichern (⌘S).
2. Mit der Checkbox festlegen, welche Beispiele aktiv sind.
3. **Stil aus Beispielen ableiten** anklicken. Claude schreibt ein kurzes Stilprofil, das du anpassen kannst.
   Es gilt erst nach **Stilprofil speichern**.

- **Als Beispiel merken** (über dem Ergebnis): Hast du ein Ergebnis von Hand geändert, speichert der Knopf deine Fassung als neues Beispiel.
- Beispiele und Stilprofil gelten beim **Umformulieren** und **Beantworten**. Beim Korrigieren bleibt der Stil des Originals.
- Mitgeschickt werden höchstens die **6 neuesten aktiven** Beispiele, jedes auf 1.500 Zeichen gekürzt.
- **Bitte anonymisieren:** Namen und Kundendaten vorher ersetzen, z. B. durch „Herr X“. Der Passwort-Filter erkennt keine Namen.
- Vorrang: feste Regeln, dann eigene Regeln, dann Stilprofil und Beispiele, dann allgemeine Stilwünsche.
- Gespeichert in `~/Library/Application Support/OK Social Communication Helper/` als `Beispiele.json` und `Stilprofil.md`.

## Datenschutz & Sicherheit

**Passwörter und Tokens werden nie gesendet.** Vor jedem Senden prüft die App den Text auf dem
Mac und ersetzt Fundstellen durch `[ENTFERNT]`. Unten in der Statusleiste steht, wie viele Stellen
entfernt wurden. Erkannt werden u. a.:

- `Passwort: …`, `password=…`, `Kennwort ist …`, `PIN: …`, `token: …`, `api_key = …`, `secret: …`
- Zugangsdaten in Links (`https://benutzer:passwort@host`)
- API-Keys und Tokens (Anthropic/OpenAI `sk-…`, GitHub `ghp_…`/`github_pat_…`, GitLab, AWS, Google, Slack, Stripe, JWT, `Bearer …`)
- private Schlüssel (`-----BEGIN … PRIVATE KEY-----`)
- sonstige lange Zufalls-Zeichenketten (ab 32 Zeichen, Buchstaben und Ziffern gemischt)

Kein Filter erkennt alles – ein Passwort wie „Sonnenschein“ ohne Hinweiswort davor fällt nicht auf.

**Kein Zugriff auf irgendetwas.** Claude bekommt nur den Text und darf nichts anderes tun:
keine Werkzeuge (`--tools ""`, `--disallowedTools "*"`), keine Rückfragen-Rechte
(`--permission-mode dontAsk`), keine MCP-Server/Connectoren (`--strict-mcp-config`), keine Hooks.
Claude Code läuft in einem leeren Ordner, nicht in deinen Projekten.

**Inkognito.** Es wird kein Gesprächsverlauf gespeichert: keine Sitzung auf dem Mac
(`--no-session-persistence`), keine Eingabe-Historie, und die Anfragen tauchen nicht in den Chats
auf claude.ai auf. Wie Anthropic die Anfragen selbst verarbeitet, richtet sich nach den
Datenschutz-Einstellungen deines Claude-Kontos (claude.ai → Einstellungen → Datenschutz).

## Verbindung zu Claude

Die App ruft das lokal installierte Claude Code auf – wie die VS-Code-Erweiterung:

1. Sucht `claude` und prüft mit `claude auth status`, ob du angemeldet bist.
2. Falls nicht: **Mit Claude verbinden** → Browser öffnet sich → bestätigen.
3. Jede Anfrage läuft über `claude -p` und die Antwort erscheint live, während Claude schreibt.

Die App sieht und speichert keine Zugangsdaten. Nutzung zählt zu den Limits deines Claude-Abos;
gedacht für die eigene, persönliche Nutzung.

## Aufbau

```
Sources/
├── App.swift               – Menüleisten-Symbol und Fenster (Popover)
├── ContentView.swift       – Oberfläche, Optionen, Aktionen
├── Optionen.swift          – Anrede, Stil, Anweisungen an Claude
├── GeheimnisFilter.swift   – entfernt Passwörter/Tokens vor dem Senden
├── Regeln.swift            – eigene Regeln (Regeln.md) laden, speichern, Editor
├── Stil.swift              – Mein Stil: Beispiele, Stilprofil, Reiter
├── Bereiche.swift          – Reiter, Einstellungen, Hilfe (README/Changelog)
├── Styles.swift            – Farben und Knöpfe wie OK Dateiverschiebesoftware
└── ClaudeVerbindung.swift  – findet `claude`, Anmeldung, Anfragen (gesperrt, inkognito)
```

## Lizenz

OK Social Communication Helper steht unter der [MIT-Lizenz](LICENSE) und wurde
mit Unterstützung künstlicher Intelligenz erstellt. Die Software wird ohne
Garantie oder Gewährleistung bereitgestellt; Einzelheiten stehen in der Lizenz.
