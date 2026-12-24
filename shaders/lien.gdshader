shader_type spatial;
render_mode cull_disabled;
// Guirlandes, fanions, bannières : la couleur du sommet donne la teinte, son alpha la part de lumière.
instance uniform float lit = 0.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += vec3(sin(TIME * 1.3 + wp.x * 0.4 + wp.z), 0.0, cos(TIME * 1.1 + wp.z * 0.5)) * UV.y * 0.10;
}
void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = c * 0.8;
	ROUGHNESS = 0.8;
	EMISSION = c * COLOR.a * (1.1 + lit * 3.4);
}
