# tribut

Duell-Shooter für zwei Spieler in antiken Arenen. Neubau mit Godot 4.8 und GDScript.

Stand: erster Prototyp mit der Karte Forum, der Waffe Wolf, einer Übung und Online-Duellen per Code.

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
- `tests/netz.sh`: Duell direkt, weitergeleitet und per Adresse
- `tests/netz_spiel.sh`: ganze Partien samt Revanche, ein dritter Spieler wird abgewiesen
- `tests/netz_abbruch.sh`: ein Spieler geht mitten im Duell
- `godot --path . res://tests/messen.tscn -- 20`: Bildrate

Wer mitarbeitet, liest zuerst [CLAUDE.md](CLAUDE.md).
