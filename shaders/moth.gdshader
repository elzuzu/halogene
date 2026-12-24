shader_type spatial;
render_mode cull_disabled;
// Essaim : une seule planche peinte, quatre livrées. Même lumière en plans nets que les personnages.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 coat : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(1.0, 0.18, 0.55);
uniform float gain = 3.0;
#include "res://shaders/moth.gdshaderinc"
varying vec4 q;
varying vec4 k;
varying vec3 spot;
void vertex() {
	q = INSTANCE_CUSTOM;
	k = COLOR;
	spot = VERTEX;
	float f;
	VERTEX = pose(VERTEX, COLOR, q, TIME, f);
	if (abs(f) > 0.0) NORMAL = normalize(vec3(NORMAL.x * cos(f) - NORMAL.y * sin(f), NORMAL.x * sin(f) + NORMAL.y * cos(f), NORMAL.z));
}
void fragment() {
	vec4 t = texture(paint, UV);
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) n = -n;
	NORMAL = n;
	// Mort : l'insecte se consume depuis les bords.
	float h = fract(sin(dot(floor(spot * 22.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
	float burn = q.z * 1.25 - h;
	if (burn > 0.12) discard;
	float wing = step(0.05, k.r);
	vec3 a = t.rgb * mix(vec3(1.0), coat, 0.35 + 0.65 * wing) * mix(0.55, 1.0, k.a);
	ALBEDO = mix(a, vec3(0.9), q.y * 0.5) * (1.0 - k.g);
	ROUGHNESS = mix(0.38, 0.85, wing);
	SPECULAR = 0.5;
	float f = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float e = k.g * 1.6 + wing * t.a;
	float live = 0.75 + 0.25 * sin(TIME * 5.0 + q.x * 40.0) + step(0.5, q.w) * step(q.w, 1.5) * 2.5;
	EMISSION = a * 0.95 + glow * e * gain * live + glow * smoothstep(0.5, 0.85, f) * 0.55 + vec3(1.0, 0.7, 0.5) * q.y * 0.4
		+ vec3(1.0, 0.35, 0.06) * smoothstep(-0.18, 0.1, burn) * step(0.001, q.z) * 5.0 + vec3(0.25, 0.6, 1.0) * step(1.5, q.w) * 0.35;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float w = 0.18 * smoothstep(-0.55, -0.35, nl) + 0.55 * smoothstep(-0.08, 0.06, nl) + 0.38 * smoothstep(0.52, 0.66, nl);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * w / PI * 1.15;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 40.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.35, 0.55, s) * 0.3;
}
