shader_type spatial;
render_mode cull_disabled;
// Arme peinte : relief et matières cuits dans Blender, reflets de néons stylisés, énergie qui coule, canon qui chauffe.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mat : hint_default_white, filter_linear_mipmap_anisotropic; // occlusion, rugosité, métal
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform float tip = 0.8;
uniform float tir = 0.0; // 1 : le canon rougit au feu
instance uniform vec4 tint : source_color, instance_index(0) = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec4 rim_col : source_color, instance_index(1) = vec4(0.0);
instance uniform float base : instance_index(2) = 0.05;
instance uniform float power : instance_index(3) = 1.0;
instance uniform float heat : instance_index(5) = 0.0;
instance uniform float spin : instance_index(6) = 0.0;
uniform float rotor = 0.0; // hauteur de l'axe des canons tournants, 0 : aucun
varying vec3 spot;
varying float shine;
varying float hard;
void vertex() {
	spot = VERTEX;
	if (rotor > 0.0 && VERTEX.z > 0.287) {
		mat2 q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin)));
		VERTEX.xy = q * (VERTEX.xy - vec2(0.0, rotor)) + vec2(0.0, rotor);
		NORMAL.xy = q * NORMAL.xy;
		TANGENT.xy = q * TANGENT.xy;
		BINORMAL.xy = q * BINORMAL.xy;
	}
}
vec3 town(vec3 r) {
	// Ville de nuit pliée en bandes nettes : ciel froid, ligne de néons, sol mouillé.
	vec3 c = mix(vec3(0.10, 0.17, 0.30), vec3(0.42, 0.60, 0.85), smoothstep(0.25, 0.95, r.y));
	float s = 0.5 + 0.5 * sin(atan(r.x, r.z) * 2.0 + 0.8);
	vec3 neon = mix(vec3(0.20, 0.85, 1.0), vec3(1.0, 0.42, 0.62), smoothstep(0.3, 0.7, s));
	c = mix(c, neon, smoothstep(0.30, 0.06, abs(r.y - 0.12)) * (0.35 + 0.5 * s));
	return mix(c, vec3(0.30, 0.17, 0.08), smoothstep(0.02, -0.25, r.y));
}
void fragment() {
	vec4 t = texture(paint, UV);
	vec3 m = texture(mat, UV).rgb;
	// Couleurs denses : contraste et saturation remontés, sauf dans l'énergie.
	vec3 deep = t.rgb * mix(0.42, 1.0, smoothstep(0.02, 0.75, dot(t.rgb, vec3(0.33))));
	deep = max(vec3(0.0), mix(vec3(dot(deep, vec3(0.3, 0.55, 0.15))), deep, 1.22));
	t.rgb = mix(deep, t.rgb * t.rgb, t.a);
	vec3 q = texture(relief, UV).rgb * 2.0 - 1.0;
	q.z = sqrt(max(0.0, 1.0 - dot(q.xy, q.xy)));
	vec3 n = normalize(TANGENT * q.x + BINORMAL * q.y + NORMAL * q.z);
	NORMAL = n;
	vec3 a = mix(t.rgb, tint.rgb * (dot(t.rgb, vec3(0.33)) * 1.8 + 0.35 * smoothstep(0.4, 0.55, tint.a)), min(1.0, tint.a * 1.6) * (1.0 - t.a));
	ALBEDO = a * (1.0 - 0.35 * m.b) * (1.0 - 0.8 * t.a);
	ROUGHNESS = m.g;
	SPECULAR = 0.35;
	shine = 1.0 - m.g;
	hard = m.b;
	float f = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	vec3 mir = town(r) * mix(vec3(0.10 + 0.35 * f * f * f), a * 1.5 + 0.05, m.b) * shine * shine * m.r;
	// Énergie : veines qui remontent vers la bouche, plus vives juste après le tir.
	float flow = 0.5 + 0.5 * sin(spot.z * 34.0 - TIME * 5.0 + 1.6 * sin(spot.x * 40.0 + spot.y * 47.0 + TIME * 2.3));
	float beat = 0.72 + 0.5 * flow * flow + heat * 1.6;
	float red = tir * smoothstep(0.62, 1.0, spot.z / tip) * heat * heat * m.b * m.r * m.r * (1.0 - t.a) * (0.35 + 0.65 * smoothstep(0.1, 0.9, 1.0 - clamp(dot(n, VIEW), 0.0, 1.0)));
	ALBEDO *= 1.0 - 0.85 * min(1.0, red * 1.6);
	mir *= 1.0 - 0.85 * min(1.0, red * 1.6);
	float edge = smoothstep(0.62, 0.80, f + n.y * 0.10);
	EMISSION = a * base * 0.55 * (0.9 + 0.45 * n.y) * m.r * (1.0 - t.a) + mir * 0.42 + rim_col.rgb * rim_col.a * edge * 0.32
		+ mix(t.rgb, tint.rgb * dot(t.rgb, vec3(0.6)), min(1.0, tint.a * 2.5)) * t.a * power * beat * 3.4
		+ vec3(1.0, 0.13, 0.015) * red * 0.8;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float w = 0.18 * smoothstep(-0.55, -0.35, nl) + 0.55 * smoothstep(-0.10, 0.08, nl) + 0.38 * smoothstep(0.50, 0.68, nl);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * w / PI * 1.15;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(14.0, 90.0, shine));
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.25, 0.60, s) * shine * mix(vec3(0.35), ALBEDO * 2.2 + 0.12, hard);
}
