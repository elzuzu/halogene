shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Volute : feu qui refroidit en fumée, rongée par le bruit. Prémultiplié : le feu ajoute sa lumière, la fumée masque ce qui est derrière.
#include "res://shaders/fx.gdshaderinc"
uniform float heat_life = 0.0;      // part de la vie passée en feu ; 0 = fumée seule
uniform float opacity = 0.7;
uniform float rough = 1.0;
uniform float gain = 1.0;
uniform vec3 smoke : source_color = vec3(0.20, 0.21, 0.24);
varying float ph;
varying vec2 seed;
void vertex() {
	ph = INSTANCE_CUSTOM.y;
	float id = float(INSTANCE_ID) + INSTANCE_CUSTOM.z * 91.7;
	seed = fract(vec2(id * 0.7548, id * 0.5698) + 0.13);
	float a = seed.x * 6.283 + (seed.y - 0.5) * 1.6 * ph;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz + vec3(q, 0.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	vec4 a = texture(noise, q * 0.17 + seed);
	vec4 b = texture(noise, q * 0.34 + seed.yx + (a.gr - 0.5) * 0.22 + vec2(0.0, ph * 0.12));
	float body = 1.0 - r + (a.r - 0.55) * 0.75 * rough + (b.r - 0.5) * 0.55 * rough;
	float cut = mix(0.10, 1.05, pow(ph, 1.7));
	float d = smoothstep(0.0, 0.10, ph + step(0.001, heat_life)) * smoothstep(cut, cut + 0.30, body) * smoothstep(1.0, 0.72, r) * soft(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, 0.6);
	float age = heat_life > 0.0 ? ph / heat_life : 2.0;
	float h = clamp(1.10 - age * 1.05 + (b.r - 0.5) * 1.35 - r * 0.5, 0.0, 1.0);
	vec3 fire = heat_ramp(h) * gain * step(0.001, heat_life);
	// Modelé de la fumée : ciel froid dessus, braise dessous.
	float up = clamp(0.5 - q.y * 0.45 + (a.r - 0.5) * 0.9, 0.0, 1.0);
	vec3 sm = smoke * COLOR.rgb * mix(0.22, 1.0, up);
	float o = d * opacity * COLOR.a;
	ALBEDO = sm * o + fire * d * COLOR.a;
	// Le feu est épais : les volutes se recouvrent au lieu de s'additionner jusqu'au blanc.
	ALPHA = mix(o, d * COLOR.a * 0.88, smoothstep(0.0, 0.3, h) * step(0.001, heat_life));
}
