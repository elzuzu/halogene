shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// Contour d'encre : la coque agrandie d'une épaisseur constante à l'écran, teintée par l'équipe.
#include "res://shaders/crush.gdshaderinc"
uniform float px = 1.6;
instance uniform vec4 rim_col : source_color, instance_index(1) = vec4(0.0);
void vertex() {
	if (wreck > 0.0) VERTEX = crush(VERTEX);
	vec4 c = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	c.xy += normalize(n.xy + vec2(1e-5)) * 2.0 / VIEWPORT_SIZE * px * (VIEWPORT_SIZE.y / 1080.0) * c.w;
	// Coque reculée en profondeur : seul le pourtour de la silhouette dépasse, pas chaque pli.
	vec4 far = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) - vec4(0.0, 0.0, 0.28, 0.0));
	c.z = far.z / far.w * c.w;
	POSITION = c;
}
void fragment() {
	ALBEDO = mix(vec3(0.006, 0.007, 0.012), rim_col.rgb, rim_col.a * 0.6);
}
