shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D glyph_atlas : filter_nearest, repeat_disable;
uniform vec2 cell_size = vec2(8.0, 12.0);
uniform bool colorize = true;
uniform float edge_strength = 0.55;
uniform float vignette = 0.20;
uniform bool show_source_image = false;
uniform float contrast = 1.05;
uniform float brightness = 0.07;
uniform float saturation = 1.05;
uniform vec3 background_color : source_color = vec3(0.008, 0.014, 0.021);

void fragment() {
    if (show_source_image) {
        COLOR = vec4(texture(screen_texture, SCREEN_UV).rgb, 1.0);
    } else {
        vec2 screen_px = SCREEN_UV / SCREEN_PIXEL_SIZE;
        vec2 cell = floor(screen_px / cell_size);
        vec2 center_px = cell * cell_size + cell_size * 0.5;
        vec2 half_pixel = SCREEN_PIXEL_SIZE * 0.5;
        vec2 center_uv = clamp(center_px * SCREEN_PIXEL_SIZE, half_pixel, vec2(1.0) - half_pixel);
        // Keep the proven screen capture + bitmap atlas architecture.
        // Five taps reduce dancing glyphs on thin geometry and during camera movement.
        vec2 offset = cell_size * SCREEN_PIXEL_SIZE * 0.23;
        vec3 center = texture(screen_texture, center_uv).rgb;
        vec3 right = texture(screen_texture, clamp(center_uv + vec2(offset.x, 0.0), half_pixel, vec2(1.0) - half_pixel)).rgb;
        vec3 left = texture(screen_texture, clamp(center_uv - vec2(offset.x, 0.0), half_pixel, vec2(1.0) - half_pixel)).rgb;
        vec3 up = texture(screen_texture, clamp(center_uv + vec2(0.0, offset.y), half_pixel, vec2(1.0) - half_pixel)).rgb;
        vec3 down = texture(screen_texture, clamp(center_uv - vec2(0.0, offset.y), half_pixel, vec2(1.0) - half_pixel)).rgb;
        vec3 source = center * 0.40 + (right + left + up + down) * 0.15;
        float edge = clamp(length(right-left)+length(up-down),0.0,1.0);
        float gray = dot(source, vec3(0.299, 0.587, 0.114));
        float luminance = clamp((gray - 0.5) * contrast + 0.5 + brightness, 0.0, 1.0);
        float glyph_id = floor(clamp(luminance + edge*edge_strength*0.35,0.0,1.0) * 9.0 + 0.5);
        if (gray < 0.045 && edge < 0.12) {
            glyph_id = 0.0;
        }
        vec2 local_uv = fract(screen_px / cell_size);
        vec2 glyph_uv = vec2((glyph_id + local_uv.x) / 10.0, local_uv.y);
        float mask = texture(glyph_atlas, glyph_uv).r;
        vec3 toned = clamp(mix(vec3(gray), source, saturation), vec3(0.0), vec3(1.0));
        vec3 ink = colorize ? pow(toned, vec3(0.65)) : vec3(0.88);
        ink = mix(ink, vec3(0.60,0.80,0.79),edge*edge_strength*0.32);
        ink *= 1.0-vignette*smoothstep(0.30,0.70,length(SCREEN_UV-vec2(0.5)));
        COLOR = vec4(mix(background_color, ink, smoothstep(0.42, 0.58, mask)), 1.0);
    }
}
