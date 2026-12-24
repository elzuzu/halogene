shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Faisceau de phare : nappe évasée, cœur clair, poussière qui défile, fondu au bout et sur les bords.
uniform vec3 col : source_color = vec3(1.0, 0.9, 0.6);
uniform float wide = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 q;
varying float len;
void vertex() {
	q = vec2(VERTEX.x * 2.0, VERTEX.z);
	len = length(MODEL_MATRIX[2].xyz);
	VERTEX.x *= mix(0.25, 2.3 * wide, VERTEX.z);
}
void fragment() {
	float e = 1.0 - abs(q.x);
	float dust = texture(noise, vec2(q.x * 0.25, q.y * len * 0.09 - TIME * 0.35)).r;
	float a = (smoothstep(0.0, 0.9, e) * 0.35 + pow(e, 5.0) * 0.65) * smoothstep(1.0, 0.35, q.y) * smoothstep(0.0, 0.05, q.y);
	ALBEDO = col * a * (0.35 + dust * 0.95);
	ALPHA = 1.0;
}
