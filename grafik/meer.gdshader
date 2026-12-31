shader_type spatial;
render_mode specular_disabled;
uniform vec2 bucht = vec2(0.0);
uniform vec3 vorn : source_color = vec3(0.313, 0.735, 0.767);
uniform vec3 hinten : source_color = vec3(0.189, 0.485, 0.725);
uniform vec3 ton : source_color = vec3(1.0);
uniform vec3 glanz : source_color = vec3(0.0); // Lichtstraße unter der tiefen Sonne
uniform vec2 zur_sonne = vec2(0.0, 1.0);
uniform float gischt = 0.80; // kleiner = mehr Schaumkronen
varying vec3 w;
float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float weich(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(z(i), z(i + vec2(1,0)), f.x), mix(z(i + vec2(0,1)), z(i + vec2(1,1)), f.x), f.y);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(w - CAMERA_POSITION_WORLD);
	vec3 c = mix(vorn, hinten, smoothstep(35.0, 110.0, d));
	if (bucht.x > 0.0) {
		float nah = smoothstep(0.62, 1.0, length(w.xz / bucht) + 0.06 * weich(w.xz * 0.06));
		c = mix(vec3(0.02, 0.36, 0.52), vec3(0.17, 0.68, 0.63), nah);
		c = mix(c, vec3(0.01, 0.13, 0.43), smoothstep(25.0, 130.0, w.z + 0.35 * abs(w.x)));
	}
	bool still = bucht.x > 0.0; // in der Bucht sind die Glanzlichter feiner und seltener
	float l = weich(still ? vec2(w.x * 0.7 + TIME * 0.15, w.z * 2.6) : vec2(w.x * 0.25 + TIME * 0.2, w.z * 1.1));
	c = mix(c, vec3(0.65, 0.88, 0.90), smoothstep(still ? 0.91 : gischt, still ? 0.95 : gischt + 0.04, l) * smoothstep(160.0, 50.0, d) * (still ? 0.45 : 0.7));
	c *= ton;
	if (glanz.r > 0.0) {
		float s = max(dot(normalize(w.xz - CAMERA_POSITION_WORLD.xz + vec2(1e-4)), zur_sonne), 0.0);
		float funkeln = smoothstep(0.52, 0.70, weich(vec2(w.x * 0.5 + TIME * 0.25, w.z * 1.4)));
		EMISSION = glanz * (pow(s, 60.0) * (0.25 + 0.75 * funkeln) + pow(s, 8.0) * 0.12) * smoothstep(8.0, 60.0, d);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
