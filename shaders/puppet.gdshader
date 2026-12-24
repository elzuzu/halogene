shader_type spatial;
render_mode cull_disabled;
// Personnage peint : lumière en plans nets, reflet découpé, liseré d'équipe.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform float gloss = 0.35;
instance uniform vec4 tint : source_color, instance_index(0) = vec4(1.0, 1.0, 1.0, 0.0);
instance uniform vec4 rim_col : source_color, instance_index(1) = vec4(0.0);
instance uniform float base : instance_index(2) = 0.05;
instance uniform float power : instance_index(3) = 1.0;
#include "res://shaders/crush.gdshaderinc"
varying float sheen;
varying vec3 spot;
void vertex() {
	spot = VERTEX;
	if (wreck > 0.0) VERTEX = crush(VERTEX);
}
void fragment() {
	vec4 t = texture(paint, UV);
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) n = -n;
	{
		// Relief tiré de la peinture : les traits et les coutures accrochent la lumière.
		vec2 px = 1.0 / vec2(textureSize(paint, 0));
		float h = dot(t.rgb, vec3(0.33));
		float hx = dot(texture(paint, UV + dFdx(UV) * 1.2).rgb, vec3(0.33)) - h;
		float hy = dot(texture(paint, UV + dFdy(UV) * 1.2).rgb, vec3(0.33)) - h;
		n = normalize(n - vec3(hx, -hy, 0.0) * 0.9);
	}
	NORMAL = n;
	// Teinte légère : recolore le tissu ; forte (coup reçu) : éclair clair.
	vec3 a = mix(t.rgb, tint.rgb * (dot(t.rgb, vec3(0.33)) * 1.8 + 0.35 * smoothstep(0.4, 0.55, tint.a)), min(1.0, tint.a * 1.6) * (1.0 - t.a));
	if (wreck > 0.0) {
		// Brûlé : suie, rouille, quelques éclats de peinture.
		float r = 0.0;
		vec3 q = spot * 3.1;
		for (int i = 0; i < 4; i++) {
			q = vec3(q.y * 1.7 + 1.3, q.z * 1.9 - q.x * 0.6, q.x * 1.8 + q.y * 0.5);
			r += sin(q.x + sin(q.z)) * sin(q.y) * pow(0.72, float(i));
		}
		r = r * 0.3 + 0.5;
		float g = dot(a, vec3(0.33));
		a = mix(a, mix(vec3(0.012, 0.011, 0.012), vec3(0.085, 0.032, 0.014), smoothstep(0.5, 0.95, r)) * (0.45 + g * 3.0), wreck * 0.88);
	}
	ALBEDO = a;
	ROUGHNESS = 0.7;
	SPECULAR = 0.35;
	sheen = gloss * smoothstep(0.02, 0.4, dot(a, vec3(0.33)) + 0.15);
	float f = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float edge = smoothstep(0.62, 0.80, f + n.y * 0.10);
	EMISSION = a * base * (0.75 + 0.45 * n.y) + rim_col.rgb * rim_col.a * edge * 0.32 + mix(t.rgb, tint.rgb * dot(t.rgb, vec3(0.6)), min(1.0, tint.a * 2.5)) * t.a * power * (1.0 - wreck) * 3.2;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	// Deux plans : ombre propre, lumière franche, avec une bascule courte.
	float w = 0.18 * smoothstep(-0.55, -0.35, nl) + 0.55 * smoothstep(-0.08, 0.06, nl) + 0.38 * smoothstep(0.52, 0.66, nl);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * w / PI * 1.15;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 38.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.35, 0.55, s) * sheen * 0.35;
}
