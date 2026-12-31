extends "res://grafik/orte/hafen.gd"
## Werft: kleiner Arbeitshafen in einer grünen Bucht. Vier Gruben, unter dem Hof durch einen Gang verbunden, in den
## beiden langen liegt je ein unfertiges Boot. Darüber führt eine steinerne Bogenbrücke vom Hafenkontor (Norden) zur Bootshalle (Süden).

const HOF := 1.3
const OBEN := 4.3
const WASSER := -0.25
const SOHLE := -0.9  # Boden der Gruben und des Gangs darunter
const SAAT := 5
const HUB := 0.9  # um so viel steht am Ende alles höher, denn tiefer als 0 kann in den Kartendaten niemand laufen
const MAUER: Array[Color] = [Color("aba08f"), Color("d2c7b2"), Color("e9ddc6")]  # heller, grauer Stein
const SAND_STEIN: Array[Color] = [Color("cfa27c"), Color("eccba0"), Color("fbecd0")]
const GRAU_PLATTE := Color("b9b2a6")
const HONIG := Color("d9a868")
const PLATTE := Color("dcb78c")
const PLATTE_HELL := Color("f6e0b8")
const PLATTE_ROT := Color("cf8a62")
const TEER := Color("5c3a2a")
const LEHM := Color("dc6c3e")
const LEHM_TIEF := Color("9c4028")
const GRAUHOLZ := Color("b69a7c")
const MARINE := Color("26395a")
const TUERKIS := Color("3fa59a")
const MOOS := [Color("4f8a34"), Color("b4d048")]


func _stimmung() -> Dictionary:
	return {"hoch": -48.0, "seite": -38.0, "sonne": "e2e8ee", "kraft": 0.42, "satt": 1.12, "wind": 1.9, "regen": Vector2(2.6, 1.2), "schatten": "9fb6de", "umlicht": 0.7, "nebel": "8fa0ae", "nebel_ab": 20.0, "nebel_bis": 230.0,
		"himmel": {"oben": "66798c", "mitte": "8fa0ae", "rand": "c3cbca", "bedeckt": 0.88, "wolke_tief": "5a6b80", "wolke_hell": "b9c3c9"},
		"see": {"vorn": "7fa6a6", "hinten": "54788a", "gischt": 0.66}}


func _stoffe() -> void:
	super()
	f = _form()


## Womit gebaut wird. Karten, die auf der Werft aufbauen, haben ihre eigene
func _form() -> Form:
	return Sparform.new()


func _kasten(art: String, a: Vector3, b: Vector3, i: int) -> void:
	a.y -= HUB
	b.y -= HUB
	f.lage = _b.lage
	_ton = MAUER
	var m := (a + b) * 0.5
	match art:
		"grund":  # Erde unter dem Pflaster, damit nirgends ein Loch bleibt
			_glatt("matt", Vector3(a.x, SOHLE - 0.3, a.z), Vector3(b.x, b.y - 0.06, b.z), Color("8a6c48"), Color("8a6c48"))
			_erde(a, b)
		"gangdecke":
			_gangdecke(a, b)
		"gangpfeiler":
			_ton = [Color("948f7c"), Color("bdb49c"), Color("d3c9ae")]
			_mauerwerk(Vector3(a.x + 0.03, a.y, a.z + 0.03), Vector3(b.x - 0.03, b.y - 0.2, b.z - 0.03), 2, 0.36, 0.0, 0.55)
			f.lage = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
			_balken_grob(Vector3(m.x, b.y - 0.09, a.z - 0.3), Vector3(m.x, b.y - 0.09, b.z + 0.3), 0.62, 0.2)
		"rand":
			_ton = [Color("b5aea4"), Color("d3ccc0"), Color("f3ede0")]
			_grubenrand(a, b)
		"beckenwand":
			_ton = [Color("8a9a58"), Color("c2b888"), Color("d0cc86")]  # unten veralgt
			_mauerwerk(a + Vector3(0.0, 0, 0.01), b - Vector3(0.0, 0.05, 0.01), 0, 0.44, 0.0, 0.95)
			_grubenpfosten(a, b)
		"woodstep":
			_stiege(a, b)
		"gitter":
			_grubengitter(a, b)
		"schirm":
			_schirm(a, b, m.x < 0.0)
		"pfeiler":
			pass
		"fass":
			_holzfass(Transform3D(Basis(Vector3.UP, f.z(0, 3)).scaled(Vector3(0.85, 1, 0.85)), Vector3(m.x, a.y, m.z)))
		"holzstapel":
			_stammstapel(a, b)
		"stamm2":  # obere Lage, von hier springt man ins Fenster
			for k in 3:
				_stamm(Vector3(a.x + f.z(0, 0.25), b.y - 0.235, lerpf(a.z + 0.3, b.z - 0.3, k / 2.0)), b.x - f.z(0, 0.15), 0.245)
		"planken2":
			for lage_ in 3:
				_bohlen(Vector3(a.x + f.z(0, 0.08), a.y + lage_ * 0.15, a.z + 0.1), Vector3(b.x - f.z(0, 0.08), a.y + lage_ * 0.15 + 0.14, b.z - 0.1), 0, 0.3, HONIG.lerp(GRAUHOLZ, 0.35 * lage_))
		"karren":
			_plankenkarren(a, b)
		"amphoren":
			f.lage = Transform3D(Basis(Vector3.UP, PI * 0.5), m)
			_amphorenregal(Vector3(-1.02, a.y - m.y, -0.475), Vector3(1.02, b.y - m.y, 0.475))
		"marmor":
			f.lage = Transform3D(Basis.IDENTITY, Vector3(0, a.y, 0))
			for r in 3:
				var z := a.z + r * 0.1
				while z < b.z - r * 0.12 - 0.1:
					var l := f.z(0.7, 1.15)
					if b.z - r * 0.12 - z - l < 0.45:
						l = b.z - r * 0.12 - z
					f.stein("matt", Vector3(a.x + f.z(0, 0.05), r * 0.465, z + 0.01), Vector3(b.x - f.z(0, 0.06), (r + 1) * 0.465 - 0.01, z + l - 0.01), MAUER[0].lerp(MAUER[1], f.z(0.2, 1.0)).lerp(SAND_STEIN[1], f.z(0, 0.35)), MAUER[2], 0.07, 7, 0.07)
					for w in 3:  # Keillöcher vom Brechen im Steinbruch
						_block(Vector3(b.x - 0.12, (r + 0.72) * 0.465, z + l * (0.25 + w * 0.22)), Vector3(b.x - 0.02, (r + 0.88) * 0.465, z + l * (0.25 + w * 0.22) + 0.07), MAUER[0].darkened(0.4), MAUER[0].darkened(0.3), 0.01)
					z += l
		"crate":
			var z := lerpf(a.z, b.z, 0.5)
			_holzkiste(a, Vector3(lerpf(a.x, b.x, 0.56), b.y, b.z))
			_holzkiste(Vector3(lerpf(a.x, b.x, 0.57), a.y, a.z + 0.05), Vector3(b.x, a.y + 0.95, b.z - 0.1))
			_sack(Vector3(lerpf(a.x, b.x, 0.79), a.y + 0.94, z), 0.36)
		"huette":
			_huette(a, b)
		"boot":
			f.lage = f.lage * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(m.x, a.y, m.z))
			var hin := f.lage
			for x: float in [-1.3, 1.3]:
				_block(Vector3(x - 0.14, 0, -1.0), Vector3(x + 0.14, 0.26, 1.0), GRAUHOLZ.darkened(0.2), GRAUHOLZ, 0.03)
			f.lage = hin * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 1.62, 0))
			_rumpf(f, 4.7, 1.12, 1.36, 0, 8, [TEER, TEER, TEER.lightened(0.06), GRAUHOLZ, GRAUHOLZ, KREIDE.darkened(0.1), ROT_BRETT, TUERKIS], false)
		"zaun":
			_zaun(a, b)
		"bound":
			_ton = KALK
			_fassade(Vector3(a.x, HOF, a.z), Vector3(b.x, b.y - HOF, b.z), [3, 0, 9, 6][clampi(int((a.x - 2.0) / 6.0), 0, 3)])
	f.lage = Transform3D.IDENTITY


# --- Deckungen ---

func _sack(o: Vector3, g: float) -> void:
	f.stein("matt", o + Vector3(-g, 0, -g * 0.75), o + Vector3(g, g * 0.85, g * 0.75), Color("c9a06a"), Color("e6c792"), 0.14, 8, 0.09)


## Hohe Blende am Kopf eines Beckens: Schiffsplanken an Pfosten, im Westen dazu ein Segeltuch darüber
func _schirm(a: Vector3, b: Vector3, west: bool) -> void:
	var x := (a.x + b.x) * 0.5
	var y0 := a.y + 0.04
	var k := 0
	while y0 < b.y - 0.1:  # alte Schiffsplanken, verschieden breit, in zwei Stücken gestoßen
		var h := minf(f.z(0.2, 0.34), b.y - 0.02 - y0)
		if b.y - y0 - h < 0.12:
			h = b.y - 0.02 - y0
		var stoss := f.z(-0.12, 0.12)
		for stueck: Array in [[a.z + f.z(0, 0.16), stoss], [stoss, b.z - f.z(0, 0.16)]]:
			var ton: Color = [GRAUHOLZ, HONIG.lerp(GRAUHOLZ, 0.5), GRAUHOLZ.darkened(0.18), TUERKIS.lerp(GRAUHOLZ, 0.62), GRAUHOLZ.lightened(0.08)][wuerfel(5)]
			_block(Vector3(x - 0.05 + f.z(-0.012, 0.012), y0 + 0.004, stueck[0] + 0.004), Vector3(x + 0.05 + f.z(-0.012, 0.012), y0 + h - 0.004, stueck[1] - 0.004), ton, ton.lightened(0.1), 0.02)
			for z: float in [stueck[0] + 0.32, stueck[1] - 0.32]:  # Holznägel
				_block(Vector3(x - 0.075, y0 + h * 0.4, z), Vector3(x + 0.075, y0 + h * 0.4 + 0.045, z + 0.045), TEER, TEER, 0.008)
		y0 += h
		k += 1
	for z: float in [a.z + 0.25, 0.0, b.z - 0.25]:
		for s: float in [-1.0, 1.0]:
			_balken_grob(Vector3(x + s * 0.09, a.y - 0.05, z), Vector3(x + s * 0.09, b.y + f.z(0.0, 0.2), z + f.z(-0.05, 0.05)), 0.17, 0.1, 0.0, Vector3.RIGHT)
		for w in 3:  # Seil um die Pfosten
			f.rohr("matt", [Vector3(x - 0.17, b.y - 0.34 + w * 0.045, z - 0.11), Vector3(x + 0.17, b.y - 0.33 + w * 0.045, z - 0.11), Vector3(x + 0.17, b.y - 0.34 + w * 0.045, z + 0.11), Vector3(x - 0.17, b.y - 0.33 + w * 0.045, z + 0.11), Vector3(x - 0.17, b.y - 0.34 + w * 0.045, z - 0.11)], [0.022, 0.022, 0.022, 0.022, 0.022], 5, SEIL, SEIL)
	if west:
		f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(a.x + 0.02, b.y, 0.6))
		_segeltuch_schlicht(2.5, 1.45, OCKER.lerp(KREIDE, 0.45))
	f.lage = Transform3D.IDENTITY


## Schlichtes schweres Tuch, das von y = 0 herunterhängt
func _segeltuch_schlicht(breit: float, hoch: float, c: Color) -> void:
	var p := func(i: int, k: int) -> Vector3:
		var u := i / 14.0
		var v := k / 7.0
		return Vector3((u - 0.5) * breit * (1.0 - 0.1 * v), 0.03 - v * hoch * (0.78 + 0.22 * sin(u * 5.0 + 0.6)), 0.1 + 0.05 * sin(u * 19.0 + v) * v)
	for i in 14:
		for k in 7:
			var q := [p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]
			var n: Vector3 = (q[1] - q[0]).cross(q[0] - q[3]).normalized()
			for r: float in [1.0, -1.0]:
				f.platt("matt", PackedVector3Array(q.map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0, signf(n.z) * 0.006 * r))), n * r, c.darkened(0.03 * (i % 3)))


## Baumstämme und Planken zwischen Pfosten
func _stammstapel(a: Vector3, b: Vector3) -> void:
	_glatt("matt", a + Vector3(0.45, 0, 0.3), b - Vector3(0.45, 0.35, 0.3), TEER.darkened(0.45), TEER.darkened(0.45))
	var s := (b.z - a.z - 0.02) / 4.0  # Abstand in einer Lage
	var r := s * 0.445
	var hoch := sqrt(4.0 * r * r - s * s * 0.25)  # so liegt jeder Stamm genau in der Mulde der unteren
	for lage_ in 4:
		var n := 4 if lage_ % 2 == 0 else 3
		for k in n:
			var z := a.z + 0.01 + s * (k + (0.5 if n == 4 else 1.0))
			_stamm(Vector3(a.x + f.z(0, 0.3), a.y + r + lage_ * hoch, z), b.x - f.z(0, 0.3), r)
	for x: float in [a.x + 0.6, b.x - 0.6]:
		for z: float in [a.z - 0.05, b.z + 0.05]:
			_balken_grob(Vector3(x, a.y, z), Vector3(x + f.z(-0.08, 0.08), b.y + f.z(-0.05, 0.1), z), 0.13, 0.13, 0.0, Vector3.RIGHT)


## Gefällter Stamm: rund, leicht krumm und verjüngt, mit rissiger Rinde, Aststümpfen und Jahresringen
func _stamm(o: Vector3, bis_x: float, r: float) -> void:
	var weit := _abstand(f.lage * o) > 8.0
	var n := 9 if weit else 18
	var teile := maxi(6, roundi((bis_x - o.x) / 0.3)) if not weit else 4
	var ph := f.z(0, 6.0)
	var dick := f.z(0.9, 0.99)
	var dreht := 1.0 if wuerfel(2) == 0 else -1.0  # das dicke Ende liegt mal hier, mal dort
	var rinde: Color = [Color("8f6f54"), Color("a1825f"), Color("7f6a57"), Color("947a60"), Color("86684c")][wuerfel(5)]
	var tief := rinde.darkened(0.42)
	var kahl := f.z(0.15, 0.85)  # um diese Stelle ist die Rinde ab
	var hat := wuerfel(3) > 0
	var holz := Color("cfa878").lerp(GRAUHOLZ, 0.3)
	var mitte := func(i: int) -> Vector3:
		var u := float(i) / teile
		return Vector3(lerpf(o.x, bis_x, u), o.y + 0.012 * sin(u * 5.0 + ph), o.z + 0.016 * sin(u * 3.7 + ph * 1.7))
	var streif := range(n).map(func(k: int) -> float: return (0.85 if k % 2 else 0.12) * f.z(0.75, 1.15))  # Furchen laufen durch
	var ringe := []
	for i in teile + 1:
		var u := float(i) / teile
		var ring := []
		for k in n:
			var w := TAU * k / n
			var furche := 0.5 + 0.5 * sin(w * 9.0 + 1.3 * sin(u * 9.0 + ph) + ph * 2.0)
			var g := r * dick * (1.0 - 0.09 * (u if dreht > 0.0 else 1.0 - u))
			g *= 1.0 + 0.035 * sin(w * 2.0 + ph) + 0.022 * sin(w * 3.0 - u * 4.0 + ph) - 0.03 * furche
			var nn := Vector3(0, cos(w), sin(w))
			var c := rinde.lerp(tief, clampf(float(streif[k]) + 0.18 * sin(u * 14.0 + k * 1.7 + ph), 0.0, 1.0))
			if hat and absf(u - kahl) < 0.13 + 0.05 * sin(k * 2.1) and cos(w - ph) > 0.2:
				c = holz.darkened(f.z(0.0, 0.1))
			ring.append([(mitte.call(i) as Vector3) + nn * g, nn, c])
		ringe.append(ring)
	for i in teile:
		for k in n:
			var j := (k + 1) % n
			var q := [ringe[i][k], ringe[i + 1][k], ringe[i + 1][j], ringe[i][j]]
			f.tri("matt", q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], q[0][2], q[1][2], q[2][2])
			f.tri("matt", q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], q[0][2], q[2][2], q[3][2])
	for e: Array in [[0, -1.0], [teile, 1.0]]:
		var m: Vector3 = mitte.call(e[0])
		var kern := Vector3(0, f.z(-0.12, 0.12), f.z(-0.12, 0.12)) * r
		var nn := Vector3(e[1], 0, 0)
		var stufen := [1.0, 0.9, 0.86, 0.68, 0.64, 0.46, 0.42, 0.22, 0.17, 0.0]
		var farben := [tief, rinde, holz.lightened(0.1), holz, holz.darkened(0.2), holz.lightened(0.05), holz.darkened(0.18), holz, holz.darkened(0.25), holz.darkened(0.3)]
		if weit:
			stufen = [1.0, 0.86, 0.46, 0.0]
			farben = [rinde, holz.lightened(0.05), holz.darkened(0.12), holz.darkened(0.3)]
		for h in stufen.size() - 1:
			for k in n:
				var pk := func(kk: int, hh: int) -> Vector3:
					var v: Vector3 = ringe[e[0]][kk % n][0] - m
					return m + v * float(stufen[hh]) * (1.0 + (0.03 * sin(kk * 2.3 + hh) if hh > 0 else 0.0)) + kern * (1.0 - float(stufen[hh]))
				var q := [pk.call(k, h), pk.call(k + 1, h), pk.call(k + 1, h + 1), pk.call(k, h + 1)]
				var c0: Color = farben[h]
				var c1: Color = farben[h + 1]
				f.tri("matt", q[0], q[1], q[2], nn, nn, nn, c0, c0, c1)
				if h < stufen.size() - 2:
					f.tri("matt", q[0], q[2], q[3], nn, nn, nn, c0, c1, c1)
	for k in 2:  # Aststümpfe
		var i := 1 + wuerfel(teile - 1)
		var w := f.z(-0.9, 0.9) + (PI if k else 0.0)
		var nn := Vector3(0, cos(w), sin(w))
		var m: Vector3 = mitte.call(i)
		f.rohr("matt", [m + nn * r * 0.7, m + nn * r * 0.96 + Vector3(0.02, 0, 0), m + nn * r * 1.03 + Vector3(0.03, 0, 0), m + nn * r * 1.03 + Vector3(0.03, 0, 0)], [r * 0.3, r * 0.24, r * 0.18, 0.0], 9, tief, holz)


func _plankenkarren(a: Vector3, b: Vector3) -> void:
	f.lage = Transform3D(Basis.IDENTITY, Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5))
	var h := (b - a) * 0.5
	_glatt("matt", Vector3(-h.x + 0.4, 0.15, -h.z + 0.35), Vector3(h.x - 0.4, 0.65, h.z - 0.35), TEER, TEER)
	_bohlen(Vector3(-h.x, 0.62, -h.z + 0.18), Vector3(h.x, 0.74, h.z - 0.18), 0, 0.3, GRAUHOLZ)
	for r in 4:
		for k in 5:
			var z := lerpf(-h.z + 0.24, h.z - 0.54, k / 4.0)
			var c := BRETT.lightened(f.z(0, 0.22)).lerp(GRAUHOLZ, f.z(0, 0.5))
			_block(Vector3(-h.x + f.z(0.0, 0.4), 0.75 + r * 0.17, z), Vector3(h.x - f.z(0.0, 0.4), 0.91 + r * 0.17, z + 0.29), c, c.lightened(0.12), 0.015)
	for x: float in [-1.2, 1.2]:
		for z: float in [-h.z + 0.08, h.z - 0.08]:
			_rolle(Vector3(x, 0.56, z), 0.56, 0.12)
	for x: float in [-1.7, 1.7]:
		for z: float in [-h.z + 0.14, h.z - 0.14]:
			_balken_grob(Vector3(x, 0.55, z), Vector3(x, 1.6, z), 0.1, 0.1, 0.0, Vector3.RIGHT)


## Pechhütte aus Brettern mit Schindeldach, in der Schräge der Vorlage
func _huette(a: Vector3, b: Vector3) -> void:
	var m := Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5)
	var hin := f.lage * Transform3D(Basis.IDENTITY, m)
	var h := (b - a) * 0.5
	f.lage = hin
	_glatt("matt", Vector3(-h.x + 0.16, 0, -h.z + 0.16), Vector3(h.x - 0.16, 1.7, h.z - 0.16), TEER.darkened(0.3), TEER.darkened(0.2))
	for s in 4:
		var q := _seite(Vector3(-h.x + 0.1, 0, -h.z + 0.1), Vector3(h.x - 0.1, 1.75, h.z - 0.1), s)
		var l: float = q[1]
		f.lage = hin * q[0]
		var n := roundi(l * 2.0 / 0.27)
		for k in n:
			var x := lerpf(-l, l, float(k) / n)
			var c := TUERKIS.lerp(GRAUHOLZ, f.z(0.15, 0.75)).darkened(f.z(0, 0.12))
			_block(Vector3(x + 0.006, 0.02 + f.z(0, 0.05), -0.08), Vector3(x + l * 2.0 / n - 0.006, 1.76, f.z(-0.015, 0.01)), c, c.lightened(0.1), 0.014)
		for y: float in [0.3, 1.4]:
			_block(Vector3(-l, y, 0.0), Vector3(l, y + 0.13, 0.055), GRAUHOLZ.darkened(0.25), GRAUHOLZ, 0.015)
	f.lage = hin
	for x: float in [-h.x + 0.08, h.x - 0.08]:
		for z: float in [-h.z + 0.08, h.z - 0.08]:
			_balken_grob(Vector3(x, 0, z), Vector3(x, 1.8, z), 0.17, 0.17, 0.0, Vector3.RIGHT)
	f.dach(h.x * 2.0 + 0.3, h.z * 2.0 + 0.3, 1.76, 0.62, LEHM.lerp(GRAUHOLZ, 0.35), LEHM_TIEF, GRAUHOLZ)
	f.lage = hin * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(h.x - 0.02, 0, 0))
	_ranke([Vector3(1.9, 0, 0.06), Vector3(1.8, 0.8, 0.06), Vector3(1.3, 1.6, 0.06)], 0.22, EFEU, 8.0)


## Halber oder ganzer Bootsrumpf, x zum Bug, y = 0 am Kiel. Planken von Gang ab bis Gang bis, dazu Spanten
func _rumpf(w: Form, lang: float, breit: float, hoch: float, ab: int, bis: int, toene: Array, spanten: bool) -> void:
	var weit := _abstand(w.lage.origin)
	var n := 18 if weit < 10.0 or spanten else (12 if weit < 35.0 else 8)
	var gaenge := 8
	var rand := func(u: float) -> float: return hoch * (0.82 + 0.34 * pow(absf(u), 2.4))
	var pkt := func(u: float, v: float, s: float, ein: float) -> Vector3:
		var bb := breit * pow(maxf(0.0, 1.0 - pow(absf(u), 2.5)), 0.62) * pow(v, 0.46) * (1.0 - 0.08 * v * v)
		return Vector3(u * lang * (0.42 + 0.08 * v), lerpf(0.0, rand.call(u), v), s * maxf(0.0, bb - ein))
	for s: float in [-1.0, 1.0]:
		var raus := Vector3(0, -0.5, s).normalized()  # für alle Planken gleich, sonst klaffen sie an den Stößen
		for i in n:
			var u0 := 2.0 * i / n - 1.0
			var u1 := 2.0 * (i + 1) / n - 1.0
			for k in range(ab, bis):
				if spanten and k >= bis - 2 and (i < 3 + k % 3 or i > n - 5 + k % 2):
					continue  # hier fehlt noch die Planke
				var v0 := float(k) / gaenge
				var v1 := float(k + 1) / gaenge
				var q := [pkt.call(u0, v0, s, 0.0), pkt.call(u1, v0, s, 0.0), pkt.call(u1, v1, s, 0.0), pkt.call(u0, v1, s, 0.0)]
				var nn: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1])
				if nn.length() < 0.00001:
					continue
				nn = nn.normalized()
				if nn.z * s < 0.0:
					nn = -nn
				var c: Color = (toene[k] as Color).lerp(GRAUHOLZ, 0.1 + 0.16 * absf(sin(k * 7.3 + s * 2.1 + lang))).darkened(0.05 * ((k * 2 + int(lang)) % 3))
				var vor := raus * (0.035 if k % 2 else 0.012)  # Klinkergänge, jeder zweite steht vor
				w.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p + vor)), nn, c)
				w.platt("matt", PackedVector3Array(q.map(func(p: Vector3) -> Vector3: return p - raus * 0.04)), -nn, GRAUHOLZ.darkened(0.25))
				w.platt("matt", PackedVector3Array([q[3] + vor, q[2] + vor, q[2] - raus * 0.04, q[3] - raus * 0.04]), Vector3.UP, c.lightened(0.14))
				if weit > 20.0:
					continue
				w.platt("matt", PackedVector3Array([q[0] + vor, q[1] + vor, q[1] - raus * 0.04, q[0] - raus * 0.04]), Vector3.DOWN, c.darkened(0.2))
	w.balken("matt", Vector3(-lang * 0.42, -0.02, 0), Vector3(lang * 0.42, -0.02, 0), lang * 0.018 + 0.05, lang * 0.02 + 0.05, HOLZ.darkened(0.2))
	for s: float in [-1.0, 1.0]:  # Steven
		var g := 1.0 + lang * 0.03
		w.rohr("matt", [Vector3(s * lang * 0.415, -0.02, 0), Vector3(s * lang * 0.46, rand.call(1.0) * 0.5, 0), Vector3(s * lang * 0.503, rand.call(1.0), 0), Vector3(s * lang * 0.525, rand.call(1.0) + 0.18 * g if spanten else rand.call(1.0) + 0.02, 0)], [0.05 * g, 0.055 * g, 0.05 * g, 0.04 * g], 6, HOLZ.darkened(0.15), HOLZ)
	if not spanten:
		return
	for i in range(1, 16):
		var u := lerpf(-0.94, 0.94, (i - 1) / 14.0)
		for s: float in [-1.0, 1.0]:
			var alt: Vector3 = pkt.call(u, 0.0, s, 0.0) + Vector3(0, 0.1, 0)
			for k in range(1, 8):
				var p: Vector3 = pkt.call(u, k / 7.0 * (1.05 + 0.09 * sin(i * 2.7)), s, 0.1)
				w.balken("matt", alt, p + (p - alt) * 0.06, 0.2, 0.17, BRETT.lightened(0.1 * (i % 2)), Vector3.RIGHT, 0.02)
				alt = p


## Pfosten aus Stein, dazwischen ausgeblichene Latten: der Zaun der Vorlage als Hafenzaun
func _zaun(a: Vector3, b: Vector3) -> void:
	var s := 0
	if b.x - a.x < b.z - a.z:
		s = 1 if a.x < 0.0 else 3
	else:
		s = 0
	var q := _seite(Vector3(a.x, HOF, a.z), b, s)
	var l: float = q[1]
	f.lage = q[0]
	var hin := f.lage
	_mauerwerk(Vector3(-l, -0.05, -0.46), Vector3(l, 0.42, -0.04), 0, 0.42, 0.0, 0.9)
	var n := roundi(l * 2.0 / 3.1)
	for i in n + 1:
		var x := lerpf(-l + 0.3, l - 0.3, float(i) / n)
		for k in 4:
			f.stein("matt", Vector3(x - 0.3 + f.z(0, 0.03), k * 0.39 - 0.02, -0.52), Vector3(x + 0.3 - f.z(0, 0.03), k * 0.39 + 0.37 + s * 0.004, 0.05), MAUER[0].lerp(MAUER[1], f.z(0.1, 0.8)), MAUER[2], 0.03, 2, 0.03)
		f.stein("matt", Vector3(x - 0.38, 1.54 + s * 0.006, -0.6), Vector3(x + 0.38, 1.7 + s * 0.006, 0.13), MAUER[1], MAUER[2], 0.02, 2, 0.04)
		if i == n:
			continue
		var x1 := lerpf(-l + 0.3, l - 0.3, float(i + 1) / n)
		var bretter := 9
		for k in bretter:
			var u0 := lerpf(x + 0.3, x1 - 0.3, float(k) / bretter)
			var u1 := lerpf(x + 0.3, x1 - 0.3, float(k + 1) / bretter)
			var c := ([TUERKIS, GRAUHOLZ, HONIG, KREIDE, GRAUHOLZ.darkened(0.15)][wuerfel(5)] as Color).lerp(GRAUHOLZ, f.z(0.25, 0.7))
			_block(Vector3(u0 + 0.004, 0.4, -0.27), Vector3(u1 - f.z(0.004, 0.05), 1.2 + f.z(-0.22, 0.16), -0.22 + f.z(0, 0.03)), c, c.lightened(0.15), 0.014)
		for y: float in [0.6, 1.02]:
			f.balken("matt", Vector3(x + 0.25, y, -0.17), Vector3(x1 - 0.25, y + f.z(-0.02, 0.02), -0.17), 0.08, 0.1, GRAUHOLZ.darkened(0.12))
		if (i * 5 + s) % 3 == 0:
			f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
			_ranke([Vector3(x + 0.35, 0.1, 0), Vector3(x + 0.6, 0.8, 0), Vector3(x + 1.6, 1.25, 0), Vector3(x + 2.4, 1.15, 0)], 0.2, [EFEU, WEISS, EFEU, ROT][i % 4], 8.0)
			f.lage = hin


# --- Mauer mit Öffnungen aus einzelnen Steinen ---

## x0..x1 entlang, y0..y1, Vorderseite bei z = 0, Dicke nach hinten. loecher wie bei _lochwand. unter(x) -> Oberkante der Mauer an der Stelle
func _steinwand(x0: float, x1: float, y0: float, y1: float, dick: float, loecher: Array, oben := Callable()) -> void:
	var lagen := maxi(1, roundi((y1 - y0) / 0.42))
	var h := (y1 - y0) / lagen
	for r in lagen:
		var y := y0 + r * h
		var x := x0 - (f.z(0.2, 0.6) if r % 2 else 0.0)
		while x < x1 - 0.02:
			var e := x + f.z(0.5, 1.05)
			if x1 - e < 0.3:
				e = x1
			var u := maxf(x, x0)
			var stuecke := [[u, e]]
			for l: Array in loecher:  # an den Seiten der Öffnungen schneiden
				var neu := []
				for t: Array in stuecke:
					if t.size() > 2:  # liegt schon über einem anderen Bogen
						neu.append(t)
						continue
					var a0: float = l[0] - l[1] * 0.5
					var a1: float = l[0] + l[1] * 0.5
					if y + h * 0.5 < l[2] or y + h * 0.2 > l[3]:
						neu.append(t)
						continue
					if t[0] < a0:
						neu.append([t[0], minf(t[1], a0)])
					if t[1] > a1:
						neu.append([maxf(t[0], a1), t[1]])
					var m0 := maxf(t[0], a0)
					var m1 := minf(t[1], a1)
					if l[4] > 0.0 and m1 - m0 > 0.03 and y + h > l[3] - l[4]:  # über dem Bogen, in schmalen Streifen
						var n := maxi(1, ceili((m1 - m0) / 0.26))
						for k in n:
							neu.append([lerpf(m0, m1, float(k) / n), lerpf(m0, m1, float(k + 1) / n), l])
				stuecke = neu
			for t: Array in stuecke:
				var unten := y
				var decke := y + h
				if t.size() > 2:
					unten = maxf(y, maxf(_bogen(t[2], t[0] - t[2][0]), _bogen(t[2], t[1] - t[2][0])) + 0.02)
				if oben.is_valid():
					decke = minf(decke, oben.call((t[0] + t[1]) * 0.5))
				if decke - unten < 0.05 or t[1] - t[0] < 0.05:
					continue
				var ton := _ton[0].lerp(_ton[1], f.z(0.1, 0.75)).darkened(f.z(0, 0.07))
				if _ton == MAUER and f.wuerfel.randf() < 0.24:
					ton = ton.lerp(SAND_STEIN[0].lerp(SAND_STEIN[1], 0.5), f.z(0.5, 1.0))
				var p := Vector3(t[0] + 0.005, unten + 0.003, -dick - f.z(0, 0.02))
				var q := Vector3(t[1] - 0.005, decke - 0.004, f.z(-0.02, 0.015))
				if wuerfel(6) == 0 and t.size() < 3:
					f.stein("matt", p, q, ton, _ton[2], 0.03, 2, 0.03)
				else:
					f.quader("matt", p, q, ton, _ton[2], 0.018, 0.028)
			x = e


## Bretterwand mit Öffnungen, von beiden Seiten zu sehen
func _brettwand(x0: float, x1: float, y0: float, y1: float, loecher: Array, farbe: Color, oben := Callable()) -> void:
	var kanten := [x0, x1]
	for l: Array in loecher:
		kanten.append_array([l[0] - l[1] * 0.5, l[0] + l[1] * 0.5])
	kanten = Form._dicht(kanten, 0.29)
	for i in kanten.size() - 1:
		var m: float = (kanten[i] + kanten[i + 1]) * 0.5
		var hoch: float = oben.call(m) if oben.is_valid() else y1
		var teile := [[y0, hoch]]
		for l: Array in loecher:
			if absf(m - l[0]) < l[1] * 0.5:
				teile = [[l[3], hoch]]
				if l[2] > y0 + 0.02:
					teile.append([y0, l[2]])
		var c := farbe.lerp(GRAUHOLZ, f.z(0.0, 0.3)).darkened(f.z(0, 0.1))
		if farbe.s < 0.3:  # verwittertes Holz: einzelne Bretter sind neu oder noch bemalt
			var los := f.wuerfel.randf()
			c = c.lerp(HONIG, f.z(0.5, 0.9)) if los < 0.27 else (c.lerp(TUERKIS, f.z(0.25, 0.5)) if los < 0.37 else c)
		for t: Array in teile:
			_block(Vector3(kanten[i] + 0.0062, t[0], -0.2 + f.z(0, 0.012)), Vector3(kanten[i + 1] - 0.0077, t[1], -0.1 + f.z(-0.01, 0.014)), c, c.lightened(0.12), 0.013)


# --- Bauten. Alles im Maß der Nordseite, die Südseite ist um die Mitte gedreht. ---

func _bau(nord: bool) -> void:
	var hin := Transform3D(Basis(Vector3.UP, 0.0 if nord else PI), Vector3.ZERO)
	_ton = MAUER if nord else SAND_STEIN
	var a := Vector3(-2.4, HOF, -15)
	var b := Vector3(6.45, OBEN, -7.65)
	for s in 4:  # Erdgeschoss
		var q := _seite(a, b, s)
		var l: float = q[1]
		f.lage = hin * q[0]
		var ein := [[-1.575, 1.6, -0.2, 2.2, 0.0, "tor"]] if s == 3 else []  # Eingang auf der Seite ohne Außentreppe
		var innen := Color("f0dcb8") if nord else Color("dcc6a2")
		for w: Array in ([[-l + 0.2, -2.375, 0.0], [-0.775, l - 0.2, 0.0], [-2.375, -0.775, 2.2]] if ein else [[-l + 0.2, l - 0.2, 0.0]]):
			_glatt("putz", Vector3(w[0], w[2], -0.33), Vector3(w[1], 2.98, -0.27), innen, innen)
		_steinwand(-l, l, -0.1, 2.72, 0.28, ein)
		if ein:
			for e: float in [-1.0, 1.0]:
				_balken_grob(Vector3(-1.575 + e * 0.86, -0.05, -0.14), Vector3(-1.575 + e * 0.86, 2.3, -0.14), 0.16, 0.42, 0.0, Vector3.BACK)
			_balken_grob(Vector3(-2.7, 2.31, -0.12), Vector3(-0.45, 2.31, -0.12), 0.46, 0.24)
			f.stein("matt", Vector3(-2.4, -0.2, -0.4), Vector3(-0.75, 0.012, 0.1), MAUER[1], MAUER[2], 0.02, 2, 0.03)
			for k in 4:  # Türflügel, offen an die Wand geschlagen
				var c := (TUERKIS if nord else OCKER).lerp(GRAUHOLZ, f.z(0.4, 0.65))
				_block(Vector3(-0.62 + k * 0.34, 0.06, 0.03), Vector3(-0.3 + k * 0.34, 2.16 + f.z(-0.02, 0.02), 0.09), c, c.lightened(0.12), 0.014)
			for y: float in [0.45, 1.7]:
				_block(Vector3(-0.62, y, 0.085), Vector3(0.74, y + 0.09, 0.115), EISEN, EISEN.lightened(0.15), 0.01)
		for x: float in _tore(s):
			f.lage = hin * q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.1))
			_blindtor(x, 1.7, 2.2, TUERKIS if (s + int(nord)) % 2 else ROT_BRETT.lerp(GRAUHOLZ, 0.5))
		f.lage = hin * q[0]
		if nord:  # Gesims
			var x := -l - 0.05
			while x < l:
				var w := minf(f.z(0.8, 1.3), l + 0.05 - x)
				if l + 0.05 - x - w < 0.4:
					w = l + 0.05 - x
				f.quader("matt", Vector3(x + 0.004, 2.7, -0.4), Vector3(x + w - 0.004, 2.93, 0.09), _ton[1], _ton[2], 0.01, 0.035)
				x += w
		else:
			_balken_grob(Vector3(-l - 0.1, 2.82, -0.1), Vector3(l + 0.1, 2.82, -0.1), 0.34, 0.24)
	# Obergeschoss
	a.y = OBEN
	b.y = 7.2
	var tuer := OBEN + 2.25
	for s in 4:
		var q := _seite(Vector3(a.x, 0, a.z), Vector3(b.x, 7.2, b.z), s)
		var l: float = q[1]
		f.lage = hin * q[0]
		var auf := []
		match s:
			0: auf = [[-2.025, 1.8, OBEN, tuer, 0.5, "tor"]]
			1: auf = [[2.075, 1.8, OBEN, tuer, 0.5, "tor"]]
			3: auf = [[2.425, 1.4, OBEN + 0.38, OBEN + 2.45, 0.42 if nord else 0.0, "fenster"]]  # hier springt man von der Deckung hinein
		var blind := []
		for x: float in [[0.3, 2.75], [-1.4], [-2.6, 0.0, 2.6], [-1.9, 0.3]][s]:
			blind.append([x, 0.95, OBEN + 0.95, OBEN + 2.1, 0.0, "blind"])
		if nord:
			f.lage = hin * q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.15))
			_lochwand(-l + 0.02 * (s % 2), l - 0.02 * (s % 2), OBEN - 0.05, 7.2, 0.3, auf, Color("f0b183"), Color("f8cf9f"), Color("fbe9cc"))
			for t: Array in auf:
				if t[5] == "tor":
					_steinbogen(t, OBEN, 0.3, 0.24)
				else:
					_steinbogen(t, t[2], 0.3, 0.2)
					f.stein("matt", Vector3(t[0] - 1.0, t[2] - 0.16, -0.17), Vector3(t[0] + 1.0, t[2] + 0.005, 0.26), MAUER[1], MAUER[2], 0.02, 2, 0.03)
			for t: Array in blind:
				f.platt("matt", PackedVector3Array([Vector3(t[0] - 0.48, t[2], 0.154), Vector3(t[0] + 0.48, t[2], 0.154), Vector3(t[0] + 0.48, t[3], 0.154), Vector3(t[0] - 0.48, t[3], 0.154)]), Vector3.BACK, Color("3a3444"))
				_fenster(t, 0.3, TUERKIS, 0, s % 2 == 0)
		else:
			for t: Array in auf:
				if t[5] == "tor":
					t[4] = 0.0
			_brettwand(-l, l, OBEN - 0.03, 7.25, auf, MARINE)
			for y: float in [OBEN + 0.1, OBEN + 2.6]:
				for stk: Array in ([[-l, auf[0][0] - 0.95], [auf[0][0] + 0.95, l]] if auf and y < 5.0 and auf[0][5] == "tor" else [[-l, l]]):
					if stk[1] - stk[0] > 0.2:
						_balken_grob(Vector3(stk[0], y, -0.05), Vector3(stk[1], y, -0.05), 0.14, 0.18)
			for x: float in [-l + 0.12 + 0.03 * (s % 2), -l * 0.33 + 0.12, l * 0.38, l - 0.12 - 0.03 * (s % 2)]:
				if not auf.any(func(t: Array) -> bool: return absf(t[0] - x) < 0.85):
					_balken_grob(Vector3(x, OBEN, -0.04), Vector3(x, 7.15, -0.04), 0.2, 0.18, 0.0, Vector3.BACK)
			for t: Array in auf:  # Rahmen
				for e: float in [-1.0, 1.0]:
					_balken_grob(Vector3(t[0] + e * (t[1] * 0.5 + 0.07), t[2], -0.1), Vector3(t[0] + e * (t[1] * 0.5 + 0.07), t[3] + 0.15, -0.1), 0.15, 0.3, 0.0, Vector3.BACK)
				_balken_grob(Vector3(t[0] - t[1] * 0.5 - 0.25, t[3] + 0.09, -0.1), Vector3(t[0] + t[1] * 0.5 + 0.25, t[3] + 0.09, -0.1), 0.32, 0.19)
			f.lage = hin * q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.162))
			for t: Array in blind:
				_dunkel(t)
				_fenster(t, 0.2, OCKER.lerp(GRAUHOLZ, 0.5), 0, s % 2 == 0)
	f.lage = hin
	if nord:
		for e: Array in [[b.x, b.z, 1, 1], [b.x, a.z, 1, -1], [a.x, b.z, -1, 1], [a.x, a.z, -1, -1]]:
			_eckquader(Vector3(e[0] + e[2] * 0.01, 0, e[1] + e[3] * 0.01), Vector2(e[2], e[3]), OBEN, 7.1)
	# Stube: Dielen, Decke mit Balken
	for i in 22:
		var x0 := lerpf(a.x + 0.3, b.x - 0.3, i / 22.0)
		var c := HONIG.lerp(GRAUHOLZ, f.z(0, 0.8)).darkened(f.z(0, 0.1))
		_block(Vector3(x0 + 0.005, OBEN - 0.1, (-9.6 if i < 16 else a.z + 0.28)), Vector3(x0 + 0.37, OBEN + f.z(0.0, 0.012), b.z - 0.28), c, c.lightened(0.1), 0.01)
	for q: Array in [[0.0, b.z - 0.15, 1.76, 0.34], [b.x - 0.15, -13.4, 0.34, 1.76]]:  # Schwellen
		_block(Vector3(q[0] - q[2] * 0.5, OBEN - 0.1, q[1] - q[3] * 0.5), Vector3(q[0] + q[2] * 0.5, OBEN + 0.016, q[1] + q[3] * 0.5), PLATTE, PLATTE_HELL, 0.02)
	_treppenhaus(nord, hin)
	_einrichtung(nord, hin)
	f.lage = hin
	_b.lage = hin
	_decke(Vector3(a.x, 7.2, a.z), Vector3(b.x, 7.4, b.z))
	_b.lage = Transform3D.IDENTITY
	_glatt("matt", Vector3(a.x + 0.1, 7.19, a.z + 0.1), Vector3(b.x - 0.1, 7.24, b.z - 0.1), GRAUHOLZ, GRAUHOLZ)
	for k in 6:
		_balken_grob(Vector3(lerpf(a.x + 0.7, b.x - 0.7, k / 5.0), 7.1, a.z + 0.2), Vector3(lerpf(a.x + 0.7, b.x - 0.7, k / 5.0), 7.1, b.z - 0.2), 0.18, 0.18)
	var m := Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5)
	if nord:
		f.lage = hin * Transform3D(Basis.IDENTITY, m)
		f.dach(9.6, 8.1, 7.24, 1.95, LEHM, LEHM_TIEF, HOLZ)
	else:  # Satteldach, First quer zum Steg, Giebel aus Brettern
		for s: float in [0.0, PI]:
			f.lage = hin * Transform3D(Basis(Vector3.UP, PI * 0.5 + s), m)
			_schraegdach(-4.0, 4.0, 4.85, 7.16, 2.7)
		for s in [0, 2]:
			var q := _seite(Vector3(a.x, 0, a.z), Vector3(b.x, 7.2, b.z), s)
			f.lage = hin * q[0]
			_brettwand(-4.4, 4.4, 7.22, 0, [], MARINE, func(x: float) -> float: return 7.24 + 2.52 * (1.0 - absf(x) / 4.55))
			f.lage = hin * q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.162))
			_dunkel([0.0, 0.8, 7.7, 8.7])
			_fenster([0.0, 0.8, 7.7, 8.7, 0.0, "blind"], 0.2, OCKER.lerp(GRAUHOLZ, 0.5))
		f.lage = hin * Transform3D(Basis(Vector3.UP, 0.0), m)
		_balken_grob(Vector3(0, 9.92, -4.3), Vector3(0, 9.92, 4.3), 0.26, 0.2)
	# Bewuchs
	f.lage = hin * _seite(Vector3(a.x, HOF, a.z), b, 3)[0]
	_ranke([Vector3(-3.4, 0, 0), Vector3(-3.3, 1.5, 0), Vector3(-3.45, 3.0, 0), Vector3(-3.2, 4.5, 0), Vector3(-3.4, 5.6, 0)], 0.34, EFEU if nord else ROT, 10.0)
	_ranke([Vector3(-3.2, 2.9, 0), Vector3(-1.9, 2.75, 0), Vector3(-0.6, 2.95, 0)], 0.2, EFEU, 8.0, false)
	f.lage = hin * _seite(Vector3(a.x, HOF, a.z), b, 0)[0]
	_ranke([Vector3(4.2, 0, 0), Vector3(4.1, 1.7, 0), Vector3(4.2, 3.4, 0), Vector3(3.7, 5.0, 0)], 0.26, ROT if nord else EFEU, 9.0)
	f.lage = Transform3D.IDENTITY


static func _tore(s: int) -> Array:
	return [[3.1], [], [], []][s]


func _bruecke() -> void:
	_ton = MAUER
	var boegen := [[-4.9, 4.0, HOF, 3.8, 1.05, "tor"], [0.0, 4.0, HOF, 3.8, 1.05, "tor"], [4.9, 4.0, HOF, 3.8, 1.05, "tor"]]
	for s: int in [1, 3]:
		f.lage = _seite(Vector3(-2.4, 0, -7.65), Vector3(2.4, 0, 7.65), s)[0]
		var hin := f.lage
		_steinwand(-7.64, 7.64, HOF - 0.05, OBEN + 0.78, 0.3, boegen)
		_glatt("matt", Vector3(-7.6, OBEN - 0.2, -0.2), Vector3(7.6, OBEN + 0.74, -0.1), MAUER[0].darkened(0.3), MAUER[0].darkened(0.3))  # Kern, sonst scheint der Himmel durch die Fugen
		var x := -7.6
		while x < 7.55:  # Deckplatten der Brüstung
			var w := f.z(0.8, 1.4)
			if 7.6 - x - w < 0.6:
				w = 7.6 - x
			f.quader("matt", Vector3(x + 0.005, OBEN + 0.77, -0.38), Vector3(x + w - 0.005, OBEN + 0.95 + f.z(-0.01, 0.015), 0.07), _ton[1], _ton[2], 0.012, 0.04)
			x += w
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.15))
		for l: Array in boegen:
			var ab: int = f._p["matt"].size()
			_steinbogen(l, HOF, 0.35 if l[0] else 0.38, 0.42)
			if l[0] != 0.0:  # noch einmal anders gewürfelt, sonst liegen hier zwei Steine genau in einer Ebene
				var stand := f.wuerfel.state
				for w: Dictionary in [f._p, f._n, f._c]:
					w["matt"].resize(ab)
				f.wuerfel.seed = 77
				_steinbogen(l, HOF, 0.35, 0.42)
				f.wuerfel.state = stand
		f.lage = hin
		_ranke([Vector3(-6.9, OBEN + 0.9, 0), Vector3(-4.5, OBEN + 0.75, 0), Vector3(-2.4, OBEN + 0.9, 0)], 0.24, EFEU, 8.0, false)
		_ranke([Vector3(2.45, 1.3, 0), Vector3(2.4, 2.6, 0), Vector3(2.5, 3.9, 0), Vector3(3.6, 4.9, 0), Vector3(5.6, 5.1, 0)], 0.3, [ROT, EFEU][s / 2], 9.0)
		for q: Array in [[-2.45, 3.5], [2.6, 3.2], [-0.2, 4.6]]:  # hängt von der Kante
			for k in 3:
				f.krone("blatt", Vector3(q[0] + k * 0.25, q[1] + 0.5 - k * 0.12, 0.03), Vector3(0.2, 0.3, 0.1), 16, 0.18, EFEU[0], EFEU[1], 0.9, true)
	# Gewölbe und Pfeiler aus Steinreihen
	f.lage = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
	var hin := f.lage
	for k in 4:
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.55 + k * 1.03))
		for l: Array in boegen:
			var ab: int = f._p["matt"].size()
			_steinbogen(l, HOF, 0.93, 0.2)
			_nur_innen(ab, f.lage, l)
	f.lage = hin
	for x: float in [-2.45, 2.45]:
		_glatt("matt", Vector3(x - 0.35, HOF, -2.1), Vector3(x + 0.35, 3.0, 2.1), _ton[0].darkened(0.4), _ton[0].darkened(0.4))
	_glatt("matt", Vector3(-7.6, 3.9, -2.1), Vector3(7.6, OBEN - 0.03, 2.1), _ton[0].darkened(0.4), PLATTE.darkened(0.35))
	_b.lage = Transform3D.IDENTITY
	_decke(Vector3(-2.4, 3.9, -7.65), Vector3(2.4, 4.0, 7.65))
	f.lage = Transform3D.IDENTITY
	_pflaster_in(Vector2(-2.1, -7.65), Vector2(2.1, 7.65), OBEN, 0.34, 0.25)


## Terrasse mit Treppe: im Norden aus Stein mit zugemauerten Bögen, im Süden ein Holzsteg auf Pfählen
func _terrasse(nord: bool) -> void:
	var hin := Transform3D(Basis(Vector3.UP, 0.0 if nord else PI), Vector3.ZERO)
	_ton = MAUER
	var stufe := 3.0 / 7.0
	f.lage = hin
	var wange := func(x: float) -> float: return OBEN + 0.95 if x < 12.9 else OBEN + 0.95 - (x - 12.9) / 4.55 * 2.75
	_glatt("matt", Vector3(6.5, HOF, -9.5), Vector3(12.9, OBEN - 0.1, -8.05), TEER, TEER)
	_glatt("matt", Vector3(6.5, 0.0, -14.9), Vector3(25.4, OBEN - 0.1, -10.1), TEER, TEER)
	# Vorderwand mit Treppenwange, x läuft wie im Raum
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -7.65))
	if nord:
		_steinwand(6.45, 17.45, HOF - 0.05, OBEN + 0.95, 0.3, [], wange)
		_glatt("matt", Vector3(6.5, OBEN - 0.2, -0.2), Vector3(12.85, OBEN + 0.85, -0.1), MAUER[0].darkened(0.3), MAUER[0].darkened(0.3))
		f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(0, HOF, -0.12))
		for x: float in [8.6, 11.4]:
			_steinbogen([x, 1.6, 0.0, 2.1, 0.8, "tor"], 0.0, 0.2, 0.3)
			_glatt("matt", Vector3(x - 0.78, 0, 0.08), Vector3(x + 0.78, 1.3, 0.1), Color("6d5a50"), Color("6d5a50"))
			for r in 5:
				for k in 4:
					var x0 := x - 0.8 + k * 0.4
					var y1 := minf((r + 1) * 0.4, _bogen([x, 1.6, 0, 2.1, 0.8], maxf(absf(x0 - x), absf(x0 + 0.4 - x)) - 0.03))
					if y1 - r * 0.4 > 0.08:
						f.quader("matt", Vector3(x0 + 0.01, r * 0.4 + 0.005, 0.05), Vector3(x0 + 0.39, y1 - 0.005, 0.15), LEHM.lerp(MAUER[0], f.z(0.35, 0.8)), MAUER[2], 0.015, 0.02)
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -7.65))
		_ranke([Vector3(10.0, HOF, 0), Vector3(9.95, 2.6, 0), Vector3(10.1, 3.9, 0), Vector3(11.6, 4.6, 0)], 0.28, EFEU, 9.0)
		_ranke([Vector3(14.6, HOF, 0), Vector3(14.4, 2.4, 0), Vector3(13.6, 3.7, 0)], 0.26, ROT, 9.0)
	else:
		_brettwand(6.45, 17.45, HOF, 0, [], GRAUHOLZ, func(x: float) -> float: return wange.call(x) - 0.05)
		for k in 6:
			var x := lerpf(6.7, 17.3, k / 5.0)
			_balken_grob(Vector3(x, HOF - 0.1, 0.03), Vector3(x + 0.03, wange.call(x) + 0.12, 0.03), 0.3, 0.28, 0.02, Vector3.RIGHT)
		_balken_grob(Vector3(6.5, OBEN - 0.15, 0.02), Vector3(12.9, OBEN - 0.15, 0.02), 0.2, 0.26)
		_balken_grob(Vector3(6.45, OBEN + 0.93, -0.14), Vector3(12.95, OBEN + 0.93, -0.14), 0.32, 0.13)
		_balken_grob(Vector3(12.9, OBEN + 0.93, -0.14), Vector3(17.45, wange.call(17.45) - 0.02, -0.14), 0.32, 0.13)
		f.lage = f.lage * Transform3D(Basis.IDENTITY, Vector3(9.7, 3.7, 0.0))
		_netz(2.8, 1.5)
	if nord:  # Deckplatten, auf der Treppe folgen sie der Schräge
		f.lage = hin
		var x := 6.46
		while x < 17.4:
			var e := minf(x + f.z(0.7, 1.1), 17.45)
			if 17.45 - e < 0.4:
				e = 17.45
			if x < 12.9 and e > 12.6:
				e = 12.9
			f.balken("matt", Vector3(x + 0.005, wange.call(x) + 0.0, -7.8), Vector3(e - 0.005, wange.call(e - 0.001 if e > 13.0 else 12.8), -7.8), 0.42, 0.17, _ton[1].lerp(_ton[2], f.z(0.1, 0.7)), Vector3.UP, 0.035)
			x = e
	# Stufen
	f.lage = hin
	if nord:  # Stirn des Absatzes über der obersten Stufe
		for t in 2:
			f.stein("matt", Vector3(12.8, OBEN - 0.5, -9.6 + t * 0.83), Vector3(12.96, OBEN + 0.014, -8.78 + t * 0.84), MAUER[1], MAUER[2], 0.01, 1, 0.03)
	else:
		_bohlen(Vector3(12.86, OBEN - 0.5, -9.6), Vector3(12.95, OBEN + 0.002, -7.93), 2, 0.25, BRETT.lerp(GRAUHOLZ, 0.4))
	for k in 6:
		var x0 := 12.9 + 0.65 * k
		var h := OBEN - (k + 1) * stufe
		if nord:
			_glatt("matt", Vector3(x0, HOF, -9.6), Vector3(x0 + 0.65, h - 0.12, -7.9), _ton[0], _ton[0])
			for t in 2:
				f.stein("matt", Vector3(x0 - 0.02, h - 0.3, -9.6 + t * 0.83), Vector3(x0 + 0.68, h, -8.78 + t * 0.84), MAUER[1], MAUER[2], 0.01, 2, 0.04)
		else:
			_glatt("matt", Vector3(x0 + 0.03, HOF, -9.55), Vector3(x0 + 0.6, h - 0.09, -7.9), TEER, TEER)
			_bohlen(Vector3(x0 - 0.03, h - 0.1, -9.6), Vector3(x0 + 0.65, h, -7.93), 2, 0.33, BRETT.lerp(GRAUHOLZ, 0.4))
	# Rückwand der Treppe und Brüstung zum Hof
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, -9.6))
	if nord:
		_steinwand(12.9, 25.5, HOF - 0.05, OBEN + 0.95, 0.27, [])
		_glatt("matt", Vector3(12.95, OBEN - 0.2, -0.18), Vector3(25.45, OBEN + 0.9, -0.09), MAUER[0].darkened(0.3), MAUER[0].darkened(0.3))
	else:
		_brettwand(12.9, 25.5, HOF, OBEN + 0.9, [], GRAUHOLZ.lightened(0.05))
		_balken_grob(Vector3(12.9, OBEN + 0.93, -0.13), Vector3(25.5, OBEN + 0.93, -0.13), 0.3, 0.13)
		for k in 5:
			var x := lerpf(13.1, 25.3, k / 4.0)
			_balken_grob(Vector3(x, HOF - 0.1, 0.03), Vector3(x + f.z(-0.04, 0.04), OBEN + 1.1, 0.03), 0.3, 0.28, 0.02, Vector3.RIGHT)
	# aufgesetzte Blenden
	for q: Array in [[9.3, 11.25, -7.8], [13.9, 16.3, -9.72], [19.7, 21.9, -9.72]]:
		f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, 0, q[2]))
		for k in 3:
			var c := TUERKIS.lerp(GRAUHOLZ, f.z(0.2, 0.9))
			_block(Vector3(q[0] + f.z(0, 0.08), OBEN + 0.96 + k * 0.315, -0.05), Vector3(q[1] - f.z(0, 0.08), OBEN + 1.265 + k * 0.315, 0.05), c, c.lightened(0.12), 0.018)
		for x: float in [q[0] + 0.2, q[1] - 0.2]:
			_balken_grob(Vector3(x, OBEN + 0.3, 0.09), Vector3(x, OBEN + 1.92, 0.09), 0.12, 0.08, 0.0, Vector3.BACK)
			_balken_grob(Vector3(x, OBEN + 0.3, -0.09), Vector3(x, OBEN + 1.92, -0.09), 0.12, 0.08, 0.0, Vector3.BACK)
	_pflaster_lage(hin, Vector2(16.75, -9.6), Vector2(17.45, -7.65), HOF, 0.6, 0.3)  # Fuß der Treppe
	# Boden und Außenseiten
	f.lage = hin
	if nord:
		for q: Array in [[Vector2(6.45, -15.0), Vector2(25.5, -9.85)], [Vector2(6.45, -9.85), Vector2(12.9, -7.95)]]:
			_pflaster_lage(hin, q[0], q[1], OBEN, 0.55, 0.3)
	else:
		for q: Array in [[6.45, 25.5, -15.0, -9.85], [6.45, 12.9, -9.85, -7.95]]:
			var n := roundi((q[1] - q[0]) / 0.36)
			for k in n:
				var x0 := lerpf(q[0], q[1], float(k) / n)
				var c := GRAUHOLZ.lerp(HONIG, f.z(0, 0.75)).darkened(f.z(0, 0.14))
				_block(Vector3(x0 + 0.006, OBEN - 0.09, q[2] - (f.z(0, 0.12) if q[2] < -14 else 0.0)), Vector3(x0 + (q[1] - q[0]) / n - 0.006, OBEN + f.z(-0.006, 0.014), q[3]), c, c.lightened(0.1), 0.014)
	for q: Array in [[Vector3(6.45, 0, -15.4), Vector3(25.9, OBEN + 1.1, -15.0), 2], [Vector3(25.5, 0, -15.4), Vector3(25.9, OBEN + 1.1, -9.6), 1]]:
		var t := _seite(q[0], q[1], q[2])
		f.lage = hin * t[0]
		if nord:
			_steinwand(-t[1], t[1], HOF - 0.2, OBEN + 1.1, 0.4, [])
			_glatt("matt", Vector3(-t[1] + 0.05, OBEN - 0.2, -0.25), Vector3(t[1] - 0.05, OBEN + 1.05, -0.12), MAUER[0].darkened(0.3), MAUER[0].darkened(0.3))
		else:
			var n := roundi(t[1] * 2.0 / 2.4)
			for k in n + 1:
				var x := lerpf(-t[1] + 0.2, t[1] - 0.2, float(k) / n)
				_balken_grob(Vector3(x, -1.8, -0.2), Vector3(x + 0.04, OBEN + 1.25, -0.2), 0.34, 0.34, 0.0, Vector3.RIGHT)
			_brettwand(-t[1], t[1], OBEN - 0.3, OBEN + 1.0, [], GRAUHOLZ)
			_balken_grob(Vector3(-t[1], OBEN + 1.05, -0.17), Vector3(t[1], OBEN + 1.05, -0.17), 0.3, 0.13)
	f.lage = Transform3D.IDENTITY


# --- Boden ---

func _pflaster_in(a: Vector2, b: Vector2, y: float, zelle: float, moos: float) -> void:
	_pflaster_lage(Transform3D.IDENTITY, a, b, y, zelle, moos)


func _pflaster_lage(hin: Transform3D, a: Vector2, b: Vector2, y: float, zelle: float, moos: float) -> void:
	var alt := f.lage
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
	var p := Bruchpflaster.new(f)
	p.zelle = zelle
	p.erde = Color("a88a52").lerp(Color("7f9a44"), 0.5)
	p.waechst = func(_o: Vector3) -> bool: return f.wuerfel.randf() < 0.75
	p.farbe = func(_o: Vector2) -> Color:
		var ton := Color("d6ae82").lerp(Color("f2d7a8"), f.z(0.0, 1.1))
		var los := f.wuerfel.randf()
		if los < 0.1:
			ton = ton.lerp(PLATTE_ROT, f.z(0.25, 0.6))
		elif los < 0.4:  # graue Platten dazwischen
			ton = GRAU_PLATTE.lerp(Color("e2dac9"), f.z(0.0, 0.9))
		if f.wuerfel.randf() < moos * 0.5:
			ton = ton.lerp(MOOS[0].lerp(MOOS[1], 0.4), f.z(0.1, 0.3))
		return ton.darkened(f.z(0, 0.1))
	if y == HOF:  # hier und da fehlen Platten, dort wächst Gras
		p.grund = false
		p.passt = func(e: Array) -> bool: return e.all(func(q: Vector2) -> bool: return _wild(q.x, q.y) < 0.73)
	p.lege(a, b)
	f.lage = alt


func _trockenbecken(s: float) -> void:
	var hin := Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3.ZERO)
	f.lage = hin
	_glatt("matt", Vector3(0, SOHLE - 0.3, -2.45), Vector3(25.6, SOHLE - 0.045, 2.45), Color("4c4a3a"), Color("55543f"))
	for q: Array in [[0.0, 5.2, 0.8, 0.9], [5.2, 15.9, 0.7, 1.6], [15.9, 21.3, 0.8, 0.9], [21.3, 25.3, 0.6, 1.6]]:
		_pflaster_lage(hin, Vector2(q[0], -2.2), Vector2(q[1], 2.2), SOHLE, q[2], q[3])
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(0, SOHLE, 0))
	_gerippe()
	for q: Array in [[13.2, -0.75, 0.9, 0.42], [23.5, 0.3, 1.25, 0.95], [19.9, -1.2, 0.6, 0.35]]:  # flache Pfützen
		var y := 0.046
		var rand := PackedVector3Array()
		for k in 18:
			var w := TAU * k / 18.0
			var g := 1.0 + 0.14 * sin(w * 3.0 + q[0]) + f.z(-0.05, 0.05)
			rand.append(Vector3(q[0] + cos(w) * q[2] * g, y + q[2] * 0.002, q[1] + sin(w) * q[3] * g))
		f.platt("matt", PackedVector3Array(Array(rand).map(func(v: Vector3) -> Vector3: return Vector3(q[0] + (v.x - q[0]) * 1.12, v.y - 0.004, q[1] + (v.z - q[1]) * 1.14))), Vector3.UP, Color("6f6a4c"))
		f.platt("matt", rand, Vector3.UP, Color("5e8f86"))
		for k in 2:
			var o := Vector3(q[0] + f.z(-0.4, 0.4), y + 0.008, q[1] + f.z(-0.2, 0.2))
			f.platt("matt", PackedVector3Array([o + Vector3(-0.42, 0, 0), o + Vector3(0, 0, -0.045), o + Vector3(0.42, 0, 0), o + Vector3(0, 0, 0.045)]), Vector3.UP, Color("93b8a8"))
	for q: Array in [[4.6, 16.4, 170], [20.8, 25.1, 85]]:  # Algen, Schilf und Moos vor allem an den Wänden, im dunklen Gang wächst nichts
		for k in q[2]:
			var x := f.z(q[0], q[1])
			var z := (2.2 - f.z(0.02, 1.0) * f.z(0.1, 1.0)) * (1.0 if f.wuerfel.randf() > 0.5 else -1.0)
			if z > 1.2 and x > 9.2 and x < 12.4:
				continue
			f.grasbueschel("blatt", Vector3(x, 0, z), 9, f.z(0.14, 0.36), 0.16, MOOS[0], MOOS[1])
	for z: float in [-2.18, 2.18]:  # hängendes Grün vom Rand
		for x0: float in [5.7, 6.9, 8.0, 12.9, 13.9, 15.2, 21.9, 22.9, 24.4]:
			var x := x0 + f.z(-0.3, 0.3)
			var lang := f.z(0.25, 0.6)
			f.krone("blatt", Vector3(x, 2.2 - lang * 0.5, z), Vector3(f.z(0.25, 0.45), lang, 0.1), 24, 0.2, EFEU[0], EFEU[1], 0.9, true)
	f.lage = Transform3D.IDENTITY


## Balkendecke des Gangs, der alle vier Gruben unter Hof und Brücke verbindet
func _gangdecke(a: Vector3, b: Vector3) -> void:
	_glatt("matt", Vector3(a.x + 0.05, a.y + 0.14, a.z), Vector3(b.x - 0.05, b.y - 0.06, b.z), TEER.darkened(0.3), Color("8a6c48"))
	_erde(Vector3(a.x, a.y, -2.5), Vector3(b.x, b.y, 2.5))  # auch über den Grubenwänden
	_bohlen(Vector3(a.x + 0.02, a.y + 0.04, a.z), Vector3(b.x - 0.02, a.y + 0.13, b.z), 0, 0.36, GRAUHOLZ.darkened(0.25))
	var n := roundi((b.x - a.x) / 1.3)
	for k in range(1, n):  # Querbalken, je auf zwei Wandpfosten
		var x := lerpf(a.x, b.x, float(k) / n)
		_balken_grob(Vector3(x, a.y + 0.03, a.z - 0.02), Vector3(x + f.z(-0.05, 0.05), a.y + 0.02, b.z + 0.02), 0.2, 0.15)
	for x: float in [a.x + 0.16, b.x - 0.16]:  # Sturzbalken an den Öffnungen
		_balken_grob(Vector3(x, a.y + 0.1, a.z - 0.05), Vector3(x, a.y + 0.1, b.z + 0.05), 0.27, 0.27)
	_b.lage = Transform3D.IDENTITY
	_decke(a, b)


## Pfosten vor der Grubenwand, oben ein liegender Balken unter dem Rand
func _grubenpfosten(a: Vector3, b: Vector3) -> void:
	var innen := b.z if b.z < 0.0 else a.z
	var s := -signf(innen)
	var im_gang := absf((a.x + b.x) * 0.5) < 5.0 or (absf((a.x + b.x) * 0.5) > 16.0 and absf((a.x + b.x) * 0.5) < 21.0)
	var n := roundi((b.x - a.x) / 1.75)
	for k in n:
		var x := lerpf(a.x, b.x, (k + 0.5) / n) + f.z(-0.12, 0.12)
		var c := GRAUHOLZ.lerp(HONIG, f.z(0.0, 0.4)).darkened(f.z(0.0, 0.2))
		_block(Vector3(x - 0.1, a.y, minf(innen - s * 0.02, innen + s * 0.07)), Vector3(x + 0.1, b.y - (0.24 if im_gang else 0.16), maxf(innen - s * 0.02, innen + s * 0.07)), c.lerp(MOOS[0], 0.25), c, 0.02)
	if im_gang:
		return
	for h: Array in [[b.y - 0.16, b.y - 0.02, 0.09], [a.y, a.y + 0.14, 0.13]]:  # Holm oben, Schwelle unten
		var x := a.x
		while x < b.x - 0.05:
			var e := minf(x + f.z(2.2, 3.4), b.x)
			if b.x - e < 0.8:
				e = b.x
			var c := GRAUHOLZ.lerp(HONIG, f.z(0.1, 0.55)).darkened(f.z(0.0, 0.15))
			_block(Vector3(x + 0.006, h[0], minf(innen - s * 0.02, innen + s * float(h[2]))), Vector3(e - 0.006, h[1] + f.z(-0.01, 0.01), maxf(innen - s * 0.02, innen + s * float(h[2]))), c, c.lightened(0.1), 0.02)
			x = e


## Eine Stufe der hölzernen Stiege: dicke Bohle auf Pfosten, darunter schräge Streben
func _stiege(a: Vector3, b: Vector3) -> void:
	var c := HONIG.lerp(GRAUHOLZ, f.z(0.2, 0.7))
	_bohlen(Vector3(a.x - 0.03, b.y - 0.09, a.z - 0.03), Vector3(b.x + 0.03, b.y, b.z), 2 if b.x - a.x > 1.0 else 0, 0.3, c)
	_glatt("matt", a + Vector3(0.07, 0, 0.09), b - Vector3(0.07, 0.1, 0.0), TEER.darkened(0.25), TEER)
	for x: float in [a.x + 0.05, b.x - 0.05]:
		_balken_grob(Vector3(x, a.y, a.z + 0.05), Vector3(x + f.z(-0.02, 0.02), b.y - 0.08, a.z + 0.05), 0.12, 0.12, 0.0, Vector3.RIGHT)
	var y := a.y + 0.04
	while y < b.y - 0.2:  # Bretter an der Schauseite
		var h := minf(f.z(0.2, 0.3), b.y - 0.1 - y)
		var ton := GRAUHOLZ.lerp(HONIG, f.z(0, 0.6)).darkened(f.z(0, 0.15))
		_block(Vector3(a.x + 0.02, y, a.z + 0.03), Vector3(b.x - 0.02, y + h - 0.015, a.z + 0.075), ton, ton.lightened(0.1), 0.01)
		y += h


## Gitter am äußeren Ende: dahinter ein dunkler Kanal, davor Ranken und Geröll
func _grubengitter(a: Vector3, b: Vector3) -> void:
	var aus := signf(a.x)
	var innen := a.x if aus > 0.0 else b.x  # Seite zur Grube
	var x := innen + aus * 0.07
	_glatt("matt", Vector3(minf(innen + aus * 0.24, innen + aus * 0.34), a.y - 0.2, a.z), Vector3(maxf(innen + aus * 0.24, innen + aus * 0.34), b.y, b.z), TEER.darkened(0.75), TEER.darkened(0.6))
	for z: float in [a.z + 0.12, -0.04, b.z - 0.12]:
		_balken_grob(Vector3(x, a.y, z), Vector3(x, b.y - 0.1, z), 0.2, 0.2, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(x, b.y - 0.14, a.z), Vector3(x, b.y - 0.14, b.z), 0.24, 0.24)
	var n := 25
	for k in range(1, n):  # geschmiedete Stäbe, einige verbogen
		var z := lerpf(a.z, b.z, float(k) / n)
		var krumm := f.z(-0.06, 0.06) if k % 5 == 0 else f.z(-0.012, 0.012)
		f.rohr("matt", [Vector3(x, a.y, z), Vector3(x - aus * absf(krumm), a.y + 0.9, z + krumm), Vector3(x, b.y - 0.2, z)], [0.022, 0.022, 0.022], 5, Color("5a4438"), Color("7c5a44"))
	for y: float in [a.y + 0.35, a.y + 1.05, a.y + 1.75]:
		_block(Vector3(x - 0.03, y, a.z), Vector3(x + 0.03, y + 0.06, b.z), Color("5a4438"), Color("7c5a44"), 0.01)
	for k in 25:  # Efeu hängt vom Rand und wächst um die Stäbe
		var z := lerpf(a.z + 0.15, b.z - 0.15, f.z(0, 1))
		var tief := f.z(0.2, 0.55) + 0.5 * pow(absf(z) / 2.2, 3.0)
		f.krone("blatt", Vector3(innen - aus * 0.05, b.y - 0.05 - tief * 0.6, z), Vector3(0.1 + 0.003 * k, tief, 0.3), 20, 0.2, EFEU[0], EFEU[1], 0.9, true)
	for k in 14:  # Geröll
		var g := f.z(0.07, 0.2)
		_knolle(Vector3(innen - aus * f.z(0.05, 0.6), a.y + g * 0.3, f.z(-2.0, 2.0)), g, MAUER[0].lerp(MAUER[1], f.z(0, 1)))
	for k in 20:
		f.grasbueschel("blatt", Vector3(innen - aus * f.z(0.05, 0.7), a.y, f.z(-2.1, 2.1)), 9, f.z(0.2, 0.45), 0.18, MOOS[0], MOOS[1])


func _umgebung() -> void:
	for a: Array in [[-25.5, 2.4 - 4.8, -15.0, -2.5], [-2.1, 25.5, 2.5, 15.0]]:
		pass
	# Hof: rechteckige Felder, die Lücken sind Becken und Häuser
	for q: Array in [[-25.5, -2.4, -15.0, -2.5], [-2.4, 6.45, -7.65, -2.5], [6.45, 17.45, -7.65, -2.5], [17.45, 25.5, -9.6, -2.5], [-21.0, -16.2, -2.5, 2.5], [-4.9, 4.9, -2.5, 2.5], [16.2, 21.0, -2.5, 2.5],
			[2.4, 25.5, 2.5, 15.0], [-6.45, 2.4, 2.5, 7.65], [-17.45, -6.45, 2.5, 7.65], [-25.5, -17.45, 2.5, 9.6]]:
		_pflaster_in(Vector2(q[0], q[2]), Vector2(q[1], q[3]), HOF, 0.6 if q[1] - q[0] < 22.0 else 0.52, 0.4)
	_trockenbecken(1.0)
	_trockenbecken(-1.0)
	f.wuerfel.seed = SAAT  # so ausgesucht, dass keine zwei Steine genau in einer Ebene liegen
	_bruecke()
	for nord: bool in [true, false]:
		_bau(nord)
		_terrasse(nord)
	_wiese()
	_kleinkram()
	_fest()
	_ufer()


func _kleinkram() -> void:
	f.lage = Transform3D(Basis.IDENTITY, Vector3(0, HOF, 0))
	for q: Array in [[-2.9, -14.2, 0.55, 0], [3.0, 14.3, 0.6, 1], [24.7, 14.3, 0.7, 2], [-24.8, -14.4, 0.7, 0], [-3.0, -8.4, 0.45, 1], [24.8, -8.9, 0.6, 1], [-24.8, 8.9, 0.6, 2], [3.0, 8.3, 0.45, 0]]:
		_busch(Vector3(q[0], 0, q[1]), q[2], [WEISS[1], ROT[1], FLIEDER[1]][q[3]])
	for k in 260:  # Gras an Mauerfüßen
		var seite := wuerfel(4)
		var o := Vector3(f.z(-25.2, -2.6), 0, -14.9) if seite == 0 else (Vector3(-25.4, 0, f.z(-14.8, 9.4)) if seite == 1 else (Vector3(25.4, 0, f.z(-9.4, 14.8)) if seite == 2 else Vector3(f.z(2.6, 25.2), 0, 14.9)))
		if absf(o.x) > 21.0 and absf(o.z) < 2.6:
			continue
		f.grasbueschel("blatt", o, 7, f.z(0.14, 0.34), 0.12, MOOS[0], MOOS[1])
	f.lage = Transform3D.IDENTITY
	# Leinen mit trocknenden Segeln, hoch über dem Hof
	for q: Array in [[Vector3(-2.4, 6.9, -8.1), Vector3(-25.6, 5.2, -4.5)], [Vector3(2.4, 6.9, 8.1), _an_pinie(PINIE_A, 0.84)]]:
		_segelleine(q[0], q[1])
	_mast(Vector3(-25.75, HOF, -4.5), 4.4)


func _segelleine(a: Vector3, b: Vector3) -> void:
	var p := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, 3.2 * u * (1.0 - u), 0)
	for i in 24:
		f.rohr("matt", [p.call(i / 24.0), p.call((i + 1) / 24.0)], [0.022, 0.022], 4, SEIL, SEIL)
	var d := (b - a).normalized()
	var x := Vector3(d.x, 0, d.z).normalized()
	for q: Array in [[0.24, 2.1, 1.2, KREIDE], [0.5, 1.5, 0.9, OCKER.lerp(KREIDE, 0.5)], [0.72, 2.3, 1.25, ROT_BRETT.lerp(KREIDE, 0.2)]]:
		f.lage = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), p.call(q[0]))
		_segeltuch_schlicht(q[1], q[2], q[3])
	f.lage = Transform3D.IDENTITY


# --- Rundherum: der Hafen geht weiter ---

## Höhe des Landes: flach, nur weit hinten steigt es sanft an. Im Westen liegt das offene Meer.
static func land(x: float, z: float) -> float:
	if x < -28.0:
		return -5.0
	var weg := maxf(maxf(x - 50.0, absf(z) - 50.0), 0.0)
	return HOF - 0.06 + smoothstep(0.0, 130.0, weg) * (7.0 + 1.6 * sin(x * 0.05) + 1.4 * cos(z * 0.06))


func _gelaende() -> void:
	var s := 6.0
	var x := -214.0
	while x < 190.0:
		var z := -198.0
		while z < 198.0:
			var innen := x > -29.0 and x + s < 26.1 and z > -16.0 and z + s < 16.0
			if not innen:
				var q := []
				for e: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var a: float = x + e[0] * s
					var b: float = z + e[1] * s
					var n := Vector3(land(a - 0.5, b) - land(a + 0.5, b), 1.0, land(a, b - 0.5) - land(a, b + 0.5))
					n.x = clampf(n.x, -1.5, 1.5)
					q.append([Vector3(a, land(a, b), b), n.normalized()])
				if x < -28.0:  # an der Kaimauer fällt der Grund senkrecht ab
					for v: Array in q:
						v[0].y = -5.0
				if absf(x + 1) < 34 and absf(z + 1) < 24:  # am Rand der Karte darf nichts hereinragen
					for k in 4:
						var p: Vector3 = q[k][0]
						if absf(p.x) < 25.9 and absf(p.z) < 15.4 and p.x > -28.0:
							q[k][0].y = -1.0
				if q.any(func(v: Array) -> bool: return v[0].y > -4.5):
					var c := Color("ecd6a0")
					var nah := smoothstep(46.0, 24.0, maxf(absf(x), absf(z) + 6.0))
					c.a = clampf(0.55 + 0.35 * sin(x * 0.21) * cos(z * 0.17) - 0.3 * nah, 0.0, 1.0)
					fern.tri("boden", q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], c, c, c)
					fern.tri("boden", q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], c, c, c)
			z += s
		x += s
	_meer(WASSER)
	var see := ArrayMesh.new()  # mit einem Loch unter den Gruben, denn die liegen tiefer als das Wasser
	for q: Array in [[-800, -26.6, -800, 800], [26.6, 800, -800, 800], [-26.6, 26.6, -800, -4], [-26.6, 26.6, 4, 800]]:
		var p := []
		p.resize(Mesh.ARRAY_MAX)
		p[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(q[0], 0, q[2]), Vector3(q[1], 0, q[2]), Vector3(q[1], 0, q[3]), Vector3(q[0], 0, q[2]), Vector3(q[1], 0, q[3]), Vector3(q[0], 0, q[3])])
		p[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		p[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		see.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p)
	var meer: MeshInstance3D = get_child(-1)
	meer.mesh = see
	meer.position.y += HUB
	_spare(f, true)
	_spare(fern, false)
	var hub := Transform3D(Basis.IDENTITY, Vector3(0, HUB, 0))
	for w: Form in [f, fern]:
		for id: String in w._p:
			w._p[id] = hub * (w._p[id] as PackedVector3Array)
	for d: Array in _decken:
		d[0] = (d[0] as Transform3D) * hub.affine_inverse()

func _anleger(a: Vector3, lang: float) -> void:
	f.lage = Transform3D(Basis.IDENTITY, a)
	var n := roundi(lang / 0.34)
	for k in n:
		var c := GRAUHOLZ.lerp(HONIG, f.z(0, 0.75)).darkened(f.z(0, 0.15))
		var x := -lang * (k + 1.0) / n
		_block(Vector3(x + 0.008, -0.09, -1.0 + f.z(0, 0.1)), Vector3(x + lang / n - 0.008, f.z(-0.01, 0.015), 1.0 - f.z(0, 0.1)), c, c.lightened(0.1), 0.015)
	for x in range(1, roundi(lang / 2.2) + 1):
		for z: float in [-0.95, 0.95]:
			_balken_grob(Vector3(-x * 2.2, -2.2, z), Vector3(-x * 2.2 + 0.05, 0.75 + f.z(-0.1, 0.25), z), 0.28, 0.28, 0.0, Vector3.RIGHT)
	f.lage = Transform3D.IDENTITY


## Wo der Hof verwildert: 0 bis 1
static func _wild(x: float, z: float) -> float:
	return clampf(0.42 + 0.3 * sin(x * 0.61 + 1.3) * cos(z * 0.53 - 0.4) + 0.22 * sin(x * 0.27 - z * 0.41 + 2.0) + 0.1 * sin(x * 1.7 + z * 1.3), 0.0, 1.0)


## Sandiger Grund unter den Platten, der in Gras übergeht
func _erde(a: Vector3, b: Vector3) -> void:
	var nx := maxi(1, roundi((b.x - a.x) / 0.8))
	var nz := maxi(1, roundi((b.z - a.z) / 0.8))
	var y := b.y - 0.03
	var p := func(i: int, k: int) -> Array:
		var x := lerpf(a.x, b.x, float(i) / nx)
		var z := lerpf(a.z, b.z, float(k) / nz)
		var c := Color("e3c48c")
		c.a = clampf(_wild(x, z) * 1.15 - 0.16, 0.0, 1.0)
		return [Vector3(x, y, z), c]
	for i in nx:
		for k in nz:
			var q := [p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]
			f.tri("boden", q[0][0], q[1][0], q[2][0], Vector3.UP, Vector3.UP, Vector3.UP, q[0][1], q[1][1], q[2][1])
			f.tri("boden", q[0][0], q[2][0], q[3][0], Vector3.UP, Vector3.UP, Vector3.UP, q[0][1], q[2][1], q[3][1])


func _leer(x: float, z: float, r: float) -> bool:
	if absf(x) > 25.5 - r or absf(z) > 15.0 - r or (absf(z) < 2.5 + r and (absf(x) > 21.0 - r or (absf(x) > 4.9 - r and absf(x) < 16.4 + r))):
		return false
	for i in karte.fest:
		if karte.arten[i] in ["grund", "luft", "beckenwand", "gangdecke", "gangpfeiler", "gitter", "woodstep", "kiel"] or karte.von[i].y > 1.7 + HUB:
			continue
		if x > karte.von[i].x - r and x < karte.bis[i].x + r and z > karte.von[i].z - r and z < karte.bis[i].z + r:
			return false
	return not (x * signf(-z) > -2.7 and x * signf(-z) < 6.6 and absf(z) > 7.4)  # nicht in den Häusern


## Gras und kleine Blumen, wo die Platten fehlen
func _wiese() -> void:
	f.lage = Transform3D.IDENTITY
	for k in 5200:
		var x := f.z(-25.2, 25.2)
		var z := f.z(-14.8, 14.8)
		if _wild(x, z) < 0.66 or not _leer(x, z, 0.12):
			continue
		if k % 9 == 0:
			_blume(Vector3(x, HOF - 0.02, z), f.z(0.12, 0.24), [WEISS[1], Color("ffd84a"), ROT[1], FLIEDER[1]][wuerfel(4)])
		else:
			f.grasbueschel("blatt", Vector3(x, HOF - 0.03, z), 7, f.z(0.1, 0.3), 0.17, MOOS[0], MOOS[1])


## Sonnensegel an einer Wand: x an ihr entlang, +z nach außen, y = 0 ist der Fuß der Wand
func _markise(x: float, y: float, breit: float, tief: float, streif: Color) -> void:
	# altes Segeltuch: verblichene Streifen, Flicken, durchhängend, mit ausgefranstem Saum
	var n := roundi(breit / 0.3)
	var stoff := Color("e6d6b4")
	var blass := streif.lerp(stoff, 0.38).lerp(GRAUHOLZ, 0.12)
	var wurf := f.z(0, 6.0)
	var p := func(i: int, k: int) -> Vector3:
		var u := float(i) / n
		var v := k / 4.0
		return Vector3(x + (u - 0.5) * breit, y - 0.5 * v - sin(v * PI) * (0.13 + 0.05 * sin(u * 11.0 + wurf)) - v * 0.07 * absf(sin(u * PI * 3.0)), 0.04 + v * tief)
	for i in n:
		for k in 4:
			var c := blass if (i + 1) % 5 < 2 else stoff
			if (i * 7 + k * 5 + int(wurf * 3.0)) % 19 == 0:
				c = [OCKER.lerp(stoff, 0.45), GRAUHOLZ.lerp(stoff, 0.4)][k % 2]  # Flicken
			c = c.darkened(f.z(0, 0.06))
			var q := [p.call(i, k), p.call(i + 1, k), p.call(i + 1, k + 1), p.call(i, k + 1)]
			var nn: Vector3 = (q[1] - q[0]).cross(q[0] - q[3]).normalized()
			nn = nn if nn.y > 0.0 else -nn
			f.platt("matt", PackedVector3Array(q), nn, c)
			f.platt("matt", PackedVector3Array(q.map(func(v: Vector3) -> Vector3: return v - Vector3(0, 0.015, 0))), -nn, c.darkened(0.12))
		var a: Vector3 = p.call(i, 4)
		var b: Vector3 = p.call(i + 1, 4)
		var l0 := f.z(0.07, 0.2)
		var l1 := f.z(0.07, 0.2)
		for s: float in [1.0, -1.0]:
			f.platt("matt", PackedVector3Array([a + Vector3(0, 0, s * 0.004), b + Vector3(0, 0, s * 0.004), b + Vector3(-0.02, -l1, s * 0.004), a + Vector3(0.02, -l0, s * 0.004)]), Vector3(0, 0, s), (blass if (i + 1) % 5 < 2 else stoff).darkened(0.05))
	_balken_grob(Vector3(x - breit * 0.52, y - 0.55, tief - 0.02), Vector3(x + breit * 0.52, y - 0.57, tief - 0.02), 0.09, 0.09)
	for s: float in [-1.0, 1.0]:
		_balken_grob(Vector3(x + s * breit * 0.48, y - 0.95, 0.03), Vector3(x + s * breit * 0.48, y - 0.6, tief * 0.97), 0.08, 0.08)


## Farbe über den Köpfen: Sonnensegel und Wimpel. Nichts davon steht im Weg.
func _fest() -> void:
	f.lage = _seite(Vector3(-2.4, HOF, -15), Vector3(6.45, OBEN, -7.65), 3)[0]
	_markise(-1.45, 2.85, 3.3, 1.2, ROT_BRETT)
	f.lage = _seite(Vector3(-6.45, HOF, 7.65), Vector3(2.4, OBEN, 15), 1)[0]
	_markise(-1.45, 2.85, 3.3, 1.2, BLAU)
	f.lage = Transform3D.IDENTITY
	for q: Array in [[Vector3(6.4, 7.0, -7.5), _an_pinie(PINIE_B, 0.8)], [Vector3(-6.4, 7.0, 7.5), Vector3(-25.7, 6.7, 3.6)]]:
		_wimpel(q[0], q[1])
	_mast(Vector3(-25.75, HOF, 3.6), 5.5)
	# Töpfe mit Blumen auf Brücke und Terrasse, dicht an der Brüstung
	f.lage = Transform3D.IDENTITY
	var nr := 0
	for q: Array in [[-2.27, -5.6], [2.27, -3.4], [-2.27, 4.6], [2.27, 2.9], [2.27, 6.2], [-2.27, -2.2]]:
		_block(Vector3(q[0] - 0.13, OBEN + 0.95, q[1] - 0.5), Vector3(q[0] + 0.13, OBEN + 1.15, q[1] + 0.5), LEHM.darkened(0.08), LEHM, 0.02)
		for k in 5:
			var bunt: Array = [ROT, WEISS, FLIEDER][nr % 3]
			f.krone("blatt", Vector3(q[0], OBEN + 1.22, q[1] - 0.4 + k * 0.2), Vector3(0.17, 0.15, 0.16), 16, 0.17, EFEU[0] if k % 2 else bunt[0], EFEU[1] if k % 2 else bunt[1], 0.6, true)
		nr += 1


# --- Hafenleben ---

## Ruderboot am Liegeplatz, mit Bänken, Riemen und Fracht. y = 0 ist das Wasser
func _boot(t: Transform3D, lang: float, streif: Color, innen: Color, art: int) -> void:
	f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, -0.3, 0))
	var h := lang * 0.21
	_rumpf(f, lang, lang * 0.19, h, 0, 8, [TEER, HOLZ, HOLZ.lightened(0.08), innen, innen, innen, streif, KREIDE], false)
	f.platt("matt", PackedVector3Array([Vector3(-lang * 0.4, h * 0.42, 0), Vector3(-lang * 0.2, h * 0.42, lang * 0.12), Vector3(lang * 0.2, h * 0.42, lang * 0.12), Vector3(lang * 0.4, h * 0.42, 0), Vector3(lang * 0.2, h * 0.42, -lang * 0.12), Vector3(-lang * 0.2, h * 0.42, -lang * 0.12)]), Vector3.UP, BRETT)
	for x: float in [-0.2, 0.02, 0.24]:
		_block(Vector3(x * lang - 0.14, h * 0.66, -lang * 0.155), Vector3(x * lang + 0.14, h * 0.72, lang * 0.155), BRETT.lightened(0.1), BRETT.lightened(0.25), 0.012)
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [Vector3(-lang * 0.33, h * 0.8, s * 0.12), Vector3(lang * 0.22, h * 0.84, s * lang * 0.1)], [0.03, 0.03], 5, SEIL, SEIL)
	match art % 4:
		0:
			for k in 3:
				_krug(Vector3(-lang * 0.1 + k * 0.42, h * 0.42, 0.12 * (k % 2)), 0.62, [Color("d9743f"), Color("c8673a"), Color("e59a5c")][k])
		1:  # Netzhaufen mit Schwimmern
			f.krone("matt", Vector3(lang * 0.12, h * 0.5, 0), Vector3(0.55, 0.3, 0.4), 40, 0.2, SEIL.darkened(0.25), SEIL, 0.5, true)
			for k in 6:
				f.stein("matt", Vector3(lang * 0.12 - 0.4 + k * 0.15, h * 0.72, -0.2 + 0.08 * (k % 4)), Vector3(lang * 0.12 - 0.28 + k * 0.15, h * 0.72 + 0.1, -0.1 + 0.08 * (k % 4)), Color("f0713a"), Color("ff9a5c"), 0.05, 2, 0.02)
		2:  # kurzer Mast mit aufgerolltem Segel
			f.rohr("matt", [Vector3(lang * 0.13, 0.1, 0), Vector3(lang * 0.13, lang * 0.85, 0)], [0.07, 0.045], 7, HOLZ, BRETT)
			f.rohr("matt", [Vector3(-lang * 0.24, lang * 0.42, 0), Vector3(lang * 0.05, lang * 0.6, 0.05), Vector3(lang * 0.36, lang * 0.8, 0)], [0.05, 0.15, 0.05], 7, KREIDE.darkened(0.06), streif.lerp(KREIDE, 0.6))
			f.rohr("matt", [Vector3(lang * 0.13, lang * 0.84, 0), Vector3(lang * 0.48, h, 0)], [0.015, 0.015], 3, SEIL, SEIL)
			f.rohr("matt", [Vector3(lang * 0.13, lang * 0.84, 0), Vector3(-lang * 0.48, h, 0)], [0.015, 0.015], 3, SEIL, SEIL)
		3:
			_holzfass(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.75), Vector3(lang * 0.13, h * 0.42, 0)))
			_sack(Vector3(-lang * 0.08, h * 0.42, 0), 0.36)
	f.lage = Transform3D.IDENTITY


## Marktstand mit gestreiftem Dach und Ware
func _marktbude(t: Transform3D, streif: Color, nr: int) -> void:
	f.lage = t
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.8, 0.8]:
			_balken_grob(Vector3(x, -0.1, z), Vector3(x, 2.35 - z * 0.28, z), 0.11, 0.11, 0.0, Vector3.RIGHT)
	_bohlen(Vector3(-1.45, 0.78, -0.55), Vector3(1.45, 0.88, 0.75), 0, 0.26, BRETT)
	_bohlen(Vector3(-1.45, 0.1, 0.62), Vector3(1.45, 0.78, 0.7), 1, 0.3, TUERKIS.lerp(GRAUHOLZ, 0.6) if nr % 2 else GRAUHOLZ)
	f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.0))
	_markise(0.0, 2.75, 3.4, 2.1, streif)
	f.lage = t
	for k in 5:
		var x := -1.15 + k * 0.57
		f.stein("matt", Vector3(x - 0.25, 0.88, -0.3), Vector3(x + 0.25, 1.04, 0.5), BRETT.darkened(0.1), BRETT, 0.02, 1, 0.02)
		var c: Color = [Color("d99a45"), Color("b5523a"), Color("8a9c4c"), Color("a9b4b0"), Color("7a4a5e")][(k + nr) % 5]
		for i in 9:
			var o := Vector3(x - 0.15 + (i % 3) * 0.15, 1.09, -0.15 + (i / 3) * 0.24)
			_knolle(o, 0.085, c.darkened(f.z(0, 0.15)))
	f.lage = Transform3D.IDENTITY


## Gestell, an dem ein Netz trocknet
func _netzgestell(t: Transform3D) -> void:
	f.lage = t
	for x: float in [-1.6, 1.6]:
		_balken_grob(Vector3(x, -0.1, 0), Vector3(x, 2.1, 0), 0.12, 0.12, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(-1.9, 2.05, 0), Vector3(1.9, 2.05, 0), 0.1, 0.1)
	f.lage = t * Transform3D(Basis.IDENTITY, Vector3(0, 2.05, 0.05))
	_netz(3.0, 1.6)
	f.lage = Transform3D.IDENTITY


func _fluegelmoewe(o: Vector3, dreh: float, g: float) -> void:
	f.lage = Transform3D(Basis(Vector3.UP, dreh) * Basis(Vector3.RIGHT, 0.25), o)
	var w := Color("fdfaf2")
	f.rohr("matt", [Vector3(-0.3, 0, 0) * g, Vector3(-0.05, 0, 0) * g, Vector3(0.2, 0.03, 0) * g, Vector3(0.34, 0.02, 0) * g], [0.02 * g, 0.09 * g, 0.07 * g, 0.0], 6, w, w)
	for s: float in [-1.0, 1.0]:
		for n: float in [1.0, -1.0]:
			f.platt("matt", PackedVector3Array([Vector3(0.14, 0.02, 0), Vector3(0.1, 0.24, s * 0.42), Vector3(-0.1, 0.24, s * 0.42), Vector3(-0.12, 0.02, 0)].map(func(v: Vector3) -> Vector3: return v * g + Vector3(0, n * 0.004, 0))), Vector3(0, n, 0), w)
			f.platt("matt", PackedVector3Array([Vector3(0.1, 0.24, s * 0.42), Vector3(-0.16, 0.16, s * 0.95), Vector3(-0.1, 0.24, s * 0.42)].map(func(v: Vector3) -> Vector3: return v * g + Vector3(0, n * 0.004, 0))), Vector3(0, n, 0), Color("9aa6b4"))
	f.lage = Transform3D.IDENTITY


func _ufer() -> void:
	_ton = MAUER
	_mauerwerk(Vector3(-28.4, -1.6, -92), Vector3(-27.6, HOF - 0.02, 92), 2, 0.6, 0.25, 1.5, 0.06)
	_pflaster_lage(Transform3D.IDENTITY, Vector2(-27.65, -60.0), Vector2(-26.0, 60.0), HOF - 0.02, 0.6, 0.2)
	for q: Array in [[-34.0, 11.0], [-20.7, 12.0], [-6.2, 11.0], [8.4, 12.0], [23.0, 11.0], [37.0, 11.0]]:
		_anleger(Vector3(-28.0, 1.02, q[0]), q[1])
	# Boote dicht an dicht an beiden Seiten der Anleger, Bug zum Steg oder längs
	var farben := [ROT_BRETT, BLAU, TUERKIS, OCKER, Color("e8743c"), KREIDE]
	var nr := 0
	for z: float in [-34.0, -20.7, -6.2, 8.4, 23.0, 37.0]:
		for s: float in [-1.0, 1.0]:
			for k in 2:
				if (nr * 7) % 11 == 3 or (z == -20.7 and s > 0.0) or (z == 23.0 and s < 0.0):  # dort liegt ein großes Schiff
					nr += 1
					continue
				var lang := f.z(4.2, 5.4)
				_boot(Transform3D(Basis(Vector3.UP, (0.0 if nr % 3 else PI) + f.z(-0.09, 0.09)) * Basis(Vector3.RIGHT, f.z(-0.05, 0.05)), Vector3(-31.4 - k * 5.7, WASSER, z + s * f.z(2.15, 2.5))), lang, farben[nr % 6], farben[(nr + 3) % 6].lerp(BRETT, 0.45), 2 if nr % 2 else (nr / 2) % 4)
				nr += 1
	for q: Array in [[-46.0, -13.0, 0.5], [-49.0, 0.5, 2.4], [-45.0, 15.5, 1.1], [-56.0, 9.0, 0.2], [-54.0, -24.0, 2.9], [-60.0, -8.0, 1.6], [-47.0, -28.0, 1.0], [-52.0, 24.0, 0.4], [-66.0, 16.0, 2.0], [-70.0, -22.0, 0.9], [-63.0, 30.0, 2.6], [-46.0, 6.0, 0.9]]:  # vor Anker
		_boot(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], WASSER, q[1])), 5.4, farben[nr % 6], BRETT, 2 if nr % 3 else 1)
		nr += 1
	# Handelsschiffe mit gerefften Segeln an den Anlegern
	_schiff(f, Transform3D(Basis(Vector3.UP, PI + 0.02), Vector3(-37.0, WASSER, -16.4)), 14.0, TUERKIS, ROT_BRETT, 0.0)
	_schiff(f, Transform3D(Basis(Vector3.UP, 0.03), Vector3(-37.5, WASSER, 18.4)), 15.0, ROT_BRETT, OCKER, 0.0)
	for q: Array in [[-78, -34, 0.4, 16.0], [-92, 6, 1.9, 17.0], [-74, 46, 2.8, 15.0], [-120, -70, 0.9, 18.0], [-135, 40, 2.2, 18.0], [-62, -46, 2.9, 14.0], [-66, 3, 0.2, 14.0], [-100, -22, 2.5, 16.0]]:
		_schiff(fern, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], WASSER, q[1])), q[3], farben[int(q[3]) % 4], farben[(int(q[3]) + 1) % 4], 0.0)
	# Mole aus Steinen mit einem kleinen Leuchtfeuer
	for k in 60:
		var u := k / 59.0
		var o := Vector3(-28.0 - 62.0 * u, 0, 62.0 + 9.0 * sin(u * 2.6))
		fern.lage = Transform3D(Basis(Vector3.UP, fern.z(-0.4, 0.4)), o)
		fern.stein("matt", Vector3(-1.3, -2.0, -2.6 + fern.z(-0.4, 0.4)), Vector3(1.3, fern.z(0.9, 1.5), 2.4 + fern.z(-0.4, 0.4)), MAUER[0].lerp(MAUER[1], fern.z(0, 1)), MAUER[2], 0.12, 5, 0.12)
	fern.lage = Transform3D(Basis.IDENTITY, Vector3(-90.0, 0.8, 66.5))
	fern.dreh("matt", [Vector2(2.6, 0), Vector2(2.2, 1.2), Vector2(1.7, 1.3), Vector2(1.35, 8.0), Vector2(1.9, 8.2), Vector2(1.9, 8.7), Vector2(0, 8.7)], 10, [MAUER[1], MAUER[2], KREIDE, MAUER[1], MAUER[2], MAUER[1]])
	for k in 5:
		var v := Vector3(cos(TAU * k / 5.0), 0, sin(TAU * k / 5.0)) * 1.15
		fern.rohr("matt", [v + Vector3(0, 8.7, 0), v + Vector3(0, 10.4, 0)], [0.13, 0.13], 5, KREIDE, KREIDE)
	fern.dreh("matt", [Vector2(1.75, 10.3), Vector2(0.0, 11.6)], 10, [LEHM])
	fern.dreh("glut", [Vector2(0.3, 8.8), Vector2(0.55, 9.3), Vector2(0.0, 10.2)], 7, [Color("ffcf52", 0.0), Color("ff8a1e", 0.0)])
	fern.lage = Transform3D.IDENTITY
	# Was auf den Anlegern und am Kai steht
	for q: Array in [[-30.0, -6.6, 0], [-33.5, -5.8, 1], [-36.6, -6.5, 2], [-30.4, 8.9, 1], [-34.6, 8.0, 0], [-38.2, 8.8, 2], [-31.0, -20.4, 2], [-35.5, -21.0, 0], [-31.6, 23.2, 0], [-36.0, 22.6, 1]]:
		f.lage = Transform3D(Basis(Vector3.UP, f.z(-0.4, 0.4)), Vector3(q[0], 1.03, q[1]))
		match q[2]:
			0:
				for k in 4:
					_krug(Vector3(-0.4 + (k % 2) * 0.5, 0, -0.25 + (k / 2) * 0.42), f.z(0.7, 0.9), [Color("d9743f"), Color("c8673a"), Color("e59a5c")][wuerfel(3)])
			1:
				_holzfass(Transform3D(Basis.IDENTITY, Vector3(-0.4, 0, 0)))
				_holzfass(Transform3D(Basis.IDENTITY, Vector3(0.5, 0, 0.12)))
			2:
				_holzkiste(Vector3(-0.5, 0, -0.45), Vector3(0.45, 0.8, 0.45))
				_sack(Vector3(-0.02, 0.8, 0), 0.36)
	f.lage = Transform3D.IDENTITY
	_hafenkran(Transform3D(Basis(Vector3.UP, PI - 0.95), Vector3(-27.0, HOF - 0.02, 1.4)))
	_werftplatz()
	_ort_rundum()
	for q: Array in [[-6.4, 0.6], [8.9, 2.0], [-20.2, 1.4], [23.4, 3.0]]:
		_moewe(Vector3(-39.0 if q[0] < 0.0 else -27.9, 1.1 if q[0] < 0.0 else HOF + 0.04, q[0]), q[1])
	for q: Array in [[-36, 9, -9, 0.4], [-42, 11.5, 3, 1.2], [-33, 12.5, 11, 2.1], [-50, 10, -18, 0.1], [-30, 14, -1, 2.8], [-20, 15, -20, 1.0]]:
		_fluegelmoewe(Vector3(q[0], q[1], q[2]), q[3], 1.5)
	_moewe(Vector3(-2.03, 10.03, 10.2), 1.0)


## Norden: hier werden Schiffe gebaut. Ein großer Rumpf auf der Helling, ein kleiner daneben, Holz, Teer und Netze
func _werftplatz() -> void:
	var t := Transform3D(Basis(Vector3.UP, 0.16) * Basis(Vector3.BACK, 0.05), Vector3(-13.5, HOF + 0.9, -27.5))
	f.lage = t
	_rumpf(f, 19.0, 3.0, 4.3, 0, 6, [HOLZ, HOLZ.lightened(0.08), BRETT, BRETT.lightened(0.12), Color("d9a566"), Color("e0b070"), BRETT, BRETT], true)
	for k in 8:
		var x := lerpf(-7.5, 7.5, k / 7.0)
		_block(Vector3(x - 0.3, -1.5, -0.8), Vector3(x + 0.3, -0.18, 0.8), GRAUHOLZ.darkened(0.2), GRAUHOLZ, 0.04)
		for s: float in [-1.0, 1.0]:
			_balken_grob(Vector3(x, -1.0, s * 4.3), Vector3(x, 2.4, s * 2.65), 0.2, 0.2, 0.0, Vector3.RIGHT)
	f.lage = Transform3D.IDENTITY
	_boot(Transform3D(Basis(Vector3.UP, 1.3), Vector3(-23.2, HOF + 0.55, -18.6)), 5.0, BLAU, OCKER.lerp(BRETT, 0.5), 1)
	_boot(Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 0.3), Vector3(-6.5, HOF + 0.5, -18.4)), 4.6, ROT_BRETT, BRETT, 0)
	_kran_an(Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.15), Vector3(-9.0, HOF, -21.4)))
	_stammstapel(Vector3(-20.0, HOF, -36.0), Vector3(-15.0, HOF + 1.5, -34.0))
	_stammstapel(Vector3(-11.0, HOF, -36.5), Vector3(-6.0, HOF + 1.5, -34.5))
	_netzgestell(Transform3D(Basis(Vector3.UP, 0.2), Vector3(-17.0, HOF, -17.6)))
	_netzgestell(Transform3D(Basis(Vector3.UP, -0.15), Vector3(-11.6, HOF, -17.4)))
	f.lage = Transform3D(Basis.IDENTITY, Vector3(-1.8, HOF, -18.0))  # Teerkessel auf der Glut
	for k in 6:
		f.stein("matt", Vector3(cos(k * 1.05) * 0.6 - 0.2, 0, sin(k * 1.05) * 0.6 - 0.2), Vector3(cos(k * 1.05) * 0.6 + 0.2, 0.36, sin(k * 1.05) * 0.6 + 0.2), MAUER[0].darkened(0.35), MAUER[0], 0.16, 6, 0.06)
	_flamme(Vector3(0, 0.05, 0), 0.3)
	f.dreh("matt", [Vector2(0.0, 0.4), Vector2(0.45, 0.45), Vector2(0.62, 0.8), Vector2(0.55, 1.15), Vector2(0.66, 1.2), Vector2(0.5, 1.2), Vector2(0.0, 1.1)], 12, [EISEN, EISEN, EISEN.lightened(0.1), EISEN.lightened(0.2), EISEN, TEER.darkened(0.6)])
	f.lage = Transform3D.IDENTITY
	_rauch(Vector3(-1.8, HOF + 1.3, -18.0), 6)


## Flacher Hafenort: Häuserzeilen, Gassen, Marktbuden und viel Grün
func _ort_rundum() -> void:
	var nr := 0
	for q: Array in [[12.0, -24.5, 0.05, 9.0, 6.5, 5.6], [22.5, -25.0, -0.06, 7.5, 7.0, 7.4], [32.5, -23.5, 0.08, 8.0, 6.5, 5.4], [38.0, -12.5, -1.52, 8.5, 6.0, 5.2], [38.4, -3.0, -1.6, 8.0, 6.5, 7.3], [38.0, 7.0, -1.55, 8.5, 6.0, 5.5], [38.5, 17.0, -1.6, 8.0, 6.5, 6.4],
			[-9.0, 26.0, 3.1, 10.0, 7.0, 5.8], [-19.5, 26.0, 3.2, 8.5, 6.5, 7.3], [1.0, 33.0, 3.1, 8.5, 6.5, 6.4]]:
		_nachbar(Vector3(q[0], HOF - 0.05, q[1]), q[2], q[3], q[4], q[5], nr)
		if nr in [1, 4, 8]:
			_rauch(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], HOF, q[1])) * Vector3(q[3] * 0.18 + 0.3, q[5] + 2.3, 0), 6)
		nr += 1
	var toene := [ROT_BRETT, BLAU, OCKER, TUERKIS]
	nr = 0
	for q: Array in [[31.6, -9.0, -1.45], [31.4, -4.2, -1.65], [31.8, 2.5, -1.5], [31.5, 8.2, -1.6], [-15.0, 19.6, 0.1], [-9.2, 19.4, -0.1], [15.0, -18.8, 0.05]]:
		_marktbude(Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], HOF, q[1])), toene[nr % 4], nr)
		nr += 1
	for q: Array in [[29.0, -13.5, 0.85], [29.5, 14.0, 0.95], [28.6, -0.8, 0.7], [-3.0, 20.5, 0.85], [-21.0, 19.5, 0.8], [8.0, -18.6, 0.75], [23.5, -18.8, 0.85], [33.5, 21.0, 0.9], [-4.2, -20.5, 0.85], [32.6, 12.4, 0.85]]:
		_baum_rund(f, Vector3(q[0], HOF, q[1]), q[2])
	# Schirmpinien am Kai, zwischen den Häusern und am Zaun
	for q: Array in [[-27.0, -17.2, 0.78], [-27.0, 17.8, 0.86], [-27.0, 29.5, 0.8], [-27.0, -40.0, 0.9], [PINIE_A.x, PINIE_A.z, 0.84], [PINIE_B.x, PINIE_B.z, 0.8],
			[4.5, -21.5, 0.92], [17.3, -21.0, 1.0], [-14.4, 23.0, 1.0], [33.8, -17.6, 0.95]]:
		_pinie_rund(f, Vector3(q[0], HOF, q[1]), q[2])
	for q: Array in [[27.6, -11.0], [27.5, 3.2], [27.6, 11.5], [18.5, -17.0], [11.0, -17.0], [-6.0, 17.6], [-18.0, 17.4]]:
		_busch(Vector3(q[0], HOF, q[1]), f.z(0.6, 0.9), [ROT[1], WEISS[1], FLIEDER[1], Color("ffd84a")][wuerfel(4)])
	# dahinter Zeile um Zeile, je weiter weg desto einfacher
	var putz := [Color("fbe6bd"), Color("f2a883"), Color("fbf3e2"), Color("a9d3cf"), Color("f3c98a"), Color("f6d9c0")]
	for i in 14:
		for k in 17:
			var x := -18.0 + i * 12.0 + (4.0 if k % 2 else 0.0) + f.z(-1.5, 1.5)
			var z := -104.0 + k * 13.0 + f.z(-1.5, 1.5)
			if x < 46.0 and absf(z) < 42.0:
				continue
			if (i * 5 + k * 3) % 7 < 4:
				_haus_fern(Vector3(x, land(x, z) - 0.6, z), PI * 0.5 * ((i + k) % 2) + f.z(-0.12, 0.12), f.z(6.5, 9.5), f.z(5.0, 6.5), f.z(5.2, 8.0), putz[(i + k * 2) % 6])
			else:
				_baum_rund(fern, Vector3(x, land(x, z) - 0.2, z), f.z(0.9, 1.3), true)
				_baum_spitz(fern, Vector3(x + 4.0, land(x + 4.0, z + 3.0) - 0.2, z + 3.0), f.z(7.0, 10.0), true)


## Drehkran am Kai: Steinsockel, Mast mit Ausleger, Tretrad und eine Kiste am Haken. +x zeigt aufs Wasser
func _hafenkran(t: Transform3D) -> void:
	f.lage = t
	for r in 2:
		for k in 9:
			f.lage = t * Transform3D(Basis(Vector3.UP, TAU * (k + r * 0.5) / 9.0), Vector3(0, r * 0.38, 0))
			f.stein("matt", Vector3(0.35, 0, -0.35), Vector3(0.98 - r * 0.08, 0.37, 0.35), MAUER[0].lerp(MAUER[1], f.z(0, 0.8)), MAUER[2], 0.03, 2, 0.04)
	f.lage = t
	_balken_grob(Vector3(0, 0.3, 0), Vector3(0, 7.2, 0), 0.42, 0.42, 0.0, Vector3.RIGHT)
	for s: float in [-1.0, 1.0]:
		_balken_grob(Vector3(-1.9, 5.3, s * 0.27), Vector3(5.2, 8.7, s * 0.2), 0.2, 0.32)
		_balken_grob(Vector3(0.05, 3.4, s * 0.27), Vector3(2.9, 7.45, s * 0.24), 0.17, 0.22)
		_balken_grob(Vector3(-0.05, 2.9, s * 0.27), Vector3(-1.7, 5.25, s * 0.27), 0.17, 0.22)
	for k in 7:  # Gegengewicht: Bruchsteine im Netz
		var o := Vector3(-1.85 + 0.27 * sin(k * 2.4), 4.62 + 0.13 * k, 0.27 * cos(k * 2.4))
		f.stein("matt", o - Vector3(0.25, 0.19, 0.25), o + Vector3(0.25, 0.19, 0.25), MAUER[0].darkened(f.z(0, 0.2)), MAUER[1], 0.12, 6, 0.06)
	for k in 6:
		var v := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * 0.52
		f.rohr("matt", [Vector3(-1.85, 4.25, 0), Vector3(-1.85, 4.8, 0) + v, Vector3(-1.85, 5.35, 0) + v * 0.6, Vector3(-1.8, 5.7, 0)], [0.022, 0.022, 0.022, 0.022], 4, SEIL, SEIL)
	_rolle(Vector3(0.0, 2.35, 1.0), 1.3, 0.62)
	f.rohr("matt", [Vector3(5.1, 8.6, 0), Vector3(5.15, 3.6, 0)], [0.04, 0.04], 5, SEIL, SEIL)
	f.rohr("matt", [Vector3(5.1, 8.65, 0), Vector3(0.1, 7.1, 0.1), Vector3(0.1, 3.5, 0.95)], [0.035, 0.035, 0.035], 5, SEIL, SEIL)
	for s: float in [-1.0, 1.0]:
		f.rohr("matt", [Vector3(5.15, 3.65, 0), Vector3(5.15 + s * 0.45, 2.95, s * 0.4)], [0.025, 0.025], 4, SEIL, SEIL)
		f.rohr("matt", [Vector3(5.15, 3.65, 0), Vector3(5.15 - s * 0.45, 2.95, s * 0.4)], [0.025, 0.025], 4, SEIL, SEIL)
	_holzkiste(Vector3(4.65, 2.05, -0.45), Vector3(5.65, 2.95, 0.45))
	f.lage = Transform3D.IDENTITY


## Kran ohne den Sockel im Wasser
func _kran_an(t: Transform3D) -> void:
	f.lage = t
	for s: float in [-1.0, 1.0]:
		_balken_grob(Vector3(-1.6, 0.0, s * 1.1), Vector3(2.2, 9.0, s * 0.18), 0.32, 0.32)
		_balken_grob(Vector3(1.5, 0.0, s * 1.1), Vector3(0.6, 5.6, s * 0.55), 0.24, 0.24)
	_balken_grob(Vector3(0.45, 5.0, -0.8), Vector3(0.45, 5.0, 0.8), 0.24, 0.24)
	_rolle(Vector3(-0.35, 1.9, 1.5), 1.75, 0.6)
	f.rohr("matt", [Vector3(2.25, 8.9, 0), Vector3(2.35, 4.6, 0)], [0.04, 0.04], 5, SEIL, SEIL)
	f.rohr("matt", [Vector3(2.25, 8.9, 0), Vector3(-0.2, 2.2, 0.9)], [0.035, 0.035], 5, SEIL, SEIL)
	for k in 3:
		_block(Vector3(0.6, 4.2 + k * 0.14, -0.3), Vector3(4.2, 4.33 + k * 0.14, 0.3), BRETT.darkened(0.06 * k), BRETT, 0.02)
	f.lage = Transform3D.IDENTITY


## Haus gleich hinter dem Zaun: Steinsockel oder Putz, Tore, Läden, Ranken, jedes anders
func _nachbar(o: Vector3, dreh: float, b: float, t: float, h: float, nr: int) -> void:
	var hin := Transform3D(Basis(Vector3.UP, dreh), o)
	var putz: Color = [Color("fbe6bd"), Color("f2a883"), Color("fbf3e2"), Color("a9d3cf"), Color("f3c98a")][nr % 5]
	var laden: Color = [TUERKIS, ROT_BRETT.lerp(GRAUHOLZ, 0.45), OCKER.lerp(GRAUHOLZ, 0.5), BLAU.lerp(TUERKIS, 0.5)][nr % 4]
	var stein: float = [2.3, 0.7, 3.0, 1.2][nr % 4]
	_ton = MAUER if nr % 2 else SAND_STEIN
	f.lage = hin
	_glatt("putz", Vector3(-b * 0.5 + 0.1, 0, -t * 0.5 + 0.1), Vector3(b * 0.5 - 0.1, h - 0.03, t * 0.5 - 0.1), putz, putz)
	for s in 4:
		var q := _seite(Vector3(-b * 0.5, 0, -t * 0.5), Vector3(b * 0.5, h, t * 0.5), s)
		var l: float = q[1]
		f.lage = hin * q[0]
		_steinwand(-l, l, -0.1, stein, 0.2, [])
		f.lage = hin * q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.12))
		_lochwand(-l + 0.03, l - 0.03, stein - 0.05, h, 0.2, [], putz.darkened(0.06), putz, putz)
		var n := maxi(2, roundi(l * 2.0 / 2.6))
		for i in n:
			var x := lerpf(-l, l, (i + 0.5) / n)
			for y: float in ([3.3, 5.3] if h > 7.0 else [3.3]):
				if y + 1.1 > h - 0.25:
					y = h - 1.45
				_dunkel([x, 0.85, y, y + 1.1])
				_fenster([x, 0.85, y, y + 1.1, 0.0, "blind"], 0.2, laden, 0, (i + nr + s) % 3 == 0)
				if (i + nr + s) % 4 == 1:
					_blumenkasten(x, y - 0.08, nr + i)
			if (i + nr) % 2 == 0:
				f.lage = hin * q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.08))
				_blindtor(x, 1.4, 2.1, laden.darkened(0.1))
				f.lage = hin * q[0] * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.12))
		if (nr + s) % 2 == 0:
			f.lage = hin * q[0]
			_ranke([Vector3(l - 0.5, 0, 0), Vector3(l - 0.6, 1.8, 0), Vector3(l - 0.4, 3.3, 0), Vector3(l - 0.9, h - 0.7, 0)], 0.34, [EFEU, ROT, EFEU, WEISS, FLIEDER][nr % 5], 7.0)
	f.lage = hin
	f.dach(b + 0.8, t + 0.8, h, 1.2 + 0.07 * b, [LEHM, Color("cf7a52"), LEHM.lightened(0.1), Color("c9573a")][nr % 4], LEHM_TIEF, HOLZ)
	if nr % 2:  # Schornstein
		for k in 4:
			f.stein("matt", Vector3(b * 0.18, h + 0.6 + k * 0.4, -0.3), Vector3(b * 0.18 + 0.6, h + 1.0 + k * 0.4, 0.3), MAUER[0], MAUER[2], 0.03, 2, 0.03)
	f.lage = Transform3D.IDENTITY


## Eine Dachseite aus einzelnen Tonplatten, First bei z = 0, Traufe bei z = tief
func _schraegdach(x0: float, x1: float, tief: float, y: float, hoch: float) -> void:
	var auf := Vector3(0, hoch, -tief).normalized()
	var n := Vector3(0, tief, hoch).normalized()
	var weit := Vector2(hoch, tief).length()
	f.platt("matt", PackedVector3Array([Vector3(x0, y, tief), Vector3(x1, y, tief), Vector3(x1, y + hoch, 0), Vector3(x0, y + hoch, 0)]), n, LEHM_TIEF)
	f.platt("matt", PackedVector3Array([Vector3(x0, y, tief) - n * 0.05, Vector3(x1, y, tief) - n * 0.05, Vector3(x1, y + hoch, 0) - n * 0.05, Vector3(x0, y + hoch, 0) - n * 0.05]), -n, HOLZ.darkened(0.25))
	var reihen := 9
	for k in reihen:
		var x := x0
		while x < x1 - 0.01:
			var e := x + f.z(0.55, 1.0)
			if x1 - e < 0.35:
				e = x1
			var s0 := weit * k / reihen - 0.07 - f.z(0, 0.06)
			var s1 := minf(weit * (k + 1.2) / reihen, weit)
			var q := [Vector3(x, y, tief) + auf * s0, Vector3(e, y, tief) + auf * s0, Vector3(e, y, tief) + auf * s1, Vector3(x, y, tief) + auf * s1]
			var dick := f.z(0.11, 0.15)
			var o := [q[0] + n * dick, q[1] + n * dick, q[2] + n * 0.03, q[3] + n * 0.03]
			q = q.map(func(p: Vector3) -> Vector3: return p - n * 0.03)
			var fl := [PackedVector3Array(q), PackedVector3Array(o)]
			for m in 4:
				fl.append(PackedVector3Array([q[m], q[(m + 1) % 4], o[(m + 1) % 4], o[m]]))
			var c := LEHM.lerp(LEHM_TIEF, f.z(0, 0.35)) if f.wuerfel.randf() > 0.3 else LEHM.lightened(f.z(0.03, 0.14))
			f.koerper("matt", fl, 0.022, c, c.lightened(0.06), 0.0)
			x = e
	for k in 10:
		var x := lerpf(x0 + 0.2, x1 - 0.2, k / 9.0)
		var o := Vector3(x, y, tief) - n * 0.13
		f.balken("matt", o + auf * 0.9, o + auf * 0.05, 0.12, 0.14, HOLZ, n)
	for x: float in [x0, x1]:
		f.balken("matt", Vector3(x, y, tief) + n * 0.1 - auf * 0.08, Vector3(x, y, tief) + n * 0.1 + auf * weit, 0.2, 0.15, LEHM.darkened(0.1), n, 0.04)


## Steine hinter den Stufen, die aus dem Trockenbecken führen
## Ecksteine wie an den anderen Häusern, jede Lage im Wechsel lang und kurz und an den Kanten nie bündig
func _eckquader(o: Vector3, aussen: Vector2, y0: float, y1: float) -> void:
	var y := y0
	var i := 0
	while y < y1 - 0.15:
		var h := minf(f.z(0.28, 0.42), y1 - y)
		if y < 1.0 or f.wuerfel.randf() < 0.8:
			var lx := (0.62 if i % 2 else 0.34) * f.z(0.85, 1.15)
			var lz := (0.34 if i % 2 else 0.62) * f.z(0.85, 1.15)
			var ton := MAUER[0].lerp(MAUER[1], f.z(0.2, 0.9))
			var a := o + Vector3(aussen.x * 0.06, 0, aussen.y * 0.06)
			f.quader("matt", Vector3(minf(a.x, a.x - aussen.x * lx), y, minf(a.z, a.z - aussen.y * 0.17)), Vector3(maxf(a.x, a.x - aussen.x * lx), y + h - 0.01, maxf(a.z, a.z - aussen.y * 0.17)), ton, MAUER[2], 0.0, 0.025)
			var b := a - Vector3(aussen.x * 0.006, 0, aussen.y * 0.16)
			f.quader("matt", Vector3(minf(b.x, b.x - aussen.x * 0.16), y + 0.004, minf(b.z, a.z - aussen.y * lz)), Vector3(maxf(b.x, b.x - aussen.x * 0.16), y + h - 0.014, maxf(b.z, a.z - aussen.y * lz)), ton, MAUER[2], 0.0, 0.025)
		y += h
		i += 1


# --- Dieselben Dinge wie im Hafen, hier älter und gröber ---

func _knolle(o: Vector3, r: float, c: Color) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, f.z(0, 3.0)), o)
	f.dreh("matt", [Vector2(0.0, -r), Vector2(r * 0.8, -r * 0.55), Vector2(r, 0.05 * r), Vector2(r * 0.72, r * 0.68), Vector2(0.0, r * 0.86)], 7, [c.darkened(0.2), c, c.lightened(0.05), c.lightened(0.15)])
	f.lage = alt


## Fass aus ungleichen, verwitterten Dauben mit geflochtenen Weidenreifen
func _holzfass(t: Transform3D) -> void:
	var alt := f.lage
	f.lage = alt * t
	var hoehen := [0.0, 0.16, 0.34, 0.61, 0.79, 0.95]
	var r := [0.35, 0.405, 0.44, 0.44, 0.405, 0.35]
	var zahl := 13
	for k in zahl:
		var c := Color("a87a50").lerp(GRAUHOLZ, f.z(0.1, 0.7)).darkened(f.z(0, 0.14))
		var mehr := f.z(-0.025, 0.02)
		var raus := f.z(-0.008, 0.012)
		var a := Vector3(cos(TAU * k / zahl), 0, sin(TAU * k / zahl))
		var b := Vector3(cos(TAU * (k + 0.965) / zahl), 0, sin(TAU * (k + 0.965) / zahl))
		var m := (a + b).normalized()
		for i in 5:
			var y0: float = hoehen[i]
			var y1: float = hoehen[i + 1] + (mehr if i == 4 else 0.0)
			f.platt("matt", PackedVector3Array([a * (r[i] + raus) + Vector3.UP * y0, b * (r[i] + raus) + Vector3.UP * y0, b * (r[i + 1] + raus) + Vector3.UP * y1, a * (r[i + 1] + raus) + Vector3.UP * y1]), (m + Vector3.UP * (r[i] - r[i + 1]) * 2.0).normalized(), c)
		var o: float = 0.95 + mehr
		f.platt("matt", PackedVector3Array([a * (0.35 + raus) + Vector3.UP * o, b * (0.35 + raus) + Vector3.UP * o, b * 0.3 + Vector3.UP * o, a * 0.3 + Vector3.UP * o]), Vector3.UP, c.lightened(0.15))
		f.platt("matt", PackedVector3Array([a * 0.3 + Vector3.UP * o, b * 0.3 + Vector3.UP * o, b * 0.3 + Vector3.UP * 0.88, a * 0.3 + Vector3.UP * 0.88]), -m, c.darkened(0.3))
	f.dreh("matt", [Vector2(0.345, 0.02), Vector2(0.4, 0.17), Vector2(0.432, 0.34), Vector2(0.432, 0.61), Vector2(0.4, 0.78), Vector2(0.35, 0.9)], zahl, [TEER])  # dunkle Fugen
	for y: float in [0.11, 0.165, 0.22, 0.73, 0.785, 0.84]:
		var g := 0.35 + 0.095 * sin(PI * clampf(y / 0.95, 0.0, 1.0)) + 0.012
		var kreis := []
		var dick := []
		for k in zahl + 1:
			var w := TAU * k / zahl
			kreis.append(Vector3(cos(w) * g, y + 0.008 * sin(k * 2.6 + y * 40.0), sin(w) * g))
			dick.append(0.026)
		f.rohr("matt", kreis, dick, 5, Color("8a6a42"), Color("b08c58"))
	f.dreh("matt", [Vector2(0.3, 0.9), Vector2(0.0, 0.9)], zahl, [Color("9c7850")])
	f.dreh("matt", [Vector2(0.0, 0.004), Vector2(0.35, 0.004)], zahl, [TEER])
	f.lage = alt


## Rad: aus drei Bohlen gefügte Scheibe, große Räder mit Speichen und offenem Kranz
func _rolle(m: Vector3, r: float, dick: float) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, m)
	var h := dick * 0.5
	if r > 1.0:
		var teile := 14
		for s: float in [-1.0, 1.0]:
			for k in teile:
				var a := Vector3(cos(TAU * k / teile), sin(TAU * k / teile), 0) * (r - 0.09) + Vector3(0, 0, s * h)
				var b := Vector3(cos(TAU * (k + 1) / teile), sin(TAU * (k + 1) / teile), 0) * (r - 0.09) + Vector3(0, 0, s * h)
				f.balken("matt", a, b + (b - a) * 0.06, 0.1, 0.18, GRAUHOLZ.darkened(f.z(0.05, 0.3)), Vector3.BACK, 0.02)
			for k in 4:
				var d := Vector3(cos(PI * k / 4.0), sin(PI * k / 4.0), 0) * (r - 0.12)
				_balken_grob(-d + Vector3(0, 0, s * (h - 0.02 * k)), d + Vector3(0, 0, s * (h - 0.02 * k)), 0.1, 0.12, 0.0, Vector3.BACK)
		for k in teile * 2:  # Trittbretter innen
			var w := TAU * k / (teile * 2)
			var c := HONIG.lerp(GRAUHOLZ, f.z(0.2, 1.0))
			f.balken("matt", Vector3(cos(w) * (r - 0.13), sin(w) * (r - 0.13), -h), Vector3(cos(w) * (r - 0.13), sin(w) * (r - 0.13), h), 0.2, 0.05, c, Vector3(cos(w), sin(w), 0), 0.012)
		_balken_grob(Vector3(0, 0, -h - 0.35), Vector3(0, 0, h + 0.35), 0.22, 0.22)
		f.lage = alt
		return
	for k in 3:  # drei Bohlen nebeneinander, rund geschnitten
		var y0 := lerpf(-r, r, k / 3.0) + 0.008
		var y1 := lerpf(-r, r, (k + 1) / 3.0) - 0.008
		var ecken := []
		for i in 6:
			var y := lerpf(y0, y1, i / 5.0)
			ecken.append(Vector2(sqrt(maxf(0.0, r * r - y * y)), y))
		for i in 6:
			ecken.append(Vector2(-ecken[5 - i].x, ecken[5 - i].y))
		var c := GRAUHOLZ.lerp(HOLZ, f.z(0.2, 0.6))
		for s: float in [-1.0, 1.0]:
			f.platt("matt", PackedVector3Array(ecken.map(func(e: Vector2) -> Vector3: return Vector3(e.x, e.y, s * h))), Vector3(0, 0, s), c)
		for i in 12:
			var a: Vector2 = ecken[i]
			var b: Vector2 = ecken[(i + 1) % 12]
			if a.distance_to(b) < 0.001:
				continue
			var nn := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
			f.platt("matt", PackedVector3Array([Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h)]), nn, c.darkened(0.25))
	for s: float in [-1.0, 1.0]:  # Querleisten und Nabe
		for x: float in [-0.5, 0.5]:
			f.balken("matt", Vector3(x * r, -r * 0.72, s * (h + 0.015)), Vector3(x * r, r * 0.72, s * (h + 0.015)), 0.09, 0.05, HOLZ.darkened(0.1), Vector3.BACK, 0.012)
	_balken_grob(Vector3(0, 0, -h - 0.1), Vector3(0, 0, h + 0.1), 0.17, 0.17)
	f.lage = alt


## Leine mit verblichenen Stoffresten, ungleich groß und nicht überall einer
func _wimpel(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	var n := maxi(3, roundi(l / 0.62))
	var p := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, l * 0.18 * u * (1.0 - u), 0)
	var quer := Vector3.UP.cross(b - a).normalized()
	for i in n:
		var u: Vector3 = p.call(float(i) / n)
		var v: Vector3 = p.call(float(i + 1) / n)
		f.rohr("matt", [u, v], [0.02, 0.02], 4, SEIL, SEIL)
		if wuerfel(5) == 0:
			continue
		var c := (([ROT_BRETT, KREIDE, BLAU, OCKER, KREIDE][wuerfel(5)]) as Color).lerp(Color("d9c8a4"), f.z(0.4, 0.65))
		var x0 := f.z(0.08, 0.25)
		var x1 := f.z(0.72, 0.95)
		var t0 := f.z(0.2, 0.4)
		var t1 := f.z(0.2, 0.4)
		for s: float in [-1.0, 1.0]:
			f.platt("matt", PackedVector3Array([u.lerp(v, x0) + quer * s * 0.003, u.lerp(v, x1) + quer * s * 0.003, u.lerp(v, x1 - 0.06) + Vector3(0, -t1, 0) + quer * (s * 0.003 + 0.03), u.lerp(v, 0.5) + Vector3(0, -minf(t0, t1) + 0.05, 0) + quer * (s * 0.003 + 0.02), u.lerp(v, x0 + 0.05) + Vector3(0, -t0, 0) + quer * (s * 0.003 + 0.03)]), quer * s, c)


## Läden und Tore: abgeblätterte Farbe, darunter altes Holz
func _blindtor(x: float, breit: float, hoch: float, farbe: Color) -> void:
	super._blindtor(x, breit, hoch, farbe.lerp(GRAUHOLZ, f.z(0.22, 0.42)))


## Läden und Tore: abgeblätterte Farbe, darunter altes Holz
func _fenster(l: Array, dick: float, farbe: Color, laden := 0, zu := false) -> void:
	super._fenster(l, dick, farbe.lerp(GRAUHOLZ, f.z(0.22, 0.42)), laden, zu)


func _holzkiste(a: Vector3, b: Vector3) -> void:
	var brett := BRETT.lerp(GRAUHOLZ, f.z(0.25, 0.8))
	var leiste := HOLZ.lerp(GRAUHOLZ, f.z(0.05, 0.4))
	_glatt("matt", a + Vector3.ONE * 0.05, b - Vector3.ONE * 0.05, brett.darkened(0.45), brett.darkened(0.35), a.y, b.y)
	_bohlen(Vector3(a.x + 0.03, b.y - 0.07, a.z + 0.03), b - Vector3(0.03, 0.01, 0.03), 0, 0.36, brett.lightened(0.08))
	for s in 4:
		var hin := f.lage
		var q := _seite(a, b, s)
		var l: float = q[1]
		var h := b.y - a.y
		f.lage = hin * q[0]
		_bohlen(Vector3(-l + 0.1, 0.03, -0.1), Vector3(l - 0.1, h - 0.03, -0.04), 0, 0.3, brett)
		for y: float in [0.0, h - 0.15]:
			_block(Vector3(-l + 0.02, y, -0.1), Vector3(l - 0.02, y + 0.15 - 0.004, -0.006), leiste, leiste.lightened(0.15), 0.02)
		f.balken("matt", Vector3(-l + 0.18, 0.18, -0.03), Vector3(l - 0.18, h - 0.18, -0.03), 0.15, 0.04, leiste.lightened(0.05), Vector3.BACK)
		_block(Vector3(-l, 0.14, -0.12), Vector3(-l + 0.14, h - 0.14, -0.002), leiste.darkened(0.1), leiste, 0.02)
		_block(Vector3(l - 0.14, 0.14, -0.12), Vector3(l, h - 0.14, -0.002), leiste.darkened(0.1), leiste, 0.02)
		f.lage = hin


# --- Häuser innen. Alles im Maß der Nordseite, hin dreht es für die Bootshalle ---

func _treppenhaus(nord: bool, hin: Transform3D) -> void:
	f.lage = Transform3D.IDENTITY
	var ecke := [Vector2(-2.12, -14.72), Vector2(6.17, -7.93)] if nord else [Vector2(-6.17, 7.93), Vector2(2.12, 14.72)]
	_pflaster_in(ecke[0], ecke[1], HOF + 0.003, 0.62, 0.0)
	f.lage = hin
	# Galerie über Eck an zwei Seiten, sonst offen bis unter die Decke. Die Balken kragen aus der Wand.
	for k in 6:
		var z := -14.2 + k * 0.9
		if k > 0:
			_balken_grob(Vector3(3.8, OBEN - 0.19, z), Vector3(6.25, OBEN - 0.19, z), 0.16, 0.18)
	for k in 7:
		_balken_grob(Vector3(-1.79 + k * 0.92, OBEN - 0.19, -9.7), Vector3(-1.79 + k * 0.92, OBEN - 0.19, -7.85), 0.16, 0.18)
	for q: Array in [[3.9, 6.2, -14.75, -7.9], [-2.15, 3.9, -9.6, -7.9]]:
		_glatt("matt", Vector3(q[0], OBEN - 0.13, q[2]), Vector3(q[1], OBEN - 0.09, q[3]), HONIG.lerp(GRAUHOLZ, 0.6), HONIG.lerp(GRAUHOLZ, 0.6))
	_balken_grob(Vector3(3.92, OBEN - 0.148, -14.72), Vector3(3.92, OBEN - 0.148, -9.5), 0.18, 0.27)
	_balken_grob(Vector3(-2.2, OBEN - 0.148, -9.6), Vector3(4.0, OBEN - 0.148, -9.6), 0.18, 0.27)
	for q: Array in [[-1.25, -9.6], [3.92, -9.6]]:  # Stützen bis unter die Decke, mit Kopfbändern
		_balken_grob(Vector3(q[0], HOF, q[1]), Vector3(q[0], 7.1, q[1]), 0.19, 0.19, 0.0, Vector3.RIGHT)
		f.stein("matt", Vector3(q[0] - 0.2, HOF - 0.05, q[1] - 0.2), Vector3(q[0] + 0.2, HOF + 0.16, q[1] + 0.2), MAUER[0], MAUER[2], 0.04, 3, 0.04)
		var s := 1.0 if q[0] < 1.0 else -1.0
		for y: float in [OBEN - 0.2, 7.02]:
			_balken_grob(Vector3(q[0], y - 0.6, q[1]), Vector3(q[0] + s * 0.6, y, q[1]), 0.11, 0.11)
			_balken_grob(Vector3(q[0], y - 0.6, q[1]), Vector3(q[0], y, q[1] - 0.6), 0.11, 0.11)
	# Treppe über Eck, ohne Setzstufen: drei Stufen an der Wand, Podest in der Ecke, dann fünf Stufen zur Galerie
	for z: float in [-14.58, -13.38]:
		_balken_grob(Vector3(0.3, HOF + 0.02, z), Vector3(2.55, HOF + 1.0, z), 0.12, 0.24)
	for x: float in [2.57, 3.76]:
		_balken_grob(Vector3(x, HOF + 1.02, -13.35), Vector3(x, OBEN - 0.24, -9.55), 0.12, 0.24)
	for k in 3:
		for d in 2:
			var c := HONIG.lerp(GRAUHOLZ, f.z(0.1, 0.8))
			var h := HOF + 0.3 * (k + 1)
			_block(Vector3(0.47 + k * 0.65 + d * 0.34, h - 0.09, -14.68 + f.z(0, 0.03)), Vector3(0.8 + k * 0.65 + d * 0.34, h + f.z(-0.008, 0.004), -13.27 + f.z(-0.02, 0.04)), c, c.lightened(0.12), 0.02)
	for k in 5:
		for d in 2:
			var c := HONIG.lerp(GRAUHOLZ, f.z(0.1, 0.8))
			var h := HOF + 1.2 + 0.3 * (k + 1)
			_block(Vector3(2.45 + f.z(-0.03, 0.02), h - 0.09, -13.28 + k * 0.73 + d * 0.38), Vector3(3.86, h + f.z(-0.008, 0.004), -12.91 + k * 0.73 + d * 0.38), c, c.lightened(0.12), 0.02)
	for k in 5:  # Podest
		var c := HONIG.lerp(GRAUHOLZ, f.z(0.2, 0.7))
		_block(Vector3(2.44 + k * 0.288, HOF + 1.09, -14.69), Vector3(2.722 + k * 0.288, HOF + 1.2 + f.z(-0.006, 0.004), -13.24 + f.z(-0.02, 0.02)), c, c.lightened(0.12), 0.02)
	_balken_grob(Vector3(2.4, HOF + 1.02, -13.36), Vector3(3.9, HOF + 1.02, -13.36), 0.14, 0.16)
	_balken_grob(Vector3(2.4, HOF + 1.02, -14.6), Vector3(3.9, HOF + 1.02, -14.6), 0.14, 0.16)
	_balken_grob(Vector3(3.84, HOF, -13.34), Vector3(3.84, HOF + 1.05, -13.34), 0.15, 0.15, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(3.84, HOF, -14.6), Vector3(3.84, HOF + 1.05, -14.6), 0.15, 0.15, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(2.45, HOF, -13.32), Vector3(2.45, HOF + 2.2, -13.32), 0.16, 0.16, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(0.45, HOF, -13.32), Vector3(0.45, HOF + 1.3, -13.32), 0.13, 0.13, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(2.45, OBEN - 0.4, -9.62), Vector3(2.45, OBEN + 1.0, -9.62), 0.14, 0.14, 0.0, Vector3.RIGHT)
	_balken_grob(Vector3(0.38, HOF + 1.18, -13.32), Vector3(2.5, HOF + 2.1, -13.32), 0.08, 0.08)
	_balken_grob(Vector3(2.45, HOF + 2.12, -13.38), Vector3(2.45, OBEN + 0.92, -9.6), 0.08, 0.08)
	# Offenes Geländer: zwei Holme, man sieht und schießt hindurch
	for q: Array in [[Vector3(-2.12, 0, -9.6), Vector3(2.45, 0, -9.6), 5], [Vector3(3.92, 0, -14.72), Vector3(3.92, 0, -9.6), 4]]:
		var von: Vector3 = q[0]
		var bis: Vector3 = q[1]
		for y: float in [0.46, 0.9]:
			_balken_grob(von + Vector3(0, OBEN + y, 0), bis + Vector3(0, OBEN + y, 0), 0.09, 0.09)
		for k in range(1, q[2]):
			var o := von.lerp(bis, float(k) / q[2])
			_balken_grob(o + Vector3(0, OBEN - 0.05, 0), o + Vector3(0, OBEN + 0.98, 0), 0.1, 0.1, 0.0, Vector3.RIGHT)
	f.lage = Transform3D.IDENTITY


func _grobtisch(a: Vector3, b: Vector3) -> void:
	for x: float in [a.x + 0.12, b.x - 0.12]:
		for z: float in [a.z + 0.12, b.z - 0.12]:
			_balken_grob(Vector3(x, a.y, z), Vector3(x, b.y - 0.06, z), 0.12, 0.12, 0.0, Vector3.RIGHT)
	var lang := 0 if b.x - a.x > b.z - a.z else 2
	_bohlen(Vector3(a.x, b.y - 0.09, a.z), b, lang, 0.26, HONIG.lerp(GRAUHOLZ, 0.45))


## Wandbord mit Krügen, Rollen und Bündeln. Steht mit dem Rücken an der Wand, Länge entlang x oder z
func _bord(a: Vector3, b: Vector3, reihen: int, art: int) -> void:
	var quer := b.x - a.x < b.z - a.z
	for u: float in [0.0, 0.5, 1.0]:
		for v: float in [0.08, 0.92]:
			var o := Vector3(lerpf(a.x + 0.05, b.x - 0.05, v if quer else u), a.y, lerpf(a.z + 0.05, b.z - 0.05, u if quer else v))
			_balken_grob(o, Vector3(o.x, b.y, o.z), 0.08, 0.08, 0.0, Vector3.RIGHT)
	for r in reihen:
		var y := lerpf(a.y + 0.14, b.y - 0.45, float(r) / maxi(1, reihen - 1))
		_bohlen(Vector3(a.x, y - 0.05, a.z), Vector3(b.x, y, b.z), 2 if quer else 0, 0.22, GRAUHOLZ)
		var lang := (b.z - a.z) if quer else (b.x - a.x)
		var x := 0.2
		while x < lang - 0.15:
			var o := Vector3((a.x + b.x) * 0.5, y, a.z + x) if quer else Vector3(a.x + x, y, (a.z + b.z) * 0.5)
			match (wuerfel(3) + art) % 4:
				0, 1:
					_krug(o, f.z(0.32, 0.44), [Color("c8673a"), Color("d98a55"), Color("a9583a"), Color("cdb894")][wuerfel(4)])
				2:  # Schriftrollen
					for k in 3:
						var d := Vector3(0.16, 0, 0) if quer else Vector3(0, 0, 0.14)
						var s := Vector3(0, 0.05 + 0.075 * (k / 2), (k % 2) * 0.1 - 0.05 + 0.05 * (k / 2))
						if not quer:
							s = Vector3(s.z, s.y, 0)
						f.rohr("matt", [o + s - d, o + s + d], [0.045, 0.045], 8, Color("ead9b4"), Color("f3e6c8"))
				3:
					_sack(o, 0.15)
			x += f.z(0.3, 0.42)


## Gewebter Teppich, leicht wellig, mit Fransen
func _teppich(m: Vector3, lang: float, breit: float, dreh: float, ton: Color) -> void:
	var alt := f.lage
	f.lage = alt * Transform3D(Basis(Vector3.UP, dreh), m)
	var n := 22
	for i in n:
		var x0 := (float(i) / n - 0.5) * lang
		var x1 := (float(i + 1) / n - 0.5) * lang
		var muster: int = [0, 1, 0, 0, 2, 0, 1, 1, 0, 2, 2][i if i < 11 else 21 - i]
		var c: Color = [ton, Color("e3cfa4"), ton.darkened(0.35)][muster]
		var rand := f.z(-0.015, 0.015)
		_block(Vector3(x0, 0.0, -breit * 0.5 + rand), Vector3(x1, 0.02, breit * 0.5 + rand), c, c.lightened(f.z(0.0, 0.06)), 0.003)
	for s: float in [-1.0, 1.0]:
		for k in 16:
			var z := lerpf(-breit * 0.48, breit * 0.48, k / 15.0)
			f.rohr("matt", [Vector3(s * lang * 0.5, 0.012, z), Vector3(s * (lang * 0.5 + 0.1), 0.01, z + f.z(-0.02, 0.02))], [0.012, 0.006], 4, SEIL, SEIL)
	f.lage = alt


func _seilrolle(o: Vector3, r: float) -> void:
	for k in 4:
		var kreis := []
		var dick := []
		for i in 15:
			var w := TAU * i / 14.0
			var g := r * (1.0 - 0.06 * (k % 2)) + 0.01 * sin(i * 2.0 + k)
			kreis.append(o + Vector3(cos(w) * g, 0.035 + k * 0.06, sin(w) * g))
			dick.append(0.036)
		f.rohr("matt", kreis, dick, 6, SEIL.darkened(0.15), SEIL)


## Öllampe, die von der Decke hängt
func _haengelampe(o: Vector3, seil: float) -> void:
	f.rohr("matt", [o + Vector3(0, seil, 0), o + Vector3(0, 0.22, 0)], [0.012, 0.012], 4, SEIL, SEIL)
	for k in 3:
		var v := Vector3(cos(TAU * k / 3.0), 0, sin(TAU * k / 3.0)) * 0.15
		f.rohr("matt", [o + Vector3(0, 0.24, 0), o + v + Vector3(0, 0.02, 0)], [0.008, 0.008], 4, EISEN, EISEN)
	var alt := f.lage
	f.lage = alt * Transform3D(Basis.IDENTITY, o)
	f.dreh("matt", [Vector2(0, -0.07), Vector2(0.1, -0.05), Vector2(0.18, 0.02), Vector2(0.15, 0.03), Vector2(0, 0.0)], 11, [Color("a9583a"), Color("c8673a"), Color("d98a55"), TEER])
	f.lage = alt
	_flamme(o + Vector3(0.09, 0.02, 0), 0.075, 2)


func _einrichtung(nord: bool, hin: Transform3D) -> void:
	f.lage = hin
	var h := HOF + 0.01
	var o := OBEN + 0.01
	_grobtisch(Vector3(1.2, h, -8.85), Vector3(3.2, HOF + 0.9, -7.98))
	_grobtisch(Vector3(5.46, o, -11.9), Vector3(6.12, OBEN + 0.85, -10.4))
	_holzfass(Transform3D(Basis.IDENTITY, Vector3(-1.65, h, -8.4)))
	_holzkiste(Vector3(5.2, h, -14.66), Vector3(6.12, HOF + 0.95, -13.75))
	_sack(Vector3(4.6, h, -14.35), 0.3)
	_haengelampe(Vector3(4.9, HOF + 1.95, -10.8), 0.62)
	_haengelampe(Vector3(1.0, OBEN + 0.35, -11.6), 2.4)
	_lampe(hin * Vector3(4.9, HOF + HUB + 1.8, -10.8), "ffc27a", 5.0, 0.7)
	_lampe(hin * Vector3(1.0, OBEN + HUB + 0.25, -11.6), "ffc27a", 8.0, 1.1)
	for k in 5:  # Truhe oben in der Ecke
		var c := HONIG.lerp(GRAUHOLZ, f.z(0.2, 0.7)).darkened(0.12)
		_block(Vector3(5.5, o, -9.4 + k * 0.28), Vector3(6.12, OBEN + 0.56 + 0.02 * sin(k * 2.0), -9.125 + k * 0.28), c, c.lightened(0.12), 0.02)
	for z: float in [-9.24, -8.24]:
		_block(Vector3(5.47, o, z), Vector3(6.13, OBEN + 0.59, z + 0.07), EISEN, EISEN.lightened(0.15), 0.012)
	_bord(Vector3(4.12, o, -14.68), Vector3(5.48, OBEN + 1.8, -14.35), 4, 2 if nord else 3)
	if nord:  # Hafenkontor: Waren, Schreibtisch, Schriftrollen
		_bord(Vector3(5.58, h, -12.6), Vector3(6.12, HOF + 2.0, -9.6), 4, 0)
		_teppich(Vector3(0.75, h, -11.2), 2.7, 1.7, 0.06, Color("a5493a"))
		_teppich(Vector3(1.9, o + 0.012, -8.75), 2.6, 0.95, 0.02, Color("41608a"))
		f.rohr("matt", [Vector3(5.57, OBEN + 0.9, -11.3), Vector3(6.02, OBEN + 0.9, -11.15)], [0.04, 0.04], 8, Color("ead9b4"), Color("f3e6c8"))
		_block(Vector3(5.54, OBEN + 0.852, -11.05), Vector3(6.06, OBEN + 0.862, -10.5), Color("ecdcb6"), Color("f3e6c8"), 0.002)  # Seekarte
		_krug(Vector3(5.8, OBEN + 0.85, -11.65), 0.3, Color("c8673a"))
		for k in 3:  # Waage und Ware auf dem Tisch unten
			_sack(Vector3(1.55 + k * 0.32, HOF + 0.9, -8.4), 0.15)
		f.rohr("matt", [Vector3(2.75, HOF + 0.9, -8.4), Vector3(2.75, HOF + 1.35, -8.4)], [0.03, 0.015], 6, EISEN, EISEN)
		f.rohr("matt", [Vector3(2.5, HOF + 1.31, -8.4), Vector3(3.0, HOF + 1.35, -8.4)], [0.014, 0.014], 5, EISEN, EISEN)
		for x: float in [2.5, 3.0]:
			f.rohr("matt", [Vector3(x, HOF + 1.33, -8.4), Vector3(x, HOF + 1.04, -8.4), Vector3(x, HOF + 1.0, -8.4), Vector3(x, HOF + 0.99, -8.4)], [0.006, 0.006, 0.11, 0.0], 10, Color("b98a4a"), Color("d0a565"))
	else:  # Bootshalle: Werkbank, Riemen, Seile, Segeltuch
		_bord(Vector3(5.58, h, -12.6), Vector3(6.12, HOF + 2.0, -9.6), 3, 3)
		_seilrolle(Vector3(4.4, o, -13.95), 0.28)
		_seilrolle(Vector3(5.8, o, -9.85), 0.24)
		_seilrolle(Vector3(5.85, HOF + 0.95, -14.2), 0.2)
		for k in 4:  # Riemen lehnen an der Wand
			var x := 3.7 + k * 0.26
			f.rohr("matt", [Vector3(x, h, -8.25), Vector3(x + 0.05, HOF + 1.95, -8.02)], [0.03, 0.028], 6, HONIG.lerp(GRAUHOLZ, 0.4), HONIG)
			_block(Vector3(x - 0.03, HOF + 1.85, -8.05), Vector3(x + 0.13, HOF + 2.45, -8.01), [ROT_BRETT, MARINE, KREIDE, TUERKIS][k].lerp(GRAUHOLZ, 0.35), KREIDE.lerp(GRAUHOLZ, 0.3), 0.012)
		for k in 3:  # Segeltuchrollen auf dem Tisch oben
			f.rohr("matt", [Vector3(5.6 + k * 0.2, OBEN + 0.95, -11.8), Vector3(5.62 + k * 0.2, OBEN + 0.95, -10.5)], [0.09, 0.09], 9, [Color("e3cfa4"), Color("a5493a"), Color("ead9b4")][k], [Color("efe0bd"), Color("b8604c"), Color("f3e6c8")][k])
		_teppich(Vector3(1.9, o + 0.012, -8.75), 2.4, 0.9, -0.02, Color("b98a4a"))
		# Halb fertiger Riemen, Hammer und Späne auf der Werkbank
		_balken_grob(Vector3(1.4, HOF + 0.96, -8.5), Vector3(3.0, HOF + 0.96, -8.25), 0.1, 0.09)
		_block(Vector3(1.6, HOF + 0.91, -8.78), Vector3(1.68, HOF + 0.95, -8.5), HOLZ, HOLZ, 0.008)
		_block(Vector3(1.54, HOF + 0.91, -8.8), Vector3(1.74, HOF + 0.99, -8.7), EISEN, EISEN.lightened(0.2), 0.012)
		for k in 14:
			_span(Vector3(f.z(1.0, 3.3), h + 0.01, f.z(-9.7, -8.9)))
	# Kräuter und Netze unter der Decke
	for k in 4:
		var m := Vector3(4.4 + k * 0.25, OBEN + 2.35, -8.3)
		f.rohr("matt", [m + Vector3(0, 0.45, 0), m], [0.008, 0.02], 4, SEIL, SEIL)
		f.krone("blatt", m - Vector3(0, 0.12, 0), Vector3(0.08, 0.17, 0.08), 14, 0.11, EFEU[0], [EFEU[1], FLIEDER[1], Color("c9a24a")][k % 3], 0.9, true)
	f.lage = hin * Transform3D(Basis.IDENTITY, Vector3(1.6 if nord else -0.6, HOF + 2.35, -7.98)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_netz(1.9, 1.0)
	f.lage = Transform3D.IDENTITY


func _span(o: Vector3) -> void:
	var w := f.z(0, 3.0)
	var d := Vector3(cos(w), 0, sin(w)) * f.z(0.04, 0.09)
	var q := Vector3(-d.z, 0, d.x) * 0.3
	f.platt("matt", PackedVector3Array([o - d, o + q, o + d + Vector3(0, 0.02, 0), o - q]), Vector3.UP, Color("e8c48c"))


## Halbfertiges Schiff im Trockenbecken: Kiel auf Pallhölzern, Spanten dicht an den Wänden, erst ein Teil beplankt.
## Alles bleibt flach am Boden oder an der Wand, damit das Becken ein Weg bleibt. Nur Kiel und Steven sind fest.
func _gerippe() -> void:
	var von := 6.0
	var bis := 15.1
	var form := func(u: float, v: float) -> Vector2:  # u längs -1..1, v vom Kiel zur Reling: (z, y)
		var voll := pow(maxf(0.0, 1.0 - pow(absf(u), 3.2)), 0.55)
		var z := 1.7 * voll * (1.0 - pow(1.0 - v, 2.6))
		return Vector2(z, 0.1 + 1.45 * pow(v, 1.9) + 0.22 * u * u * v)
	_balken_grob(Vector3(von, 0.09, 0), Vector3(bis, 0.09, 0), 0.24, 0.17)
	for s: float in [-1.0, 1.0]:  # Steven, vorn und achtern hochgezogen
		var x := bis if s > 0.0 else von
		for k in 3:
			_balken_grob(Vector3(x + s * [0.0, 0.2, 0.34][k], [0.05, 0.55, 1.1][k], 0), Vector3(x + s * [0.22, 0.36, 0.4][k], [0.62, 1.16, 1.75][k], 0), 0.2, 0.22, 0.0, Vector3.BACK)
	var n := 13
	for i in n:
		var u := lerpf(-0.82, 0.82, float(i) / (n - 1))
		var x := lerpf(von, bis, (u + 1.0) * 0.5)
		for s: float in [-1.0, 1.0]:
			var hoch: float = [1.0, 0.86, 0.97, 0.7, 0.92][(i * 2 + int(s) + 1) % 5]
			if s > 0.0 and x > 8.9 and x < 12.7:
				hoch = [0.2, 0.26, 0.17][i % 3]  # an der Treppe liegen erst die Bodenstücke
			var c := HONIG.lerp(GRAUHOLZ, f.z(0.15, 0.75))
			var alt := Vector3(x, 0.12, 0)
			for k in range(1, 8):
				var q: Vector2 = form.call(u, k / 7.0 * hoch)
				var neu := Vector3(x, q.x * 0.0 + q.y, s * q.x)
				f.balken("matt", alt, neu + (neu - alt) * 0.1, 0.13, 0.13, c, Vector3.RIGHT, 0.02)
				alt = neu
	# Einzelne Planken, erst zum Teil angeschlagen: versetzte Enden, Lücken, zur Wand und zur Treppe hin nur Spanten
	for q0: Array in [[-1, 0, -0.9, -0.1], [-1, 0, -0.09, 0.76], [-1, 1, -0.92, -0.42], [-1, 1, -0.41, 0.6], [-1, 2, -0.9, 0.02], [-1, 2, 0.03, 0.36],
			[-1, 3, -0.93, -0.36], [-1, 3, -0.13, 0.27], [-1, 4, -0.9, -0.52], [-1, 5, -0.88, -0.28], [-1, 6, -0.93, -0.64],
			[1, 0, -0.9, -0.34], [1, 0, 0.5, 0.86], [1, 1, -0.92, -0.43], [1, 1, 0.5, 0.8], [1, 2, -0.9, -0.36], [1, 2, 0.52, 0.72],
			[1, 3, -0.93, -0.57], [1, 4, -0.88, -0.44], [1, 6, -0.92, -0.6]]:
		var s: float = q0[0]
		var v0: float = 0.16 + q0[1] * 0.115
		var c := GRAUHOLZ.lerp(HONIG, f.z(0.2, 1.0))
		var teile := maxi(3, roundi((q0[3] - q0[2]) * 9.0))
		var schief := f.z(-0.012, 0.012)
		for i in teile:
			var u0 := lerpf(q0[2], q0[3], float(i) / teile)
			var u1 := lerpf(q0[2], q0[3], float(i + 1) / teile)
			var x0 := lerpf(von, bis, (u0 + 1.0) * 0.5)
			var x1 := lerpf(von, bis, (u1 + 1.0) * 0.5)
			var a: Vector2 = form.call(u0, v0 + schief * i / teile)
			var b: Vector2 = form.call(u1, v0 + schief * (i + 1) / teile)
			var d: Vector2 = form.call(u1, v0 + 0.106 + schief * (i + 1) / teile)
			var e: Vector2 = form.call(u0, v0 + 0.106 + schief * i / teile)
			var q := [Vector3(x0, a.y - 0.03, s * (a.x + 0.05)), Vector3(x1, b.y - 0.03, s * (b.x + 0.05)), Vector3(x1, d.y - 0.03, s * (d.x + 0.05)), Vector3(x0, e.y - 0.03, s * (e.x + 0.05))]
			var nn: Vector3 = ((q[2] - q[0]) as Vector3).cross(q[3] - q[1]).normalized()
			nn = nn if nn.y > 0.0 else -nn
			var ab := nn * -0.05
			f.platt("matt", PackedVector3Array(q), nn, c)
			f.platt("matt", PackedVector3Array([q[0] + ab, q[1] + ab, q[2] + ab, q[3] + ab]), -nn, c.darkened(0.12))
			f.platt("matt", PackedVector3Array([q[3], q[2], q[2] + ab, q[3] + ab]), Vector3.UP, c.lightened(0.14))
			if i == 0:
				f.platt("matt", PackedVector3Array([q[0], q[3], q[3] + ab, q[0] + ab]), Vector3.LEFT, c.lightened(0.2))
			if i == teile - 1:
				f.platt("matt", PackedVector3Array([q[1], q[2], q[2] + ab, q[1] + ab]), Vector3.RIGHT, c.lightened(0.2))
	# Zwei Planken lehnen noch an den Spanten
	for k in 2:
		var c := HONIG.lerp(GRAUHOLZ, f.z(0.1, 0.5))
		f.balken("matt", Vector3(12.5 + k * 0.34, 0.1, -0.35 - k * 0.1), Vector3(13.0 + k * 0.42, 1.62 - k * 0.12, -1.5), 0.2, 0.045, c, Vector3.RIGHT, 0.01)
	for k in 5:  # lose Planken und Späne
		var c := HONIG.lerp(GRAUHOLZ, f.z(0.0, 0.6))
		f.balken("matt", Vector3(12.3 + f.z(-0.2, 0.2), 0.07 + 0.045 * (k / 3), 0.55 + (k % 3) * 0.24), Vector3(14.4 + f.z(-0.2, 0.2), 0.07 + 0.045 * (k / 3), 0.6 + (k % 3) * 0.22), 0.2, 0.04, c, Vector3.UP, 0.01)
	for k in 30:
		_span(Vector3(f.z(6.5, 14.8), 0.07, f.z(-1.0, 1.4)))


## Rand der Grube: durchgehende Quader, darauf dicke, leicht überstehende Decksteine mit abgeschlagenen Ecken
func _grubenrand(a: Vector3, b: Vector3) -> void:
	var laengs := 0 if b.x - a.x > b.z - a.z else 2
	var quer := 2 - laengs
	var kern := Vector3(0.08, 0.08, 0.08)  # hinter den Fugen, sonst scheint der Himmel durch
	_glatt("matt", Vector3(a.x + 0.08, a.y - (0.05 if laengs == 0 else 0.033), a.z + 0.08), b - kern, _ton[0].darkened(0.4), _ton[0].darkened(0.4))
	for lage_ in 2:
		var von: float = a[laengs] + (0.05 if laengs == 2 else 0.0)
		var bis: float = b[laengs] - (0.05 if laengs == 2 else 0.0)
		var x := von
		while x < bis - 0.02:
			var e := x + (f.z(0.75, 1.35) if lage_ else f.z(0.6, 1.1))
			if bis - e < 0.45:
				e = bis
			var p := a
			var q := b
			p[laengs] = x + 0.006
			q[laengs] = e - 0.006
			var ton := _ton[0].lerp(_ton[1], f.z(0.1, 0.9)).darkened(f.z(0, 0.06))
			if f.wuerfel.randf() < 0.2:
				ton = ton.lerp(SAND_STEIN[0].lerp(SAND_STEIN[1], 0.6), f.z(0.4, 0.8))
			if lage_:
				p.y = b.y - 0.17
				q.y = b.y + f.z(-0.012, 0.012)
				p[quer] -= f.z(0.03, 0.06)
				q[quer] += f.z(0.03, 0.06)
				f.stein("matt", p, q, ton.lerp(_ton[1], 0.3), _ton[2].lerp(ton, 0.25), 0.02, 3, 0.035)
			else:
				p.y = a.y - 0.1
				q.y = b.y - 0.165
				f.quader("matt", p, q, ton, _ton[2], 0.015, 0.03)
			x = e


# --- Sparen: weglassen, was vom Spielfeld aus niemand sehen kann ---

const BLICK_VON := Vector3(-28.0, 0.0, -18.0)  # von hier bis BLICK_BIS kann man stehen oder schwingen
const BLICK_BIS := Vector3(28.0, 15.0, 18.0)


static func _abstand(p: Vector3) -> float:
	return p.distance_to(p.clamp(BLICK_VON, BLICK_BIS))


## Wie Form, nur bekommen kleine Körper weit draußen keine Fasen: Die wären dort schmaler als ein Bildpunkt.
class Sparform extends Form:
	func koerper(id: String, fl: Array, fase: float, farbe: Color, oben: Color, streu := 0.05) -> void:
		var mitte := Vector3.ZERO
		for q: PackedVector3Array in fl:
			if q.size() > 0:
				mitte += q[0] / fl.size()
		var o := lage * mitte
		if fase >= 0.003 * o.distance_to(o.clamp(BLICK_VON, BLICK_BIS)):
			super.koerper(id, fl, fase, farbe, oben, streu)
			return
		for q: PackedVector3Array in fl:
			var n := Vector3.ZERO
			for i in range(1, q.size() - 1):
				n += (q[i] - q[0]).cross(q[i + 1] - q[0])
			if n.length() < 0.0000001:
				continue
			n = n.normalized()
			if n.dot(q[0] - mitte) < 0.0:
				n = -n
			var c := farbe.lerp(oben, smoothstep(0.35, 0.9, (lage.basis * n).normalized().y))
			c = c.lightened(z(0, streu)) if wuerfel.randf() > 0.5 else c.darkened(z(0, streu))
			platt(id, q, n, c)

	func _seiten(o: Vector3, seiten: int) -> int:
		var weit := o.distance_to(o.clamp(BLICK_VON, BLICK_BIS))
		return seiten if weit < 8.0 or seiten < 6 else maxi(5, roundi(seiten * (0.7 if weit < 20.0 else 0.5)))

	func dreh(id: String, profil: Array, seiten: int, farben: Array) -> void:
		super.dreh(id, profil, _seiten(lage.origin, seiten), farben)

	func rohr(id: String, punkte: Array, radien: Array, seiten: int, unten: Color, oben: Color) -> void:
		super.rohr(id, punkte, radien, _seiten(lage * (punkte[0] as Vector3), seiten), unten, oben)


## Lässt Dreiecke weg, die vom ganzen Spielfeld aus nur von hinten zu sehen wären, und in der Ferne jedes zweite Blatt.
## Die übrigen Blätter werden dort breiter, der Umriss bleibt. Was Schatten ins Spielfeld wirft, bleibt stehen.
func _spare(w: Form, schatten: bool) -> void:
	var licht := _stimmung()
	var sonne := Basis.from_euler(Vector3(deg_to_rad(licht["hoch"]), deg_to_rad(licht["seite"]), 0)).z
	var teile := []
	for id: String in w._p:
		for ab in range(0, w._p[id].size(), 24000):
			teile.append([id, ab, mini(ab + 24000, w._p[id].size())])
	var dicht := {}  # Feld -> massive Kästen, etwas geschrumpft: Was ganz darin steckt, sieht niemand
	for i in karte.fest:
		if karte.arten[i] in ["haus", "wand", "pfeiler", "grund", "bound"]:
			var k := AABB(karte.von[i] - Vector3(0, HUB if karte.id == "werft" else 0.0, 0), karte.bis[i] - karte.von[i]).grow(-0.08)
			if k.size.x <= 0.0 or k.size.y <= 0.0 or k.size.z <= 0.0:
				continue
			for x in range(floori(k.position.x / 4.0), floori(k.end.x / 4.0) + 1):
				for z in range(floori(k.position.z / 4.0), floori(k.end.z / 4.0) + 1):
					dicht.get_or_add(Vector2i(x, z), []).append(k)
	var neu := []
	neu.resize(teile.size())
	var eins := func(nr: int) -> void:
		var id: String = teile[nr][0]
		var p: PackedVector3Array = w._p[id]
		var n: PackedVector3Array = w._n[id]
		var c: PackedColorArray = w._c[id]
		var br: PackedVector3Array = w._breiter.get(id, PackedVector3Array())
		var laub := id.begins_with("blatt")
		var fein := id == "blattfein"
		var p2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var c2 := PackedColorArray()
		var b2 := PackedVector3Array()
		for i in range(teile[nr][1], teile[nr][2], 3):
			var a := p[i]
			if laub:
				var weit := _abstand(a) > 9.0
				if weit and fein:
					continue
				for e in 3:
					p2.append(p[i + e] + (br[i + e] if weit and br else Vector3.ZERO))
					n2.append(n[i + e])
					c2.append(c[i + e])
					if br:
						b2.append(Vector3.ZERO if weit else br[i + e])
				continue
			var g := (p[i + 2] - a).cross(p[i + 1] - a)
			var vorn := Vector3(BLICK_BIS.x if g.x > 0.0 else BLICK_VON.x, BLICK_BIS.y if g.y > 0.0 else BLICK_VON.y, BLICK_BIS.z if g.z > 0.0 else BLICK_VON.z)
			if g.dot(vorn - a) <= 0.0 and not (schatten and g.dot(sonne) > 0.0 and _abstand(a) < 14.0):
				continue
			if schatten and dicht.get(Vector2i(floori(a.x / 4.0), floori(a.z / 4.0)), []).any(func(k: AABB) -> bool: return k.has_point(a) and k.has_point(p[i + 1]) and k.has_point(p[i + 2])):
				continue
			p2.append_array([a, p[i + 1], p[i + 2]])
			n2.append_array([n[i], n[i + 1], n[i + 2]])
			c2.append_array([c[i], c[i + 1], c[i + 2]])
		neu[nr] = [p2, n2, c2, b2]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(eins, teile.size(), -1, true))
	for id: String in w._p:
		w._p[id] = PackedVector3Array()
		w._n[id] = PackedVector3Array()
		w._c[id] = PackedColorArray()
		if w._breiter.has(id):
			w._breiter[id] = PackedVector3Array()
	for k in teile.size():
		var id: String = teile[k][0]
		w._p[id].append_array(neu[k][0])
		w._n[id].append_array(neu[k][1])
		w._c[id].append_array(neu[k][2])
		if w._breiter.has(id):
			w._breiter[id].append_array(neu[k][3])
	for id: String in w._p.keys():
		if w._p[id].is_empty():
			for l: Dictionary in [w._p, w._n, w._c, w._breiter]:
				l.erase(id)


## Vom Gewölbe sieht man nur die Innenseite. Alles andere steckt im Mauerwerk.
func _nur_innen(ab: int, hin: Transform3D, l: Array) -> void:
	var zurueck := hin.affine_inverse()
	var p: PackedVector3Array = f._p["matt"]
	var n: PackedVector3Array = f._n["matt"]
	var c: PackedColorArray = f._c["matt"]
	var ziel := ab
	for i in range(ab, p.size(), 3):
		var o: Vector3 = zurueck * ((p[i] + p[i + 1] + p[i + 2]) / 3.0)
		var g: Vector3 = zurueck.basis * (p[i + 2] - p[i]).cross(p[i + 1] - p[i]).normalized()
		var mitte := Vector3(l[0], minf(o.y, l[3] - l[4]), o.z)
		if g.dot((mitte - o).normalized()) < -0.3:
			continue
		for e in 3:
			p[ziel + e] = p[i + e]
			n[ziel + e] = n[i + e]
			c[ziel + e] = c[i + e]
		ziel += 3
	p.resize(ziel)
	n.resize(ziel)
	c.resize(ziel)
	f._p["matt"] = p
	f._n["matt"] = n
	f._c["matt"] = c


const PINIE_A := Vector3(27.1, HOF, 5.0)  # an diesen beiden hängen die Leinen
const PINIE_B := Vector3(27.1, HOF, -5.2)


## Wuchs einer Pinie, für denselben Ort immer gleich: [Drehung, Krümmung, Seitenschwung]
static func _wuchs(o: Vector3) -> Array:
	var w := RandomNumberGenerator.new()
	w.seed = hash(o)
	return [w.randf_range(0.0, TAU), w.randf_range(0.8, 1.25) * (1.0 if w.randf() < 0.5 else -1.0), w.randf_range(0.4, 0.7) * (1.0 if w.randf() < 0.5 else -1.0)]


## Stelle hoch am Stamm, an der eine Leine festgebunden ist
static func _an_pinie(o: Vector3, g: float) -> Vector3:
	var a := _wuchs(o)
	return o + Basis(Vector3.UP, a[0]) * (Vector3(-0.42 * a[1], 5.7, -a[2] * 0.7) * g)


## Schirmpinie: krumm gewachsener Stamm mit grober Schuppenrinde, darauf die flache, breite Krone vom Forum
func _pinie_rund(w: Form, o: Vector3, g: float) -> void:
	var a := f.lage
	var wuchs := _wuchs(o)
	w.lage = Transform3D(Basis(Vector3.UP, wuchs[0]), o)
	var stand := w.wuerfel.state
	w.wuerfel.seed = hash(o)
	var k: float = wuchs[1]
	var q: float = wuchs[2]
	_rindenstamm(w, [Vector3(-0.1 * k, -0.25, 0) * g, Vector3(0.12 * k, 0.7, q * 0.4) * g, Vector3(0.62 * k, 2.1, q) * g, Vector3(0.5 * k, 3.4, q * 0.5) * g, Vector3(-0.28 * k, 4.7, -q) * g, Vector3(-0.42 * k, 5.7, -q * 0.7) * g, Vector3(0.02, 6.8, 0) * g, Vector3(0.1, 7.9, 0) * g],
		[0.62 * g, 0.4 * g, 0.31 * g, 0.29 * g, 0.27 * g, 0.24 * g, 0.16 * g, 0.09 * g], 9)
	for e: Array in [[Vector3(-0.42 * k, 5.6, -q * 0.7), Vector3(0.7, 6.1, 0.5), Vector3(1.0, 7.0, 0.1), Vector3(1.8, 7.9, 0.45)], [Vector3(-0.36 * k, 5.2, -q * 0.8), Vector3(-1.05, 5.9, -0.1), Vector3(-1.05, 6.9, -0.6), Vector3(-1.7, 8.1, -0.5)], [Vector3(-0.2 * k, 6.2, 0), Vector3(-0.1, 6.7, 0.75), Vector3(0.35, 7.2, 1.0), Vector3(0.1, 8.0, 1.5)]]:
		_rindenstamm(w, e.map(func(v: Vector3) -> Vector3: return v * g), [0.15 * g, 0.12 * g, 0.1 * g, 0.05 * g], 6)
	for e: Array in [[Vector3(0.6 * k, 2.6, q * 0.8), Vector3(0.75 * k, 0.35, 0.3)], [Vector3(-0.15 * k, 4.4, -q * 0.8), Vector3(-0.8 * k, 0.3, -0.35)]]:  # abgebrochene Äste
		var v: Vector3 = e[0] * g
		var d: Vector3 = (e[1] as Vector3) * g * w.z(0.7, 1.1)
		_rindenstamm(w, [v, v + d * 0.55, v + d + Vector3(0, 0.12, 0) * g], [0.11 * g, 0.085 * g, 0.06 * g], 5)
	w.wuerfel.state = stand
	for e: Array in [[Vector3(0, 8.8, 0), Vector3(2.7, 0.85, 2.6), 130], [Vector3(1.9, 8.1, 0.5), Vector3(1.5, 0.6, 1.4), 54], [Vector3(-1.8, 8.3, -0.5), Vector3(1.6, 0.6, 1.5), 54]]:
		w.krone("blatt", e[0] * g, e[1] * g, e[2], 0.85 * g, Color("2f6b48"), Color("8fb84a"), 0.5)
	w.lage = a


## Stamm oder Ast entlang einer weichen Kurve: leicht knollig, in ruhigen Farbflächen, dazu wenige flache Rindenplatten
func _rindenstamm(w: Form, punkte: Array, radien: Array, n: int) -> void:
	var grund := Color("8a5b45")
	var bahn := range(n).map(func(_k: int) -> Color: return grund.darkened(w.z(0.0, 0.14)))  # breite Bahnen den Stamm hinauf
	var fern_ := _abstand(w.lage * (punkte[0] as Vector3)) > 2.5
	var ringe := []
	var je := 3 if n > 6 else 2
	for i in (punkte.size() - 1) * je + 1:
		var s := mini(i / je, punkte.size() - 2)
		var u := float(i - s * je) / je
		var p0: Vector3 = punkte[maxi(s - 1, 0)]
		var p3: Vector3 = punkte[mini(s + 2, punkte.size() - 1)]
		var o := (punkte[s] as Vector3).cubic_interpolate(punkte[s + 1], p0, p3, u)
		var vor := (punkte[s] as Vector3).cubic_interpolate(punkte[s + 1], p0, p3, minf(u + 0.05, 1.0)) - (punkte[s] as Vector3).cubic_interpolate(punkte[s + 1], p0, p3, maxf(u - 0.05, 0.0))
		vor = vor.normalized()
		var x := vor.cross(Vector3(0.12, 0.08, 1.0)).normalized()
		var y := vor.cross(x)
		var r := lerpf(radien[s], radien[s + 1], u) * w.z(0.9, 1.13)
		var ring := []
		for k in n:
			var wi := TAU * (k + 0.35 * sin(i * 0.7) + w.z(-0.16, 0.16)) / n
			var d := x * cos(wi) + y * sin(wi)
			var wurzel := 1.0 + (0.3 * maxf(0.0, sin(wi * 4.0)) if n > 6 and i < 3 else 0.0) * (1.0 - i / 3.0)
			ring.append([o + d * r * wurzel * w.z(0.9, 1.1), d])
		ringe.append(ring)
	for i in ringe.size() - 1:
		for k in n:
			var l := (k + 1) % n
			var e := [ringe[i][k], ringe[i][l], ringe[i + 1][l], ringe[i + 1][k]]
			var tief: Color = bahn[k]
			w.tri("matt", e[0][0], e[1][0], e[2][0], e[0][1], e[1][1], e[2][1], tief, tief, tief)
			w.tri("matt", e[0][0], e[2][0], e[3][0], e[0][1], e[2][1], e[3][1], tief, tief, tief)
	# Schuppen: längliche, ungleich lange Platten, Reihe für Reihe versetzt, an den Enden schmaler
	var ort := func(h: float, k: float) -> Array:
		h = clampf(h, 0.0, ringe.size() - 1.001)
		var i := int(h)
		var l := floori(k)
		var e := [ringe[i][posmod(l, n)], ringe[i][posmod(l + 1, n)], ringe[i + 1][posmod(l, n)], ringe[i + 1][posmod(l + 1, n)]]
		var r := []
		for m in 2:
			r.append((e[0][m] as Vector3).lerp(e[1][m], k - l).lerp((e[2][m] as Vector3).lerp(e[3][m], k - l), h - i))
		return r
	for k in n:
		var h := w.z(0.0, 4.0)
		while h < ringe.size() - 1.2:
			var lang := w.z(1.3, 2.6)
			var c := (bahn[k] as Color).lightened(w.z(0.04, 0.12))
			var dick: float = radien[0] * w.z(0.04, 0.07)
			var form := [[0.0, w.z(0.3, 0.5)], [0.0, w.z(0.55, 0.75)], [w.z(0.2, 0.4), w.z(0.95, 1.12)], [w.z(0.65, 0.8), w.z(0.9, 1.08)], [1.0, w.z(0.5, 0.7)], [1.0, w.z(0.28, 0.45)], [w.z(0.6, 0.8), w.z(-0.1, 0.06)], [w.z(0.2, 0.4), w.z(-0.12, 0.05)]]
			var mitte: Array = ort.call(h + lang * 0.5, k + 0.5)
			var hoch: Vector3 = mitte[0] + mitte[1] * dick * 1.25
			var rand := form.map(func(q: Array) -> Array:
				var v: Array = ort.call(h + lang * q[0], k + q[1])
				return [v[0] - v[1] * dick * 0.3, (v[0] as Vector3).lerp(mitte[0], 0.13) + v[1] * dick, v[1]])
			for i in rand.size():
				var a: Array = rand[i]
				var b: Array = rand[(i + 1) % rand.size()]
				w.tri("matt", hoch, a[1], b[1], mitte[1], a[2], b[2], c, c, c)
				if fern_:
					continue  # die Kanten der Schuppen sieht man von dort nicht mehr
				var aus: Vector3 = (((a[0] + b[0]) * 0.5 - mitte[0]).normalized() + mitte[1] * 0.8).normalized()
				w.platt("matt", PackedVector3Array([a[0], b[0], b[1], a[1]]), aus, c.darkened(0.12))
			h += lang + w.z(2.5, 6.5)


## Mast für die Leinen: ein roher, nicht ganz gerader Stamm
func _mast(o: Vector3, h: float) -> void:
	var stand := f.wuerfel.state
	f.wuerfel.seed = hash(o)
	_rindenstamm(f, [o - Vector3(0, 0.1, 0), o + Vector3(f.z(-0.09, 0.09), h * 0.3, f.z(-0.12, 0.12)), o + Vector3(f.z(-0.09, 0.09), h * 0.65, f.z(-0.12, 0.12)), o + Vector3(0, h, 0)], [0.15, 0.125, 0.115, 0.085], 6)
	f.wuerfel.state = stand
