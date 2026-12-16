shader_type canvas_item;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform float desaturate_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 burn_color : source_color = vec4(0.722, 0.102, 0.322, 1.0);
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform bool use_noise_tex = false;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float smooth_noise(vec2 uv) {
	vec2 gv = uv * vec2(18.0, 26.0);
	vec2 id = floor(gv);
	vec2 f = fract(gv);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(id);
	float b = hash21(id + vec2(1.0, 0.0));
	float c = hash21(id + vec2(0.0, 1.0));
	float d = hash21(id + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 grey = vec3(luma * 0.76, luma * 0.80, luma * 0.85);
	vec3 base_rgb = mix(tex.rgb, grey, desaturate_amount);

	float n = use_noise_tex ? texture(noise_tex, UV * vec2(1.3, 1.8)).r : smooth_noise(UV);
	float edge = step(dissolve_amount * 1.02, n);
	float ember = smoothstep(dissolve_amount - 0.09, dissolve_amount, n) * (1.0 - step(dissolve_amount + 0.025, n));
	vec3 final_rgb = mix(base_rgb, burn_color.rgb, ember * step(0.01, dissolve_amount));
	COLOR = vec4(final_rgb, tex.a * edge) * COLOR;
}
