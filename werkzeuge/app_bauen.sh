#!/bin/sh
# Baut build/tribut.app und build/tribut-mac.zip zum Verschicken.
# Braucht den Mac-Teil der Exportvorlagen von Godot 4.8 als .tools/vorlagen/macos.zip.
cd "$(dirname "$0")/.." || exit 1
G=.tools/godot/Godot.app/Contents/MacOS/Godot
[ -f .tools/vorlagen/macos.zip ] || { echo "Es fehlt .tools/vorlagen/macos.zip"; exit 1; }
rm -rf build/tribut.app build/tribut build/tribut-mac.zip
mkdir -p build && touch build/.gdignore
$G --headless --path . --import > /dev/null 2>&1
$G --headless --path . --export-release Mac build/tribut.app || exit 1
[ -d build/tribut.app ] || { echo "Keine App entstanden"; exit 1; }
codesign --verify --deep --strict --verbose=2 build/tribut.app || exit 1
mkdir build/tribut && cp -R build/tribut.app build/tribut/ && cp werkzeuge/freunde.txt "build/tribut/Lies mich zuerst.txt" && cp werkzeuge/lizenzen.txt build/tribut/Lizenzen.txt
ditto -c -k --norsrc --keepParent build/tribut build/tribut-mac.zip && rm -rf build/tribut
du -sh build/tribut.app build/tribut-mac.zip
