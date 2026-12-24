shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wall : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float windows = 1.0;
instance uniform float cut = 200.0;
instance uniform float lit = 0.0;
instance uniform float seed = 0.0;
varying vec3 wp;
varying vec3 wn;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	if (wp.y > cut) discard;
	vec3 n = abs(wn);
	vec2 uv = n.y > 0.5 ? wp.xz : (n.x > 0.5 ? wp.zy : wp.xy);
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.012, 0.022, 0.028);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = vec3(0.10, 0.42, 0.45) * smoothstep(0.10, 0.0, cut - wp.y) * 0.8;
	} else {
		vec3 a = texture(wall, vec2(uv.x, -uv.y) / 7.0 + seed).rgb * tint;
		float rough = 0.72;
		vec3 em = vec3(0.0);
		if (n.y < 0.5 && windows > 0.5) {
			// Une tour sur deux porte des bandeaux continus plutôt que des fenêtres.
			float band = step(0.5, fract(seed * 7.31));
			vec2 g = uv / vec2(mix(1.6, 4.0, band), 2.9);
			vec2 id = floor(g);
			vec2 f = fract(g);
			float ground = step(id.y, 0.0);
			float mx = mix(0.17, 0.03, band);
			float my = mix(0.27, 0.45, band);
			float m = smoothstep(mx, mx + 0.02, f.x) * smoothstep(1.0 - mx, 0.98 - mx, f.x) * smoothstep(my, my + 0.03, f.y) * smoothstep(0.85, 0.82, f.y);
			float bar = 1.0 - smoothstep(0.02, 0.035, abs(f.x - 0.5)) * smoothstep(0.012, 0.02, abs(f.y - 0.62));
			float side = n.x > 0.5 ? 7.0 : 3.0;
			float h = h21(id + seed * 17.0 + side);
			float h2 = h21(id * 1.7 + seed * 5.0 + side);
			float on = smoothstep(h - 0.06, h + 0.06, lit * mix(0.52, 0.8, ground)) + step(h, 0.05) * 0.4;
			vec3 cold = vec3(0.25, 0.6, 1.0);
			vec3 warm = mix(vec3(1.0, 0.52, 0.17), vec3(1.0, 0.76, 0.42), h2);
			warm = mix(warm, vec3(0.2, 0.75, 1.0), step(0.72, h2));
			warm = mix(warm, vec3(1.0, 0.2, 0.65), step(0.9, h2));
			warm = mix(cold, warm, clamp(lit * 1.5, 0.0, 1.0));
			a = mix(a, vec3(0.015, 0.03, 0.04), m);
			a = mix(a, vec3(0.03, 0.05, 0.05), m * bar);
			rough = mix(rough, 0.12, m);
			em = warm * on * m * (1.0 - bar * 0.85) * mix(0.55, 1.9, h2) * (0.55 + 0.45 * f.y);
			a *= 0.75 + 0.25 * smoothstep(0.0, 0.06, f.y);
		}
		a *= mix(0.55, 1.0, smoothstep(0.0, 2.5, wp.y));
		ALBEDO = a;
		ROUGHNESS = rough;
		EMISSION = em;
		if (cut < 100.0) EMISSION += vec3(0.10, 0.42, 0.45) * smoothstep(0.07, 0.0, cut - wp.y) * 1.2;
	}
}
