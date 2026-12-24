shader_type spatial;
render_mode cull_back, shadows_disabled;
// Braise : cristal taillé qui tourne et flotte, cœur chaud, arêtes claires.
varying float ph;
void vertex() {
	ph = INSTANCE_CUSTOM.x * 6.283;
	float a = TIME * 2.2 + ph;
	mat2 r = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xz = r * VERTEX.xz;
	NORMAL.xz = r * NORMAL.xz;
	VERTEX.y += sin(TIME * 3.0 + ph) * 0.12;
}
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = COLOR.rgb * COLOR.rgb;
	ALBEDO = c * 0.4;
	ROUGHNESS = 0.15;
	EMISSION = c * (0.55 + 1.5 * pow(f, 2.0)) + mix(c, vec3(1.0), 0.4) * smoothstep(0.86, 0.97, f) * 1.2;
}
