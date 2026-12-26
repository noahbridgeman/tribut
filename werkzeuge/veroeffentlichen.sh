#!/bin/sh
# Letzter Schritt jeder Version: legt sie unter dem festen Link zum Herunterladen ab.
# Setzt auf main die Marke v<Nummer aus project.godot>. Den Bau macht dann GitHub, siehe .github/workflows/version.yml.
# Vorher: Nummer in project.godot erhöhen, Abschnitt in NEUES.md schreiben, main pushen.
cd "$(dirname "$0")/.." || exit 1
n=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
sh werkzeuge/release_text.sh "$n" > /dev/null || exit 1
git diff --quiet HEAD || { echo "Es gibt Änderungen, die nicht eingecheckt sind"; exit 1; }
git fetch -q origin main || exit 1
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "Dieser Stand ist nicht main"; exit 1; }
git tag -a "v$n" -m "tribut $n" && git push origin "v$n"
