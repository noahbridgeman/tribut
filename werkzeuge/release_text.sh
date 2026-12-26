#!/bin/sh
# Gibt den Text für die Download-Seite aus: was neu ist (aus NEUES.md) und wie man tribut öffnet.
# sh werkzeuge/release_text.sh 0.11.1
cd "$(dirname "$0")/.." || exit 1
neu=$(awk -v n="## $1" '$0 == n {an = 1; next} /^## / {an = 0} an' NEUES.md)
[ -n "$(echo "$neu" | tr -d '[:space:]')" ] || { echo "In NEUES.md fehlt der Abschnitt ## $1" >&2; exit 1; }
cat <<T
**[tribut für den Mac herunterladen](https://github.com/noahbridgeman/tribut/releases/latest/download/tribut-mac.zip)**

Beide Spieler brauchen dieselbe Version.

## Neu
$neu

## Erster Start
1. Zip entpacken und \`tribut.app\` in den Ordner „Programme“ ziehen.
2. Doppelklick. macOS meldet, dass es die App nicht prüfen kann. Auf „Fertig“ klicken, nicht auf „In den Papierkorb legen“.
3. Systemeinstellungen > Datenschutz & Sicherheit öffnen, ganz nach unten gehen und neben „tribut“ auf „Dennoch öffnen“ klicken.
4. Im nächsten Fenster noch einmal „Dennoch öffnen“. Danach reicht ein Doppelklick.

Die Meldung kommt, weil tribut kein bezahltes Apple-Zertifikat hat. Bei einer neuen Version kann sie noch einmal kommen.
T
