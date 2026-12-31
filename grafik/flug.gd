class_name Flug
## Ruhige Kamerafahrt über eine Karte, wie von einer Drohne: am Ende eines Duells und als Bild in der Kartenauswahl.
## Die Kamera schwenkt um ihr Ziel hin und her und kommt dabei etwas näher und tiefer. Das ergibt eine geschlossene
## Schleife ohne Halt und ohne Sprung. tests/test_flug.gd prüft, dass sie nirgends anstößt.

const RUNDE := 64.0  # Sekunden für eine Schleife
## Karte: [Ort, Ziel, Sichtfeld senkrecht, Schwenk in Grad, Anteil näher und ferner, Meter auf und ab]
const BAHN := {
	"rom": [Vector3(1, 6.4, 6.6), Vector3(-2, 5.4, -10), 64.0, 26.0, 0.08, 1.0],
	"kolosseum": [Vector3(-21, 8, 8.5), Vector3(4, 6.5, -3), 64.0, 24.0, 0.08, 1.2],
	"toskana": [Vector3(6, 13, 20), Vector3(-18, 2, -5), 50.0, 20.0, 0.1, 1.5],
	"weingut": [Vector3(-20, 15, 22), Vector3(9, 1, -2), 50.0, 20.0, 0.08, 1.5],
	"segelschiff": [Vector3(42, 21, 50), Vector3(0, 12, 0), 52.0, 24.0, 0.08, 2.0],
	"neapolis": [Vector3(40, 15, 24), Vector3(0, 1, 0), 52.0, 24.0, 0.08, 2.0],
	"steinbruch": [Vector3(-14.8, 7.5, 4.4), Vector3(5, 1.5, -3), 62.0, 9.0, 0.05, 0.5],
	"werft": [Vector3(-29, 14.9, 19), Vector3(2, 2.9, -1), 52.0, 18.0, 0.08, 1.5],
	"pantheon": [Vector3(15, 5.2, 1.2), Vector3(-6, 3.4, -0.2), 66.0, 6.0, 0.05, 0.4],
	"thermen": [Vector3(-40, 20, 30), Vector3(2, 8, -5), 56.0, 18.0, 0.08, 2.0],
	"hafen": [Vector3(-12, 12, 15), Vector3(5, 2, -8), 56.0, 22.0, 0.08, 1.0],
	"zelle": [Vector3(5, 3.6, 5.2), Vector3(-9, 2.8, -2), 64.0, 7.0, 0.05, 0.25],
	"wald": [Vector3(9.14, 5.55, 5.46), Vector3(-3.66, 2.86, -1.74), 60.0, 10.9, 0.05, 0.3],
	"zug": [Vector3(17, 9, -4), Vector3(-3, 0.5, 0.5), 56.0, 9.0, 0.08, 0.8],
	"schiff": [Vector3(-26, 13, 24), Vector3(0, 4.5, 0), 46.0, 24.0, 0.08, 1.5],
	"bad": [Vector3(-15, 10, 15), Vector3(0, 1.8, -1), 52.0, 24.0, 0.08, 1.0],
	"markt": [Vector3(-8.5, 6.4, 11.5), Vector3(0, 4.4, -1), 60.0, 22.0, 0.08, 0.8],
	"hof": [Vector3(-14, 10, 15), Vector3(2, 1.2, -2), 54.0, 24.0, 0.08, 1.0],
}


static func von(id: String) -> Array:
	return BAHN.get(id, [Vector3(-24, 16, 22), Vector3.ZERO, 54.0, 20.0, 0.08, 1.0])


static func ort(id: String, t: float) -> Vector3:
	var b := von(id)
	var w := TAU * t / RUNDE
	var ab: Vector3 = (b[0] - b[1]).rotated(Vector3.UP, deg_to_rad(b[3]) * sin(w))
	var nah := 1.0 + float(b[4]) * cos(w)
	return b[1] + Vector3(ab.x * nah, ab.y + float(b[5]) * cos(w), ab.z * nah)


## rechts: so weit rückt das Ziel aus der Mitte, 1 = bis an den Bildrand. Links steht die Tafel.
static func stelle(c: Camera3D, id: String, t: float, rechts := 0.0) -> void:
	var b := von(id)
	c.position = ort(id, t)
	c.look_at(b[1])
	c.fov = b[2]
	if rechts:
		var g := c.get_viewport().get_visible_rect().size
		c.rotate_y(atan(tan(deg_to_rad(c.fov / 2.0)) * g.x / g.y * rechts))
