#!/bin/sh
# Rechnet die Bilder der Kartenauswahl neu, alle oder nur die genannten Karten. Die Blickwinkel stehen in werkzeuge/kartenbilder.gd.
# sh werkzeuge/kartenbilder.sh [Karte …]   (nur macOS, ohne Fenster)
# Zum Ausprobieren: ZIEL=/tmp/probe sh werkzeuge/kartenbilder.sh toskana@6,2,5,0,3,0,60   (Ort, Ziel, Sichtfeld)
# oder toskana@flug0.25 für eine Stelle auf dem Kameraflug aus grafik/flug.gd
cd "$(dirname "$0")/.." || exit 1
GODOT=${GODOT:-$(ls -d .tools/godot/Godot.app/Contents/MacOS/Godot ../godot/Godot.app/Contents/MacOS/Godot 2>/dev/null | head -1)}
[ -n "$GODOT" ] || GODOT=godot
Z=${ZIEL:-oberflaeche/karten}
mkdir -p "$Z"
[ -d .godot ] || "$GODOT" --headless --audio-driver Dummy --path . --import > /dev/null 2>&1
python3 werkzeuge/ohne_fenster.py "$GODOT" --path . -s werkzeuge/kartenbilder.gd -- "$Z" "$@" || exit 1
[ -n "$ZIEL" ] || "$GODOT" --headless --audio-driver Dummy --path . --import > /dev/null 2>&1
