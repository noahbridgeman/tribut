#!/bin/sh
# Braucht Internet: zwei Duelle ohne Bild über die öffentlichen Nachrichtenbretter, eins per Code und eins aus der Liste.
# BRETT=broker.emqx.io nimmt nur ein Brett, SPAET=40 lässt den Gast erst nach 40 Sekunden kommen.
cd "$(dirname "$0")/.." || exit 1
G=.tools/godot/Godot.app/Contents/MacOS/Godot
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
seite() { $G --headless --max-fps 120 --path . res://tests/netz_seite.tscn -- "$@"; }
gut=1
for art in netz offen; do
	seite host "$T/$art" $art > "$T/h" 2>&1 & H=$!
	i=0; while [ ! -s "$T/$art" ] && [ $i -lt 200 ]; do sleep 0.1; i=$((i+1)); done
	sleep "${SPAET:-0}"
	seite gast "$T/$art" $art > "$T/g" 2>&1; g=$?
	wait $H; h=$?
	echo "== $art: Gastgeber $h, Gast $g"
	grep -hvE '^(Godot|$)|DBG' "$T/h" | sed 's/^/  H /'; grep -hvE '^(Godot|$)|DBG' "$T/g" | sed 's/^/  G /'
	[ $h = 0 ] && [ $g = 0 ] || gut=0
done
[ $gut = 1 ] && echo "OK" || { echo "FEHLER"; exit 1; }
