class_name Steinwort
extends Button
## Wort aus Mosaiksteinen: Überschrift, Knopf oder Schild. Auf dem lebenden Bild steht es frei, sonst auf einer Tafel. Beim Drüberfahren werden die Steine terrakotta.
## Ein Knopf bleibt es auch ohne Tafel, damit Maus, Tasten und Tests ihn wie jeden anderen finden.

enum Art { FREI, TAFEL, KASTEN, FLACH, PRUNK }  # Tafel reicht bis an den linken Bildrand, Kasten und flacher Kasten haben rundherum einen Rand, Prunk dazu innen einen in Terrakotta wie der Schriftzug

const RAND := 8  # Steine zwischen linkem Bildrand und Schrift

var _art: Art
var _sorte: String
var _hoch := 0.0  # mindestens so hoch ist die Zeile


func _init(wort := "", art := Art.FREI, sorte := "klein", hoch := 0.0) -> void:
	_art = art
	_sorte = sorte
	_hoch = hoch
	clip_text = true  # das Wort zeichnet _draw(), der Knopf soll danach nicht messen
	add_theme_font_size_override("font_size", 1)
	for z: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		add_theme_color_override(z, Color.TRANSPARENT)
	for z: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(z, StyleBoxEmpty.new())
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Mosaik.fein(self)
	setze(wort)
	resized.connect(queue_redraw)


func setze(wort: String) -> void:
	text = wort
	var b := Mosaik.breite(wort, _sorte) * Mosaik.STEIN
	var h := Mosaik.hoehe(_sorte) * Mosaik.STEIN
	match _art:
		Art.TAFEL:
			custom_minimum_size = Vector2(b + 6.0 * Mosaik.STEIN, 13.0 * Mosaik.STEIN)
		Art.KASTEN, Art.FLACH, Art.PRUNK:
			custom_minimum_size = Vector2(_steine(), 21 if _sorte == "gross" else 11 if _art == Art.FLACH else 13) * Mosaik.STEIN
		_:
			custom_minimum_size = Vector2(b, maxf(h, _hoch))
	queue_redraw()


## Überschrift: liegt nur da und reicht über die ganze Seite
func schild() -> Steinwort:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	return self


func _steine() -> int:
	return Mosaik.breite(text, _sorte) + (11 if _sorte == "gross" else 10)


## Die Tafel reicht über den Knopf hinaus bis an den Bildrand, auch dort soll ein Klick treffen
func _has_point(p: Vector2) -> bool:
	return Rect2(Vector2(-RAND * Mosaik.STEIN if _art == Art.TAFEL else 0.0, 0), size + Vector2(RAND * Mosaik.STEIN if _art == Art.TAFEL else 0.0, 0)).has_point(p)


func _draw() -> void:
	var farbe := Mosaik.GEWAEHLT if mouse_filter != Control.MOUSE_FILTER_IGNORE and (is_hovered() or has_focus(true)) and not disabled else Color.WHITE
	match _art:
		Art.FREI:
			Mosaik.frei(self, Vector2(0, (size.y - Mosaik.hoehe(_sorte) * Mosaik.STEIN) / 2.0), text, _sorte, farbe)
		Art.TAFEL:
			var n := roundi(size.x / Mosaik.STEIN) + RAND
			Mosaik.tafel(self, Vector2(-RAND * Mosaik.STEIN, 0), n, text, _sorte, RAND, farbe)
		_:
			var g := Mosaik.tafel(self, Vector2.ZERO, _steine(), text, _sorte, 5, farbe, true, _art == Art.FLACH)
			if _art == Art.PRUNK:
				Mosaik.rahmen(self, Rect2(Vector2.ZERO, g).grow(-Mosaik.STEIN), Mosaik.WEISS, false, Mosaik.GEWAEHLT)
