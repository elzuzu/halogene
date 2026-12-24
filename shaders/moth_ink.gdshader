shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// Contour des Phalènes : même battement que le corps.
uniform float px = 1.5;
#include "res://shaders/moth.gdshaderinc"
varying float gone;
void vertex() {
	float f;
	gone = INSTANCE_CUSTOM.z;
	VERTEX = pose(VERTEX, COLOR, INSTANCE_CUSTOM, TIME, f);
	vec4 c = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	c.xy += normalize(n.xy + vec2(1e-5)) * 2.0 / VIEWPORT_SIZE * px * (VIEWPORT_SIZE.y / 1080.0) * c.w;
	vec4 far = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) - vec4(0.0, 0.0, 0.12, 0.0));
	c.z = far.z / far.w * c.w;
	POSITION = c;
}
void fragment() {
	if (gone > 0.05) discard;
	ALBEDO = vec3(0.006, 0.007, 0.012);
}
