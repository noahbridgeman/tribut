shader_type canvas_item;
render_mode blend_disabled;
// Packt ein Foto: Farbe im Verhältnis zum Mittel und Höhe, oder Normale, Rauheit und Verdeckung

uniform int gang = 0;
uniform bool drehen = false;
uniform vec3 mittel = vec3(0.5);
uniform float sauber = 0.0; // dunkle Halme und Risse im Schnee weglassen
uniform float glaetten = 0.0; // große Helligkeitsunterschiede ausgleichen
uniform sampler2D farbe : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D normale : repeat_enable, filter_linear_mipmap;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D hoehe : repeat_enable, filter_linear_mipmap;

uniform bool streifen = false; // Maserung ohne Fugen: vier Bretter aus der Mitte geschnitten, je einmal gespiegelt

vec4 eins(vec2 u, bool dreh) {
	float dunkel = sauber * smoothstep(0.92, 0.72, dot(textureLod(farbe, u, 2.0).rgb / mittel, vec3(0.333)));
	if (gang == 0) {
		vec3 c = texture(farbe, u).rgb;
		vec3 gross = textureLod(farbe, u, 9.0).rgb;
		c /= mix(mittel, gross, glaetten);
		c = mix(c, vec3(0.97), dunkel);
		c = mix(c, max(c, vec3(0.9)), sauber);
		return vec4(clamp(c * 0.5, 0.0, 1.0), clamp(texture(hoehe, u).r, 0.02, 1.0));
	} else {
		vec2 n = texture(normale, u).xy * 2.0 - 1.0;
		n.y = -n.y;
		if (dreh) n = vec2(-n.y, n.x);
		n *= 1.0 - dunkel;
		vec3 a = texture(arm, u).rgb;
		return vec4(n * 0.5 + 0.5, a.g, max(a.r, 0.02));
	}
}

vec4 brett(vec2 b, float f, float laengs) {
	float s = abs(f * 2.0 - 1.0);
	vec4 c = eins(vec2(mix(b.x, b.y, s), laengs), true);
	if (gang == 1 && f < 0.5) c.y = 1.0 - c.y;
	return c;
}

void fragment() {
	if (!streifen) {
		COLOR = eins(drehen ? vec2(UV.y, 1.0 - UV.x) : UV, drehen);
	} else {
		vec2 br[4] = {vec2(0.138, 0.232), vec2(0.254, 0.338), vec2(0.364, 0.446), vec2(0.676, 0.766)};
		float k = UV.y * 4.0;
		int i = int(floor(k));
		float f = fract(k);
		vec4 a = brett(br[i], f, UV.x);
		float w = smoothstep(0.85, 1.0, f) * 0.5;
		float v = (1.0 - smoothstep(0.0, 0.15, f)) * 0.5;
		a = mix(a, brett(br[(i + 1) % 4], 0.0, UV.x), w);
		a = mix(a, brett(br[(i + 3) % 4], 1.0, UV.x), v);
		COLOR = a;
	}
}
