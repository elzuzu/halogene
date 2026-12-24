shader_type spatial;
render_mode cull_disabled;
// Matières des ouvrages : projection sur trois axes, relief, lueur qui répond au relais du quartier. Se découpe comme les immeubles.
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform float scale = 4.0;
uniform float metal = 0.0;
uniform float gloss = 0.0;
uniform vec3 glow = vec3(0.0);
uniform float base = 0.35;
uniform float pulse = 0.0;
instance uniform float cut = 200.0;
instance uniform float lit = 0.0;
instance uniform float seed = 0.0;
instance uniform vec3 org = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
varying float wy;
void vertex() { lp = VERTEX + org; ln = NORMAL; wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	if (wy > cut) discard;
	float edge = smoothstep(0.08, 0.0, cut - wy);
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.012, 0.022, 0.028);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = vec3(0.10, 0.42, 0.45) * edge * 0.8 + glow * 0.15;
	} else {
		vec3 b = pow(abs(normalize(ln)), vec3(6.0));
		b /= b.x + b.y + b.z;
		vec2 ux = vec2(lp.z, -lp.y) / scale, uy = lp.xz / scale, uz = vec2(lp.x, -lp.y) / scale;
		vec3 a = texture(tex, ux).rgb * b.x + texture(tex, uy).rgb * b.y + texture(tex, uz).rgb * b.z;
		vec4 nx = texture(nrm, ux), ny = texture(nrm, uy), nz = texture(nrm, uz);
		vec3 d = vec3(0.0, -(nx.y * 2.0 - 1.0), nx.x * 2.0 - 1.0) * b.x + vec3(ny.x * 2.0 - 1.0, 0.0, -(ny.y * 2.0 - 1.0)) * b.y + vec3(nz.x * 2.0 - 1.0, nz.y * 2.0 - 1.0, 0.0) * b.z;
		NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * (normalize(ln) + d * 0.7));
		ALBEDO = a * tint;
		METALLIC = metal;
		ROUGHNESS = clamp((nx.z * b.x + ny.z * b.y + nz.z * b.z) * (1.0 - gloss), 0.06, 0.95);
		EMISSION = glow * (base + lit * 0.9) * (0.35 + 0.8 * dot(a, vec3(0.33))) * (1.0 - pulse + pulse * (0.55 + 0.45 * sin(TIME * 1.7 + seed * 40.0)))
			+ (cut < 100.0 ? vec3(0.10, 0.42, 0.45) * edge * 1.2 : vec3(0.0));
	}
}
