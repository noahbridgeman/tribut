# Von den Online-Tests eingebunden: Nur einer darf zugleich laufen, auch über mehrere Arbeitsordner hinweg.
# Alle benutzen denselben Vermittler auf Anschluss 8890, sonst landen Spieler im falschen Test.
# Die Sperre gilt, solange der Test lebt, der sie hält. Aufräumen ist nicht nötig.
SPERRE=/tmp/tribut-netztest
while ! mkdir "$SPERRE" 2>/dev/null; do
	wer=$(cat "$SPERRE/wer" 2>/dev/null)
	if [ -n "$wer" ] && ! kill -0 "$wer" 2>/dev/null; then
		mv "$SPERRE" "$SPERRE.alt.$$" 2>/dev/null && rm -f "$SPERRE.alt.$$/wer" && rmdir "$SPERRE.alt.$$"
		continue
	fi
	sleep 2
done
echo $$ > "$SPERRE/wer"
