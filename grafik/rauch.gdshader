shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Dünner Rauch: runde, weiche Wölkchen, die zur Kamera schauen, nach oben größer werden und verblassen.
// COLOR.a = Versatz in der Zeit, UV = Lage in der Tafel
varying float alter;
varying float eigen;
void vertex() {
	float t = fract(TIME * 0.12 + COLOR.a);
	alter = t;
	eigen = COLOR.a * 40.0;
	vec3 mitte = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(0.6 * t * t + 0.08 * sin(t * 8.0 + eigen), 2.1 * t, 0.28 * t * t);
	float r = mix(0.11, 0.46, sqrt(t));
	vec2 q = (UV * 2.0 - 1.0) * r;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mitte + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float w = atan(p.y, p.x);
	float rand = 0.80 + 0.09 * sin(w * 3.0 + eigen + alter * 3.0) + 0.05 * sin(w * 5.0 - eigen);  // leicht bauschig
	ALBEDO = mix(vec3(0.62, 0.60, 0.66), vec3(0.93, 0.92, 0.95), smoothstep(-0.7, 0.7, p.y));
	ALPHA = smoothstep(rand, rand * 0.25, length(p)) * 0.42 * smoothstep(0.0, 0.12, alter) * smoothstep(1.0, 0.35, alter);
}
