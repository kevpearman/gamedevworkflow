shader_type spatial;
render_mode unshaded;

// Bake pass: keeps only the lit cyan parts of a model (optic, spine, data
// lights) and paints everything else black, so the game can draw them glowing.
// Works on the model's own texture, so the bake's cyan rim light isn't caught.

uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec3 c = texture(albedo, UV).rgb * tint.rgb;
	float cyan = min(c.g, c.b) - c.r;
	ALBEDO = c * smoothstep(0.12, 0.35, cyan);
}
