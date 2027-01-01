extends SceneTree
## Meißelt die großen Wörter der Downloadseite in Stein und rechnet die Bruchkante der Platte.
## Nur nötig, wenn sich ein Wort oder der Stein ändert. Braucht ein Bild, also nicht --headless:
## godot --path . -s werkzeuge/seite_schrift.gd -- seite

const PUNKTE := 3.0  # Bildpunkte je Einheit, reicht für scharfe Handys
const LUFT := 4.0
const STEIN: Texture2D = preload("res://werkzeuge/stein.webp")
const KANTE := 15.0  # so viel sieht man von der Seite der Platte
const ROT := Color("a01506")
const DUNKEL := Color("4a3c32")
## Datei: [Text, Größe, Farben]
const WOERTER := {
	"tribun": ["Tribun", 104, ["dunkel"]],
	"mac": ["FÜR MAC LADEN", 40, ["rot", "dunkel"]],
	"windows": ["FÜR WINDOWS LADEN", 40, ["rot", "dunkel"]],
	"mac_start": ["AUF DEM MAC STARTEN", 25, ["dunkel"]],
	"windows_start": ["UNTER WINDOWS STARTEN", 25, ["dunkel"]],
	"zusammen": ["ZUSAMMEN SPIELEN", 25, ["dunkel"]],
}


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	var ziel: String = OS.get_cmdline_user_args()[0]
	for datei: String in WOERTER:
		var w: Array = WOERTER[datei]
		for farbe: String in w[2]:
			var name_ := datei if w[2].size() == 1 else "%s_%s" % [datei, farbe]
			await _wort(ziel.path_join(name_ + ".webp"), w[0], w[1], ROT if farbe == "rot" else DUNKEL)
	await _kante(ziel.path_join("kante_rechts.webp"), 1500.0, false)
	await _kante(ziel.path_join("kante_oben.webp"), 900.0, true)
	quit()


func _leinwand(gross: Vector2, punkte: float) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i((gross * punkte).ceil())
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	v.canvas_transform = Transform2D(0.0, Vector2(punkte, punkte), 0.0, Vector2.ZERO)
	return v


func _wort(datei: String, text: String, groesse: int, farbe: Color) -> void:
	var schrift: Font = load("res://werkzeuge/cinzel_800.ttf")
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", schrift)
	l.add_theme_font_size_override("font_size", roundi(groesse * PUNKTE))
	l.add_theme_color_override("font_color", farbe)
	l.scale = Vector2.ONE / PUNKTE
	l.position = Vector2(LUFT, LUFT)
	var gross := schrift.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(groesse * PUNKTE)) / PUNKTE + Vector2(LUFT, LUFT) * 2.0
	var v := _leinwand(gross, PUNKTE)
	var g := CanvasGroup.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://werkzeuge/seite_schrift.gdshader")
	m.set_shader_parameter("stein", STEIN)
	m.set_shader_parameter("flaeche", Vector2(v.size) / PUNKTE)
	m.set_shader_parameter("stein_ab", Vector2(0.1, 0.25))
	g.material = m
	g.add_child(l)
	v.add_child(g)
	await _warte()
	var b := v.get_texture().get_image()
	_entrechne(b)
	b = b.get_region(b.get_used_rect())  # ohne Rand, dann sitzt das Wort auf der Seite genau an der Kante
	b.save_webp(datei, true, 0.86)
	print("%-28s %s" % [datei.get_file(), b.get_size()])
	v.queue_free()


## Gebrochene Kante der Platte, ohne Naht aneinanderzusetzen. Links von der Bruchlinie (oder darunter) bleibt das Bild leer.
func _kante(datei: String, lang: float, oben: bool) -> void:
	var tief_ := 16.0  # so weit reichen die Ausbrüche in die Platte
	var quer := tief_ + KANTE * (0.7 if oben else 1.0)
	var v := _leinwand(Vector2(lang, quer) if oben else Vector2(quer, lang), 2.0)
	var c := Control.new()
	v.add_child(c)
	c.draw.connect(func() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 4
		var bruch: Array[Vector2] = []  # x: wie weit die Platte reicht, y: entlang der Kante
		var y := 0.0
		var fehlt := 0.0
		var tief := 0.0
		while y < lang - 4.0:
			if fehlt <= 0.0 and r.randf() < 0.09 and y < lang - 80.0:
				fehlt = r.randf_range(14.0, 60.0)
				tief = r.randf_range(4.0, 13.0)
			bruch.append(Vector2(tief_ - (tief * r.randf_range(0.65, 1.0) if fehlt > 0.0 else r.randf_range(0.0, 1.8)), y))
			var weiter := r.randf_range(4.0, 11.0)
			fehlt -= weiter
			y += weiter
		bruch.append(Vector2(bruch[0].x, lang))
		var n := bruch.size() - 1
		var hell := PackedFloat32Array()
		for i in n:
			var fall := bruch[i + 1].x - bruch[posmod(i - 1, n)].x
			hell.append((0.8 if oben else 0.6) + clampf(fall * 0.02, -0.13, 0.13) + r.randf_range(-0.03, 0.03))
		hell.append(hell[0])
		var linie := PackedVector2Array()
		var dreh := func(p: Vector2) -> Vector2: return Vector2(p.y, quer - p.x) if oben else p
		for p in bruch:
			linie.append(dreh.call(p))
		for i in n:
			var p := PackedVector2Array([linie[i], dreh.call(Vector2(quer, bruch[i].y)), dreh.call(Vector2(quer, bruch[i + 1].y)), linie[i + 1]])
			var uv := PackedVector2Array()
			for q in p:
				uv.append((q + Vector2(500, 0)) / STEIN.get_size())
			var farben := PackedColorArray()
			for t: float in [hell[i], hell[i] * 0.84, hell[i + 1] * 0.84, hell[i + 1]]:
				farben.append(Color(t, t * 0.96, t * 0.92))
			c.draw_polygon(p, farben, uv, STEIN)
		c.draw_polyline(linie, Color(1, 0.98, 0.94, 0.75), 1.6, true))
	await _warte()
	var b := v.get_texture().get_image()
	_entrechne(b)
	b.save_webp(datei, true, 0.8)
	print("%-28s %s" % [datei.get_file(), b.get_size()])
	v.queue_free()


func _warte() -> void:
	for i in 3:
		await process_frame
	RenderingServer.force_draw(false)


## Die Leinwand hält Farbe mal Deckung, eine Bilddatei will die reine Farbe
func _entrechne(b: Image) -> void:
	b.convert(Image.FORMAT_RGBA8)
	for y in b.get_height():
		for x in b.get_width():
			var f := b.get_pixel(x, y)
			if f.a > 0.0 and f.a < 1.0:
				b.set_pixel(x, y, Color(minf(f.r / f.a, 1.0), minf(f.g / f.a, 1.0), minf(f.b / f.a, 1.0), f.a))
