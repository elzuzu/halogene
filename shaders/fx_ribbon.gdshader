shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Ruban tourné vers la caméra. NORMAL porte la direction, UV.x l'avancée, UV.y la largeur.
#include "res://shaders/fx.gdshaderinc"
uniform int mode = 0;               // 0 traceur, 1 rayon, 2 arc, 3 traînée de vapeur, 4 flamme de bouche
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float age = 0.0;
instance uniform float wid = 0.3;
instance uniform float seed = 0.0;
instance uniform float span = 0.3;  // traceur : longueur du trait ; ailleurs : longueur du ruban en mètres
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 ax = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 to = CAMERA_POSITION_WORLD - p;
	float w = wid;
	if (mode == 3) w *= 0.5 + 1.8 * age;
	w = max(w, length(to) * 0.0035);
	p += normalize(cross(ax, to)) * (UV.y - 0.5) * w;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}
void fragment() {
	float x = UV.x;
	float d = abs(UV.y - 0.5) * 2.0;
	vec3 hot = mix(tint.rgb, vec3(1.0), 0.5);
	vec3 c = vec3(0.0);
	float a = 0.0;
	if (mode == 0) {
		float head = age * (1.0 + span);
		float k = clamp((x - head + span) / span, 0.0, 1.0) * smoothstep(head, head - 0.02, x);
		float t = d / mix(0.25, 1.0, k);
		c = hot * exp(-t * t * 55.0) * 6.0 * k * k + tint.rgb * exp(-t * t * 8.0) * 1.3 * k;
	} else if (mode == 1) {
		float k = 1.0 - age;
		float n = texture(noise, vec2(x * span * 0.09 - age * 0.35 + seed, UV.y * 0.22 + seed)).r;
		float m = texture(noise, vec2(x * span * 0.22 + age * 0.5, UV.y * 0.4 + seed)).g;
		float t = d / (0.13 * k * k + 0.012);
		c = hot * exp(-t * t) * 6.5 * k;
		c += tint.rgb * smoothstep(age * 0.9, age * 0.9 + 0.45, (1.0 - d) * (0.35 + n * 0.9)) * (0.5 + m) * 1.5 * k;
		c *= smoothstep(0.0, 0.01, x);
	} else if (mode == 2) {
		float n = texture(noise, vec2(x * 0.8 + seed, seed)).r;
		float k = smoothstep(age * 1.25 - 0.3, age * 1.25, n) * (1.0 - age * 0.5);
		float fl = age < 0.18 || age > 0.34 ? 1.0 : 0.25;
		c = (hot * exp(-d * d * 90.0) * 5.5 + tint.rgb * (exp(-d * d * 10.0) * 1.5 + exp(-d * d * 3.0) * 0.12 * (1.0 - d))) * k * fl * tint.a;
	} else if (mode == 3) {
		float n = texture(noise, vec2(x * span * 0.12 + seed, UV.y * 0.3 + seed + age * 0.12)).r;
		float m = texture(noise, vec2(x * span * 0.3 + seed, UV.y * 0.5 - age * 0.1)).r;
		a = smoothstep(age * 0.95, age * 0.95 + 0.5, (1.0 - d * d) * (0.3 + n * 0.55 + m * 0.35)) * (1.0 - age) * tint.a;
		c = tint.rgb * a;
	} else {
		float n = texture(noise, vec2(x * 0.35 - age * 0.5 + seed, UV.y * 0.30 + seed)).r;
		float m = texture(noise, vec2(x * 0.8 - age * 0.9 + seed, UV.y * 0.6)).r;
		float prof = pow(1.0 - x, 0.7) * smoothstep(0.0, 0.18, x + 0.04);
		float f = 1.0 - d / max(prof, 0.01) + (n - 0.5) * 1.1 + (m - 0.5) * 0.6 - age * 1.3 - x * 0.25;
		float q = smoothstep(0.0, 0.22, f);
		float h = clamp(f * 0.9 + 0.25 - age * 0.4, 0.0, 1.0);
		vec3 own = mix(tint.rgb * 1.1, hot * 3.6, h * h * h);
		c = own * q;
		a = q * 0.15;
	}
	ALBEDO = c;
	ALPHA = a;
}
