class_name Kerben
extends Control
## In Stein gehauene Schrift. Was unter „gruppe“ liegt, haut der Meißel (schrift.gdshader) in die Platte.
## Das kostet viel, deshalb entsteht das Bild in einer eigenen Leinwand und nur dann neu, wenn sich darauf etwas ändert.
## Die Knöpfe selbst bleiben im Baum, wo sie sind: Maus, Tasten und Eingabefelder merken davon nichts.

const STEIN: Texture2D = preload("res://oberflaeche/stein.webp")

var gruppe := CanvasGroup.new()
var _leinwand := SubViewport.new()
var _meissel := ShaderMaterial.new()
var _teil := Rect2()  # so viel der Platte wird gerechnet, in eigenen Einheiten
var _gerechnet := Rect2()  # dasselbe auf ganze Bildpunkte erweitert
var _stein_ab := Vector2.ZERO
var _bild := Vector2(1280, 720)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # Punkt für Punkt
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = m
	_leinwand.transparent_bg = true
	_leinwand.disable_3d = true
	_leinwand.gui_disable_input = true
	_leinwand.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_leinwand)
	_meissel.shader = preload("res://oberflaeche/schrift.gdshader")
	_meissel.set_shader_parameter("stein", STEIN)
	gruppe.material = _meissel
	gruppe.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Gezeichnet wird die Gruppe auf der Leinwand statt hier
	gruppe.tree_entered.connect(func() -> void:
		RenderingServer.canvas_item_set_parent(gruppe.get_canvas_item(), _leinwand.world_2d.canvas))
	_achte_auf(gruppe)
	add_child(gruppe)


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_passe)


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_passe)


## teil: wo Schrift liegen kann. ab: wo auf dem Bildschirm der Stein beginnt, bild: wie in Stele.platte()
func lege_an(teil: Rect2, ab: Vector2, bild: Vector2) -> void:
	_teil = teil
	_stein_ab = ab
	_bild = bild
	_passe()


func licht(farbe: Color) -> void:
	_meissel.set_shader_parameter("licht_farbe", Vector3(farbe.r, farbe.g, farbe.b))
	haue()


## Einmal neu rechnen, noch in diesem Bild
func haue() -> void:
	_leinwand.render_target_update_mode = SubViewport.UPDATE_ONCE


func _passe() -> void:
	if not is_inside_tree() or not _teil.has_area():
		return
	var zu_punkten := get_viewport().get_stretch_transform() * get_global_transform_with_canvas()
	var p := zu_punkten * _teil
	var von := p.position.floor()
	var gross := Vector2i((p.end - von).ceil())
	_leinwand.size = gross
	_leinwand.canvas_transform = Transform2D(0.0, -von) * zu_punkten
	var je := get_viewport().get_stretch_transform().get_scale()
	_meissel.set_shader_parameter("ecke", von / je)
	_meissel.set_shader_parameter("flaeche", Vector2(gross) / je)
	var stein_je := Vector2.ONE * Stele.ausschnitt(_bild) / STEIN.get_size()
	_meissel.set_shader_parameter("stein_je", stein_je)
	_meissel.set_shader_parameter("stein_ab", -_stein_ab * stein_je)
	_gerechnet = zu_punkten.affine_inverse() * Rect2(von, gross)
	queue_redraw()
	haue()


func _draw() -> void:
	if _gerechnet.has_area():
		draw_texture_rect(_leinwand.get_texture(), _gerechnet, false)


## Alles, was sich darauf neu zeichnet, bewegt, kommt oder geht, macht das Bild alt.
## Auch die Kinder einer fertig gefüllten Seite betreten den Baum einzeln und kommen so hier vorbei.
func _achte_auf(n: Node) -> void:
	if n.child_entered_tree.is_connected(_achte_auf):
		return
	n.child_entered_tree.connect(_achte_auf)
	n.tree_exited.connect(haue)
	if n is CanvasItem:
		n.draw.connect(haue)
		n.hidden.connect(haue)
	if n is Control:
		n.item_rect_changed.connect(haue)
