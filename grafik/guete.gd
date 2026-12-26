class_name Guete
## Grafikstufen. Jede Einstellung lässt sich einzeln wählen, vier Vorlagen setzen alle auf einmal.
## Von selbst ändert sich im Spiel nichts, nur beim allerersten Start wird eine zum Rechner passende Vorlage vorgeschlagen.

## Einstellung: [Beschriftung, {Wert: Name}]
static var FELDER := {
	"schatten": ["Schatten", {0: "Niedrig", 1: "Mittel", 2: "Hoch", 3: "Ultra"}],
	"flaechen": ["Oberflächen", {0: "Einfach", 1: "Mittel", 2: "Fein"}],
	"kanten": ["Kantenglättung", {0: "Aus", 1: "FXAA", 2: "SMAA", 3: "2×", 4: "4×", 5: "8×"}],
	"ecken": ["Eckenschatten", {0: "Aus", 1: "Mittel", 2: "Hoch"}],
	"streulicht": ["Streulicht", {0: "Aus", 1: "An"}],
	"spiegel": ["Spiegelungen", {0: "Aus", 1: "Mittel", 2: "Hoch"}],
	"luft": ["Lichtstrahlen", {0: "Aus", 1: "Mittel", 2: "Hoch"}],
	"schein": ["Leuchten", {0: "Aus", 1: "An"}],
	"skala": ["3D-Schärfe", {50: "50 %", 67: "67 %", 77: "77 %", 100: "100 %"}],
	"hochrechnen": ["Hochrechnen", {0: "Einfach", 1: "FSR", 2: "MetalFX"}],
}
static var VORLAGEN := {
	"sparsam": ["Sparsam", {"schatten": 0, "flaechen": 0, "kanten": 1, "ecken": 0, "streulicht": 0, "spiegel": 0, "luft": 0, "schein": 0, "skala": 77, "hochrechnen": 2}],
	"mittel": ["Mittel", {"schatten": 1, "flaechen": 1, "kanten": 3, "ecken": 0, "streulicht": 0, "spiegel": 0, "luft": 0, "schein": 1, "skala": 100, "hochrechnen": 2}],
	"hoch": ["Hoch", {"schatten": 2, "flaechen": 2, "kanten": 4, "ecken": 1, "streulicht": 0, "spiegel": 0, "luft": 0, "schein": 1, "skala": 100, "hochrechnen": 2}],
	"ultra": ["Ultra", {"schatten": 3, "flaechen": 2, "kanten": 4, "ecken": 2, "streulicht": 1, "spiegel": 1, "luft": 1, "schein": 1, "skala": 100, "hochrechnen": 2}],
}

## Zwei Looks, unabhängig von den Stufen
const LOOKS := {0: "Realistisch", 1: "Gezeichnet"}

static var look := 0  # nur über stelle() ändern
static var _werte: Dictionary = VORLAGEN["hoch"][1].duplicate()
static var _kopf: ShaderInclude
static var _bild: WeakRef  # wofür zuletzt gestellt wurde
static var _teil := 1.0  # gewählte Auflösung im Verhältnis zum Fenster, siehe Schaerfe
static var _sonne: WeakRef
static var _umwelt: WeakRef


## MetalFX gibt es nur auf dem Mac, anderswo tritt FSR an seine Stelle
static func _static_init() -> void:
	if OS.get_name() != "macOS":
		FELDER["hochrechnen"][1].erase(2)
		for v: String in VORLAGEN:
			VORLAGEN[v][1]["hochrechnen"] = 1
		_werte = VORLAGEN["hoch"][1].duplicate()


## Passende Vorlage für diesen Rechner, nur für den ersten Start
static func vorschlag() -> String:
	return vorschlag_fuer(RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU)


static func vorschlag_fuer(n: String, eigene_karte: bool) -> String:
	if eigene_karte:  # PC mit richtiger Grafikkarte, ältere fangen eine Stufe tiefer an
		return "hoch" if n.contains("RTX") or n.contains("RX 6") or n.contains("RX 7") or n.contains("RX 9") else "mittel"
	if not n.contains("Apple M"):
		return "sparsam" if n else "hoch"
	if n.contains("Pro") or n.contains("Max") or n.contains("Ultra"):
		return "hoch"
	return "mittel"


## Name der Vorlage, der die Werte genau entsprechen, sonst ""
static func vorlage(w: Dictionary) -> String:
	for v: String in VORLAGEN:
		if w == VORLAGEN[v][1]:
			return v
	return ""


## Nur bekannte Werte, alles andere kommt aus der Vorlage
static func pruefe(w: Dictionary, sonst: String) -> Dictionary:
	var aus: Dictionary = VORLAGEN[sonst][1].duplicate()
	for f: String in FELDER:
		if w.has(f) and w[f] is int and FELDER[f][1].has(w[f]):
			aus[f] = w[f]
	return aus


static func wert(f: String) -> int:
	return _werte[f]


static func stelle(w: Dictionary, v: Viewport, neuer_look := 0) -> void:
	var neu := pruefe(w, "hoch")
	var anders := look != neuer_look
	look = neuer_look
	if RenderingServer.get_rendering_device() == null or (neu == _werte and not anders and _bild and _bild.get_ref() == v):
		_werte = neu
		return
	_werte = neu
	_bild = weakref(v)
	if _kopf == null:
		_kopf = load("res://grafik/guete.gdshaderinc")
	var zeile := "#define STUFE %d\n#define LOOK %d\n" % [_werte["flaechen"], look]
	if _kopf.code != zeile:
		_kopf.code = zeile
	if anders:
		Kartenbild.look_neu()
	var k: int = _werte["kanten"]
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][k]
	v.screen_space_aa = [Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA][k] if k < 3 else Viewport.SCREEN_SPACE_AA_DISABLED
	if look == 1 and k >= 3:  # Tuschelinien glätten nur FXAA und SMAA. Dafür reicht bei den Kanten eine Stufe weniger
		v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][k - 3]
		v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if k == 3 else Viewport.SCREEN_SPACE_AA_FXAA
	_skaliere(v)
	v.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X][_werte["flaechen"]]
	v.positional_shadow_atlas_size = [1024, 2048, 2048, 4096][_werte["schatten"]]
	var s: int = _werte["schatten"]
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 8192][s], s < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][s])
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][_werte["ecken"]], _werte["ecken"] < 2, 0.5, 2, 50, 300)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50, 300)
	RenderingServer.environment_set_ssr_half_size(_werte["spiegel"] < 2)
	RenderingServer.environment_set_volumetric_fog_volume_size(96 if _werte["luft"] < 2 else 160, 64 if _werte["luft"] < 2 else 96)
	if _sonne and _sonne.get_ref():
		karte(_sonne.get_ref(), _umwelt.get_ref())


## Rechnet nur die Spielwelt kleiner, Schrift und Anzeigen bleiben scharf
static func verkleinere(v: Viewport, teil: float) -> void:
	_teil = teil
	_skaliere(v)


static func _skaliere(v: Viewport) -> void:
	var s: float = _teil * _werte["skala"] / 100.0
	v.scaling_3d_scale = s
	# Unter einem Drittel können FSR und MetalFX nicht mehr hochrechnen
	v.scaling_3d_mode = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_METALFX_SPATIAL][_werte["hochrechnen"]] if s < 0.99 and s > 0.34 else Viewport.SCALING_3D_MODE_BILINEAR


## Sonne und Stimmung der Karte, die gerade zu sehen ist
static func karte(sonne: DirectionalLight3D, e: Environment) -> void:
	_sonne = weakref(sonne)
	_umwelt = weakref(e)
	var s: int = _werte["schatten"]
	sonne.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][s]
	sonne.directional_shadow_max_distance = [48.0, 55.0, 75.0, 90.0][s]
	sonne.directional_shadow_split_1 = [0.1, 0.2, 0.09, 0.09][s]
	sonne.directional_shadow_blend_splits = s >= 2
	sonne.light_angular_distance = 0.5 if s == 3 else 0.0  # weiche Ränder je nach Abstand kosten im Vollbild bis zu 5 ms
	e.ssao_enabled = _werte["ecken"] > look  # gezeichnet erst ab „Hoch“, dort zeichnen die Linien die Ecken
	e.ssil_enabled = _werte["streulicht"] > 0
	e.ssr_enabled = _werte["spiegel"] > 0 and look == 0  # gezeichnete Flächen spiegeln nicht
	e.ssr_max_steps = 32 if _werte["spiegel"] < 2 else 64
	e.glow_enabled = _werte["schein"] > 0
	e.volumetric_fog_enabled = _werte["luft"] > 0
