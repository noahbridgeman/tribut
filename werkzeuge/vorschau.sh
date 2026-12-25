#!/bin/sh
# Vorschaubild einer Karte im neuen Stil, ohne Fenster und ohne Godot-Bild (nur macOS, braucht swiftc).
# sh werkzeuge/vorschau.sh <karte> <bild.jpg> <x,y,z,zielx,ziely,zielz> [Sichtfeld] [innen]
# Beispiel: sh werkzeuge/vorschau.sh toskana /tmp/hof.jpg 6.1,1.64,5.2,3.4,1.9,2.2 66
# "innen" zeichnet Lampen statt Sonne. DUENN=1 zeigt die niedrigen Grafikstufen. ALT=1 nimmt die Netze vom letzten Lauf.
set -e
cd "$(dirname "$0")/.."
A=${TMPDIR:-/tmp}/tribut_vorschau; mkdir -p "$A"
GODOT=${GODOT:-$(command -v godot || ls -d ../*/Godot*.app/Contents/MacOS/Godot ../Godot*.app/Contents/MacOS/Godot /Applications/Godot*.app/Contents/MacOS/Godot 2>/dev/null | head -1)}
W=draussen; [ "$5" = innen ] && W=innen
[ "$A/$W" -nt "werkzeuge/vorschau/$W.swift" ] || swiftc -O "werkzeuge/vorschau/$W.swift" -o "$A/$W"
[ -n "$ALT" ] || "$GODOT" --headless --audio-driver Dummy --path . -s werkzeuge/vorschau_netze.gd -- "$A/$1.bin" "res://grafik/orte/$1.gd" 2>/dev/null | grep "Bauzeit\|Dreiecke"
"$A/$W" "$A/$1.bin" "$2" "$3" "${4:-73}" ${UMLICHT:-7468c8,0.5}
