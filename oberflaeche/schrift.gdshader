shader_type canvas_item;
// Was eine Menüseite zeichnet, wird in den Stein gemeißelt und ausgemalt. Aus der Deckkraft entsteht die Form der Kerbe:
// zur Mitte eines Strichs hin immer tiefer. Das Licht kommt von links oben, also liegt die Wand dort im Schatten, die andere leuchtet.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float punkt = 1.0; // Bildpunkte je Einheit der Seite
uniform vec3 stein = vec3(0.82, 0.79, 0.74);

const vec2 LICHT = vec2(-0.55, -0.83); // dorther, y zeigt nach unten

float da(vec2 uv, vec2 weg) {
	return textureLod(screen_texture, uv + weg, 0.0).a;
}

// Gefälle der Kerbe in Richtung des Lichts, aus Punktpaaren auf einer Spirale. Positiv = Wand im Schatten.
float wand(vec2 uv, vec2 s) {
	float g = 0.0;
	for (int i = 0; i < 24; i++) {
		float w = float(i) * 2.39996;
		vec2 d = vec2(cos(w), sin(w));
		vec2 weg = d * s * (float(i) + 0.7) * 0.29;
		g += (da(uv, -weg) - da(uv, weg)) * dot(d, LICHT);
	}
	return g / 11.5;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 s = punkt * SCREEN_PIXEL_SIZE;
	vec4 t = textureLod(screen_texture, uv, 0.0);
	float w = wand(uv, s);
	// Schlagschatten der oberen Kante in die Kerbe hinein
	float kante = 1.0;
	for (int i = 1; i <= 8; i++) {
		kante -= da(uv, LICHT * s * float(i) * 0.46) / 8.0;
	}
	vec3 farbe = t.a > 0.0001 ? t.rgb / t.a : vec3(0.0);
	farbe = mix(farbe, stein, 0.04); // die Farbe ist dünn
	farbe = mix(farbe, farbe * 0.12, clamp(max(w, 0.0) * 0.75 + kante * 0.8, 0.0, 0.95));
	farbe = mix(farbe, farbe * 0.85 + stein * 0.42, clamp(-w * 1.2, 0.0, 1.0));
	// Außen ist die Kante leicht gebrochen: unten rechts fängt sie Licht, oben links ist sie etwas dunkler
	float hell = max(da(uv, LICHT * s * 1.3) * 0.6 + da(uv, LICHT * s * 2.3) * 0.4 - t.a, 0.0) * 0.95;
	float dunkel = max(da(uv, -LICHT * s * 1.2) * 0.6 + da(uv, -LICHT * s * 2.4) * 0.4 - t.a, 0.0) * 0.26;
	float rand = max(hell, dunkel) * (1.0 - t.a);
	vec3 rand_f = hell > dunkel ? vec3(1.0, 0.985, 0.95) : vec3(0.12, 0.09, 0.07);
	float a = t.a + rand;
	COLOR = vec4(a > 0.0001 ? (farbe * t.a + rand_f * rand) / a : vec3(0.0), a);
}
