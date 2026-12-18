shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back;

// Sprite-bake normal pass: view-space normal packed into RGB (x right, y up,
// z toward camera), the OpenGL-style convention Godot's 2D lights read.
// Unshaded values reach the PNG untouched under gl_compatibility (see
// depth_encode.gdshader).

void fragment() {
	ALBEDO = NORMAL * 0.5 + 0.5;
}
