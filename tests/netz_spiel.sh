#!/bin/sh
# Spielt zwei ganze Partien online samt Revanche. Ein dritter Spieler muss abgewiesen werden.
# Mit "waffen" als erster Angabe: eine Partie mit Armbrust, Raketenrohr, Nahkampf und Haken.
# WAFFE=wolf,igel davor: Gastgeber und Gast haben fest diese Waffen, der Schild muss Schüsse abwehren.
# Dazu LAUFEN=1 nehmen: Ohne Bots bleiben die beiden leicht hinter einer Mauer hängen.
# Mit "modi": eine Arena-Serie mit neuer Karte in jeder Runde, bis zum Kameraflug am Ende.
# Mit "gungame": Bots spielen ein ganzes Gungame, dauert einige Minuten.
# Mit "random": ab Runde 2 sehr viel Leben, beide Seiten müssen dieselben Werte haben.
# Mit "flagge": erst erobert der Gastgeber die Flagge, dann zweimal der Gast.
# Mit "offen": Beitritt über die öffentliche Liste wie von Hand, braucht Internet, ohne dritten Spieler.
# KARTE=<Kennung> davor wählt die Karte, KARTE=wahl lässt vor jedem Duell beide wählen (mit LAUFEN=1). LAUFEN=1 lässt Bots spielen, nötig auf Karten ohne Sicht zwischen den Starts.
# LANGSAM=1: Der Gastgeber lädt die erste Karte 10 Sekunden länger, die Verbindung muss das überstehen.
# BEHALTE=<Ordner>: legt dort die vollen Protokolle ab.
# ZOOM=1: alle spielen mit dem Zielfernrohr, die Killcam muss mitzoomen.
# Mit einem Ordner als Angabe spielt der Gastgeber mit Bild und legt dort Bilder ab.
cd "$(dirname "$0")/.." || exit 1
case "$1" in gungame) DAUER=420;; esac
G="perl -e alarm(shift);exec(@ARGV)||exit(127) ${DAUER:-200} .tools/godot/Godot.app/Contents/MacOS/Godot"  # nach 200 s ist Schluss, 127 = Godot fehlt
W=; case "$1" in waffen|modi|offen|gungame|random|flagge) W=$1; shift;; esac
T=$(mktemp -d)
. tests/netz_sperre.sh
werkzeuge/noray.sh > "$T/noray.log" 2>&1 & N=$!
trap 'kill $N 2>/dev/null; [ -n "$BEHALTE" ] && cp -R "$T" "$BEHALTE"; rm -rf "$T"' EXIT
sleep 1.5
S=res://tests/netz_spiel.tscn
if [ -n "$1" ]; then $G --path . $S -- host "$T/code" $W "$1" > "$T/host" 2>&1 & else $G --headless --max-fps 120 --path . $S -- host "$T/code" $W > "$T/host" 2>&1 & fi
H=$!
i=0; while [ ! -s "$T/code" ] && [ $i -lt 200 ]; do sleep 0.1; i=$((i+1)); done
$G --headless --max-fps 120 --path . $S -- gast "$T/code" $W > "$T/gast" 2>&1 & A=$!
d=0; : > "$T/dritter"
if [ "$W" != offen ]; then
	sleep ${LANGSAM:+2}8  # nicht mitten ins Laden, da antwortet der Gastgeber nicht
	$G --headless --max-fps 120 --path . $S -- dritter "$T/code" > "$T/dritter" 2>&1; d=$?
fi
wait $A; a=$?; wait $H; h=$?
for r in host gast dritter; do echo "== $r"; grep -vE '^(Godot|Metal|$)|DBG|INF' "$T/$r"; done
echo "Gastgeber $h, Gast $a, Dritter $d"
[ $h = 0 ] && [ $a = 0 ] && [ $d = 0 ] || { echo "== Vermittler"; grep -iE "error|EADDR|fail" "$T/noray.log" | head -5; }
if [ "$W" = waffen ]; then  # Wer zuerst stirbt, feuert nicht. Darum reicht es, wenn eine Seite die Waffe gesehen hat
	SOLL="Geschoss 2,Geschoss 3,Schuss mit 0,Schlag"; case "$WAFFE" in "") ;; igel,igel) SOLL="Schuss mit 0";; *igel*) SOLL=abgewehrt;; *) SOLL=;; esac
	IFS=,; for w in $SOLL; do
		grep -h "vom Gegner gesehen" "$T/host" "$T/gast" | grep -q "$w" || { echo "nie angekommen: $w"; h=1; }
	done
fi
if [ "$W" = random ]; then
	grep -E "^Runde .* HP" "$T/host" > "$T/hp_host"; grep -E "^Runde .* HP" "$T/gast" > "$T/hp_gast"
	grep -qE "mit (2[2-9][05]|300) und" "$T/hp_host" && cmp "$T/hp_host" "$T/hp_gast" || { echo "Leben nicht gleich oder nie sehr viel"; h=1; }
fi
[ $h = 0 ] && [ $a = 0 ] && [ $d = 0 ] && echo "OK" || { echo "FEHLER"; exit 1; }
