shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Dampf im Dampfbad: große, sehr dünne Schwaden, die langsam steigen und wandern.
// COLOR.a = Versatz in der Zeit, COLOR.rgb = Ort im Raum, UV = Lage in der Tafel
uniform vec3 weit = vec3(3.0, 0.5, 2.0); // halbe Größe des Raums
varying float alter;
varying float eigen;
void vertex() {
	float t = fract(TIME * 0.07 + COLOR.a);
	alter = t;
	eigen = COLOR.a * 40.0;
	vec3 mitte = (MODEL_MATRIX * vec4((COLOR.rgb * 2.0 - 1.0) * weit, 1.0)).xyz + vec3(0.5 * sin(TIME * 0.21 + eigen), 1.9 * t, 0.4 * cos(TIME * 0.17 + eigen));
	float r = mix(0.35, 1.15, sqrt(t));
	vec2 q = (UV * 2.0 - 1.0) * r * vec2(1.25, 0.9);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mitte + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float w = atan(p.y, p.x);
	float rand = 0.80 + 0.11 * sin(w * 3.0 + eigen + alter * 4.0) + 0.07 * sin(w * 5.0 - eigen - alter * 3.0);
	ALBEDO = mix(vec3(0.82, 0.62, 0.62), vec3(1.0, 0.86, 0.76), smoothstep(-0.7, 0.7, p.y));
	ALPHA = smoothstep(rand, rand * 0.1, length(p)) * 0.16 * smoothstep(0.0, 0.2, alter) * smoothstep(1.0, 0.45, alter) * smoothstep(0.3, 1.2, length(CAMERA_POSITION_WORLD - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}
