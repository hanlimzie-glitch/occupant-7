shader_type canvas_item;
render_mode unshaded;
// Lucidity post-process. Driven by a single `intensity` uniform (0 = clear,
// 1 = false reality). Chains: edge warp, chromatic aberration, desaturation,
// vignette, film grain. See docs/08_ART_BIBLE.md §8 and docs/07_UI_UX.md §3.
// Works in the GL Compatibility renderer.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
// Comfort multipliers (accessibility): set to 0 to disable an effect.
uniform float warp_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float aberration_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float grain_enabled : hint_range(0.0, 1.0) = 1.0;

// Base strengths (scaled by intensity at runtime).
uniform float vignette_strength : hint_range(0.0, 2.0) = 1.15;
uniform float aberration_strength : hint_range(0.0, 4.0) = 1.6;
uniform float warp_strength : hint_range(0.0, 0.05) = 0.012;
uniform float grain_strength : hint_range(0.0, 1.0) = 0.14;
uniform float desaturation_strength : hint_range(0.0, 1.0) = 0.9;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - 0.5;
	float dist = length(centered);
	float t = TIME;

	// --- Edge warp: reality "breathing" near the edges -----------------------
	float warp_amt = warp_strength * intensity * warp_enabled;
	vec2 warp_offset = centered * sin(t * 2.0 + dist * 22.0) * warp_amt;
	vec2 wuv = uv + warp_offset;

	// --- Chromatic aberration: grows toward edges ---------------------------
	float ab = aberration_strength * intensity * aberration_enabled * dist * 0.01;
	vec2 dir = normalize(centered + vec2(0.0001));
	vec3 col;
	col.r = texture(screen_tex, wuv + dir * ab).r;
	col.g = texture(screen_tex, wuv).g;
	col.b = texture(screen_tex, wuv - dir * ab).b;

	// --- Desaturation -------------------------------------------------------
	float gray = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(gray), desaturation_strength * intensity);

	// --- Vignette -----------------------------------------------------------
	float vig = smoothstep(0.85, 0.25, dist * vignette_strength);
	col *= mix(1.0, vig, intensity);

	// --- Film grain ---------------------------------------------------------
	float g = hash(FRAGCOORD.xy + vec2(t * 57.0, t * 31.0)) - 0.5;
	col += g * grain_strength * intensity * grain_enabled;

	COLOR = vec4(col, 1.0);
}
