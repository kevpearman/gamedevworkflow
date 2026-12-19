shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back;

// Sprite-bake normal pass: view-space normal packed into RGB (x right, y up,
// z toward camera), the OpenGL-style convention Godot's 2D lights read.
// Unshaded values reach the PNG untouched under gl_compatibility (see
// depth_encode.gdshader).
//
// topdown: for the tilted top-down camera, write the normal in the 2D game's
// frame instead (x right, y = north/up the screen, z = up out of the floor),
// so a floor faces the viewer (0,0,1) and a south-facing wall points down
// the screen. 2D lights then light floors and walls the way the room reads.

uniform bool topdown = false;
uniform float elev_deg = 35.0;

void fragment() {
	// Interpolated vertex normals can tip slightly away from the camera at
	// silhouettes and on low-poly generated meshes; a visible surface can't
	// face away, so clamp z to the camera hemisphere and renormalise.
	vec3 n = NORMAL;
	n.z = max(n.z, 0.0);
	n = length(n) > 0.0001 ? normalize(n) : vec3(0.0, 0.0, 1.0);
	if (topdown) {
		float s = sin(radians(elev_deg));
		float c = cos(radians(elev_deg));
		n = vec3(n.x, s * n.y - c * n.z, c * n.y + s * n.z);
	}
	ALBEDO = n * 0.5 + 0.5;
}
