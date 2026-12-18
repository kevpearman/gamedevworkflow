shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// Writes linear camera distance, normalised into a window chosen to cover just
// the room's depth range, so 8 bits of grey is ample precision. Verified
// empirically: with an unshaded shader under gl_compatibility the value
// reaches the PNG untouched (0.5 in -> 128 out).

uniform float z_near_enc = 200.0;
uniform float z_far_enc = 360.0;

varying float v_dist;

void vertex() {
	v_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float d = clamp((v_dist - z_near_enc) / (z_far_enc - z_near_enc), 0.0, 1.0);
	ALBEDO = vec3(d);
}
