// Bake-side: writes each surface's height above the wall plane (world z,
// 0..16 game pixels) as grey. The camera is a fixed front-on ortho, so every
// face it sees points at it and a direct normal pass would be flat;
// bake/build_kit_atlas.py derives the normal map from this height instead.
shader_type spatial;
render_mode unshaded, cull_back;

varying float world_z;

void vertex() {
	world_z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	// Unshaded in the Compatibility renderer stores ALBEDO bytes as given
	// (checked with a flat test value).
	ALBEDO = vec3(clamp(world_z / 16.0, 0.0, 1.0));
}
