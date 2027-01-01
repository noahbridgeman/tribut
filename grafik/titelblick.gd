class_name Titelblick
## Was hinter dem Hauptmenü zu sehen ist: ein fester Blick auf eine von wenigen schönen Karten. Die Kamera steht,
## schwebt dabei aber ein wenig, damit das Bild lebt. Links liegt die Marmorplatte, das Schöne liegt also rechts der Mitte.

const DAUER := 75.0  # Sekunden, danach wechselt die Karte, sobald die Maus ruht
## Karte: [Ort, Ziel, Sichtfeld senkrecht, so weit dreht die Kamera für die Platte nach links (Grad), Schweben in Metern]
const BLICKE := {
	"kolosseum": [Vector3(-20, 5.5, 8), Vector3(3, 6.5, -3), 62.0, 12.0, 0.22],
	"segelschiff": [Vector3(46, 21, 50), Vector3(0, 14, 0), 54.0, 10.0, 0.9],
	"toskana": [Vector3(3.5, 3.6, 11.5), Vector3(4.2, 2.7, -8), 56.0, 9.0, 0.14],
}


## Eine zufällige Karte, aber nicht die, die gerade zu sehen war
static func waehle(nicht := "") -> String:
	return BLICKE.keys().filter(func(id: String) -> bool: return id != nicht).pick_random()


## Langsames Schweben ohne spürbare Wiederholung, beide Werte zwischen -1 und 1
static func schweben(t: float) -> Vector2:
	return Vector2(sin(t * 0.23) * 0.7 + sin(t * 0.097 + 1.3) * 0.3, sin(t * 0.17 + 0.6) * 0.6 + sin(t * 0.071) * 0.4)


static func stelle(c: Camera3D, id: String, t: float) -> void:
	if not BLICKE.has(id):
		Flug.stelle(c, id, t, 0.24)
		return
	var b: Array = BLICKE[id]
	var s := schweben(t) * float(b[4])
	c.position = b[0]
	c.look_at(b[1])
	c.position += c.basis.x * s.x + c.basis.y * s.y * 0.6
	c.look_at(b[1])  # das Ziel bleibt an seinem Platz, der Vordergrund wandert
	c.rotate_y(deg_to_rad(b[3]))
	c.fov = b[2]
