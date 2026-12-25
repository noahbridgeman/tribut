shader_type sky;
#include "res://grafik/guete.gdshaderinc"
// Weicher Verlauf mit ruhigen Wolken und warmem Schein um die Sonne

uniform vec3 oben : source_color = vec3(0.36, 0.60, 0.80);
uniform vec3 mitte : source_color = vec3(0.66, 0.82, 0.86);
uniform vec3 rand : source_color = vec3(0.97, 0.90, 0.76);
uniform vec3 grund : source_color = vec3(0.62, 0.60, 0.46);
uniform float nacht = 0.0; // 1 = Sterne und Mond statt Sonnenschein
uniform float dicht = 0.62; // Deckkraft der Wolken
uniform vec3 wolke : source_color = vec3(0.97, 0.94, 0.90);
uniform sampler2D foto : repeat_enable, filter_linear; // grafik/himmel, gepackt mit werkzeuge/himmel_packen.gd
uniform float foto_hell = 1.0;
uniform vec3 foto_ton : source_color = vec3(1.0);
uniform sampler2D wolken : repeat_enable, filter_linear_mipmap;

float dichte(vec2 p) {
	float a = texture(wolken, p).r;
	p += (a - 0.5) * 0.03;
	return a * 0.56 + texture(wolken, p * 2.7 + 0.3).r * 0.27 + texture(wolken, p * 7.3 + 0.6).r * 0.12 + texture(wolken, p * 19.0).r * 0.05;
}

#if LOOK == 1
// Wolken wie mit Pinsel und Tusche: drei Töne, feste Kanten, eine Linie darum
vec4 gezeichnet(vec3 blick, vec3 zur) {
	float h = blick.y;
	vec2 p = blick.xz / (h + 0.16) * 0.13 + vec2(TIME * 0.0005, 0.0);
	vec2 q = p + (vec2(texture(wolken, p * 1.3 + 0.2).r, texture(wolken, p * 1.3 + 0.7).r) - 0.5) * 0.14;
	float d = texture(wolken, q).r * 0.72 + texture(wolken, q * 3.1 + 0.4).r * 0.28;
	vec2 z = normalize(zur.xz + 1e-4) * 0.02;
	float e = texture(wolken, q + z).r * 0.72 + texture(wolken, (q + z) * 3.1 + 0.4).r * 0.28;
	float w = max(fwidth(d), 0.002);
	float rand_ = 0.6;
	float da = smoothstep(rand_ - w, rand_ + w, d);
	float druck = 0.006 + 0.016 * texture(wolken, p * 5.0).r;
	float linie = da * (1.0 - smoothstep(rand_ + druck - w, rand_ + druck + w, d));
	float licht = d - e;
	vec3 c = mix(mitte * vec3(0.55, 0.55, 0.8), wolke, smoothstep(-0.012, -0.006, licht));
	c = mix(c, vec3(1.25, 1.14, 0.95) * wolke, smoothstep(0.016, 0.022, licht));
	c = mix(c, vec3(0.03, 0.025, 0.07), linie * 0.9);
	return vec4(c * mix(1.45, 1.0, nacht), da);
}
#endif

#if LOOK == 0
vec3 rundum(vec3 blick, vec3 zur) {
	float w = atan(blick.x, -blick.z) / 6.283185;
	float ws = atan(zur.x, -zur.z) / 6.283185;
	vec2 u = vec2(w - ws + 0.597, acos(clamp(max(blick.y, 0.004), 0.0, 1.0)) / 1.570796);
	vec3 y = textureLod(foto, u, 0.0).rgb; // ohne Bildstufen, sonst steht an der Naht ein Strich
	y *= y;
	return y / max(1.0 - y, vec3(0.03)) * foto_ton * foto_hell;
}
#endif

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(rand, mitte, smoothstep(0.0, 0.22, h));
	c = mix(c, oben, smoothstep(0.15, 0.85, h));
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
#if LOOK == 0
	c = rundum(EYEDIR, LIGHT0_DIRECTION);
	c = mix(mix(rand * 0.7, c, 0.35), c, smoothstep(0.0, 0.12, h)); // Dunst am Horizont, passend zum Nebel der Karte
	if (nacht < 0.5) c += vec3(1.0, 0.92, 0.75) * smoothstep(0.9993, 0.9997, s) * 6.0;
#else
#if LOOK == 1
	c = mix(rand, mitte, smoothstep(0.0, 0.16, h));
	c = mix(c, oben, smoothstep(0.08, 0.5, h));
	c = mix(c, oben * vec3(0.45, 0.42, 0.75), smoothstep(0.4, 1.0, h));
	c = mix(vec3(dot(c, vec3(0.33))), c, 1.35);
	if (h > 0.0) {
		vec4 g = gezeichnet(EYEDIR, LIGHT0_DIRECTION);
		c = mix(c, g.rgb, g.a * smoothstep(0.03, 0.1, h) * min(1.0, dicht * 1.6));
	}
#else
	if (h > 0.02) {
		vec2 p = EYEDIR.xz / (h + 0.18) * 0.11 + vec2(TIME * 0.0006, 0.0);
		float roh = dichte(p);
		float w = smoothstep(0.47, 0.72, roh);
		// Licht von der Sonne her: Was dahinter noch viel Wolke hat, liegt im Schatten
		vec2 zur = normalize(LIGHT0_DIRECTION.xz + vec2(1e-4)) * 0.016;
		float davor = smoothstep(0.47, 0.85, dichte(p + zur)) * 0.6 + smoothstep(0.47, 0.85, dichte(p + zur * 2.4)) * 0.4;
		float hell = exp(-davor * 1.6) * (0.75 + 0.35 * (1.0 - w));
		vec3 schatten = mix(mitte, wolke, 0.35) * mix(0.72, 0.5, nacht);
		vec3 wc = mix(schatten, wolke * mix(1.22, 1.0, nacht), clamp(hell, 0.0, 1.0));
		wc += vec3(1.0, 0.85, 0.6) * pow(s, 6.0) * (1.0 - w) * 0.6 * (1.0 - nacht); // Silberrand vor der Sonne
		c = mix(c, wc, w * smoothstep(0.02, 0.22, h) * min(1.0, dicht * 1.35));
	}
#endif
	if (nacht < 0.5) {
		c += vec3(1.0, 0.80, 0.50) * (pow(s, 8.0) * 0.16 + pow(s, 90.0) * 0.35);
		c += vec3(1.0, 0.92, 0.75) * smoothstep(0.9993, 0.9997, s) * 4.0;
	} else {
		c += vec3(0.5, 0.65, 1.0) * (pow(s, 12.0) * 0.10 + pow(s, 160.0) * 0.25);
		c = mix(c, vec3(1.0, 0.97, 0.88) * 1.5, smoothstep(0.9990, 0.9992, s));
		vec3 g = EYEDIR * 90.0;
		vec3 z = floor(g);
		vec3 r = fract(sin(vec3(dot(z, vec3(12.9, 78.2, 37.7)), dot(z, vec3(39.3, 11.1, 83.1)), dot(z, vec3(73.1, 52.2, 9.1)))) * 43758.5);
		float stern = step(0.985, r.x) * (1.0 - smoothstep(0.05, 0.28, length(fract(g) - 0.3 - 0.4 * r)));
		c += vec3(0.8, 0.9, 1.0) * stern * smoothstep(0.05, 0.3, h) * (0.4 + r.y);
	}
#endif
	c = mix(c, grund, smoothstep(0.0, -0.06, h));
	COLOR = c;
}
