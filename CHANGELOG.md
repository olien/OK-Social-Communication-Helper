# Changelog – OK Social Communication Helper

Alle Änderungen an der App. Die aktuelle Version steht oben im Fenster neben dem Namen.

## 1.10.0 (Build 17) – 17.12.2026
- Neuer Reiter **Mein Stil** (⌘3): eigene Beispieltexte sammeln, einzeln ein- und ausschalten und bearbeiten
- **Stilprofil**: „Stil aus Beispielen ableiten“ lässt Claude deinen Schreibstil beschreiben; gespeichert wird erst nach deiner Prüfung
- Beim Umformulieren und Beantworten gehen das Stilprofil und höchstens 6 aktive Beispiele (je bis 1.500 Zeichen) mit, beim Korrigieren nicht
- **Als Beispiel merken** im Ergebnis: speichert deine von Hand geänderte Fassung
- Neue feste Regeln gegen KI-Klang: wechselnde Satzlängen, weniger Listen, keine typischen Floskeln
- Auch Beispiele und Stilprofil laufen vor dem Senden durch den Passwort-Filter
- Fertige App als ZIP auf GitHub, Installationsanleitung am Anfang des README

## 1.9.0 (Build 16) – 17.12.2026
- Unterschrift wird beim ersten Start abgefragt (per Du / per Sie), statt fest vorgegeben zu sein; ohne Angabe enden Antworten ohne Namen
- Anleitung und Schnellstart aktualisiert
- MIT-Lizenz ergänzt

## 1.8.1 (Build 15) – 17.12.2026
- Saubere Absätze: Leerzeile zwischen Absätzen sowie vor und nach Aufzählungen
- Fazit steht vor dem Gruß (nicht mehr unter „Viele Grüße / Oliver“) und wiederholt keine Liste, die schon im Text steht
- Nachkontrolle in der App: Fazit nach dem Gruß wird nach oben verschoben, Leerzeilen vor Fazit und Gruß ergänzt, doppelte Leerzeilen entfernt
- Mehr Zeilenabstand in den Textfeldern

## 1.8.0 (Build 14) – 17.12.2026
- Schriftgröße der Textfelder einstellbar: Einstellungen → Darstellung (Klein 13 · Normal 15 · Mittel 16 · Groß 18 · Sehr groß 21 pt) mit Vorschau
- Tastenkürzel ⌘+ / ⌘− / ⌘0; gilt auch für den Regeln-Editor
- Standard etwas größer (16 statt 14 pt)
- Doppelklick-Knopf „Mit GitHub synchronisieren“: legt das private Repo olien/OK-Social-Communication-Helper an und lädt den Stand hoch

## 1.7.0 (Build 13) – 17.12.2026
- Drei Knöpfe unten: **Beantworten** (⌥⌘↩), **Korrigieren** (⌘↩), **Umformulieren** (⇧⌘↩) – Checkbox „Text beantworten“ entfällt
- „Beantworten“: 1. Klick öffnet das Infofeld, 2. Klick („Antwort schreiben“) schreibt die Antwort; Infofeld mit „Schließen“
- Beide Hälften sind immer gleich breit – lange Zeilen links schieben das Ergebnis nicht mehr aus dem Fenster
- Ergebnis als reiner Text ohne Markdown (kein `**Fazit**` mehr, sondern „Fazit:“)

## 1.6.1 (Build 12) – 17.12.2026
- Kein blauer Fokus-Rahmen mehr um Reiter, Knöpfe, Umschalter und Checkboxen

## 1.6.0 (Build 11) – 17.12.2026
- Reiter oben: **Texte**, **Regeln**, **Einstellungen**, **Hilfe** (⌘1, ⌘2, ⌘, und ⌘?)
- Blauer „Abmelden“-Knopf entfernt – Konto, Abmelden und Verbinden jetzt unter Einstellungen
- Einstellungen: Konto, Modell mit Erklärung, Unterschrift (per Du / per Sie) änderbar, Datenschutz, Version, Beenden
- Regeln als eigener Reiter statt Extra-Fenster; zeigt „nicht gespeichert“ bei Änderungen
- Hilfe: Anleitung (README) und Changelog direkt in der App
- Keine Pillen-Optik mehr: Umschalter flach und eckig (3 px), Reiter mit blauer Linie

## 1.5.0 (Build 10) – 17.12.2026
- **Eigene Regeln** wie eine CLAUDE.md: Knopf „Regeln“ (⌘,) öffnet einen Editor
- Regeln liegen als `Regeln.md` in `~/Library/Application Support/OK Social Communication Helper/`, mit Vorlage
- Gelten bei jeder Anfrage; haben Vorrang vor Stilwünschen, aber nicht vor den festen Regeln
- Auch die Regeln laufen vor dem Senden durch den Passwort-Filter

## 1.4.2 (Build 9) – 17.12.2026
- „Alles löschen“ als beschrifteter Knopf rechtsbündig in der Optionen-Leiste (⌘N); Papierkorb oben entfernt
- Kopfleisten mit beschrifteten Knöpfen statt reiner Symbole: links „Einfügen“ und „Leeren“, rechts „Kopieren“ und „Leeren“

## 1.4.1 (Build 8) – 17.12.2026
- Unterschrift unter Antworten: per Du „Oliver“, per Sie „Oliver Kreischer“ (bei „Wie im Text“ je nach Anrede des Absenders)

## 1.4.0 (Build 7) – 17.12.2026
- Neues Layout im Stil von OK Dateiverschiebesoftware (dunkles „Dark Modern“-Design, flache Knöpfe)
- Normale Titelleiste mit Name und Version; Fenster frei vergrößerbar, Größe und Position bleiben gespeichert
- Werkzeugleiste: Modell-Umschalter, Papierkorb (Alles löschen), Zahnrad, blauer Knopf Abmelden / Verbinden
- Zwei Bereiche mit blauen Kopfleisten (Originaltext / Ergebnis bzw. Erhaltene Nachricht / Antwort), mit Zeichen- und Wortzähler
- Knöpfe „Aus Zwischenablage einfügen“, „Eingabe leeren“ und „Kopieren“ direkt in den Kopfleisten
- Optionen in einer Leiste: Anrede und Stil als Umschalter, daneben die Häkchen
- Statusleiste unten mit Verbindungspunkt
- Schließen-Knopf der Titelleiste blendet das Fenster aus und löscht alle Eingaben

## 1.3.2 (Build 6) – 17.12.2026
- Knopf **Alles löschen** (⌘N) oben im Fenster: leert Nachricht, Infos und Ergebnis
- Beim Schließen des Fensters (Esc, ⌘W, Menüleisten-Symbol, Zahnrad) werden alle Eingaben automatisch gelöscht
- Einstellungen (Modell, Anrede, Stil, Häkchen) bleiben erhalten

## 1.3.1 (Build 5) – 17.12.2026
- „Antwort schreiben“ versteht die Rollen richtig: Die Nachricht ging an mich, ich antworte dem Absender
- „Infos für die Antwort“ werden als meine eigenen Stichpunkte gelesen (z. B. „ich habe die Nummer geändert“ = Bitte erledigt) und nicht mehr umgedeutet
- Keine erfundenen Zusagen, Bedingungen oder Fakten; kurz und auf den Punkt
- Erledigte Bitte: kurz bestätigen und anbieten, dass der Absender noch einmal prüft
- Gruß nur „Viele Grüße“ ohne Namen
- Beim Antworten etwas mehr Denkzeit (`--effort medium`), Korrigieren/Umformulieren bleiben schnell

## 1.3.0 (Build 4) – 17.12.2026
- Fenster ist frei vergrößerbar und merkt sich Größe und Position
- Neue Optik nach dem Vorbild von OK Farbeimer: Kopf mit Symbol, Name, Version und Verbindungsstatus
- Zahnrad-Menü: Abmelden, Fenster ausblenden, Beenden
- Optionen als aufgeräumte Karte – Beschriftungen „Anrede“ und „Stil“ brechen nicht mehr um
- Hinweis-Kasten erscheint nur, solange keine Verbindung zu Claude besteht
- Esc und ⌘W blenden das Fenster aus
- Bei „Eingegebenen Text beantworten“: zusätzliches Feld **Infos für die Antwort** – die Stichpunkte fließen in die Antwort ein
- Natürlicher Ton: keine geschwollenen Floskeln mehr wie „Vielen Dank für Ihr Vertrauen in uns“
- Changelog angelegt

## 1.2.1 (Build 3) – 17.12.2026
- Kopieren, Einsetzen, Ausschneiden, Alles auswählen, Widerrufen (⌘C / ⌘V / ⌘X / ⌘A / ⌘Z) funktionieren
- Neuer Name: **OK Social Communication Helper** (vorher „Claude Text Editor“)

## 1.2.0 (Build 3) – 17.12.2026
- Menüleisten-App wie OK Farbeimer (kein Dock-Symbol)
- Anrede (Wie im Text / Du / Sie) und Stil (Normal / Technisch / Einfach)
- Checkboxen: Technisches einfacher erklären · Fazit mit To-dos / Fragen · Eingegebenen Text beantworten
- Antworten immer freundlich und höflich
- Passwörter, Tokens und Schlüssel werden vor dem Senden entfernt (`[ENTFERNT]`)
- Claude hat keinerlei Zugriff (keine Werkzeuge, keine Connectoren, keine Hooks), Inkognito ohne Gesprächsverlauf
- Antwort erscheint live, während Claude schreibt; kürzere Denkzeit (`--effort low`)
- Keine bunten Icons mehr

## 1.1.0 (Build 2) – 17.12.2026
- Anmeldung mit dem Claude-Konto über den Browser statt API-Key (über Claude Code, wie in VS Code)
- Modellwahl Haiku / Sonnet / Opus
- Defekte Claude-Code-Installationen werden erkannt, Knopf „Claude Code installieren“
- Kein Zugriff mehr auf den Schreibtisch nötig
- Build wie bei den anderen OK-Apps: `./build.sh install`, App-Icon, Apple Silicon + Intel

## 1.0.0 (Build 1) – 17.12.2026
- Erste Version „Claude Text Editor“: Korrigieren und Umformulieren mit API-Key
