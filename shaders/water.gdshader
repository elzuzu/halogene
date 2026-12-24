shader_type spatial;
uniform vec3 deep = vec3(0.008, 0.045, 0.055);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 wave(vec2 p, vec2 d, float f, float t) { return d * cos(dot(p, d) * f + t); }
vec2 g_off(vec2 p) { return vec2(sin(p.y * 0.7), cos(p.x * 0.6)) * 0.8; }
void fragment() {
	vec2 p = wp.xz;
	vec2 g = wave(p, vec2(0.8, 0.6), 1.1, TIME * 0.9) + wave(p, vec2(-0.5, 0.86), 1.9, TIME * 1.3) * 0.7
		+ wave(p, vec2(0.2, -0.98), 3.7, TIME * 2.1) * 0.5 + wave(p + g_off(p), vec2(-0.95, -0.3), 6.3, TIME * 2.7) * 0.35;
	vec3 n = normalize(vec3(-g.x * 0.13, 1.0, -g.y * 0.13));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float crest = smoothstep(0.9, 2.3, g.x + g.y * 0.6);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = deep;
	EMISSION = deep * 1.25 * crest + (deep * 2.0 + vec3(0.012)) * fres;
	ROUGHNESS = 0.07;
	SPECULAR = 0.8;
}
