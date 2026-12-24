shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Étincelle : trait étiré dans le sens du vol, qui raccourcit et refroidit.
instance uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.15, 1.0);
uniform float len = 0.34;
uniform float wid = 0.026;
varying float ph;
varying float id;
void vertex() {
	ph = INSTANCE_CUSTOM.y;
	id = fract(float(INSTANCE_ID) * 0.618 + INSTANCE_CUSTOM.z);
	vec3 ax = normalize(MODEL_MATRIX[1].xyz + vec3(1e-5));
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - c;
	vec3 side = normalize(cross(ax, to));
	float w = max(wid * (1.0 - ph * 0.6), length(to) * 0.0008);
	float l = len * (0.25 + id * 1.2) * (1.0 - ph * ph);
	VERTEX = (VIEW_MATRIX * vec4(c + side * VERTEX.x * w + ax * VERTEX.y * l, 1.0)).xyz;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = exp(-q.x * q.x * 5.0) * smoothstep(1.0, 0.2, abs(q.y));
	float h = clamp(1.0 - ph * (1.0 + id * 0.6), 0.0, 1.0);
	ALBEDO = mix(tint.rgb * 0.6, mix(tint.rgb, vec3(1.0), 0.35), h * h * h) * (0.5 + 4.5 * h * h);
	ALPHA = d * smoothstep(1.0, 0.75, ph) * tint.a;
}
