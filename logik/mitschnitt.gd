class_name Mitschnitt
extends RefCounted
## Schreibt mit, wie jemand spielt: 30-mal je Sekunde Ort, Blick und Tasten, dazu Schüsse und Treffer.
## Daran misst werkzeuge/verhalten.gd, was Bots anders machen. Ohne Namen, nur auf dem eigenen Rechner und nur, wenn es
## in den Einstellungen an ist. Gesendet wird nichts. Je Duell eine Datei, je Runde eine Zeile JSON.

const ORDNER := "user://spielweise"
const TAKT := 1.0 / 30.0
const FASSUNG := 1
const HOECHSTENS := 20000  # Bilder je Runde, gut 11 Minuten
const DATEIEN := 100  # ältere verschwinden
## Spalten eines Bildes. Zeit in ms, Orte in cm, Winkel in Tausendstel Bogenmaß samt Rückstoß, Ducken in Prozent
enum { T, X, Y, Z, YAW, PITCH, DUCK, TASTEN, LEBEN, MUNITION, FEIND, FX, FY, FZ, FDUCK, SICHT, SPALTEN }
## Bits in TASTEN. Ab SPRINTET ist es kein Knopf, sondern was die Figur wirklich tut.
enum { VOR = 1, ZURUECK = 2, LINKS = 4, RECHTS = 8, SPRINT = 16, DUCKEN = 32, SPRINGEN = 64, FEUERN = 128, ZIELEN = 256, NACHLADEN = 512,
	WERFEN = 1024, RAUCH = 2048, SCHLAGEN = 4096, HAKEN = 8192, SPRINTET = 16384, BODEN = 32768, ANGELEGT = 65536, LAEDT = 131072, TAKTISCH = 262144 }
const LAUFEN := VOR | ZURUECK | LINKS | RECHTS

var d: Duell
var nr: int
var art := ""  # Stärke des Bots oder „online“
var datei := ""  # leer = nur sammeln, für Simulationen
var runden: Array[Dictionary] = []  # nur ohne Datei
var _bilder := []
var _ereignisse := []
var _kopf := {}
var _seit := 0.0
var _tasten := 0
var _schuesse := 0
var _auftrag := -1
var _zuletzt := 0  # Uhr im Kampf, danach zählt sie anders


func _init(duell: Duell, wer: int, gegner: String, pfad := "") -> void:
	d = duell
	nr = wer
	art = gegner
	datei = pfad
	d.treffer.connect(_treffer)


## Neuer Name für ein Duell. Räumt dabei alte Mitschnitte weg.
static func neue_datei() -> String:
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var alte := Array(DirAccess.get_files_at(ORDNER)).filter(func(f: String) -> bool: return f.ends_with(".jsonl"))
	alte.sort()
	while alte.size() >= DATEIEN:
		DirAccess.remove_absolute(ORDNER.path_join(alte.pop_front()))
	return ORDNER.path_join(Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_") + ".jsonl")


## Nach jedem Duell.tick
func nimm(dt: float) -> void:
	var s := d.spieler[nr]
	if _kopf and s.schuesse > _schuesse:  # auch der letzte, der die Runde beendet
		_ereignisse.append([_ms() if d.phase == Duell.KAMPF else _zuletzt, "schuss", s.schuesse - _schuesse])
	_schuesse = s.schuesse
	if d.phase != Duell.KAMPF:
		if _kopf:
			_schliesse()
		return
	if _kopf.is_empty():
		_beginne()
	_zuletzt = _ms()
	if not s.lebt:
		return
	_tasten = _tasten & ~LAUFEN | _gedrueckt(s)  # auch kurzes Antippen zwischen zwei Bildern zählt, nur beim Laufen gilt das Letzte
	_seit += dt
	if _seit < TAKT - 0.001 or _bilder.size() >= HOECHSTENS:
		return
	_seit = fmod(_seit, TAKT) if _seit < 2.0 * TAKT else 0.0
	_bilder.append(_bild(s))
	_tasten = 0


func _ms() -> int:
	return roundi(d.uhr * 1000.0)


func _beginne() -> void:
	_kopf = {"fassung": FASSUNG, "karte": d.karte.id, "modus": d.regeln.modus, "flagge": d.regeln.flagge, "haken": d.regeln.haken, "runde": d.runde,
		"gegner": art, "spieler": d.spieler.size(), "ich": nr, "stand": d.punkte.duplicate(), "waffen": [], "stufen": [], "leben": []}
	for s in d.spieler:
		_kopf["waffen"].append(s.waffe["id"])
		_kopf["stufen"].append(s.stufen.duplicate())
		_kopf["leben"].append(s.max_leben)
	_bilder = []
	_ereignisse = []
	_seit = TAKT
	_tasten = 0
	_schuesse = d.spieler[nr].schuesse


static func _gedrueckt(s: Spieler) -> int:
	var b := 0
	for paar: Array in [[s.lauf.y > 0.3, VOR], [s.lauf.y < -0.3, ZURUECK], [s.lauf.x < -0.3, LINKS], [s.lauf.x > 0.3, RECHTS], [s.will_sprint, SPRINT],
			[s.will_ducken, DUCKEN], [s.will_springen, SPRINGEN], [s.will_feuern, FEUERN], [s.will_zielen, ZIELEN], [s.will_laden, NACHLADEN],
			[s.will_werfen, WERFEN], [s.will_rauch, RAUCH], [s.will_schlagen, SCHLAGEN], [s.will_haken, HAKEN]]:
		if paar[0]:
			b |= paar[1]
	return b


func _bild(s: Spieler) -> Array:
	var f: Spieler
	var sieht := false
	var best := INF
	for g in d.feinde(nr):  # wen er sieht, sonst den nächsten
		if not g.greifbar() or not g.dabei:
			continue
		var frei := _sichtbar(s, g)
		var w := s.ort.distance_to(g.ort) + (0.0 if frei else 1000.0)
		if w < best:
			best = w
			f = g
			sieht = frei
	var b := _tasten | int(s.sprintet) * SPRINTET | int(s.boden) * BODEN | int(s.anlegen > 0.9) * ANGELEGT | int(s.laden > 0.0) * LAEDT | int(s.taktisch) * TAKTISCH
	var o := f.ort if f else Vector3.ZERO
	return [_ms(), _cm(s.ort.x), _cm(s.ort.y), _cm(s.ort.z), roundi(wrapf(s.yaw + s.rueck.y, -PI, PI) * 1000.0), roundi((s.pitch + s.rueck.x) * 1000.0), roundi(s.duck * 100.0),
		b, roundi(s.leben), s.munition, f.nr if f else -1, _cm(o.x), _cm(o.y), _cm(o.z), roundi(f.duck * 100.0) if f else 0, int(sieht)]


static func _cm(m: float) -> int:
	return roundi(m * 100.0)


## Freie Linie zu Kopf oder Brust, wie beim Bot. Ob er auch hinschaut, steht im Winkel.
func _sichtbar(s: Spieler, g: Spieler) -> bool:
	var a := s.auge()
	return not d.dicht(a, g.brust()) and (d.karte.frei(a, g.ort + Vector3(0, g.hoehe() - 0.17, 0)) or d.karte.frei(a, g.brust()))


func _treffer(von: int, an: int, sch: float, kopf: bool) -> void:
	if _kopf.is_empty():
		return
	if von == nr:
		_ereignisse.append([_ms(), "trifft", roundi(sch), int(kopf)])
	elif an == nr:
		_ereignisse.append([_ms(), "getroffen", roundi(sch), int(kopf)])


func _schliesse() -> void:
	var r := _kopf
	r["sieg"] = int(d.killer >= 0 and d.killer % 2 == nr % 2)
	r["durch_flagge"] = int(d.durch_flagge)
	r["ereignisse"] = _ereignisse
	r["bilder"] = _bilder
	_kopf = {}
	_bilder = []
	_ereignisse = []
	if datei.is_empty():
		runden.append(r)
		return
	warte()
	_auftrag = WorkerThreadPool.add_task(_schreibe.bind(datei, r))  # nebenher, damit beim Kill nichts ruckelt


## Bis die letzte Runde auf der Platte ist
func warte() -> void:
	if _auftrag >= 0:
		WorkerThreadPool.wait_for_task_completion(_auftrag)
		_auftrag = -1


static func _schreibe(pfad: String, r: Dictionary) -> void:
	var neu := not FileAccess.file_exists(pfad)
	var f := FileAccess.open(pfad, FileAccess.WRITE if neu else FileAccess.READ_WRITE)
	if f:
		f.seek_end()
		f.store_line(JSON.stringify(r))


## Alle Runden einer Datei, kaputte Zeilen fallen weg
static func lies(pfad: String) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	for z in FileAccess.get_file_as_string(pfad).split("\n", false):
		var j := JSON.new()
		if j.parse(z) == OK and j.data is Dictionary and int(j.data.get("fassung", 0)) == FASSUNG:
			l.append(j.data)
	return l
