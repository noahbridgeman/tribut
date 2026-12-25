// Die Waffe in der eigenen Hand hat ein festes Sichtfeld und ragt nie in Wände. In vertex() aufrufen: HANDSICHT
uniform bool in_hand = false;
#define HANDSICHT if (in_hand) { \
	if (!IN_SHADOW_PASS) { \
		float h_hoch = sign(PROJECTION_MATRIX[1][1]); \
		float h_seite = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]; \
		float h_f = h_hoch / tan(58.0 * PI / 360.0); \
		PROJECTION_MATRIX[0][0] = h_f / h_seite; \
		PROJECTION_MATRIX[1][1] = h_f; \
	} \
	Z_CLIP_SCALE = 0.12; \
}
