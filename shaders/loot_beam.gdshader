shader_type spatial;
// Colonne de lumière au-dessus d'une arme modifiée, rare ou légendaire. Le quad pivote vers la caméra autour de la verticale.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0);

void vertex() {
	vec3 to = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	to.y = 0.0;
	to = normalize(to + vec3(1e-4));
	mat4 m = mat4(vec4(to.z, 0.0, -to.x, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(to, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float up = clamp(1.0 - UV.y, 0.0, 1.0);
	float core = exp(-x * x * 60.0) * 0.9 + exp(-x * x * 7.0) * 0.28;
	float fade = pow(max(1.0 - up, 1e-4), 1.6) * smoothstep(0.0, 0.04, up) * (1.0 - smoothstep(0.75, 1.0, x));
	float pulse = 0.85 + 0.15 * sin(TIME * 2.4 - up * 5.0);
	ALBEDO = col.rgb * core * fade * pulse * 1.5;
}
