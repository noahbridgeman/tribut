#!/bin/sh
# Prüft Spiel und Schutzregeln der gemeinsamen Bestenliste gegen Googles Nachbau von Firestore, ohne das echte Projekt anzufassen.
# Aufruf: GODOT=<Programm> tests/bestenliste.sh   Braucht Java. Der Nachbau (64 MB) landet in .tools/.
set -e
cd "$(dirname "$0")/.."
JAR=${JAR:-.tools/firestore.jar}
[ -f "$JAR" ] || { mkdir -p .tools; curl -fsSL -o "$JAR" https://storage.googleapis.com/firebase-preview-drop/emulator/cloud-firestore-emulator-v1.19.8.jar; }
java -jar "$JAR" --host 127.0.0.1 --port 8123 --rules werkzeuge/bestenliste.rules > /tmp/firestore.log 2>&1 &
NACHBAU=$!
trap 'kill $NACHBAU' EXIT
for i in $(seq 60); do curl -s -o /dev/null http://127.0.0.1:8123/ && break; sleep 0.5; done
"${GODOT:-godot}" --headless --path . -s tests/test_rekorde.gd -- "http://127.0.0.1:8123/v1/projects/probe/databases/(default)/documents"
