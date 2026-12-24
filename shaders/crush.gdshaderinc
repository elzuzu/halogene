// Tôle froissée d'une épave, partagée par la peinture et le contour.
instance uniform float wreck : instance_index(4) = 0.0;
vec3 crush(vec3 p) {
	vec3 q = p * 2.1;
	vec3 w = vec3(sin(q.y * 2.3 + q.z * 1.7), sin(q.x * 1.9 + q.z * 2.6), sin(q.x * 2.7 + q.y * 1.3)) + 0.5 * vec3(sin(q.z * 5.1), sin(q.x * 4.3 + 1.0), sin(q.y * 4.7 + 2.0));
	p += w * vec3(0.10, 0.12, 0.10) * wreck;
	p.y -= wreck * 0.16 * max(p.y, 0.0) * (0.6 + 0.4 * w.x);
	return p;
}
