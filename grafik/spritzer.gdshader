shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, depth_draw_never;
// Kleine Ringe, wo Tropfen aufschlagen, auf dem Boden und auf Dächern
uniform sampler2D dach : filter_nearest, repeat_disable;
uniform vec4 lage;
const float RAUM = 20.0;
varying float alter;
varying float an;

float z(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
void vertex() {
	float t = TIME * 2.6 + INSTANCE_CUSTOM.w * 7.0;
	float runde = mod(floor(t), 997.0);
	alter = fract(t);
	vec2 p = vec2(z(INSTANCE_CUSTOM.xy + runde * 0.137), z(INSTANCE_CUSTOM.yz + runde * 0.071)) * RAUM;
	vec2 mitte = CAMERA_POSITION_WORLD.xz;
	p = mod(p - mitte + RAUM * 0.5, RAUM) - RAUM * 0.5 + mitte;
	vec2 u = (p - lage.xy) / lage.zw;
	float h = u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0 ? textureLod(dach, u, 0.0).r : -100.0;
	vec3 o = vec3(p.x, h + 0.035, p.y);
	an = h > -50.0 ? smoothstep(10.0, 6.0, length(p - mitte)) : 0.0;
	float r = (0.02 + 0.075 * alter) * step(0.001, an);
	VERTEX = (VIEW_MATRIX * vec4(o + vec3(VERTEX.x, 0.0, VERTEX.y) * 2.0 * r, 1.0)).xyz;
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.80, 0.87, 0.92);
	ALPHA = an * 0.45 * (1.0 - alter) * smoothstep(0.55, 0.8, r) * smoothstep(1.0, 0.88, r);
}
