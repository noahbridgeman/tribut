#!/bin/sh
# Baut build/tribut.app und build/tribut-mac.zip zum Verschicken.
# Mit einem Ordner als Angabe landet beides dort, etwa solange das Spiel aus build/ noch läuft.
# Braucht den Mac-Teil der Exportvorlagen von Godot 4.8 als .tools/vorlagen/macos.zip.
cd "$(dirname "$0")/.." || exit 1
G=.tools/godot/Godot.app/Contents/MacOS/Godot
Z=${1:-build}
[ -f .tools/vorlagen/macos.zip ] || { echo "Es fehlt .tools/vorlagen/macos.zip"; exit 1; }
rm -rf $Z/tribut.app $Z/tribut $Z/tribut-mac.zip
mkdir -p build "$Z" && touch build/.gdignore
# Nur Ordner aus dem Git kommen in die App. Alles andere, etwa Vorlagen und private Bilder, übersieht Godot dann.
for o in */; do
	[ -n "$(git ls-files "$o" | head -1)" ] || touch "$o.gdignore"
done
$G --headless --path . --import > /dev/null 2>&1
$G --headless --path . --export-release Mac $Z/tribut.app || exit 1
[ -d $Z/tribut.app ] || { echo "Keine App entstanden"; exit 1; }
# Startet die App einmal ohne Bild: Ein Skript, das nicht lädt, fällt sonst erst beim Spielen auf
$Z/tribut.app/Contents/MacOS/tribut --headless --audio-driver Dummy --quit-after 200 2>&1 | grep -E "SCRIPT ERROR|Parse Error" && { echo "Die App startet nicht sauber. So nicht weitergeben."; exit 1; }
# Gegenprobe: Jedes Bild und jeder Klang in der App muss aus dem Git stammen
fremd=$(python3 -I werkzeuge/inhalt_pruefen.py $Z/tribut.app/Contents/Resources/tribut.pck)
[ -z "$fremd" ] || { echo "Nicht aus dem Git, aber in der App. So nicht weitergeben:"; echo "$fremd"; exit 1; }
codesign --verify --deep --strict --verbose=2 $Z/tribut.app || exit 1
mkdir $Z/tribut && cp -R $Z/tribut.app $Z/tribut/ && cp werkzeuge/freunde.txt "$Z/tribut/Lies mich zuerst.txt" && cp werkzeuge/lizenzen.txt $Z/tribut/Lizenzen.txt
ditto -c -k --norsrc --keepParent $Z/tribut $Z/tribut-mac.zip && rm -rf $Z/tribut
du -sh $Z/tribut.app $Z/tribut-mac.zip
