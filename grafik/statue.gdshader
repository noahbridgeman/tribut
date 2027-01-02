shader_type spatial;
render_mode specular_disabled;
// Statuen: klare Farbflächen ohne Bilder. Deckkraft 0 heißt Spielerfarbe, sie leuchtet leicht, damit man sie im Schatten erkennt
#include "licht.gdshaderinc"
#include "handsicht.gdshaderinc"
uniform vec3 farbe : source_color = vec3(0.8, 0.3, 0.2);
uniform vec3 stein : source_color = vec3(1.0); // Bosse sind aus dunklerem Stein
varying float marke;
varying vec3 wn;
void vertex() {
	marke = 1.0 - COLOR.a;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	HANDSICHT
}
void fragment() {
	float m = step(0.5, marke);
	ALBEDO = COLOR.rgb * mix(stein, farbe, m);
	if (in_hand) { // Marmor in der Sonne wird sonst reinweiß: gedämpft, und jede Fläche nach ihrer Richtung getönt
		float hin = dot(normalize(wn), normalize(vec3(0.35, 0.85, 0.4))) * 0.5 + 0.5;
		ALBEDO *= mix(vec3(0.36, 0.34, 0.4), vec3(0.74, 0.71, 0.66), hin);
	}
	EMISSION = farbe * 0.12 * m;
	if (!in_hand) { // im Schatten und im Gegenlicht hebt sich der Marmor vom Hintergrund ab, am Umriss am meisten
		float rand = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		EMISSION += ALBEDO * (0.07 + 0.16 * rand * rand);
	}
	IRRADIANCE = raumlicht(welt, vec3(0.0), normalize(wn));
	ROUGHNESS = 1.0;
}
// Klares Licht, das über Rundungen in Stufen abfällt: So liest man Muskeln, Falten und Zierrat auch auf hellem Marmor
void light() {
	float nl = dot(NORMAL, LIGHT);
	float an;
	if (LIGHT_IS_DIRECTIONAL) {
		float rund = smoothstep(0.05, 0.95, nl);
		float stufe = (floor(rund * 4.0) + smoothstep(0.25, 0.75, fract(rund * 4.0))) / 4.0;
		an = smoothstep(0.02, 0.1, nl) * (in_hand ? 1.0 : mix(0.56, 1.0, mix(rund, stufe, 0.5))) * ATTENUATION;
	} else {
		float hell = max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) * ATTENUATION / PI;
		an = ATTENUATION * smoothstep(0.0, 0.8, nl) / max(1.0, hell * 1.8); // nah an einer Lampe bleibt der Marmor trotzdem gezeichnet
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * an * 0.85 / PI;
}
