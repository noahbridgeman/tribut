shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Dampf als geschwungene Bänder, die an beiden Enden spitz zulaufen und sich nach oben schlängeln.
// COLOR.rgb = Ort im Raum, COLOR.a = Versatz in der Zeit, UV = Lage auf dem Band (längs, quer)
uniform vec3 weit = vec3(0.0); // halbe Größe des Raums
uniform float gross = 0.1; // halbe Breite eines Bandes
uniform float hoch = 1.5;
varying float deckt;
vec3 bahn(float u, float t, float e) {
	float y = t * 0.45 + u * 0.9;
	float d = u * 7.0 + e - TIME * 0.6;
	return vec3(sin(d) * (0.03 + 0.13 * u) + 0.25 * u * sin(e), hoch * y * 0.8, cos(d * 0.7 + 1.0) * (0.03 + 0.10 * u));
}
void vertex() {
	float t = fract(TIME * 0.13 + COLOR.a);
	float e = COLOR.a * 40.0;
	vec3 mitte = (MODEL_MATRIX * vec4((COLOR.rgb * 2.0 - 1.0) * weit, 1.0)).xyz;
	vec3 p = mitte + bahn(UV.x, t, e);
	vec3 lauf = bahn(UV.x + 0.04, t, e) - bahn(UV.x - 0.04, t, e);
	vec3 quer = normalize(cross(lauf, p - CAMERA_POSITION_WORLD));
	float leben = sin(3.1416 * t);
	p += quer * UV.y * gross * (0.6 + 0.8 * fract(e)) * sin(3.1416 * pow(clamp(UV.x, 0.0, 1.0), 0.75)) * (0.75 + 0.25 * sin(UV.x * 11.0 + e * 2.0)) * (0.3 + 0.7 * leben);
	deckt = leben * smoothstep(0.4, 1.4, length(p - CAMERA_POSITION_WORLD));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}
void fragment() {
	ALBEDO = mix(vec3(0.86, 0.60, 0.60), vec3(1.0, 0.86, 0.78), UV.x);
	ALPHA = 0.42 * (1.0 - 0.6 * UV.x) * smoothstep(0.0, 0.35, deckt);
}
