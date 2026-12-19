shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back;

// Sprite-bake normal pass: view-space normal packed into RGB (x right, y up,
// z toward camera), the OpenGL-style convention Godot's 2D lights read.
// Unshaded values reach the PNG untouched under gl_compatibility (see
// depth_encode.gdshader).

void fragment() {
	// Interpolated vertex normals can tip slightly away from the camera at
	// silhouettes and on low-poly generated meshes; a visible surface can't
	// face away, so clamp z to the camera hemisphere and renormalise.
	vec3 n = NORMAL;
	n.z = max(n.z, 0.0);
	n = length(n) > 0.0001 ? normalize(n) : vec3(0.0, 0.0, 1.0);
	ALBEDO = n * 0.5 + 0.5;
}
