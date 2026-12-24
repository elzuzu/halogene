shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Onde au sol : front fin et vif, sillage rongé par le bruit.
#include "res://shaders/fx.gdshaderinc"
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float lead = 0.97 * (1.0 - pow(1.0 - age, 3.0));
	float n = texture(noise, q * 0.45 + seed).r;
	float m = texture(noise, q * 1.1 - seed).r;
	float e = (r - lead) / 0.014;
	float edge = exp(-e * e) * (0.45 + n);
	float trail = smoothstep(lead - 0.34, lead, r) * step(r, lead) * smoothstep(age * 0.8, age * 0.8 + 0.4, n * 0.7 + m * 0.4);
	ALBEDO = mix(tint.rgb, vec3(1.0), edge * 0.35) * (edge * 3.2 + trail * trail * 0.7) * (1.0 - age * age);
	ALPHA = step(r, 1.0);
}
