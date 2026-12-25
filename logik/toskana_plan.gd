extends RefCounted
## Grundriss der Toskana-Häuser. Daraus entstehen die Kästen in daten/karten.json (werkzeuge/toskana_kaesten.gd)
## und das Bild (grafik/orte/toskana.gd). So passen Treffer und Optik immer zusammen.
## Alle Maße gelten im Haus: Mitte = 0, vorn = +x, die Remise liegt bei +z.

## [Mitte x, Mitte z, Winkel in Grad]
const HAEUSER := [[-15.2, -5.1, -19.0], [16.7, 0.3, -164.0]]
const DICK := 0.25

## Wände: [läuft entlang (0 = x, 2 = z), Mitte quer, von, bis, unten, oben, außen (1 oder -1, 0 = Innenwand), Öffnungen]
## Öffnung: [Mitte, Breite, unten, oben, Höhe des Bogens, Art]
const WAENDE := [
	[2, 5.875, -3.75, 3.75, 0.0, 2.7, 1, [[-2.42, 0.95, 0.9, 2.2, 0.0, "fenster"], [-0.98, 0.95, 0.9, 2.2, 0.0, "fenster"], [1.7, 1.6, 0.0, 2.36, 0.66, "tor"]]],
	[2, -5.875, -3.75, 3.75, 0.0, 2.7, -1, [[-1.4, 1.6, 0.0, 2.36, 0.66, "tor"]]],
	[0, -3.875, -6.0, 6.0, 0.0, 2.7, -1, [[-0.72, 0.95, 0.9, 2.2, 0.0, "fenster"], [0.72, 0.95, 0.9, 2.2, 0.0, "fenster"], [-3.6, 0.9, 0.95, 2.1, 0.0, "blind"], [3.9, 0.9, 0.95, 2.1, 0.0, "blind"]]],
	[0, 3.875, -6.0, 6.0, 0.0, 2.7, 1, [[3.8, 1.6, 0.0, 2.3, 0.6, "tor"]]],
	[2, -0.475, -3.75, 1.85, 0.0, 2.7, 0, [[-0.6, 2.0, 0.0, 2.45, 0.6, "durchgang"]]],
	[2, 5.875, -3.75, 3.75, 2.9, 5.9, 1, [[-2.45, 1.15, 3.45, 5.76, 0.4, "fenster"], [-1.05, 1.15, 3.45, 5.76, 0.4, "fenster"], [1.05, 1.15, 3.45, 5.76, 0.4, "fenster"], [2.45, 1.15, 3.45, 5.76, 0.4, "fenster"]]],
	[2, -5.875, -3.75, 3.75, 2.9, 5.9, -1, [[-1.8, 1.6, 2.9, 5.16, 0.6, "tor"], [2.2, 0.9, 3.8, 4.95, 0.0, "blind"]]],
	[0, -3.875, -6.0, 6.0, 2.9, 5.9, -1, [[-0.72, 1.15, 3.45, 5.76, 0.4, "fenster"], [0.72, 1.15, 3.45, 5.76, 0.4, "fenster"], [-3.6, 0.9, 3.8, 5.0, 0.0, "blind"], [3.9, 0.9, 3.8, 5.0, 0.0, "blind"]]],
	[0, 3.875, -6.0, 6.0, 2.9, 5.9, 1, []],
	[2, 1.725, -3.75, 0.5, 2.9, 5.9, 0, [[-1.0, 1.6, 2.9, 5.2, 0.6, "durchgang"]]],
	[2, -2.475, 4.0, 9.2, 0.0, 2.6, -1, [[6.2, 1.6, 0.0, 2.3, 0.6, "tor"]]],
	[0, 9.075, -2.35, 5.4, 0.0, 2.6, 1, [[-0.4, 0.9, 0.95, 2.0, 0.0, "blind"], [3.2, 0.9, 0.95, 2.0, 0.0, "blind"]]],
	[2, 5.275, 4.0, 8.95, 0.0, 2.6, 1, [[5.55, 1.65, 0.0, 2.3, 0.6, "tor"], [7.6, 1.65, 0.0, 2.3, 0.6, "tor"]]],
]
## Aus den Fenstern oben kommt man mit einem Sprung hinaus, über jedes Geländer auch (tests/test_toskana.gd).
## Alles aus einem Stück: [Art, x0, x1, y0, y1, z0, z1]
const TEILE := [
	# Decke mit Öffnung über der ganzen Innentreppe: aufrecht und springend stößt niemand an, auch nicht seitlich
	["boden", -6.0, 6.0, 2.7, 2.9, -4.0, 1.85], ["boden", -6.0, -2.45, 2.7, 2.9, 1.85, 4.0],
	["boden", 2.4, 6.0, 2.7, 2.9, 1.85, 4.0], ["boden", -2.45, 2.4, 2.7, 2.9, 3.75, 4.0],
	["balkon", -2.45, 2.4, 2.9, 3.8, 1.7, 1.85], ["balkon", 2.4, 2.55, 2.9, 3.8, 1.7, 3.75],
	# Schwellen: schließen den Spalt zwischen der obersten Stufe und dem Boden darüber
	["schwelle", -2.57, -2.45, 2.57, 2.7, 2.35, 3.75], ["schwelle", -8.4, -6.75, 2.57, 2.7, 1.08, 1.2],
	["balkon", -8.4, -6.0, 2.7, 2.9, -4.0, 1.2], ["balkon", -8.4, -8.25, 2.9, 3.8, -4.0, 1.2],
	["balkon", -8.25, -6.0, 2.9, 3.8, -4.0, -3.85], ["balkon", -6.75, -6.0, 2.9, 3.8, 1.05, 1.2],
]
## Walmdach des Hauses und Pultdach der Remise
const DACH := {"x": 6.6, "z": 4.6, "y": 5.9, "hoch": 2.3, "stufen": 7}
const PULT := {"x0": -2.95, "x1": 5.75, "z0": 4.0, "z1": 9.6, "y": 2.6, "hoch": 1.4, "stufen": 7}

## Lagerhaus und Steingang im Hof: [Mitte x, Mitte z, Winkel in Grad]
const LAGER := [-2.3, 5.0, -74.291, 4.2, 1.25]
const GANG := [1.6, -3.4, -72.474]
## Kleine Häuschen in den Gärten: [Mitte x, Mitte z, Winkel, halbe Breite, halbe Tiefe]
const HAEUSCHEN := [[-23.9, -13.9, -18.0, 1.2, 1.0], [-33.0, -5.4, 27.0, 1.1, 1.7], [-26.5, 1.5, -14.0, 1.3, 1.3], [22.6, -13.6, 12.0, 1.2, 1.2]]
const TROCKENMAUER := [33.0, -4.6, 14.0, 0.6, 2.3]
## Bäume auf der Karte: [x, z, Größe]. Nur der Stamm hält auf.
const BAEUME := [[-6.0, -10.0, 0.85], [3.4, -9.9, 0.85], [-7.6, 6.9, 0.85], [-33.4, 1.4, 0.85], [-27.0, -11.5, 0.9], [28.8, -6.2, 0.85], [33.4, 1.2, 0.8]]


## Unterkante des Bogens an der Stelle x, gemessen von der Mitte der Öffnung
static func bogen(l: Array, x: float) -> float:
	var hb: float = l[1] * 0.5
	return l[3] - l[4] + l[4] * sqrt(maxf(0.0, 1.0 - x * x / (hb * hb)))


## Alle Kästen: [x0, x1, y0, y1, z0, z1, Art, Winkel in Grad] in Weltmaßen
static func kaesten() -> Array:
	var r := []
	for h: Array in HAEUSER:
		var setze := func(art: String, a: Vector3, b: Vector3) -> void: r.append(_welt(h, art, a, b))
		for w: Array in WAENDE:
			var quer := func(u0: float, u1: float, y0: float, y1: float) -> void:
				if u1 - u0 < 0.01 or y1 - y0 < 0.01:
					return
				var q: float = w[1]
				var d := DICK * 0.5
				setze.call("haus", Vector3(u0, y0, q - d) if w[0] == 0 else Vector3(q - d, y0, u0), Vector3(u1, y1, q + d) if w[0] == 0 else Vector3(q + d, y1, u1))
			var u: float = w[2]
			for l: Array in w[7]:
				if l[5] == "blind":
					continue
				var hb: float = l[1] * 0.5
				quer.call(u, l[0] - hb, w[4], w[5])
				u = l[0] + hb
				quer.call(l[0] - hb, u, w[4], l[2])
				quer.call(l[0] - hb, u, l[3], w[5])
				if l[4] > 0.0:  # Zwickel neben dem Bogen, über Kopfhöhe
					for s: float in [-1.0, 1.0]:
						for t: Array in [[0.84, 1.0], [0.52, 0.84]]:
							var y := maxf(bogen(l, hb * (t[0] + t[1]) * 0.5), l[2] + 1.88)
							var p: float = l[0] + s * hb * t[0]
							var q: float = l[0] + s * hb * t[1]
							quer.call(minf(p, q), maxf(p, q), y, l[3])
			quer.call(u, w[3], w[4], w[5])
		for t: Array in TEILE:
			setze.call(t[0], Vector3(t[1], t[3], t[5]), Vector3(t[2], t[4], t[6]))
		for i in 9:  # Treppe innen und Treppe zum Balkon
			setze.call("aussentreppe", Vector3(1.15 - i * 0.45, 0, 2.35), Vector3(1.6 - i * 0.45, 0.29 * (i + 1), 3.75))
			setze.call("aussentreppe", Vector3(-8.4, 0, 1.2 + i * 0.45), Vector3(-6.75, 0.29 * (9 - i), 1.65 + i * 0.45))
		_walm(r, h, DACH["x"], DACH["z"], DACH["y"], DACH["hoch"], DACH["stufen"])
		for i in int(PULT["stufen"]):
			var n := float(PULT["stufen"])
			setze.call("dachplatte", Vector3(PULT["x0"], PULT["y"], lerpf(PULT["z1"], PULT["z0"], (i + 1) / n)),
				Vector3(PULT["x1"], PULT["y"] + 0.1 + PULT["hoch"] * (i + 0.5) / n, lerpf(PULT["z1"], PULT["z0"], i / n)))
	r.append(_welt(LAGER, "lager", Vector3(-LAGER[3], 0, -LAGER[4]), Vector3(LAGER[3], 2.25, LAGER[4])))
	_walm(r, LAGER, LAGER[3] + 0.35, LAGER[4] + 0.35, 2.25, 0.95, 3)
	for q: Array in [[-4.2, 4.2, 0.0, 0.4, -1.4, 1.4], [-4.2, 4.2, 0.4, 2.9, -1.4, -1.06], [-4.2, 4.2, 0.4, 2.9, 1.06, 1.4], [3.86, 4.2, 0.4, 2.9, -1.06, 1.06], [-4.3, 4.3, 2.9, 3.3, -1.5, 1.5]]:
		r.append(_welt(GANG, "gang", Vector3(q[0], q[2], q[4]), Vector3(q[1], q[3], q[5])))
	r.append(_welt(GANG, "ofen", Vector3(4.5, 0, -1.15), Vector3(6.7, 1.9, 1.15)))
	for q: Array in [[4.6, 6.6, 1.9, 2.3, 1.0], [5.0, 6.2, 2.3, 2.62, 0.6], [4.55, 5.0, 2.3, 3.62, 0.225]]:  # Kuppel in Stufen, Schornstein
		r.append(_welt(GANG, "ofen", Vector3(q[0], q[2], -q[4]), Vector3(q[1], q[3], q[4])))
	for q: Array in HAEUSCHEN:
		r.append(_welt(q, "haeuschen", Vector3(-q[3], 0, -q[4]), Vector3(q[3], 1.9, q[4])))
		r.append(_welt(q, "haeuschen", Vector3(-q[3] - 0.2, 1.9, -q[4] - 0.2), Vector3(q[3] + 0.2, 2.35, q[4] + 0.2)))
	var m := TROCKENMAUER
	r.append(_welt(m, "trockenmauer", Vector3(-m[3], 0, -m[4]), Vector3(m[3], 1.5, m[4])))
	for q: Array in BAEUME:
		var d: float = 0.2 * q[2]
		r.append([q[0] - d, q[0] + d, 0.0, 4.2 * q[2], q[1] - d, q[1] + d, "baum"])
	return r


## Dachstufen unter einem Walmdach, jede so hoch wie die Schräge in ihrer Mitte
static func _walm(r: Array, h: Array, hx: float, hz: float, y: float, hoch: float, stufen: int) -> void:
	for i in stufen:
		var v0 := float(i) / stufen
		var vm := (i + 0.5) / stufen
		var kurz := minf(hx, hz)
		r.append(_welt(h, "dachplatte", Vector3(-hx + kurz * v0, y, -hz + kurz * v0), Vector3(hx - kurz * v0, y + 0.06 + hoch * vm, hz - kurz * v0)))


static func _welt(h: Array, art: String, a: Vector3, b: Vector3) -> Array:
	var w := deg_to_rad(h[2])
	var m := (a + b) * 0.5
	var g := (b - a) * 0.5
	var x: float = h[0] + m.x * cos(w) + m.z * sin(w)
	var z: float = h[1] - m.x * sin(w) + m.z * cos(w)
	return [x - g.x, x + g.x, a.y, b.y, z - g.z, z + g.z, art, h[2]]
