shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, depth_draw_never;
// Ein Tropfen je Fläche. Der Würfel aus Tropfen wandert mit der Kamera, jeder Tropfen fällt aber an seinem Ort in der Welt.
uniform sampler2D dach : filter_nearest, repeat_disable; // Oberkante der Karte
uniform vec4 lage;
uniform vec2 wind = vec2(2.0, 1.0);
uniform float breit = 0.007;
uniform vec3 farbe : source_color = vec3(0.86, 0.91, 0.96);
const vec3 RAUM = vec3(18.0, 11.0, 18.0);
varying float deckt;

void vertex() {
	vec3 fall = vec3(wind.x, -13.0 - 4.0 * INSTANCE_CUSTOM.w, wind.y);
	vec3 p = INSTANCE_CUSTOM.xyz * RAUM + fall * TIME;
	vec3 mitte = CAMERA_POSITION_WORLD + vec3(0.0, 1.5, 0.0);
	p = mod(p - mitte + RAUM * 0.5, RAUM) - RAUM * 0.5 + mitte;
	vec2 u = (p.xz - lage.xy) / lage.zw;
	float oben = u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0 ? textureLod(dach, u, 0.0).r : -100.0;
	vec3 lang = normalize(fall);
	vec3 zur = CAMERA_POSITION_WORLD - p;
	float weit = length(zur);
	vec3 quer = normalize(cross(lang, zur));
	deckt = p.y - 0.3 > oben ? smoothstep(0.7, 2.0, weit) * smoothstep(9.0, 6.0, weit) : 0.0;
	float an = step(0.001, deckt);
	VERTEX = (VIEW_MATRIX * vec4(p + (quer * VERTEX.x * breit * (0.6 + 0.12 * weit) + lang * VERTEX.y * 0.62) * an, 1.0)).xyz;
}
void fragment() {
	ALBEDO = farbe;
	ALPHA = deckt * 0.46 * (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.7, UV.y);
}
