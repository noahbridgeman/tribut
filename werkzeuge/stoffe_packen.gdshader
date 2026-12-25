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

void fragment() {
	vec2 u = drehen ? vec2(UV.y, 1.0 - UV.x) : UV;
	float dunkel = sauber * smoothstep(0.92, 0.72, dot(textureLod(farbe, u, 2.0).rgb / mittel, vec3(0.333)));
	if (gang == 0) {
		vec3 c = texture(farbe, u).rgb;
		vec3 gross = textureLod(farbe, u, 9.0).rgb;
		c /= mix(mittel, gross, glaetten);
		c = mix(c, vec3(0.97), dunkel);
		c = mix(c, max(c, vec3(0.9)), sauber);
		COLOR = vec4(clamp(c * 0.5, 0.0, 1.0), clamp(texture(hoehe, u).r, 0.02, 1.0));
	} else {
		vec2 n = texture(normale, u).xy * 2.0 - 1.0;
		n.y = -n.y;
		if (drehen) n = vec2(-n.y, n.x);
		n *= 1.0 - dunkel;
		vec3 a = texture(arm, u).rgb;
		COLOR = vec4(n * 0.5 + 0.5, a.g, max(a.r, 0.02));
	}
}
