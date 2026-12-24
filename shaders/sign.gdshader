shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
instance uniform float cell = 0.0;
instance uniform float lit = 0.0;
void fragment() {
	vec2 c = vec2(mod(cell, 4.0), floor(cell / 4.0));
	vec3 t = texture(atlas, (UV + c) / vec2(4.0, 2.0)).rgb;
	float fl = 0.85 + 0.15 * step(0.04, fract(sin(floor(TIME * 11.0) + cell * 9.1) * 437.5));
	ALBEDO = t * t * (0.55 * fl + lit * 2.4 * fl);
}
