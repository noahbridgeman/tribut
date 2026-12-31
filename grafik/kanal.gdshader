shader_type spatial;
render_mode specular_disabled;
// Kanal: das Wasser zieht nach +x, an den Mauern bricht es sich. mauer = z der beiden Ufer
uniform vec2 mauer = vec2(12.0, 25.0);
uniform sampler2D ufer : filter_nearest, repeat_disable;  // z der Hauswände drüben, von x = -64 bis 64
varying vec3 w;
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += 0.05 * sin(w.x * 0.9 - TIME * 1.5) + 0.03 * sin(w.z * 1.7 + w.x * 0.5 + TIME * 1.1);
}
void fragment() {
	float mitte = 1.0 - abs((w.z - mauer.x) / (mauer.y - mauer.x) * 2.0 - 1.0);  // 0 am Ufer, 1 in der Mitte
	float t = TIME * (0.45 + 0.35 * smoothstep(0.0, 0.5, mitte));
	vec2 p = vec2(w.x - t, w.z);
	p += 0.35 * vec2(weich(p * 0.9 + 7.0), weich(p * 0.9 - TIME * 0.15));
	float tief = weich(p * vec2(0.28, 0.6)) * 0.6 + weich(p * vec2(0.9, 1.7)) * 0.4;
	vec3 c = mix(vec3(0.015, 0.17, 0.26), vec3(0.06, 0.42, 0.44), smoothstep(0.25, 0.75, tief));
	c = mix(c, vec3(0.10, 0.40, 0.33), 0.5 * smoothstep(0.22, 0.0, mitte));
	float a = weich(p * vec2(0.8, 3.4) + TIME * 0.12);
	float b = weich(p * vec2(1.5, 6.0) - TIME * 0.2 + 13.0);
	c = mix(c, vec3(0.24, 0.62, 0.62), smoothstep(0.66, 0.72, a) * 0.6);
	c = mix(c, vec3(0.80, 0.93, 0.90), smoothstep(0.80, 0.84, a * 0.55 + b * 0.45) * 0.85);
	float saum = min(w.z - mauer.x, texture(ufer, vec2(w.x / 128.0 + 0.5, 0.5)).r - w.z) + 0.16 * sin(w.x * 1.3 + TIME * 0.9) + 0.14 * sin(w.x * 3.1 - TIME * 1.3);
	c = mix(c, vec3(0.72, 0.88, 0.85), smoothstep(0.42, 0.30, saum) * smoothstep(0.08, 0.2, saum) * 0.7);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
