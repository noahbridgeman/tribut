class_name Schaerfe
extends Node
## Auflösung und Bildrate aus den Einstellungen. Die Spielwelt wird in der gewählten Größe gerechnet und dann auf das
## Fenster hochgerechnet. Schrift, Menüs und Anzeigen stehen immer in voller Schärfe darüber. Von selbst ändert sich nichts.

## Zeilen der Spielwelt, 0 = so viele, wie das Fenster hat
const WAHL := {0: "Voll", 1440: "WQHD", 1080: "Full HD", 720: "HD"}
const STANDARD := 1080
const LAYOUT := Vector2i(1280, 720)  # dafür sind Menüs und Anzeige gezeichnet

var _zeilen := STANDARD
var _fest60 := false


func _ready() -> void:
	neu()


func stelle(zeilen: int, fest60: bool) -> void:
	_zeilen = zeilen
	_fest60 = fest60
	neu()


## So groß wird die Spielwelt gerade gerechnet
func groesse() -> Vector2i:
	if not is_inside_tree():  # ohne Bild
		return Vector2i.ZERO
	var g := Vector2(get_window().size) * _teil()
	return Vector2i(g.round())


## Anteil der Fensterhöhe. Kleine Fenster werden nie größer gerechnet, als sie sind.
func _teil() -> float:
	var hoch := get_window().size.y
	return float(_zeilen) / hoch if _zeilen > 0 and _zeilen < hoch else 1.0


## Auch nach neuer Fenstergröße
func neu() -> void:
	# Ein Bildschirm mit 60 Hz gibt den Takt schon vor. Eine zweite Grenze daneben lässt Bilder verrutschen.
	var hz := DisplayServer.screen_get_refresh_rate()
	Engine.max_fps = 60 if _fest60 and not (hz > 0.0 and hz < 62.0) else 0
	if is_inside_tree():
		Guete.verkleinere(get_viewport(), _teil())
