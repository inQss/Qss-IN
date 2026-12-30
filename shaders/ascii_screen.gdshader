shader_type canvas_item;
render_mode unshaded;

// One captured frame, two independent sampling grids. No second screen readback,
// compute shader, or Forward+ dependency. Keep the explicit BackBufferCopy.
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D glyph_atlas : filter_nearest, repeat_disable;
uniform vec2 cell_size = vec2(10.0, 16.0);
uniform bool colorize = true;
uniform bool detail_enabled = true;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.83;
uniform float edge_strength = 0.55;
uniform float vignette = 0.08;
uniform bool show_source_image = false;
uniform float contrast = 1.05;
uniform float brightness = 0.11;
uniform float saturation = 1.12;
// Shadow/haze palette shifts gently when crossing into the Silent Forum.
uniform vec3 shadow_ink = vec3(0.25, 0.52, 0.51);
uniform vec3 light_ink = vec3(0.80, 0.97, 0.89);
uniform vec3 background_color = vec3(0.030, 0.052, 0.061);
uniform vec3 warm_ink = vec3(1.0, 0.68, 0.34);

float luma(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 tap(vec2 uv, vec2 px) {
    return texture(screen_texture, clamp(uv, px * 0.5, vec2(1.0) - px * 0.5)).rgb;
}

float glyph(float id, vec2 local_uv) {
    // Stay inside each 16x20 atlas tile even at fractional cell sizes.
    vec2 tile_uv = (vec2(0.5) + local_uv * vec2(15.0, 19.0)) / vec2(16.0, 20.0);
    return texture(glyph_atlas, vec2((id + tile_uv.x) / 10.0, tile_uv.y)).r;
}

vec3 ink_color(vec3 src, float level) {
    vec3 neutral = mix(shadow_ink, light_ink, smoothstep(0.10, 0.85, level));
    float warm = smoothstep(0.015, 0.28, src.r - src.b);
    vec3 hue = clamp(mix(vec3(luma(src)), src, saturation), vec3(0.0), vec3(1.0));
    // Keep material colors: cyan resonance, ivory armor, copper fire, red threats.
    vec3 mapped = mix(neutral, pow(hue, vec3(0.60)), 0.64);
    mapped = mix(mapped, warm_ink * (0.50 + level * 0.50), warm * 0.42);
    return colorize ? mapped : vec3(0.76 + level * 0.20);
}

void fragment() {
    if (show_source_image) {
        COLOR = vec4(texture(screen_texture, SCREEN_UV).rgb, 1.0);
    } else {
        vec2 screen_px = SCREEN_UV / SCREEN_PIXEL_SIZE;
        vec2 grid = max(cell_size, vec2(2.0));
        vec2 coarse = (floor(screen_px / grid) + 0.5) * grid * SCREEN_PIXEL_SIZE;
        vec2 stride = grid * SCREEN_PIXEL_SIZE * 0.25;
        vec3 c = tap(coarse, SCREEN_PIXEL_SIZE);
        vec3 r = tap(coarse + vec2(stride.x, 0.0), SCREEN_PIXEL_SIZE);
        vec3 l = tap(coarse - vec2(stride.x, 0.0), SCREEN_PIXEL_SIZE);
        vec3 u = tap(coarse - vec2(0.0, stride.y), SCREEN_PIXEL_SIZE);
        vec3 d = tap(coarse + vec2(0.0, stride.y), SCREEN_PIXEL_SIZE);
        vec3 source = c * 0.40 + (r+l+u+d) * 0.15;
        float gray = luma(source);
        float edge = clamp(length(r-l) + length(u-d), 0.0, 1.0);
        float level = clamp((gray-0.5)*contrast + 0.5 + brightness, 0.0, 1.0);
        float id = floor(clamp(level + edge*edge_strength*0.32, 0.0, 1.0)*9.0 + 0.5);
        // Keep deep sky and fog sparse rather than filling them with a noisy carpet.
        if (gray < 0.07 && edge < 0.10) { id = 0.0; }
        float structure = glyph(id, fract(screen_px/grid));
        vec3 base_ink = ink_color(source, level) * (0.76 + 0.24 * level);
        vec3 paper = background_color + source * (colorize ? 0.17 : 0.0);
        if (!colorize) { paper = vec3(luma(background_color)); }
        vec3 result = mix(paper, base_ink, structure);

        if (detail_enabled) {
            // Half-size, offset grid. Samples local detail instead of repeating
            // the coarse glyph. Real distance fog in the world reduces its signal.
            vec2 fine_grid = grid * 0.5;
            vec2 fine_coords = screen_px / fine_grid + vec2(0.25, 0.25);
            vec2 fine_center = (floor(fine_coords) + 0.25) * fine_grid * SCREEN_PIXEL_SIZE;
            vec2 fine_stride = fine_grid * SCREEN_PIXEL_SIZE * 0.32;
            vec3 f = tap(fine_center, SCREEN_PIXEL_SIZE);
            vec3 fx = tap(fine_center + vec2(fine_stride.x, 0.0), SCREEN_PIXEL_SIZE);
            vec3 fy = tap(fine_center + vec2(0.0, fine_stride.y), SCREEN_PIXEL_SIZE);
            float horizontal = length(f-fx);
            float vertical = length(f-fy);
            float variation = length(f-source);
            float local_edge = clamp(max(horizontal, vertical) * 1.65 + variation, 0.0, 1.0);
            float fg = luma(f);
            float visible = smoothstep(0.055, 0.19, fg);
            float signal = smoothstep(0.045, 0.25, local_edge) * visible;
            float glint = smoothstep(0.35, 0.83, fg) * 0.42;
            float strength = clamp(signal * 0.94 + glint, 0.0, 1.0);
            // Directional fine marks: colon/dash for edges, plus/star for highlights.
            float fine_id = 1.0;
            if (local_edge > 0.075) { fine_id = horizontal > vertical ? 2.0 : 3.0; }
            if (local_edge > 0.28) { fine_id = 5.0; }
            if (fg > 0.75 && local_edge > 0.20) { fine_id = 6.0; }
            float fine_mask = glyph(fine_id, fract(fine_coords));
            vec3 fine_ink = mix(ink_color(f, fg), colorize ? light_ink : vec3(1.0), 0.24);
            // Fine detail inhabits the negative space and never erases structure.
            float fine_alpha = fine_mask * strength * detail_strength * (1.0 - structure * 0.88);
            result = mix(result, fine_ink, fine_alpha);
        }
        float shade = 1.0 - vignette * smoothstep(0.28, 0.72, length(SCREEN_UV - vec2(0.5)));
        COLOR = vec4(clamp(result * shade, vec3(0.0), vec3(1.0)), 1.0);
    }
}
