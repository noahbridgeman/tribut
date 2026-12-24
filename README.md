# tribut

Duell-Shooter für zwei Spieler in antiken Arenen. Neubau mit Godot 4.8 und GDScript.

Stand: alle 12 Karten, 13 Waffen, vier Modi, Bots in drei Stärken und Online-Duelle per Code. `werkzeuge/app_bauen.sh` baut daraus `build/tribut-mac.zip` zum Verschicken.

Nach jedem Kill wird der Sieger schwächer: Der Getötete wählt, ob er Tempo, Leben oder Waffe eine Stufe verliert.

| Modus | Regel |
| --- | --- |
| Klassisch | Der Killer wird schwächer, der Getötete wählt. |
| Reverse | Beide starten ganz unten, der Getötete wird stärker. |
| Random | Stufen und Waffen werden jede Runde gewürfelt, für beide gleich. |
| Arena | Volle Stärke, beide wählen vor jeder Runde eine Waffe. |

Mit „Unfair“ hilft die Wahl dem Führenden statt dem Verlierer. Unter „Regeln“ stehen Siegkills, Serien, Kartenwechsel, Haken und Waffen.

![Alle zwölf Karten](bilder/karten.jpg)

## Starten

1. [Godot 4.8](https://godotengine.org/download) herunterladen und dieses Projekt öffnen.
2. Mit F5 starten.

### App zum Verschicken bauen

1. Aus den Exportvorlagen von Godot 4.8 nur `macos.zip` nach `.tools/vorlagen/` legen.
2. `werkzeuge/app_bauen.sh` starten.

Die App ist ad-hoc signiert, also ohne Entwicklerzertifikat. macOS sperrt sie deshalb nach einem Download, bis man sie in den Systemeinstellungen freigibt. Wie das geht, steht in `werkzeuge/freunde.txt`, die mit im Zip liegt.

Alle Tasten lassen sich unter Einstellungen, Steuerung neu belegen.

| Taste | Wirkung |
| --- | --- |
| W A S D, Maus | Laufen, Umsehen |
| Umschalt | Sprinten |
| Leertaste | Springen |
| C oder Strg | Ducken, im Sprint rutschen |
| Linke, rechte Maustaste | Schießen, Zielen |
| R | Nachladen |
| E oder Q | Enterhaken, nochmal drücken löst ihn |
| G oder mittlere Maustaste | Granate, mit Nahkampfwaffe das Messer: halten und loslassen |
| F | Rauch: halten und loslassen |
| 1, 2, 3 oder Klick | tribut wählen |
| Mausrad | nur beim Übungsziel: Waffe wechseln |
| Esc, F3 | Pause, Bildrate |

## Online spielen

Ein Spieler eröffnet, der andere gibt den Code ein. Das Duell läuft auf dem Rechner des Gastgebers.
Für Codes braucht es einen Vermittler ([noray](https://github.com/foxssake/noray)), der beide zusammenbringt.
Ein öffentlicher steht noch nicht fest. Voreingestellt ist der eigene Rechner (`werkzeuge/noray.sh`).
Ohne Vermittler zeigt das Spiel die Adresse im WLAN als Code.

## Aufbau

- `logik/`: Regeln, Bewegung, Waffen. Läuft ohne Bild.
- `netz/`: Verbindung und Glättung der Gegnerbewegung.
- `grafik/`: Figuren, Waffen, Effekte, Geräusche, Siegerehrung. `kartenbild.gd` ist die Grundlage aller Karten, jede hat eine eigene Datei (`forum.gd`, `orte/`).
- `oberflaeche/`: Menüs, Anzeige, Einstellungen.
- `main.gd`: setzt alles zusammen.

## Prüfen

Die Skripte erwarten Godot in `.tools/godot`, noray in `.tools/noray` und Bun in `.tools/bun`.

- `godot --headless --path . -s tests/test_logik.gd`: Regeln, Bewegung, Feuerrate
- `godot --headless --path . -s tests/test_kern.gd`: Stufen, tribut-Wahl, alle Waffen, Geschosse, Haken
- `godot --headless --path . -s tests/test_bots.gd [-- <Karte>]`: Bots kämpfen auf jeder Karte, prüft auch Wege und Startplätze
- `godot --headless --path . -s tests/test_modi.gd`: Modi, Serien, Kartenwechsel, Arena-Wahl, Übertragung an den Gast
- `godot --headless --path . -s tests/test_flimmern.gd [-- <Karte>]`: sucht Flächen, die genau aufeinander liegen
- `tests/netz.sh`: Duell direkt, weitergeleitet und per Adresse
- `tests/netz_spiel.sh`: ganze Partien samt Revanche, ein dritter Spieler wird abgewiesen. Mit `waffen`: Armbrust, Raketenrohr, Nahkampf, Haken. Mit `modi`: Arena-Serie mit neuer Karte in jeder Runde
- `tests/netz_abbruch.sh`: ein Spieler geht mitten im Duell
- `godot --path . res://tests/messen.tscn -- 20`: Bildrate mit allen Waffen. Mit `--disable-vsync` vor der Szene ohne Bildschirmtakt
- `godot --path . res://tests/menue_bild.tscn -- <Ordner>`: Bilder aller Menüs
- `godot --path . res://tests/spiel_modi.tscn -- <Ordner> [Sekunden] [Karte]`: spielt jede Karte an, misst die Bildrate und macht Bilder
- `godot --path . -s tests/ansicht.gd -- <Ordner> <Karte>`: Bilder einer Karte
- `godot --path . res://tests/waffen_ansicht.tscn -- <Ordner>`: Bilder aller Waffen

Wer mitarbeitet, liest zuerst [CLAUDE.md](CLAUDE.md).
