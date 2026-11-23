shader_type canvas_item;
render_mode unshaded;

// 干净的手绘卡通水：实色分层 + 少量流动水线，不用密集噪声把水弄脏。
uniform vec4 top_color : source_color = vec4(0.50, 0.80, 0.90, 1.0);
uniform vec4 mid_color : source_color = vec4(0.30, 0.58, 0.76, 1.0);
uniform vec4 deep_color : source_color = vec4(0.10, 0.28, 0.44, 1.0);
uniform vec4 light_color : source_color = vec4(0.86, 0.97, 1.0, 1.0);
uniform float waterline = 0.5;
uniform float warm = 0.0;
uniform float scroll = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	// 水线：轻微噪声 + 低频起伏，幅度很小。
	float edge = waterline
		+ 0.004 * sin(uv.x * 18.0 + t * 1.2)
		+ 0.002 * (vnoise(vec2(uv.x * 6.0, t * 0.5)) - 0.5);
	if (uv.y < edge) {
		COLOR = vec4(0.0);
	} else {
		float d = clamp((uv.y - edge) / (1.0 - edge), 0.0, 1.0);
		// 干净的三段实色，只有很窄的软过渡。
		vec3 col = top_color.rgb;
		col = mix(col, mid_color.rgb, smoothstep(0.10, 0.22, d));
		col = mix(col, deep_color.rgb, smoothstep(0.45, 0.62, d));
		// 水面下的亮带：贴着水线的一层浅色，不是满屏噪点。
		col = mix(col, light_color.rgb,
			(1.0 - smoothstep(edge, edge + 0.09, uv.y)) * 0.16);
		// 三条很淡的流动水线：噪声只做位移，不加纹理噪声。
		for (int k = 0; k < 3; k++) {
			float yy = 0.58 + float(k) * 0.13
				+ 0.012 * sin(uv.x * (10.0 + float(k) * 3.0) + t * 0.9 + float(k) * 1.7);
			yy += 0.018 * (vnoise(vec2(uv.x * 4.0 + float(k) * 7.0, t * 0.25)) - 0.5);
			float w = 1.0 - smoothstep(0.0, 0.006, abs(uv.y - yy));
			col = mix(col, light_color.rgb, w * 0.07);
		}
		// Z3 落日暖反射：只压一层很淡的暖色。
		col = mix(col, vec3(0.74, 0.52, 0.54), warm * 0.30 * smoothstep(0.0, 0.55, d));
		COLOR = vec4(col, 1.0);
	}
}
