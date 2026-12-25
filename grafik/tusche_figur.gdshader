shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled, fog_disabled;
// Nur auf den Figuren: wenige Linien, damit Haltung und Farbe klar bleiben
stencil_mode read, compare_equal, 3;
#define KNICK 0.95
#define SPRUNG 0.012
#define INNEN_AB 4.0
#define INNEN_BIS 12.0
#include "res://grafik/tusche.gdshaderinc"
