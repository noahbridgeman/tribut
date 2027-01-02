# Tribun

Shooter für zwei oder vier Spieler (1 gegen 1, 2 gegen 2) in antiken Arenen. Neubau mit Godot 4.8 und GDScript.

**[Tribun herunterladen](https://noahbridgeman.github.io/tribut/)**

Stand: 13 Karten (5 weitere ruhen, bis sie überarbeitet sind), 14 Waffen, sechs Modi, Bots in drei Stärken und Online-Duelle per Code. `werkzeuge/app_bauen.sh` baut daraus `build/tribut-mac.zip` zum Verschicken.

Nach jedem Kill wird der Sieger schwächer: Der Getötete wählt, ob er Tempo, Leben oder Waffe eine Stufe verliert.

| Modus | Regel |
| --- | --- |
| Klassisch | Der Killer wird schwächer, der Getötete wählt. |
| Reverse | Beide starten ganz unten, der Getötete wird stärker. |
| Random | Stufen und Waffen werden jede Runde gewürfelt, für beide gleich. Das Tempo fällt nie unter 86 %: Sprinten, Springen und Rutschen gehen immer. Selten gibt es sehr viel Leben: in etwa jeder zehnten Runde 150 bis 200 HP, in etwa jeder zwanzigsten 200 bis 300. |
| Arena | Volle Stärke, beide wählen vor jeder Runde eine Waffe. |
| Gungame | Jeder Kill bringt die nächste von 14 Waffen, vom Sturmgewehr bis zum Dolch. Der Kampf läuft ohne Pause, Tote kommen nach 2 Sekunden wieder. Ein Kill mit der Faust bringt nichts, wirft den anderen aber eine Waffe zurück, Ertrinken auch. |
| Belagerung | Allein oder zu zweit gegen Wellen von Bots, so lange es geht. Es sind gewöhnliche leichte Bots, in jeder Welle einer mehr (zu zweit beginnt es mit zweien). Höchstens fünf stehen zugleich da, die übrigen rücken nach. Jede fünfte Welle führt ein Boss an: der Minotaurus stürmt mit der Doppelaxt heran, der Murmillo kommt hinter dem Gladiatorenschild, Medusa schießt genau aus der Ferne. Sie heilen nicht, mit jedem weiteren steigen Leben und Können, zu zweit halten sie mehr aus. Vor der ersten Welle wählt jeder frei eine Waffe, sie bleibt bis zum Schluss. Man startet mit wenig Tempo und Leben, nach jeder Welle steigt man bei einem davon eine Stufe auf. Zu zweit wählt jeder gleichzeitig für sich, auch wer gerade gefallen ist. Wer nach 12 Sekunden nicht gewählt hat, bekommt eins von beiden zugelost. Wer fällt, ist in der nächsten Welle wieder da. Sind beide gefallen, ist es vorbei. |

Mit „Unfair“ hilft die Wahl dem Führenden statt dem Verlierer. Mit der Karte „Beide wählen“ nimmt vor jedem Duell jeder eine Karte und das Los entscheidet. Gespielte Karten fallen weg, bis alle dran waren. Unter „Regeln“ stehen Siegkills (ab 1), Serien, Kartenwechsel, Haken (sonst aus), Flagge und Waffen. Mit Flagge gewinnt die Runde auch, wer lange genug allein bei ihr steht. Im Gungame bringt sie die nächste Waffe und steht danach woanders. Die Zeiten folgen aus dem Weg auf der Karte und dem Tempo des langsameren Spielers.

![Die Karten in einem älteren Stand](bilder/karten.jpg)

## Starten

1. [Godot 4.8](https://godotengine.org/download) herunterladen und dieses Projekt öffnen.
2. Mit F5 starten.

### Programm zum Verschicken bauen

1. Aus den Exportvorlagen von Godot 4.8 nur `macos.zip` nach `.tools/vorlagen/` legen.
2. `werkzeuge/app_bauen.sh` starten.

Für Windows ebenso `windows_release_x86_64.exe` nach `.tools/vorlagen/` legen und `werkzeuge/windows_bauen.sh` starten, das geht auch auf dem Mac. Heraus kommt `build/tribut-windows.zip` mit einer einzigen `Tribun.exe`, ohne Installation.

Zum Veröffentlichen die Nummer in `project.godot` erhöhen, einen Abschnitt in `NEUES.md` schreiben, dieselbe Nummer oben in `daten/neues.json` mit höchstens drei kurzen Zeilen und einem Bild `oberflaeche/neues/<Nummer>.webp` (640 × 400) eintragen, main pushen und `sh werkzeuge/veroeffentlichen.sh` starten. GitHub baut dann beide Fassungen, prüft die für Windows auf einem Windows-Rechner (`tests/windows.sh`) und legt sie unter dem Link oben ab. Die Seite selbst liegt in `seite/`, nach Änderungen daran `sh werkzeuge/seite_hochladen.sh` starten.

Die App ist ad-hoc signiert, also ohne Entwicklerzertifikat. macOS sperrt sie deshalb nach einem Download, bis man sie in den Systemeinstellungen freigibt. Wie das geht, steht in `werkzeuge/freunde.txt`, die mit im Zip liegt.

Alle Tasten lassen sich unter Einstellungen, Steuerung neu belegen. Dort steht auch, ob Ducken (samt Rutschen) und Zielen gehalten oder umgeschaltet werden, für den Controller ebenso auf seiner Seite. Umgeschaltet bleibt man nach dem Rutschen geduckt, bis man nochmal drückt, springt oder lossprintet.

| Taste | Wirkung |
| --- | --- |
| W A S D, Maus | Laufen, Umsehen |
| Umschalt | Sprinten. Zweimal kurz nacheinander und halten: taktischer Sprint, bis zu 2 Sekunden schneller, danach lädt er nach. Die Waffe zeigt nach oben und ist später schussbereit |
| Leertaste | Springen. Vor einer schulter- bis kopfhohen Kante vorwärts laufen und halten: hochziehen. Vor einem Fenster: hindurchschwingen |
| C oder Strg | Ducken, im Sprint rutschen |
| Linke, rechte Maustaste | Schießen, Zielen. Mit der Bratpfanne rechts halten: Schild für den Oberkörper. Das Gladiatorenschild hält man von selbst vor sich, links stößt es zu |
| R | Nachladen |
| V | Schlagen: schwach, geht mit jeder Waffe und beim Nachladen |
| E oder Q | nur mit der Regel „Haken“: Enterhaken, nochmal drücken löst ihn. Links, rechts und Umsehen lenken den Schwung |
| X | Markieren: setzt eine rote Raute auf eine Stelle der Karte, 5 Sekunden lang. Gegner lassen sich nicht markieren, und jeder Spieler hat nur eine Raute: Seine neue löst seine alte ab. Bei 2 gegen 2 sieht es der Mitspieler, bei 1 gegen 1 auch der Gegner |
| Tab | Halten: Übersicht mit Kills, Toden, K/D, Schaden, Trefferquote und Kopftreffern, nach Teams getrennt, in jedem Modus. Die Zahlen gelten für die ganze Serie |
| G oder mittlere Maustaste | Granate, mit Dolch das Messer, mit Bratpfanne die Pfanne selbst: halten und loslassen |
| F | Rauch: halten und loslassen |
| 1, 2, 3 oder Klick | tribut wählen |
| Mausrad | nur beim Übungsziel: Waffe wechseln |
| Esc, F3 | Pause, Bildrate |

Im Spiel geht auch ein PlayStation- oder Xbox-Controller, die Menüs bleiben bei der Maus. Es gilt immer, was zuletzt benutzt wurde. Unter Einstellungen, Controller lassen sich alle Knöpfe außer Start neu belegen, dort stehen auch Empfindlichkeit und Vibration.

| Controller | Wirkung |
| --- | --- |
| Linker, rechter Stick | Laufen, Umsehen |
| RT / R2, LT / L2 | Schießen, Zielen |
| LB / L1 | nur mit der Regel „Haken“: Enterhaken |
| RB / R1, Y / △ | Granate, Rauch: halten und loslassen |
| A / ×, B / ○, X / □ | Springen, Ducken (im Sprint rutschen), Nachladen |
| Stick eindrücken | links Sprinten (bis der Stick zurückgeht), im Sprint nochmal: taktischer Sprint. Rechts Schlagen |
| Steuerkreuz oder linker Stick, dann A / × | tribut und Waffe wählen |
| Steuerkreuz hoch | Markieren |
| View / Create | Halten: Übersicht |
| Steuerkreuz links, rechts | nur beim Übungsziel: Waffe wechseln |
| Start / Options | Pause |

## Grafik einstellen

Unter Einstellungen, Grafik (auch in der Pause) gibt es vier Vorlagen: Sparsam, Mittel, Hoch und Ultra. Darunter lässt sich alles einzeln stellen: Auflösung, Bildrate, Schatten, Oberflächen, Kantenglättung, 3D-Schärfe, Eckenschatten, Spiegelungen, Lichtstrahlen, Streulicht und Leuchten. Im Vollbild darf macOS den Spielmodus einschalten, der Hintergrundarbeit zurückhält und so kurze Hänger seltener macht. Beim ersten Start schlägt das Spiel eine Vorlage passend zum Mac vor, danach ändert sich nichts von selbst.

## Online spielen

Ein Spieler eröffnet, der andere gibt den Code ein. Bei 2 gegen 2 kommen bis zu drei dazu. Der Gastgeber teilt die Teams ein, freie Plätze übernehmen Bots auf seinem Rechner. Die Gäste sind nur mit ihm verbunden, er reicht alles weiter. Geht ein Gast, spielt ein Bot für ihn weiter. Gefallene schauen ihrem Mitspieler zu, die Runde gewinnt das Team mit dem letzten Überlebenden.

 Das Duell läuft auf dem Rechner des Gastgebers.
Öffentliche Duelle stehen mit Name, Karte und Modus in einer Liste, dort geht es ohne Code.

- **Zusammenfinden:** über zwei kostenlose öffentliche MQTT-Bretter (`broker.hivemq.com`, `broker.emqx.io`), eines genügt. Kein Konto, kein eigener Server. Es sind Testdienste ohne Zusage, dass es sie immer gibt. Austauschen: `bretter` in `netz/treffpunkt.gd`.
- **Verbinden:** Beide erfragen ihre Adresse von außen bei Google und Cloudflare (STUN) und klopfen gleichzeitig beieinander an. Danach läuft alles direkt, über IPv4 oder IPv6.
- **Grenze:** Manche Anschlüsse, oft Mobilfunk oder Firmennetze, lassen keine direkte Verbindung zu. Dann hilft nur ein eigener Server, der weiterleitet ([noray](https://github.com/foxssake/noray), Adresse in den Einstellungen).
- **Adressen:** Über die Bretter gehen IP-Adressen nur verschlüsselt. Die beiden Spieler eines Duells können die Adresse des anderen technisch sehen. Bei einem öffentlichen Duell gilt das für jeden, der beitritt.
- **Ohne Internet:** Im selben WLAN zeigt das Spiel die Adresse des Gastgebers als Code.

## Aufbau

- `logik/`: Regeln, Bewegung, Waffen. Läuft ohne Bild.
- `netz/`: Verbindung und Glättung der Gegnerbewegung.
- `grafik/`: Figuren, Waffen, Effekte, Geräusche, Kameraflug am Ende (`flug.gd`). `kartenbild.gd` ist die Grundlage aller Karten, manche haben eine eigene Datei in `orte/`, alle nach Vorlagen neu gebauten nutzen vorerst `orte/schlicht.gd`.
- `oberflaeche/`: Menüs, Anzeige, Einstellungen. Farben, Schriften und Muster stehen nur in `stil.gd`.
- `schriften/`: Alegreya Sans für alles Kleinere in den Menüs. Im Spiel steht alles in `tribut_spiel.ttf`, das ist Almendra mit eigenen Ziffern (`werkzeuge/ziffern_bauen.py`).
- `oberflaeche/mosaik/`: Band, Wand, Tafeln und die Schrift aus einzelnen Steinen als fertige Bilder. Sie entstehen mit `werkzeuge/mosaik_bauen.py`, das Gesicht der Schieberegler mit `werkzeuge/steingesicht_bauen.py`. `oberflaeche/mosaik.gd` setzt daraus Wörter und Tafeln, `mosaikwand.gd` bewegt Band und Wand, `steinwort.gd`, `regler.gd` und `farbstein.gd` sind Knopf, Schieberegler und Farbwahl. Die Bilder der Downloadseite legt `werkzeuge/seite_bilder.gd` daraus in `seite/` ab. Die Schleife dahinter rechnet `werkzeuge/seite_film.gd`.
- Alle Menüseiten zeichnet `oberflaeche/menue.gd`. Welche Karten hinter dem Hauptmenü stehen und von wo man sie sieht, steht in `grafik/titelblick.gd`. `oberflaeche/zeichen.gd` zeichnet die Sinnbilder und Banner.
- `grafik/stoffe/`: Oberflächen und Blätter als Bilder. Sie entstehen mit `werkzeuge/stoffe_packen.gd`, `stoffe_malen.gd` und `blaetter_malen.gd`. Die Statuen baut `grafik/statue.gd` beim Start.
- `grafik/himmel/`: Himmel der Karten (`werkzeuge/himmel_packen.gd`).
- `grafik/guete.gd`: alle Grafikstufen. `grafik/lichtraum.gd` rechnet beim Laden das Umgebungslicht einer Karte aus.
- `main.gd`: setzt alles zusammen.

## Prüfen

Die Skripte erwarten Godot in `.tools/godot`, noray in `.tools/noray` und Bun in `.tools/bun`.

- `godot --headless --path . -s tests/test_logik.gd`: Regeln, Bewegung, Feuerrate
- `godot --headless --path . -s tests/test_kern.gd`: Stufen, tribut-Wahl, alle Waffen, Geschosse, Haken
- `HOME=<leerer Ordner> godot --headless --path . -s tests/test_controller.gd`: Controller im Spiel, Auswahl zwischen den Runden, Umbelegen
- `godot --headless --path . -s tests/test_waffen.gd`: Hand am Griff, Abzug fest am Gehäuse, Raketenrohr beim Laden aus dem Bild
- `godot --headless --path . -s tests/test_bots.gd [-- <Karte>]`: Bots kämpfen auf jeder Karte, prüft auch Wege und Startplätze
- `HOME=<leerer Ordner> godot --headless --path . -s tests/test_mitschnitt.gd`: Aufzeichnung der Spielweise und ihre Auswertung
- `godot --headless --path . -s werkzeuge/verhalten.gd -- <Ordner mit Mitschnitten>`: vergleicht, wie ein Mensch und wie die Bots dieselben Runden spielen. Die Mitschnitte entstehen mit „Aufzeichnen“ in den Einstellungen und liegen in `spielweise` neben den Einstellungen. Sie gehören nicht ins Repo
- `godot --headless --path . -s tests/test_karten.gd`: Kartendaten, störende Kleinteile, schräge Wände
- `godot --headless --path . -s tests/test_floesse.gd`: Floßketten, Mitfahren, Umsteigen, Ertrinken
- `godot --headless --path . -s tests/test_modi.gd`: Modi, Serien, Kartenwechsel, Kartenwahl, Arena-Wahl, Gungame, Übertragung an den Gast
- `godot --headless --path . -s tests/test_flimmern.gd [-- <Karte>]`: sucht Flächen, die genau aufeinander liegen
- `godot --headless --path . -s tests/test_flagge.gd [-- <Karte>]`: Flagge erobern, abnehmen, umkämpft, Übertragung an den Gast, Plätze und Bots auf jeder Karte
- `tests/netz.sh`: Duell direkt, weitergeleitet und per Adresse
- `tests/bestenliste.sh`: Rekorde und die gemeinsame Bestenliste samt Schutzregeln (`werkzeuge/bestenliste.rules`) gegen einen Nachbau von Firestore. Ohne Nachbau: `-s tests/test_rekorde.gd`
- `godot --headless --path . -s tests/test_team.gd [-- regeln|<Karte>]`: Regeln für 2 gegen 2 und Bots auf jeder Karte
- `HOME=<leerer Ordner> godot --headless --path . -s tests/test_zeichen.gd`: Markieren und die Belegung dafür
- `HOME=<leerer Ordner> godot --headless --path . -s tests/test_tafel.gd`: Übersicht auf Tab, Zählung der Tode und Übertragung an den Gast. Bilder davon macht `tests/tafel_bild.tscn`
- `godot --headless --path . -s tests/test_belagerung.gd [-- regeln | spiel <Karte>]`: Wellen, Aufstieg, Übertragung an den Gast und Bots auf jeder Karte. Die Zahlen dazu stehen in `logik/belagerung.gd`
- `tests/netz_team.sh`: 2 gegen 2 mit vier Spielen auf einem Rechner. Mit `zwei` nur ein Gast und zwei Bots, mit `geht` geht ein Gast, mit `duell` 1 gegen 1, mit `belagerung` zu zweit gegen die Wellen. Mit MODUS und KARTE davor wählt man beides
- `tests/netz_spiel.sh`: ganze Partien samt Revanche, ein dritter Spieler wird abgewiesen. Mit `waffen`: Armbrust, Raketenrohr, Nahkampf, Haken. Mit `modi`: Arena-Serie mit neuer Karte in jeder Runde, mit `gungame` ein ganzes Gungame, mit `random` eine Partie mit sehr viel Leben, mit `flagge` gewinnen beide Seiten Runden über die Flagge
- `godot --headless --path . -s tests/test_stau.gd`: Gegner bei schlechter Leitung: keine Sprünge, keine Treffer auf eingefrorene Gegner
- `godot --headless --path . -s tests/test_treff.gd`: Unsinn und Angriffe von Fremden auf Liste und Verbindungsaufbau
- `tests/netz_internet.sh`: Duell per Code und aus der Liste über die echten öffentlichen Dienste. `tests/netz_spiel.sh offen` spielt es mit allen Menüs
- `godot --headless --path . -s tests/test_schaerfe.gd`: Auflösung aus den Einstellungen (`grafik/schaerfe.gd`)
- `HOME=<leerer Ordner> TESTHEIM=1 godot --headless --path . -s tests/test_guete.gd`: Grafikstufen prüfen, speichern und laden
- `STUFE=<Vorlage> ZEILEN=1080 godot --resolution 480x270 --path . res://tests/kosten.tscn -- [zerlege] [Karte]`: Grafikzeit in voller Bildschirmgröße. Rechnet unsichtbar, das Fenster darf klein sein. Kleine Fenster allein sagen nichts über das Vollbild
- `HOME=<leerer Ordner> godot --resolution 1600x1000 --path . res://tests/klick.tscn`: Mausklicks treffen auch bei fester Auflösung
- `tests/netz_abbruch.sh`: ein Spieler geht mitten im Duell
- `godot --path . res://tests/messen.tscn -- 20`: Bildrate mit allen Waffen. Mit `--disable-vsync` vor der Szene ohne Bildschirmtakt
- `godot --resolution 1280x720 --path . res://tests/team_bild.tscn -- <Ordner>`: Lobby und Anzeige bei 2 gegen 2
- `godot --path . res://tests/menue_bild.tscn -- <Ordner>`: Bilder aller Menüs
- `godot --path . res://tests/spiel_modi.tscn -- <Ordner> [Sekunden] [Karte]`: spielt jede Karte an, misst die Bildrate und macht Bilder
- `godot --path . -s tests/ansicht.gd -- <Ordner> <Karte>`: Bilder einer Karte
- `godot --resolution 320x200 --path . -s tests/anzeige_bild.gd -- <Ordner> <Bild einer Karte>`: Anzeige im Spiel, tribut-Wahl und Waffenwahl
- `godot --headless --path . -s tests/test_flug.gd`: Der Kameraflug am Ende stößt auf keiner Karte irgendwo an
- `sh werkzeuge/kartenbilder.sh [Karte …]`: rechnet die Bilder der Kartenauswahl neu, nach jeder sichtbaren Änderung an einer Karte
- `python3 werkzeuge/ohne_fenster.py <Godot> --path . …`: jeder Bildtest ganz ohne Fenster, nimmt niemandem den Fokus
- `godot --resolution 320x200 --path . -s tests/hand.gd -- <Datei> <Waffe> …`: Waffen in der eigenen Hand. `tests/figur_nah.gd` zeigt die Figuren aus der Nähe, `tests/blick.gd` Karten auf jeder Grafikstufe, `tests/effekte_bild.gd` die Effekte.
- `godot --path . res://tests/waffen_ansicht.tscn -- <Ordner>`: Bilder aller Waffen

Tests, die ein Fenster öffnen, mit `--audio-driver Dummy` starten, dann bleiben sie stumm.

Wer mitarbeitet, liest zuerst [CLAUDE.md](CLAUDE.md).

## Symbole

Die Symbole im Spiel stammen von [game-icons.net](https://game-icons.net), Lizenz [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Icons made by Skoll, Lorc, DarkZaitzev and Delapouite. Einzelheiten stehen in `symbole/LIZENZ.txt`.
