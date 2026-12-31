shader_type sky;
// Fotohimmel, zur Sonne der Karte gedreht, mit Dunst am Horizont

uniform vec3 rand : source_color = vec3(0.97, 0.90, 0.76);
uniform vec3 grund : source_color = vec3(0.62, 0.60, 0.46);
uniform float nacht = 0.0; // 1 = keine Sonnenscheibe
uniform sampler2D foto : repeat_enable, filter_linear; // grafik/himmel, gepackt mit werkzeuge/himmel_packen.gd
uniform float foto_hell = 1.0;
uniform vec3 foto_ton : source_color = vec3(1.0);

vec3 rundum(vec3 blick, vec3 zur) {
	float w = atan(blick.x, -blick.z) / 6.283185;
	float ws = atan(zur.x, -zur.z) / 6.283185;
	vec2 u = vec2(w - ws + 0.597, acos(clamp(max(blick.y, 0.004), 0.0, 1.0)) / 1.570796);
	vec3 y = textureLod(foto, u, 0.0).rgb; // ohne Bildstufen, sonst steht an der Naht ein Strich
	y *= y;
	return y / max(1.0 - y, vec3(0.03)) * foto_ton * foto_hell;
}

void sky() {
	float h = EYEDIR.y;
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	vec3 c = rundum(EYEDIR, LIGHT0_DIRECTION);
	c = mix(mix(rand * 0.7, c, 0.35), c, smoothstep(0.0, 0.12, h)); // Dunst am Horizont, passend zum Nebel der Karte
	if (nacht < 0.5) c += vec3(1.0, 0.92, 0.75) * smoothstep(0.9993, 0.9997, s) * 6.0;
	c = mix(c, grund, smoothstep(0.0, -0.06, h));
	COLOR = c;
}
