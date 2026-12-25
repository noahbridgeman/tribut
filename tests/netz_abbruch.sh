#!/bin/sh
# Ein Spieler verlässt mitten in Runde 2 das Duell. Der andere muss heil im Menü landen. Beide Fälle, je zweimal.
cd "$(dirname "$0")/.." || exit 1
G='perl -e alarm(shift);exec(@ARGV) 85 .tools/godot/Godot.app/Contents/MacOS/Godot'  # nach 85 s ist Schluss
T=$(mktemp -d)
. tests/netz_sperre.sh
werkzeuge/noray.sh > "$T/noray.log" 2>&1 & N=$!
trap 'kill $N 2>/dev/null; rm -rf "$T"' EXIT
sleep 1.5
S=res://tests/netz_spiel.tscn
fall() { # Name, wer geht
	$G --headless --max-fps 120 --path . $S -- host "$T/$1" "geht:$2" > "$T/$1.h" 2>&1 & H=$!
	i=0; while [ ! -s "$T/$1" ] && [ $i -lt 200 ]; do sleep 0.1; i=$((i+1)); done
	$G --headless --max-fps 120 --path . $S -- gast "$T/$1" "geht:$2" > "$T/$1.g" 2>&1; g=$?
	wait $H; h=$?
	echo "$2 geht: Gastgeber $h, Gast $g"; grep -hE 'ERROR|crash|allein|abgelaufen' "$T/$1.h" "$T/$1.g"
	[ $h = 0 ] && [ $g = 0 ]
}
P=""
for k in 1 2; do for w in host gast; do fall "$w$k" $w & P="$P $!"; done; done
f=0; for p in $P; do wait $p || f=1; done
[ $f = 0 ] && echo OK || { echo FEHLER; exit 1; }
