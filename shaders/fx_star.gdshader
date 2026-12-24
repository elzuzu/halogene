shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Éclat : cœur blanc, pointes inégales, voile coloré. Toujours face caméra, un peu avancé pour ne pas être coupé.
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float age = 0.0;
instance uniform float seed = 0.0;
instance uniform float points = 5.0;
void vertex() {
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = c + normalize(-c) * 0.25 + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz) * (0.65 + 0.5 * age), 0.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float an = atan(q.y, q.x) + seed * 6.283;
	float s = pow(abs(cos(an * points * 0.5)), 9.0) * (0.55 + 0.45 * sin(an * 2.0 + seed * 17.0));
	s = max(s, 0.6 * pow(abs(sin(an * points * 0.5 + 1.1)), 22.0));
	float ray = smoothstep(0.0, 0.5, s * (1.0 - r) - r * 0.28) * points / max(points, 0.01);
	float k = 1.0 - age;
	float core = exp(-r * r * 38.0);
	ALBEDO = mix(tint.rgb, vec3(1.0), clamp(core * 1.2 + ray * 0.2, 0.0, 0.8)) * (core * 5.0 + ray * 2.2 + exp(-r * r * 7.0) * 0.4) * k * k * smoothstep(1.0, 0.7, r);
	ALPHA = 1.0;
}
