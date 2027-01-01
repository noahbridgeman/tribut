#[compute]
#version 450
// Zufallswert jeder ganzen Stelle, derselbe, den farbe.gdshader bis 1.4.1 je Bildpunkt achtmal gerechnet hat.
// Die Ecke mit 0 liegt am Anfang, negative Stellen hinten: So stimmt die Stelle auch, wenn sich das Bild wiederholt.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
layout(set = 0, binding = 0, r8) uniform restrict writeonly image3D aus;
float z(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
void main() {
	ivec3 i = ivec3(gl_GlobalInvocationID);
	ivec3 n = imageSize(aus);
	ivec3 s = i - n * ivec3(greaterThanEqual(i, ivec3(n.x / 2, n.y * 3 / 4, n.z / 2)));
	imageStore(aus, i, vec4(z(vec3(s))));
}
