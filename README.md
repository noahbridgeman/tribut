# tribut

Duell-Shooter für zwei Spieler in antiken Arenen. Neubau mit Godot 4.8 und GDScript.

Stand: Spielkern auf der Karte Forum. Übung und Online-Duelle per Code, alle 13 Waffen, tribut-Wahl.

Nach jedem Kill wird der Sieger schwächer: Der Getötete wählt, ob er Tempo, Leben oder Waffe eine Stufe verliert.

![Forum](bilder/forum.jpg)

## Starten

1. [Godot 4.8](https://godotengine.org/download) herunterladen und dieses Projekt öffnen.
2. Mit F5 starten.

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
- `grafik/`: Karte, Figuren, Waffe, Effekte, Geräusche.
- `oberflaeche/`: Menüs, Anzeige, Einstellungen.
- `main.gd`: setzt alles zusammen.

## Prüfen

Die Skripte erwarten Godot in `.tools/godot`, noray in `.tools/noray` und Bun in `.tools/bun`.

- `godot --headless --path . -s tests/test_logik.gd`: Regeln, Bewegung, Feuerrate
- `godot --headless --path . -s tests/test_kern.gd`: Stufen, tribut-Wahl, alle Waffen, Geschosse, Haken
- `godot --headless --path . -s tests/test_bots.gd [-- <Karte>]`: Bots kämpfen auf jeder Karte, prüft auch Wege und Startplätze
- `tests/netz.sh`: Duell direkt, weitergeleitet und per Adresse
- `tests/netz_spiel.sh`: ganze Partien samt Revanche, ein dritter Spieler wird abgewiesen. Mit `waffen`: Armbrust, Raketenrohr, Nahkampf, Haken
- `tests/netz_abbruch.sh`: ein Spieler geht mitten im Duell
- `godot --path . res://tests/messen.tscn -- 20`: Bildrate mit allen Waffen. Mit `--disable-vsync` vor der Szene ohne Bildschirmtakt
- `godot --path . res://tests/menue_bild.tscn -- <Ordner>`: Bilder aller Menüs
- `godot --path . -s tests/ansicht.gd -- <Ordner>`: Bilder der Karte
- `godot --path . res://tests/waffen_ansicht.tscn -- <Ordner>`: Bilder aller Waffen

Wer mitarbeitet, liest zuerst [CLAUDE.md](CLAUDE.md).
