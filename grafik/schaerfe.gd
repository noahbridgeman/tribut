class_name Schaerfe
extends Node
## Auflösung und Bildrate aus den Einstellungen. Das ganze Bild samt Schrift und Menüs wird in der gewählten Größe
## gerechnet und dann auf das Fenster gestreckt. Von selbst ändert sich nichts.

## Zeilen des ganzen Bildes, 0 = so viele, wie das Fenster hat
const WAHL := {0: "Voll", 1440: "WQHD", 1080: "Full HD", 720: "HD"}
const STANDARD := 1080
const LAYOUT := Vector2i(1280, 720)  # dafür sind Menüs und Anzeige gezeichnet

var _zeilen := STANDARD


func _ready() -> void:
	neu()


func stelle(zeilen: int, fest60: bool) -> void:
	_zeilen = zeilen
	Engine.max_fps = 60 if fest60 else 0
	neu()


## So groß wird gerade gerechnet
func groesse() -> Vector2i:
	if not is_inside_tree():  # ohne Bild
		return Vector2i.ZERO
	var w := get_window()
	return w.content_scale_size if w.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT else w.size


## Auch nach neuer Fenstergröße. Kleine Fenster werden nie größer gerechnet, als sie sind.
func neu() -> void:
	if not is_inside_tree():
		return
	var w := get_window()
	var art := Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var rand := Window.CONTENT_SCALE_ASPECT_EXPAND
	var gross := LAYOUT
	if _zeilen > 0 and _zeilen < w.size.y:
		art = Window.CONTENT_SCALE_MODE_VIEWPORT
		rand = Window.CONTENT_SCALE_ASPECT_IGNORE
		gross = Vector2i(roundi(float(w.size.x) * _zeilen / w.size.y), _zeilen)
	if w.content_scale_mode != art:
		w.content_scale_mode = art
	if w.content_scale_aspect != rand:
		w.content_scale_aspect = rand
	if w.content_scale_size != gross:
		w.content_scale_size = gross
