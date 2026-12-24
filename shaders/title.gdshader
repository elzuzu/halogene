shader_type canvas_item;
// Voile du titre : bord gauche assombri pour les menus, brume lente, vignette.
float h(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1,0)), f.x), mix(h(i + vec2(0,1)), h(i + vec2(1,1)), f.x), f.y); }
void fragment(){
	vec2 q = UV * vec2(5.0, 3.0);
	float m = n(q + vec2(TIME * 0.05, 0.0)) * 0.6 + n(q * 2.1 - vec2(TIME * 0.08, 0.0)) * 0.4;
	float fog = smoothstep(0.35, 1.0, m) * smoothstep(0.35, 0.95, UV.y) * 0.30;
	float side = smoothstep(0.55, 0.0, UV.x) * 0.72;
	float vig = smoothstep(0.55, 1.05, length((UV - 0.5) * vec2(1.0, 1.1))) * 0.6;
	float dark = max(side, vig);
	COLOR = vec4(mix(vec3(0.0, 0.012, 0.02), vec3(0.32, 0.45, 0.62), fog / max(fog + dark, 0.001)), clamp(dark + fog, 0.0, 0.93));
}
