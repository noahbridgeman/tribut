#!/bin/sh
# 2 gegen 2 mit vier Spielen auf diesem Rechner samt Revanche. Danach dürfen sich Stand und Kills nirgends unterscheiden.
# Mit "duell": 1 gegen 1.
# Mit "belagerung": zu zweit gegen die Wellen, ab der dritten wehrt sich niemand mehr. Mit "belagerung geht" geht der Gast in Welle 2.
# Mit "zwei": nur ein Gast, zwei Bots. Mit "geht": Ein Gast verlässt die Partie, ein Bot übernimmt.
# MODUS=<Nummer aus regeln.gd> und KARTE=<Kennung> davor wählen Modus und Karte.
# WELLE=5 davor springt in der Belagerung nach der ersten Welle dorthin, etwa zu einem Boss.
# GODOT=<Pfad> davor, wenn Godot woanders liegt.
cd "$(dirname "$0")/.." || exit 1
G="perl -e alarm(shift);exec(@ARGV)||exit(127) 280 ${GODOT:-.tools/godot/Godot.app/Contents/MacOS/Godot}"
T=$(mktemp -d)
. tests/netz_sperre.sh
trap 'rm -rf "$T"' EXIT
N=3; D=; case "$1" in zwei) N=1;; duell) N=1; D=duell;; belagerung) N=1; export MODUS=5;; esac
start() { $G --headless --max-fps 60 --path . res://tests/netz_team.tscn -- "$@"; }
start host $N Ajax $D > "$T/host" 2>&1 & H=$!
i=0; while ! grep -q bereit "$T/host" && [ $i -lt 40 ]; do sleep 0.5; i=$((i+1)); [ $i -gt 16 ] && break; done
f=0; P=
i=1; for n in Hektor Paris Helena; do
	[ $i -gt $N ] && break
	start gast $N $n $D $([ "$1" = geht ] && [ $i = 2 ] || [ "$1 $2" = "belagerung geht" ] && echo geht) > "$T/gast$i" 2>&1 & P="$P $!"
	i=$((i+1))
done
wait $H || f=1; for p in $P; do wait $p || f=1; done
for r in host gast1 gast2 gast3; do [ -f "$T/$r" ] && { echo "== $r"; grep -vE '^(Godot|Metal|$)|DBG|INF' "$T/$r"; }; done
[ "$(grep -h STAND "$T"/* | sort -u | wc -l)" -eq 2 ] || { echo "Stand nicht überall gleich"; f=1; }
grep -lE 'SCRIPT ERROR|^ERROR' "$T"/* && f=1
[ $f = 0 ] && echo OK || { echo FEHLER; exit 1; }
