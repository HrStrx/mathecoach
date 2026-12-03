# Die Chroniken von Numeria – Godot-4-Testregion

**Version:** Godot-Pilot G1 / Dorf der Koordinaten  
**Status:** Entwickelbarer Prototyp, kein vollständiges mehrstündiges RPG.  
**Entwicklung:** GDScript ohne externe Addons, 2D Compatibility Renderer.

## Inhalt

- Eigenständig illustrierte, kontrastreiche isometrische Dorfkarte (komplette Assets inklusive)
- Spielfigur mit Bildschirm-D-Pad und PC-Tastatursteuerung
- Meisterin Lyra mit Startdialog
- Drei Runen zu Koordinaten, Steigung und Funktionswerten
- Frei wählbare Schwierigkeit: Leicht/Mittel/Schwer
- Jede Rune kann pro Stufe 3-mal mit Punktertrag gelöst werden, danach beliebig oft zum Üben
- Sammelbare Truhe und ein Waldgeist mit Bonusaufgabe
- Portal nach Aktivierung der drei Runen als Abschluss der Testregion
- Benutzername, XP, Lernpunkte, Sternentaler
- Automatisches Speichern und Wiederherstellung mit langem, selbstenthaltenem Spielstand-Code

**Nicht enthalten:** Die vier weiteren Regionen und die vollständige 2–5-Stunden-Geschichte, komplexes Kampfsystem, Mehrspieler/Cloud-Speicherung, Webexport-Binärdateien.

## Öffnen

1. Godot 4.3 oder neuer (Standard/GDScript) unter https://godotengine.org/download herunterladen.
2. ZIP entpacken und im Godot-Projektmanager `Importieren` wählen.
3. Die Datei `project.godot` aus diesem Ordner auswählen.
4. Über `F6` die Szene oder `F5` das Projekt starten.
5. Steuerung auf Windows: WASD/Pfeiltasten für Bewegung, E zum Interagieren. Touch: Pfeile links unten, Interaktionsfläche rechts unten.

## Für GitHub Pages exportieren

1. In Godot: **Editor → Exportvorlagen verwalten** und die zu deiner Godot-Version passenden offiziellen Vorlagen installieren.
2. **Projekt → Exportieren → Hinzufügen → Web**.
3. `Export Type`: Web, Renderer: **Compatibility** (ist im Projekt bereits eingestellt).
4. Falls es eine Einstellung zu Threads gibt: Single Thread / keine Thread-Unterstützung wählen; insbesondere auf iPad/Safari wichtig.
5. Als Zieldatei `index.html` in einem neuen, leeren Ordner `numeria-godot` exportieren.
6. **Alle** Dateien aus diesem Exportordner hochladen (insbesondere `.html`, `.js`, `.wasm`, `.pck` und ggf. weitere Ressourcen), nicht nur die HTML-Datei.
7. Zum Testen auf GitHub Pages diese Adresse öffnen: `https://hrstrx.github.io/mathecoach/numeria-godot/` (erst nach Upload gültig).
8. Browser-Cache bei Versionswechsel gegebenenfalls leeren bzw. die Webadresse mit `?v=2` öffnen.

### iPad-Hinweise

- Querformat empfohlen.
- Zunächst mit einem Schul-iPad in Safari testen, bevor die Klasse den Link bekommt.
- WebGL-2-Unterstützung, Arbeitsspeicher, Ton und Touch unter realen Bedingungen prüfen.
- GitHub Pages hostet statische Dateien; dazu ist weder ein Godot-Server noch eine Anmeldung der Schüler nötig.
- Automatische Spielstände werden nur lokal in der Browser-Speicherung abgelegt; Safari kann diese Daten unter Umständen löschen. Am Ende jeder Unterrichtsstunde Code separat sichern.
- Die Wiederherstellungscodes enthalten Namen und Fortschritt ohne Verschlüsselung. Keine echten Schülernamen verwenden.

## Projektstruktur

- `main.tscn` – Hauptszene
- `scripts/main.gd` – Benutzeroberfläche, Rätsel, Spielstand, Touch-Eingabe
- `scripts/world.gd` – Weltkarte, Objekte, Bewegung und Interaktion
- `assets/` – alle gezeichneten PNG-Spielgrafiken

## Qualitätssicherung / Grenzen

Die Quellstruktur und die enthaltenen Dateien wurden hier geprüft. Der Godot-Editor und die offiziellen Exportvorlagen stehen in dieser Arbeitsumgebung nicht zur Verfügung; deshalb war hier **kein tatsächlicher Godot-Laufzeit- oder iPad-Test** möglich. Prüfe das Projekt vor dem Unterricht in Godot und mit einem exportierten Webbuild. Falls der Editor eine Skriptzeile beanstandet, kann die konkrete Fehlermeldung im nächsten Schritt gezielt korrigiert werden.
