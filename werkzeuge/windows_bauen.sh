#!/bin/sh
# Baut build/tribut-windows.zip zum Verschicken, geht auch auf dem Mac. In der Regel macht das GitHub, siehe .github/workflows/version.yml.
# Mit "probe" entsteht stattdessen build/probe/probe.exe: dasselbe Programm, spielt aber tests/netz_spiel.tscn, für tests/windows.sh.
# Braucht windows_release_x86_64.exe aus den Exportvorlagen von Godot 4.8 in .tools/vorlagen/.
cd "$(dirname "$0")/.." || exit 1
G=.tools/godot/Godot.app/Contents/MacOS/Godot
[ -f .tools/vorlagen/windows_release_x86_64.exe ] || { echo "Es fehlt .tools/vorlagen/windows_release_x86_64.exe"; exit 1; }
mkdir -p build && touch build/.gdignore
# Nur Ordner aus dem Git kommen ins Spiel, wie in app_bauen.sh
for o in */; do
	[ -n "$(git ls-files "$o" | head -1)" ] || touch "$o.gdignore"
done
if [ "$1" = probe ]; then
	git diff --quiet -- project.godot export_presets.cfg || { echo "project.godot oder export_presets.cfg ist geändert"; exit 1; }
	trap 'git checkout -q -- project.godot export_presets.cfg' EXIT
	sed -i.alt 's|^run/main_scene=.*|run/main_scene="res://tests/netz_spiel.tscn"|' project.godot
	sed -i.alt 's|tests/\*, ||' export_presets.cfg
	rm -f project.godot.alt export_presets.cfg.alt
	Z=build/probe; N=probe
else
	Z=build/windows; N=tribut
fi
rm -rf $Z && mkdir -p $Z
$G --headless --path . --import > /dev/null 2>&1
$G --headless --path . --export-release Windows $Z/$N.exe || exit 1
# Alles steckt in einer Datei: So startet das Spiel auch, wenn jemand sie allein aus dem Zip zieht
[ "$(ls $Z)" = "$N.exe" ] || { echo "Neben $N.exe liegt noch etwas:"; ls $Z; exit 1; }
[ $N = probe ] && exit 0
fremd=$(python3 -I werkzeuge/inhalt_pruefen.py $Z/tribut.exe)
[ -z "$fremd" ] || { echo "Nicht aus dem Git, aber im Spiel. So nicht weitergeben:"; echo "$fremd"; exit 1; }
rm -rf build/zip build/tribut-windows.zip && mkdir -p build/zip/tribut && cp $Z/tribut.exe build/zip/tribut/
for p in "freunde_windows.txt:Lies mich zuerst.txt" "lizenzen.txt:Lizenzen.txt"; do  # BOM und Zeilenenden für Windows
	{ printf '\357\273\277'; awk '{printf "%s\r\n", $0}' "werkzeuge/${p%%:*}"; } > "build/zip/tribut/${p#*:}"
done
(cd build/zip && zip -qrX ../tribut-windows.zip tribut) && rm -rf build/zip
du -sh $Z/tribut.exe build/tribut-windows.zip
