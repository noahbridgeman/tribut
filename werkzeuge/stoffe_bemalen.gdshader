shader_type canvas_item;
render_mode blend_disabled;
// Macht aus einem Foto eine gemalte Fläche. gang 0: Pinselstriche (Kuwahara mit acht Fächern, entlang der Struktur gestreckt),
// gang 1: Malerlicht aus der Höhe, also helle Grate, dunkle warme Mulden

uniform int gang = 0;
uniform float radius = 9.0;
uniform float kraft = 1.0;
uniform sampler2D bild : repeat_enable, filter_nearest;
uniform sampler2D form : repeat_enable, filter_linear_mipmap; // Höhe in a

float hell(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }

vec2 richtung(vec2 u, vec2 e) {
	vec3 t = vec3(0.0);
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		vec2 p = u + vec2(float(x), float(y)) * e * 2.0;
		float gx = hell(texture(bild, p + vec2(e.x, 0)).rgb) - hell(texture(bild, p - vec2(e.x, 0)).rgb);
		float gy = hell(texture(bild, p + vec2(0, e.y)).rgb) - hell(texture(bild, p - vec2(0, e.y)).rgb);
		t += vec3(gx * gx, gy * gy, gx * gy);
	}
	float w = 0.5 * atan(2.0 * t.z, t.x - t.y) + 1.5708;
	return vec2(cos(w), sin(w));
}

void fragment() {
	vec2 e = 1.0 / vec2(textureSize(bild, 0));
	if (gang == 0) {
		vec2 r = richtung(UV, e);
		mat2 m = mat2(r * 1.7, vec2(-r.y, r.x) * 0.7);
		vec4 s[8];
		float q[8];
		float z[8];
		for (int i = 0; i < 8; i++) { s[i] = vec4(0.0); q[i] = 0.0; z[i] = 0.0; }
		int n = int(radius);
		for (int y = -n; y <= n; y++) for (int x = -n; x <= n; x++) {
			vec2 d = vec2(float(x), float(y));
			float l = length(d);
			if (l > radius) continue;
			vec4 c = texture(bild, UV + m * d * e);
			float w = exp(-l * l / (radius * radius) * 1.5);
			int k = int(floor((atan(d.y, d.x) + 3.14159) / 6.28319 * 7.999));
			for (int j = 0; j < 8; j++) {
				if (j != k && l > 0.5) continue;
				s[j] += c * w;
				float h = hell(c.rgb);
				q[j] += h * h * w;
				z[j] += w;
			}
		}
		vec4 aus = vec4(0.0);
		float g = 0.0;
		for (int i = 0; i < 8; i++) {
			vec4 c = s[i] / z[i];
			float h = hell(c.rgb);
			float v = max(q[i] / z[i] - h * h, 0.0);
			float w = 1.0 / (1.0 + pow(v * 9000.0, 4.0));
			w += 1e-6;
			aus += c * w;
			g += w;
		}
		COLOR = aus / g;
	} else {
		vec4 c = texture(bild, UV);
		float h = texture(form, UV).a;
		float d = h - textureLod(form, UV, 4.0).a;
		float b = h - textureLod(form, UV, 6.5).a;
		float grat = clamp(d * 3.0 + b * 1.2, -1.0, 1.0) * kraft;
		vec3 f = c.rgb;
		f *= grat > 0.0 ? mix(vec3(1.0), vec3(1.42, 1.34, 1.2), grat) : mix(vec3(1.0), vec3(0.42, 0.34, 0.36), -grat);
		float m = hell(f);
		f = mix(vec3(m), f, 1.35); // sattere Farben
		COLOR = vec4(clamp(f, 0.0, 1.0), c.a);
	}
}
