shader_type canvas_item;

// Depth-plate occlusion.
//
// The character is drawn in the z = 0 plane. For each fragment we look up how
// far the baked scene is at that plate pixel, work out how far the character
// would be at the same pixel, and discard if the scene is nearer.
//
// The character's own depth is not a constant: the camera is tilted, so a
// fragment higher up the plate sits further away. Under an orthographic
// projection that relationship stays linear, which is why this is two
// uniforms and a multiply-add rather than a matrix.

uniform sampler2D depth_plate : filter_nearest, hint_default_white;
uniform vec2 plate_origin = vec2(0.0, 0.0);
uniform vec2 plate_size = vec2(1400.0, 400.0);
uniform float depth_at_row0 = 0.0;
uniform float depth_per_row = 0.0;
// Guards against the character self-occluding on its own plane. One 8-bit
// step is 1/255; a few steps of slack costs nothing and avoids shimmer.
uniform float bias : hint_range(0.0, 0.05) = 0.006;
uniform bool debug_tint = false;

varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 pp = v_world - plate_origin;
	vec2 uv = pp / plate_size;
	if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
		float scene_d = texture(depth_plate, uv).r;
		float self_d = depth_at_row0 + pp.y * depth_per_row;
		if (scene_d < self_d - bias) {
			discard;
		}
		if (debug_tint) {
			COLOR.rgb = mix(COLOR.rgb, vec3(scene_d), 0.85);
		}
	}
}
