#!/bin/sh
# Spielt gleichzeitig drei Online-Duelle ohne Bild: direkt über noray, weitergeleitet und per Adresse.
cd "$(dirname "$0")/.." || exit 1
G=.tools/godot/Godot.app/Contents/MacOS/Godot
T=$(mktemp -d)
. tests/netz_sperre.sh
werkzeuge/noray.sh > "$T/noray.log" 2>&1 & N=$!
trap 'kill $N 2>/dev/null; rm -rf "$T"' EXIT
sleep 1.5
seite() { $G --headless --max-fps 120 --path . res://tests/netz_seite.tscn -- "$@"; }
paar() { # Name, Art
	seite host "$T/$1.code" "$2" > "$T/$1.host" 2>&1 & H=$!
	i=0; while [ ! -s "$T/$1.code" ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i+1)); done
	seite gast "$T/$1.code" "$2" > "$T/$1.gast" 2>&1; g=$?
	wait $H; h=$?
	echo "== $1: Gastgeber $h, Gast $g"
	grep -hvE '^(Godot|$)' "$T/$1.host" | sed 's/^/  H /'; grep -hvE '^(Godot|$)' "$T/$1.gast" | sed 's/^/  G /'
	[ $h = 0 ] && [ $g = 0 ]
}
paar direkt "" > "$T/a" & A=$!
paar wlan wlan > "$T/b" & B=$!
paar relay weitergeleitet > "$T/c" & C=$!
wait $A; a=$?; wait $B; b=$?; wait $C; c=$?
cat "$T/a" "$T/b" "$T/c" | grep -v 'DBG'
[ $a = 0 ] && [ $b = 0 ] && [ $c = 0 ] && echo "OK: alle Wege" || { echo "FEHLER"; exit 1; }
