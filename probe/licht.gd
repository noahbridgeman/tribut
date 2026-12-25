extends Node3D
## Sonne, Himmel und Farbstimmung der Probestelle


func _init() -> void:
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.72, 0.5, 0)
	s.light_color = Color("ffe9c4")
	s.light_energy = 1.05
	s.shadow_enabled = true
	s.shadow_bias = 0.04
	s.shadow_normal_bias = 1.5
	s.shadow_blur = 0.8
	s.directional_shadow_max_distance = 80.0
	add_child(s)
	var e := Environment.new()
	var hm := ShaderMaterial.new()
	hm.shader = load("res://probe/himmel.gdshader")
	e.sky = Sky.new()
	e.sky.sky_material = hm
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("a9b4f0")  # Schatten werden blauviolett statt grau
	e.ambient_light_energy = 0.55
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_intensity = 0.8  # mehr sieht schnell nach schwarzen Linien aus
	e.ssao_power = 1.4
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("bcd9ea")
	e.fog_depth_begin = 18.0
	e.fog_depth_end = 190.0
	e.fog_density = 0.75
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.25
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	var u := WorldEnvironment.new()
	u.environment = e
	add_child(u)
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(1600, 1600)
	m.mesh = p
	m.position.y = -2.7
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = load("res://probe/meer.gdshader")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
