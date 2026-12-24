shader_type spatial;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float scale = 6.0;
uniform float bright = 1.0;
uniform float wet = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = abs(wn);
	vec2 uv = n.y > 0.5 ? wp.xz : (n.x > 0.5 ? wp.zy : wp.xy);
	vec3 a = texture(tex, uv / scale).rgb * bright * tint;
	a *= 0.75 + 0.5 * texture(noise, uv / 47.0).r;
	float p = smoothstep(0.5, 0.62, texture(noise, uv / 31.0).r) * step(0.5, n.y) * wet;
	float l = dot(a, vec3(0.33));
	vec4 nm = texture(nrm, uv / scale);
	vec3 T = n.y > 0.5 || n.x <= 0.5 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 B = n.y > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec2 t = (nm.xy * 2.0 - 1.0) * vec2(1.0, n.y > 0.5 ? -1.0 : 1.0) * (1.0 - p * 0.95);
	// Ronds de pluie sur les flaques.
	vec2 c = floor(wp.xz * 1.6);
	float r = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5);
	float q = fract(TIME * 0.9 + r * 7.0);
	vec2 o = fract(wp.xz * 1.6) - 0.5;
	float e = length(o);
	t += normalize(o + 0.0001) * sin((e - q * 0.45) * 60.0) * smoothstep(0.07, 0.0, abs(e - q * 0.45)) * (1.0 - q) * 0.22 * p;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn + T * t.x + B * t.y, 0.0)).xyz);
	AO = nm.a;
	ALBEDO = mix(a, a * 0.35, p);
	ROUGHNESS = mix(clamp(nm.z * 0.72, 0.25, 0.8), 0.05, p);
	SPECULAR = mix(0.45, 0.7, p);
}
