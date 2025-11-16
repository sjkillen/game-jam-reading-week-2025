// Based on https://docs.godotengine.org/en/latest/tutorials/shaders/advanced_postprocessing.html
// NOTE: shader will not work for RENDERER_COMPATIBILITY (different ndc and accessing depth texture outside main function
shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D screen_texture : hint_screen_texture;
uniform sampler2D depth_texture : hint_depth_texture;
uniform sampler2D normal_rougness_texture : hint_normal_roughness_texture, filter_nearest;
uniform float size = 10.0;
uniform float combined_threshold = 0.05;
uniform float combined_ceiling = 20.0;
uniform float mul = 0.5;

uniform sampler2D ww;


#define NUM_SAMPLES 8

vec3 get_depth_ndc(vec2 screen_uv) {
	float depth = texture(depth_texture, screen_uv).x;
	vec3 ndc = vec3(screen_uv * 2.0 - 1.0, depth);
	return ndc;
}

float get_viewspace_depth(vec3 depth_ndc, mat4 inv_projection_matrix) {
	vec4 view = inv_projection_matrix * vec4(depth_ndc, 1.0);
	view.xyz /= view.w;
	float linear_depth = -view.z;
	return linear_depth;
}

float get_depth(vec2 screen_uv, mat4 inv_projection_matrix) {
	vec3 ndc = get_depth_ndc(screen_uv);
	float depth = get_viewspace_depth(ndc, inv_projection_matrix);
	return  texture(depth_texture, screen_uv).x;
}

vec3 get_norm(vec2 screen_uv) {
	vec3 norm = texture(normal_rougness_texture, screen_uv).xyz;
	return norm;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
    	//POSITION = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
}



vec2 offset_uv(vec2 uv, float offset_x, float offset_y) {
	return vec2(
		clamp(uv.x + offset_x, 0.0, 1.0 - 0.001),
		clamp(uv.y + offset_y, 0.0, 1.0 - 0.001)
	);
}

void fragment() {
	vec2 texel_size = 1.0 * size / VIEWPORT_SIZE.xy;
	vec2 uvs[NUM_SAMPLES];
	
	vec2 uv;
		uv = SCREEN_UV;

	uvs[0] = offset_uv(uv, texel_size.x, 0.0);
	uvs[1] = offset_uv(uv, texel_size.x, texel_size.y);
	uvs[2] = offset_uv(uv, 0.0, texel_size.y);
	uvs[3] = offset_uv(uv, -texel_size.x, texel_size.y);
	uvs[4] = offset_uv(uv, -texel_size.x, 0.0);
	uvs[5] = offset_uv(uv, -texel_size.x, -texel_size.y);
	uvs[6] = offset_uv(uv, 0.0, -texel_size.y);
	uvs[7] = offset_uv(uv, texel_size.x, -texel_size.y);

	float depth_diff = 0.0;
	float center_depth = get_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 center_norm = get_norm(SCREEN_UV);
	float nearest_depth = center_depth;
	vec2 nearest_uv = SCREEN_UV;
	vec3 original;
	 original = texture(screen_texture, SCREEN_UV).rgb;
	float norm_diff = 0.0;
	for (int i = 0; i < NUM_SAMPLES; i++) {
		float depth = texture(depth_texture, uvs[i]).r;
		depth = get_depth(uvs[i], INV_PROJECTION_MATRIX);
		depth_diff += center_depth - depth;

		vec3 norm = get_norm(uvs[i]);
		norm_diff += distance(center_norm, norm);

		if (depth < nearest_depth) {
			nearest_depth = depth;
			nearest_uv = uvs[i];
		}
	}
	float combo = depth_diff + norm_diff;
	combo -= combined_threshold;
	combo /= combined_ceiling;

	float w = clamp(combo*1., 0.0, 1.0);
	//w = texture(ww, vec2(w)).r;
	ALBEDO = mix(original, vec3(1.0), w);
}

