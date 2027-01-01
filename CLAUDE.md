# Tribun: Regeln für die Zusammenarbeit

Tribun ist ein 3D-Ego-Shooter für zwei Spieler oder vier (2 gegen 2, freie Plätze übernehmen Bots). Er wird mit Godot 4.8 und GDScript als
Programm zum Herunterladen für Mac und Windows gebaut. Mac und Windows spielen zusammen, jede Version erscheint für beide. Vorläufer war ein Browserspiel in einer HTML-Datei.

## Was zählt

1. Gute Optik und rucklerfreies Spiel gehen vor.
2. Installierbar ohne Entwicklerzertifikat.
3. Ein Spieler hostet das Duell selbst, die anderen treten per Code bei.

## Arbeiten mit Git

- Niemand arbeitet direkt auf `main`. Jede Änderung bekommt einen eigenen Zweig und einen Pull Request.
- Ein Pull Request behandelt ein Thema.
- Kleine Szenen und Skripte statt großer, damit sich Änderungen nicht in die Quere kommen.
- `.godot/` und `build/` werden nie eingecheckt. Die `.uid`- und `.import`-Dateien von Godot schon.

## Regeln für den Code

- Die Spiellogik kennt die Grafik nicht. Sie muss ohne Bild laufen (`--headless`), damit Tests und Bot-Duelle möglich sind.
- Nichts im Kampf vorbereiten: Effekte, Waffen und Figuren sind vor dem Rundenstart geladen und einmal gezeichnet.
- Was man sieht, hält Spieler und Kugeln auf. Unsichtbare Grenzen (Art `luft`) halten nur Spieler und Bolzen auf, nie Kugeln.
- Flächen liegen nie genau aufeinander, sonst flimmern sie.
- Alles, was über das Netz kommt, wird geprüft und begrenzt. Späte oder doppelte Nachrichten dürfen nichts kaputt machen.
- Texte im Spiel sind deutsch und kurz. Das Spiel heißt „Tribun“, so geschrieben. Klein „tribut“ heißt nur noch die Wahl nach den Kills.
- Technisch bleibt es bei `tribut`: Repo, Downloadadressen, Zip-Namen, App-Kennung, Netzkennungen und der Ordner der Einstellungen (`custom_user_dir_name`). Nicht umbenennen, sonst gehen Einstellungen, Links oder Verbindungen verloren.

## Kartendaten

`daten/karten.json` enthält alle 18 Karten in Metern, Mitte = 0, y = Höhe.
Karten mit `"ruht":true` sind noch nicht überarbeitet und stehen im Spiel nicht zur Wahl. Ist eine fertig, kommt nur dieser Eintrag weg. Die Reihenfolge der Karten bleibt, sie gilt auch übers Netz.
Ein Kasten ist `[x0, x1, y0, y1, z0, z1, art]`, bei schrägen Kästen folgt der Winkel in Grad um die eigene Mitte. Seite A liegt bei negativem x.
`flaggen` sind die Plätze der Flagge `[x, z, y, Weg, weit]`, von beiden Seiten etwa gleich schnell erreichbar. Weg und weit sind Laufmeter vom fernsten Start und von fast überall, daraus folgen die Zeiten der Flagge (`Duell._stelle_flaggenzeit`). `tests/test_flagge.gd` prüft sie.
`siegerplatz` ist nur für Tests da, nicht spielbar. Bei `zug` (Flöße) stehen die fahrenden Teile unter `fahrt`.
Kleine Dinge, die keine Deckung geben und nur im Weg stehen, kommen nicht auf die Karten. Ausnahme: einzelne Fässer und Wagenräder im Hafen, wie in der Vorlage.

Forum, Hafen, Kolosseum, Kerker, Toskana, Wald und Weingut folgen Noahs Vorlagen in Aufbau und Größe. Sie müssen nicht symmetrisch sein.
