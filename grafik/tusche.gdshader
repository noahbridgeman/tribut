shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 3;
#define KNICK 0.3
#define SPRUNG 0.03
#define INNEN_AB 5.0
#define INNEN_BIS 14.0
#include "res://grafik/tusche.gdshaderinc"
