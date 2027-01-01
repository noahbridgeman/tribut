#!/bin/bash
# Prüft den Windows-Bau auf einem Windows-Rechner von GitHub, siehe .github/workflows/version.yml. Läuft in Git Bash.
# Erwartet build/tribut-windows.zip und build/probe/probe.exe aus werkzeuge/windows_bauen.sh. Braucht Internet.
# tests/windows.sh start | fenster | partie | logik <Godot.exe>
# Ergebnisse stehen als Hinweise am Lauf, die sieht man auch ohne Anmeldung.
cd "$(dirname "$0")/.." || exit 1
mkdir -p build/pruefung; T=$(cygpath -m "$PWD/build/pruefung"); gut=0  # ganzer Pfad, das fertige Spiel wechselt in seinen eigenen Ordner
sag() { m=$(tail -c 3500 | tr -d '\r' | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}'); echo "::$1 title=$2::$m"; }
S='SCRIPT ERROR|Parse Error|USER ERROR|ERROR:|crashed'
case "$1" in
start)
	# So packt auch der Explorer aus
	powershell -NoProfile -Command "Expand-Archive -Force build/tribut-windows.zip $T/zip"; E=$T/zip/Tribun/Tribun.exe
	# Bis ins Menü und ordentlich wieder zu. --quit-after bräche mitten in den Geräuschen ab, das meldet Godot als Fehler.
	timeout 120 $E --headless --audio-driver Dummy -- --pruefung > $T/ohne_bild 2>&1; c=$?
	{ echo "Ende mit $c"; cat $T/ohne_bild; } | sag notice "Start ohne Bild"
	[ $c = 0 ] && grep -q "steht" $T/ohne_bild && ! grep -qE "$S" $T/ohne_bild || gut=1;;
fenster)  # nach start
	E=$T/zip/Tribun/Tribun.exe
	# Mit Bild: Der Rechner hat keine Grafikkarte, Windows rechnet das Bild selbst. Es geht nur darum, dass das Menü erscheint.
	$E --audio-driver Dummy --windowed --resolution 960x540 > $T/mit_bild 2>&1 & P=$!
	sleep 100
	powershell -NoProfile -File tests/windows_bild.ps1 $T/bild.jpg
	kill -0 $P 2>/dev/null && lebt=ja || lebt=nein
	taskkill //F //IM Tribun.exe > /dev/null 2>&1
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
	eins() {
		timeout 600 $G --headless --audio-driver Dummy --path . -s tests/test_$1.gd > $T/$1 2>&1; c=$?
		grep -q "SCRIPT ERROR" $T/$1 && c="$c mit Skriptfehler"
		echo "$c" > $T/$1.ende
	}
	G=$2; schnell="kern logik modi bots karten waffen treff guete menue neueste"; genau="stau maus"  # die messen Zeiten, darum allein
	for t in $schnell; do
		while [ "$(jobs -rp | wc -l)" -ge 4 ]; do sleep 0.5; done
		eins $t &
	done; wait
	for t in $genau; do eins $t; done
	for t in $schnell $genau; do
		c=$(cat $T/$t.ende); echo "$t: $c, $(grep -v '^ *$' $T/$t | tail -1 | cut -c1-90)" >> $T/logik
		[ "$c" = 0 ] || { gut=1; sag error "Test $t" < $T/$t; }
	done; sag notice "Tests ohne Bild" < $T/logik;;
esac
exit $gut
