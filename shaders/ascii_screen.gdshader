shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform sampler2D glyph_atlas : filter_nearest;
uniform vec2 cell_size = vec2(12.0, 18.0);
uniform bool colorize = true;
uniform bool show_source_image = false;
uniform float contrast = 1.15;
uniform float brightness = 0.06;
uniform float saturation = 1.0;
uniform vec3 background_color : source_color = vec3(0.008, 0.012, 0.018);
uniform float glyph_softness = 0.08;

void fragment() {
    // Diagnostic path: display the captured viewport without ASCII processing.
    // This distinguishes a screen-capture problem from an atlas/glyph problem.
    vec3 direct_source = texture(screen_texture, SCREEN_UV).rgb;
    if (show_source_image) {
        COLOR = vec4(direct_source, 1.0);
        } else {

    vec2 screen_px = SCREEN_UV / SCREEN_PIXEL_SIZE;
    vec2 cell = floor(screen_px / cell_size);
    vec2 cell_center_px = cell * cell_size + cell_size * 0.5;
    vec2 sample_uv = cell_center_px * SCREEN_PIXEL_SIZE;

    vec3 source = texture(screen_texture, sample_uv).rgb;
    float luminance = dot(source, vec3(0.299, 0.587, 0.114));
    float adjusted_luminance = clamp((luminance - 0.5) * contrast + 0.5 + brightness, 0.0, 1.0);

    float glyph_id = floor(adjusted_luminance * 9.0 + 0.5);
    float atlas_x = mod(glyph_id, 10.0);
    vec2 local_uv = fract(screen_px / cell_size);
    vec2 glyph_uv = vec2((atlas_x + local_uv.x) / 10.0, local_uv.y);

    float glyph_sample = texture(glyph_atlas, glyph_uv).r;
    float glyph_mask = smoothstep(0.5 - glyph_softness, 0.5 + glyph_softness, glyph_sample);

    float gray = dot(source, vec3(0.299, 0.587, 0.114));
    vec3 graded_color = mix(vec3(gray), source, saturation);
    vec3 ink_color = colorize ? graded_color : vec3(0.88);
    COLOR = vec4(mix(background_color, ink_color, glyph_mask), 1.0);
    }
}
