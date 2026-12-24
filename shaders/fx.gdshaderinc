// Commun aux effets : bruit raccordable, rampe de chaleur, fondu contre le décor.
uniform sampler2D noise : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
// Du rouge sombre au blanc : c'est la chaleur, pas l'opacité, qui décide de la couleur.
vec3 heat_ramp(float h) {
	vec3 c = mix(vec3(0.10, 0.006, 0.0), vec3(0.85, 0.10, 0.008), smoothstep(0.02, 0.35, h));
	c = mix(c, vec3(1.0, 0.36, 0.04), smoothstep(0.28, 0.62, h));
	c = mix(c, vec3(1.0, 0.82, 0.46), smoothstep(0.60, 1.0, h));
	return c * smoothstep(0.0, 0.16, h) * mix(0.75, 2.7, h * h * h);
}
float soft(vec2 suv, vec3 vert, mat4 inv_proj, float dist) {
	vec4 p = inv_proj * vec4(suv * 2.0 - 1.0, texture(depth_tex, suv).x, 1.0);
	return clamp((vert.z - p.z / p.w) / dist, 0.0, 1.0);
}
