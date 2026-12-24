class_name Spieler
extends RefCounted
## Zustand eines Spielers. Bewegt und bewaffnet wird er in Duell.

var nr: int
## true: Ein anderer Rechner führt diesen Spieler, hier wird er nur gezeigt.
var fern := false
var name := ""

# Eingabe
var lauf := Vector2.ZERO  # x = rechts, y = vor
var will_sprint := false
var will_ducken := false
var will_springen := false
var will_feuern := false
var will_zielen := false
var will_laden := false

var ort := Vector3.ZERO
var tempo := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var boden := true
var duck := 0.0
var rutscht := 0.0
var rutsch_pause := 0.0
var sprintet := false
var anlegen := 0.0
var lebt := true
var leben := Werte.LEBEN
var treffer_t := 99.0
var hub := 0.0  # weicht Stufen für die Kamera auf
var rueck := Vector2.ZERO  # x = hoch, y = seitlich
var pause := 0.0
var laden := 0.0
var streu := 0.0
var schuss_t := 99.0
var hebt := 0.0  # 1 = Waffe unten vom Sprint
var gemerkt := false
var munition := 0
var schritt := 0.0
var tod_t := 0.0

var _feuer_alt := false
var _sprung_alt := false
var _duck_alt := false

# Statistik
var schuesse := 0
var treffer := 0
var koepfe := 0
var schaden := 0.0


func _init(i: int) -> void:
	nr = i


func neu(p: Vector3, y: float) -> void:
	ort = p
	yaw = y
	tempo = Vector3.ZERO
	pitch = 0.0
	boden = true
	duck = 0.0
	rutscht = 0.0
	rutsch_pause = 0.0
	sprintet = false
	anlegen = 0.0
	lebt = true
	leben = Werte.LEBEN
	treffer_t = 99.0
	hub = 0.0
	rueck = Vector2.ZERO
	pause = 0.0
	laden = 0.0
	streu = 0.0
	schuss_t = 99.0
	hebt = 0.0
	gemerkt = false
	munition = Werte.WOLF["magazin"]
	tod_t = 0.0


func hoehe() -> float:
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
func getroffen(o: Vector3, d: Vector3, weit: float) -> Dictionary:
	var best := weit
	var da := false
	var kopf := false
	var h := hoehe()
	var c := o - (ort + Vector3(0, h - 0.17, 0))
	var b := c.dot(d)
	var q := b * b - (c.length_squared() - 0.19 * 0.19)
	if q > 0.0:
		var t := -b - sqrt(q)
		if t > 0.0 and t < best:
			best = t
			da = true
			kopf = true
	var a := d.x * d.x + d.z * d.z
	if a > 1e-8:
		var bb := c.x * d.x + c.z * d.z
		var w := bb * bb - a * (c.x * c.x + c.z * c.z - 0.31 * 0.31)
		if w > 0.0:
			var t := (-bb - sqrt(w)) / a
			var y := o.y + d.y * t
			if t > 0.0 and t < best and y > ort.y and y < ort.y + h - 0.32:
				best = t
				da = true
				kopf = false
	return {"t": best, "kopf": kopf} if da else {}
