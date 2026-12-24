shader_type spatial;
render_mode cull_disabled;
// Immeubles : façade (8 m x 3 étages), rez-de-chaussée, toit. Repère local, donc la texture suit la chute du bâtiment.
uniform sampler2D fac : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fac_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shop : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shop_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roof : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roof_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trim : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trim_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hvac : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D hvac_n : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D rooms : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float has_shop = 1.0;
uniform float bright = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float recess = 0.22;           // retrait des vitres, en mètres
instance uniform float cut = 200.0;
instance uniform float lit = 0.0;
instance uniform float seed = 0.0;
instance uniform vec3 org = vec3(0.0);
varying vec3 lp;
varying flat vec3 ln;
varying float wy;
varying vec3 kind;                     // blanc : murs et toit ; noir : corniches ; vert : machinerie

const float GROUND = 3.6;
const float STOREY = 2.9;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void vertex() {
	lp = VERTEX + org;
	ln = NORMAL;
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	kind = COLOR.rgb;
}

// Pièce vue en perspective derrière la vitre. p : position dans la pièce (0..1), d : regard (x, y, vers l'intérieur).
vec3 room(vec2 p, vec3 d, float id, float lod) {
	vec3 pos = vec3(p * 2.0 - 1.0, -1.0);
	vec3 inv = 1.0 / (d + vec3(0.0001));
	vec3 k = abs(inv) - pos * inv;
	pos += min(min(k.x, k.y), k.z) * d;
	float t = clamp(pos.z * 0.5 + 0.5, 0.0, 1.0);
	t = (1.0 - 1.0 / (t + 1.0)) * 2.0;
	vec2 q = pos.xy * mix(1.0, 0.5, t) * 0.5 + 0.5;
	q = clamp(vec2(q.x, 1.0 - q.y), 0.02, 0.98);
	float c = floor(id * 8.0);
	return textureLod(rooms, (vec2(mod(c, 4.0), floor(c / 4.0)) + q) / vec2(4.0, 2.0), lod).rgb;
}

void fragment() {
	if (wy > cut) discard;
	vec3 n = abs(ln);
	float edge = smoothstep(0.07, 0.0, cut - wy);
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.012, 0.022, 0.028);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = vec3(0.10, 0.42, 0.45) * edge * 0.8;
	} else {
		// Repère de la face : T vers la droite du mur vu de face, B vers le haut.
		vec3 T, B;
		if (n.y > 0.5) { T = vec3(1.0, 0.0, 0.0); B = vec3(0.0, 0.0, -1.0); }
		else { B = vec3(0.0, 1.0, 0.0); T = cross(B, ln); }
		vec2 uv = vec2(dot(lp, T), dot(lp, B));
		mat3 mv = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
		vec3 look = -VIEW * mv;                      // regard dans le repère local
		vec3 d = vec3(dot(look, T), dot(look, B), max(-dot(look, ln), 0.05));
		float nz = texture(noise, lp.xz / 37.0 + lp.y / 61.0 + seed).r;
		vec4 a; vec4 nm;
		float glass = 0.0;
		vec3 em = vec3(0.0);
		float wet = 0.0;
		if (kind.r < 0.5) {
			if (kind.g > 0.5) { a = texture(hvac, UV); nm = texture(hvac_n, UV); a.rgb *= 0.8; }
			else { a = texture(trim, uv / 5.0); nm = texture(trim_n, uv / 5.0); }
			wet = n.y;
		} else if (n.y > 0.5) {
			vec2 r = lp.xz / 8.0;
			float q = floor(seed * 4.0);
			if (q > 0.5) r = vec2(-r.y, r.x);
			if (q > 1.5) r = vec2(-r.y, r.x);
			if (q > 2.5) r = vec2(-r.y, r.x);
			a = texture(roof, r); nm = texture(roof_n, r);
			if (q > 0.5) nm.xy = vec2(0.5) + (nm.xy - 0.5) * 0.8;
			a.rgb *= 0.7 + 0.6 * nz;
			wet = smoothstep(0.47, 0.6, texture(noise, lp.xz / 19.0 + seed).r);
		} else {
			bool g = has_shop > 0.5 && lp.y < GROUND;
			vec2 size = g ? vec2(8.0, GROUND) : vec2(8.0, STOREY * 3.0);
			float up = lp.y - GROUND + STOREY * floor(seed * 3.0);
			float flip = step(0.5, fract(seed * 13.7)) * 2.0 - 1.0;
			vec2 m = vec2(uv.x * flip, g ? lp.y : up);
			vec2 st = vec2(m.x, -m.y) / size;
			vec2 shift = clamp(d.xy / d.z, -2.5, 2.5) * recess * vec2(flip, 1.0);
			vec2 st2 = st + vec2(shift.x, -shift.y) / size;
			vec2 dx = dFdx(st); vec2 dy = dFdy(st);
			if (g) { a = textureGrad(shop, st, dx, dy); nm = textureGrad(shop_n, st, dx, dy); }
			else { a = textureGrad(fac, st, dx, dy); nm = textureGrad(fac_n, st, dx, dy); }
			nm.x = 0.5 + (nm.x - 0.5) * flip;
			float back = g ? textureGrad(shop, st2, dx, dy).a : textureGrad(fac, st2, dx, dy).a;
			// Tableau de fenêtre : ce qu'on voit de l'épaisseur du mur quand la vitre est masquée.
			float reveal = a.a * (1.0 - back);
			glass = a.a * back;
			vec2 bay = g ? vec2(4.0, GROUND) : vec2(2.0, STOREY);
			vec2 w = (vec2(m.x, m.y) + shift) / bay;
			vec2 id = floor(w);
			float side = n.x > 0.5 ? 7.0 : 3.0;
			side += dot(ln, vec3(1.0)) * 1.3 + (g ? 50.0 : 0.0);
			float h = h21(id + floor(seed * 97.0) + side);
			float h2 = h21(id * 1.7 + floor(seed * 53.0) + side + 0.37);
			float h3 = h21(id * 2.3 + side + 4.1);
			float on = smoothstep(h - 0.06, h + 0.06, lit * (g ? 0.92 : 0.66)) + step(h, 0.05) * 0.5;
			float lod = clamp(log2(max(length(dx), length(dy)) * size.x / bay.x * 512.0), 0.0, 8.0);
			vec3 inside = room(fract(w), normalize(vec3(d.x * flip / bay.x * 0.8, d.y / bay.y * 0.42, d.z / 2.4)), h2, lod);
			// Stores et rideaux sur une partie des fenêtres.
			float blind = step(0.74, h3) * step(0.35 + 0.5 * fract(h3 * 9.0), fract(w.y)) * (g ? 0.0 : 1.0);
			inside = mix(inside, vec3(0.34, 0.25, 0.16) * (0.8 + 0.2 * sin(w.y * 90.0)), blind * 0.85);
			inside = pow(inside, vec3(1.25));
			em = inside * glass * on * mix(2.4, 6.0, fract(h2 * 7.0)) * (g ? 1.2 : 1.0);
			em += vec3(0.02, 0.05, 0.09) * inside * glass * (1.0 - min(on, 1.0));
			a.rgb = mix(a.rgb, vec3(0.05, 0.055, 0.06) + em * 0.02, reveal);
			em += inside * a.a * (1.0 - back) * on * 0.35;
			// Coulures d'eau le long du mur.
			wet = 0.55 * smoothstep(0.52, 0.75, texture(noise, vec2(uv.x / 5.0 + seed, lp.y / 70.0)).r);
			a.rgb *= (0.78 + 0.44 * nz) * mix(0.6, 1.0, smoothstep(0.0, 1.4, lp.y));
		}
		a.rgb *= bright * tint;
		vec3 t = vec3(nm.xy * 2.0 - 1.0, 0.0);
		t.xy *= (1.0 - glass) * (1.0 - wet * n.y * 0.85) * (kind.r < 0.5 && kind.g < 0.5 ? 0.45 : 0.8);
		t.z = sqrt(max(0.05, 1.0 - dot(t.xy, t.xy)));
		NORMAL = normalize(mv * (T * t.x + B * t.y + ln * t.z));
		ALBEDO = mix(a.rgb * mix(1.0, 0.5, wet), vec3(0.012, 0.016, 0.02), glass);
		ROUGHNESS = mix(mix(nm.z, n.y > 0.5 ? 0.07 : 0.3, wet), 0.07, glass);
		SPECULAR = mix(0.5, 0.85, max(glass, wet * 0.6));
		AO = nm.a;
		AO_LIGHT_AFFECT = 0.4;
		EMISSION = em + (cut < 100.0 ? vec3(0.10, 0.42, 0.45) * edge * 1.2 : vec3(0.0));
	}
}
