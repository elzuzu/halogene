// Battement d'ailes, pattes et chute, communs au corps et au contour. Sommet : r aile, g œil, b patte.
uniform float beat = 20.0;
uniform float swing = 0.95;
vec3 pose(vec3 p, vec4 k, vec4 q, float t, out float fold) {
	float a = 0.0;
	fold = 0.0;
	if (k.r > 0.05) {
		float s = p.x < 0.0 ? -1.0 : 1.0;
		float w = sin(t * beat + q.x * 6.283 - (k.r < 0.8 ? 0.55 : 0.0) - abs(p.x) * 0.5);
		a = mix(w * swing + 0.22, 1.25, max(q.z, step(1.5, q.w) * 0.75));
		float x = abs(p.x);
		p = vec3(s * x * cos(a), p.y + x * sin(a), p.z);
		fold = a * s;
	}
	if (k.b > 0.5) {
		float s = sin(t * beat * 0.7 + q.x * 6.283 + p.z * 9.0 + (p.x > 0.0 ? 3.14 : 0.0));
		p += vec3(0.0, max(0.0, s) * 0.10, s * 0.10) * smoothstep(0.1, 0.4, abs(p.x)) * (1.0 - q.z);
	}
	return p;
}
