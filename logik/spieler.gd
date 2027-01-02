class_name Spieler
extends RefCounted
## Zustand eines Spielers. Bewegt und bewaffnet wird er in Duell.

var nr: int
## true: Ein anderer Rechner führt diesen Spieler, hier wird er nur gezeigt.
var fern := false
var dabei := true  # false: Dieser Platz bleibt in der Belagerung leer
var auftritt := 0  # Belagerung: der wievielte Bot auf diesem Platz
var boss := ""  # Belagerung: id aus Belagerung.BOSSE
var groesse := 1.0  # so groß sieht und trifft man ihn. Laufen und durch Türen gehen alle gleich
var verschollen := false  # online: es kommt nichts mehr von ihm an, sein Bild steht nur noch da
var name := ""

# Eingabe
var lauf := Vector2.ZERO  # x = rechts, y = vor
var will_sprint := false
var will_taktik := false  # Doppeltipp: Es zählt nur der Moment, in dem es wahr wird
var will_ducken := false
var will_springen := false
var will_feuern := false
var will_zielen := false
var will_laden := false
var will_werfen := false  # Granate, mit Nahkampfwaffe das Messer oder die Pfanne. Geworfen wird beim Loslassen
var will_rauch := false
var will_schlagen := false
var will_haken := false

## Stufen für Tempo, Leben und Waffe (0 = beste, 5 = schlechteste)
var stufen: Array[int] = [0, 0, 0]
var viel_leben := 0  # Random: so viele HP statt der Stufe, 0 = Stufe gilt
var waffe: Dictionary = Werte.waffe("wolf")

var ort := Vector3.ZERO
var tempo := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var boden := true
var duck := 0.0
var rutscht := 0.0
var rutsch_pause := 0.0
var sprintet := false
var taktisch := false  # taktischer Sprint, nur solange er auch sprintet
var taktik := Werte.TAKTIK_DAUER  # so viele Sekunden davon hat er noch
var taktik_ruf := 0.0
var anlegen := 0.0
var lebt := true
var leben := Werte.LEBEN
var max_leben := Werte.LEBEN
var treffer_t := 99.0
var hub := 0.0  # weicht Stufen für die Kamera auf
var rueck := Vector2.ZERO  # x = hoch, y = seitlich
var pause := 0.0
var laden := 0.0
var laden_dauer := 1.0
var salve := 0  # noch ausstehende Schüsse
var vorrat := 0
var messer := 1  # mit der Pfanne: 1 = in der Hand, 0 = geworfen
var pfanne_t := 0.0  # so lange ist sie schon nicht mehr zu holen
var granaten := 1
var rauch := 1
var holt_aus := 0  # Werte.GRANATE, RAUCH, MESSER oder PFANNE, solange die Taste gehalten wird
var haken: Haken
var haken_erlaubt := true
var haken_t := 0.0  # Abklingzeit
var haken_weg := false  # auf Stufe 1 nur einmal pro Runde
var mit := 0.0  # Tempo des Floßes unter den Füßen entlang x, auch noch im Sprung
var schwung := 0.0  # kurz nach dem Haken: Fahrt behalten statt bremsen
var streu := 0.0  # 0 = ruhig, 1 = volles Dauerfeuer
var folge := 0  # wievielter Schuss am Stück, für das Muster des Rückstoßes
var schuss_t := 99.0
var schlag_t := 99.0  # seit dem letzten Faustschlag
var hebt := 0.0  # 1 = Waffe unten vom Sprint
var hoch := 0.0  # 1 = Lauf zeigt nach oben, im taktischen Sprint. Erst danach sinkt hebt
var gemerkt := false
var munition := 0
var schritt := 0.0
var tod_t := 0.0
var dach_t := 0.0  # so lange schon weit oben
var im_wasser := false
var klettert := false  # zieht sich gerade an einer Kante hoch
var durch := false  # und zwar geduckt durch ein Fenster
var kante: Array[Vector3] = []  # erst hierhin, dann dorthin
var kante_v := 0.0
var stand_y := 0.0  # so hoch stand er zuletzt
var sprung_her := 99.0  # seit dem letzten Absprung
var luft := 0.0  # schneller wird er in der Luft nicht von selbst
var _sprung_t := 0.0  # so lange wird Springen schon gehalten
var ertrunken := false
var faust := false  # der letzte Treffer war ein Faustschlag
var getroffen_von := -1  # von wem der letzte Treffer dieser Runde kam
var schutz := 0.0  # nach dem Wiederkommen im Gungame unverwundbar

var _feuer_alt := false
var _sprung_alt := false
var _duck_alt := false
var _haken_alt := false
var _taktik_alt := false
var _wurf_alt := false
var _rauch_alt := false
var _schlag_alt := false


class Haken:
	enum { FLIEGT, ZIEHT, DANEBEN }
	var lage := FLIEGT
	var ort := Vector3.ZERO
	var ziel := Vector3.ZERO
	var normale := Vector3.ZERO
	var t := 0.0
	var alter := 0.0
	var mit := 0.0  # Tempo dessen, woran er hängt
	var steht := 0.0
	var seite := Vector3.ZERO  # Schwung quer zum Seil
	var kante := false
	var gegner := false
	var wen: Spieler  # an welchem Gegner er hängt

# Statistik
var schuesse := 0
var treffer := 0
var koepfe := 0
var schaden := 0.0
var kills := 0
var tode := 0
var flaggen := 0  # an so vielen Eroberungen war er beteiligt


func _init(i: int) -> void:
	nr = i


func neu(p: Vector3, y: float) -> void:
	ort = p
	yaw = y
	tempo = Vector3.ZERO
	mit = 0.0
	pitch = 0.0
	boden = true
	duck = 0.0
	rutscht = 0.0
	rutsch_pause = 0.0
	sprintet = false
	taktisch = false
	taktik = Werte.TAKTIK_DAUER
	taktik_ruf = 0.0
	anlegen = 0.0
	lebt = true
	max_leben = float(viel_leben) if viel_leben > 0 else Werte.LEBEN_STUFEN[stufen[Werte.LEBENSPUNKTE]]
	leben = max_leben
	treffer_t = 99.0
	hub = 0.0
	rueck = Vector2.ZERO
	pause = 0.0
	laden = 0.0
	streu = 0.0
	folge = 0
	schuss_t = 99.0
	schlag_t = 99.0
	hebt = 0.0
	hoch = 0.0
	gemerkt = false
	tod_t = 0.0
	dach_t = 0.0
	im_wasser = false
	klettert = false
	sprung_her = 99.0
	luft = 0.0
	stand_y = p.y
	ertrunken = false
	faust = false
	getroffen_von = -1
	schutz = 0.0
	messer = 1
	pfanne_t = 0.0
	granaten = 1
	rauch = 1
	holt_aus = 0
	haken = null
	haken_t = 0.0
	haken_weg = false
	schwung = 0.0
	ruesten(waffe["id"])


func ruesten(id: String) -> void:
	waffe = Werte.waffe(id)
	munition = waffe["magazin"]
	vorrat = waffe["vorrat"]
	laden = 0.0
	salve = 0
	streu = 0.0
	folge = 0
	gemerkt = false


## Kann er getroffen werden? Ein eingefrorenes Bild nicht, dort ist längst niemand mehr.
func greifbar() -> bool:
	return lebt and not verschollen


## Faktor der Tempo-Stufe. Er wirkt auf Laufen, Anlegen und Nachladen.
func tempo_wert() -> float:
	return Werte.TEMPO_STUFEN[stufen[Werte.TEMPO]]


func hat_pfanne() -> bool:
	return waffe["id"] == "karpfen" and messer > 0


## Pfanne geworfen: Bis sie wieder da ist, bleiben nur die Fäuste
func nur_faeuste() -> bool:
	return waffe["id"] == "karpfen" and messer <= 0


func hat_schild() -> bool:
	return waffe["schild"]


## Will er das Gladiatorenschild vor den Körper halten? Beim Rennen, am Haken, beim Stoß und beim Werfen nicht.
func schild_vor() -> bool:
	return not sprintet and hoch <= 0.0 and not klettert and not haken_zieht() and holt_aus == 0 and schuss_t > Werte.SCHILD_OFFEN


## Was gerade vor dem Körper gehalten wird: { unten (Anteil der Körperhöhe), winkel (Kosinus), kopf (schützt ihn mit), dreh (so weit links von vorn) } oder leer.
## Weitere Schilde kommen hier dazu, den Rest erledigen schild_haelt und Duell.
func deckung() -> Dictionary:
	if hat_pfanne() and anlegen > Werte.SCHILD_AB:
		return {"unten": Werte.SCHILD_UNTEN, "winkel": Werte.SCHILD_WINKEL, "kopf": false}
	if hat_schild() and sprintet:
		return {"unten": Werte.SCHILD_LINKS[0], "winkel": Werte.SCHILD_LINKS[1], "kopf": false, "dreh": PI / 2.0} if anlegen < 1.0 - Werte.SCHILD_AB else {}
	if hat_schild() and anlegen > Werte.SCHILD_AB:
		return {"unten": Werte.SCHILD_FUESSE, "winkel": Werte.SCHILD_WINKEL, "kopf": true}
	return {}


## Hält die Deckung einen Treffer am Ort p auf, der in Richtung d fliegt?
func schild_haelt(p: Vector3, d: Vector3, am_kopf: bool) -> bool:
	var s := deckung() if lebt else {}
	var hin := yaw + float(s.get("dreh", 0.0))
	return not s.is_empty() and (s["kopf"] or not am_kopf) and p.y - ort.y > hoehe() * float(s["unten"]) \
			and Vector2(d.x, d.z).dot(Vector2(-sin(hin), -cos(hin))) < -float(s["winkel"])


func grundtempo() -> float:
	return Werte.GEHEN * tempo_wert() * float(waffe["lauf"])


## Haken: 2 = lädt nach, 1 = einmal pro Runde, 0 = keiner
func kann_haken() -> int:
	return maxi(0, 2 - stufen[Werte.TEMPO]) if haken_erlaubt else 0


func kann_rutschen() -> bool:
	return stufen[Werte.TEMPO] < 3


func kann_springen() -> bool:
	return stufen[Werte.TEMPO] < 4


func kann_sprinten() -> bool:
	return stufen[Werte.TEMPO] < 5


func haken_zieht() -> bool:
	return haken != null and haken.lage == Haken.ZIEHT


func brust() -> Vector3:
	return ort + Vector3(0, hoehe() * 0.66, 0)


func hoehe() -> float:
	return koerper() * groesse


## So viel Platz braucht er über den Füßen
func koerper() -> float:
	return Werte.HOEHE - Werte.DUCK_TIEFE * duck


func auge() -> Vector3:
	return ort + Vector3(0, Werte.AUGE - Werte.DUCK_TIEFE * duck, 0)


func flach() -> float:
	return Vector2(tempo.x, tempo.z).length()


func blick(dp := 0.0, dy := 0.0) -> Vector3:
	var p := clampf(pitch + rueck.x + dp, -1.54, 1.54)
	var y := yaw + rueck.y + dy
	return Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))


## Trefferzonen: Kopf als Kugel, Körper als Zylinder. { t, kopf } oder leer
func getroffen(o: Vector3, d: Vector3, weit: float, dick := 0.0) -> Dictionary:
	var best := weit
	var da := false
	var kopf := false
	var h := hoehe()
	var rk := 0.19 * groesse + dick
	var rl := 0.31 * groesse + dick
	var c := o - (ort + Vector3(0, h - 0.17 * groesse, 0))
	var b := c.dot(d)
	var q := b * b - (c.length_squared() - rk * rk)
	if q > 0.0:
		var t := -b - sqrt(q)
		if t > 0.0 and t < best:
			best = t
			da = true
			kopf = true
	var a := d.x * d.x + d.z * d.z
	if a > 1e-8:
		var bb := c.x * d.x + c.z * d.z
		var w := bb * bb - a * (c.x * c.x + c.z * c.z - rl * rl)
		if w > 0.0:
			var t := (-bb - sqrt(w)) / a
			var y := o.y + d.y * t
			if t > 0.0 and t < best and y > ort.y and y < ort.y + h - 0.32 * groesse:
				best = t
				da = true
				kopf = false
	return {"t": best, "kopf": kopf} if da else {}
