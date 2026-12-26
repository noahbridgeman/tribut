#!/bin/bash
# Prüft den Windows-Bau auf einem Windows-Rechner von GitHub, siehe .github/workflows/version.yml. Läuft in Git Bash.
# Erwartet build/tribut-windows.zip und build/probe/probe.exe aus werkzeuge/windows_bauen.sh. Braucht Internet.
# tests/windows.sh start | partie | logik <Godot.exe>
# Ergebnisse stehen als Hinweise am Lauf, die sieht man auch ohne Anmeldung.
cd "$(dirname "$0")/.." || exit 1
mkdir -p build/pruefung; T=$(cygpath -m "$PWD/build/pruefung"); gut=0  # ganzer Pfad, das fertige Spiel wechselt in seinen eigenen Ordner
sag() { m=$(tail -c 3500 | tr -d '\r' | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}'); echo "::$1 title=$2::$m"; }
S='SCRIPT ERROR|Parse Error|USER ERROR|ERROR:|crashed'
case "$1" in
start)
	# So packt auch der Explorer aus
	powershell -NoProfile -Command "Expand-Archive -Force build/tribut-windows.zip $T/zip"; E=$T/zip/tribut/tribut.exe
	timeout 120 $E --headless --audio-driver Dummy --quit-after 200 > $T/ohne_bild 2>&1; c=$?
	{ echo "Ende mit $c"; cat $T/ohne_bild; } | sag notice "Start ohne Bild"
	[ $c = 0 ] && grep -q Godot $T/ohne_bild && ! grep -qE "$S" $T/ohne_bild || gut=1
	# Mit Bild: Der Rechner hat keine Grafikkarte, Windows rechnet das Bild selbst. Es geht nur darum, dass das Menü erscheint.
	$E --audio-driver Dummy --windowed --resolution 960x540 > $T/mit_bild 2>&1 & P=$!
	sleep 100
	powershell -NoProfile -File tests/windows_bild.ps1 $T/bild.jpg
	kill -0 $P 2>/dev/null && lebt=ja || lebt=nein
	taskkill //F //IM tribut.exe > /dev/null 2>&1
	{ echo "läuft nach 100 s: $lebt"; head -40 $T/mit_bild; } | sag notice "Start mit Bild"
	[ $lebt = ja ] && ! grep -qE 'SCRIPT ERROR|Parse Error' $T/mit_bild || gut=1
;;
bild)  # klein genug für die Hinweise am Lauf, die je 4096 Zeichen fassen
	base64 -w4000 $T/bild.jpg | awk '{print "::notice title=Bild " NR "::" $0}';;
partie)
	P=build/probe/probe.exe
	timeout 200 $P --headless --audio-driver Dummy --max-fps 120 -- host $T/code offen > $T/host 2>&1 & H=$!
	i=0; while [ ! -s $T/code ] && [ $i -lt 300 ]; do sleep 0.2; i=$((i+1)); done
	timeout 200 $P --headless --audio-driver Dummy --max-fps 120 -- gast $T/code offen > $T/gast 2>&1; g=$?
	wait $H; h=$?
	for r in host gast; do { echo "Gastgeber $h, Gast $g"; grep -vE '^(Godot|$)|DBG|INF' $T/$r; } | sag notice "Partie $r"; done
	[ $h = 0 ] && [ $g = 0 ] || gut=1;;
logik)
	$2 --headless --path . --import > /dev/null 2>&1
	export TESTHEIM=1
	for t in kern logik modi bots karten waffen treff stau guete maus menue neueste; do
		timeout 300 $2 --headless --audio-driver Dummy --path . -s tests/test_$t.gd > $T/$t 2>&1; c=$?
		echo "$t: $c, $(grep -v '^ *$' $T/$t | tail -1)"
		[ $c = 0 ] && ! grep -q "SCRIPT ERROR" $T/$t || { gut=1; tail -c 2500 $T/$t | sag error "Test $t"; }
	done > $T/logik; grep '^::' $T/logik; grep -v '^::' $T/logik | sag notice "Tests ohne Bild";;
esac
exit $gut
