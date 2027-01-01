shader_type spatial;
// Vorderseite der Steintafel: Was die Menüseite zeichnet, wird eingemeißelt und ausgemalt.
// Aus der Deckkraft der Seite entsteht die Vertiefung, ihre Farbe malt sie aus.

uniform vec3 farbe : source_color = vec3(0.8, 0.77, 0.71);
uniform sampler2D stein_f : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stein_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D seite : source_color, repeat_disable, filter_linear;
uniform vec2 mass = vec2(468.0, 800.0); // der Tafel, in Einheiten der Seite

const float TIEFE = 2.2;

// Zur Mitte eines Strichs hin immer tiefer, wie mit dem Meißel: gemittelt über zwei Ringe
float hoehe(vec2 uv, vec2 s) {
	float h = 0.0;
	for (int i = 0; i < 6; i++) {
		float w = float(i) * 1.0472;
		vec2 d = vec2(cos(w), sin(w)) * s;
		h += texture(seite, uv + d).a + texture(seite, uv - d.yx * 2.3).a;
	}
	return h / 12.0;
}

void fragment() {
	vec2 m = UV * mass / 520.0;
	vec3 korn = texture(stein_f, m).rgb * 2.0;
	vec2 rau_n = texture(stein_n, m).xy - 0.5;
	vec2 s = 1.0 / mass;
	vec2 gefaelle = vec2(hoehe(UV + vec2(s.x, 0.0), s) - hoehe(UV - vec2(s.x, 0.0), s), hoehe(UV - vec2(0.0, s.y), s) - hoehe(UV + vec2(0.0, s.y), s));
	vec3 n = normalize(vec3(rau_n * 1.3 + gefaelle * TIEFE, 1.0));
	vec4 t = texture(seite, UV);
	vec3 tinte = t.a > 0.004 ? t.rgb / t.a : vec3(0.0); // die Seite kommt mit vormultiplizierter Deckkraft
	float fleck = texture(stein_f, m * 0.31 + 0.37).g * 2.0;
	vec3 c = farbe * mix(vec3(1.0), korn, 0.9) * mix(0.82, 1.14, smoothstep(0.75, 1.25, fleck));
	ALBEDO = mix(c, tinte * mix(vec3(1.0), korn, 0.3) + c * 0.045, t.a); // die Farbe ist dünn, etwas Stein scheint durch
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * n.z);
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
}
