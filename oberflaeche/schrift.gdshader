shader_type canvas_item;
// Alles, was eine Menüseite zeichnet, wirkt leicht in den Marmor eingelassen: oben im Strich ein Schatten, unten eine helle Kante.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float punkt = 1.0; // Bildpunkte je Einheit der Seite

void fragment() {
	vec4 t = textureLod(screen_texture, SCREEN_UV, 0.0);
	float oben = textureLod(screen_texture, SCREEN_UV - vec2(0.3, 1.1) * punkt * SCREEN_PIXEL_SIZE, 0.0).a;
	vec3 farbe = t.a > 0.0001 ? t.rgb / t.a : vec3(0.0);
	farbe *= 1.0 - 0.45 * max(t.a - oben, 0.0);
	float licht = 0.75 * max(oben - t.a, 0.0);
	float a = t.a + licht * (1.0 - t.a);
	COLOR = vec4(a > 0.0001 ? (farbe * t.a + vec3(licht * (1.0 - t.a))) / a : vec3(0.0), a);
}
