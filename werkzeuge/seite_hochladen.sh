#!/bin/sh
# Stellt den Ordner seite/ aus dem Git ins Netz: https://noahbridgeman.github.io/tribut/
# Nur nötig, wenn sich die Seite selbst ändert. Die Versionsnummer holt sie sich allein.
cd "$(dirname "$0")/.." || exit 1
s=$(git subtree split -q --prefix seite HEAD) && git push origin "$s:refs/heads/gh-pages"
