shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform sampler2D glyph_atlas : filter_nearest;
uniform vec2 cell_size = vec2(9.0, 14.0);
uniform bool colorize = true;

void fragment() {
    vec2 screen_px = SCREEN_UV / SCREEN_PIXEL_SIZE;
    vec2 cell = floor(screen_px / cell_size);
    vec2 cell_center_px = cell * cell_size + cell_size * 0.5;
    vec2 sample_uv = cell_center_px * SCREEN_PIXEL_SIZE;
    vec3 source = texture(screen_texture, sample_uv).rgb;
    float lum = dot(source, vec3(0.299, 0.587, 0.114));
    float glyph_id = floor(clamp(lum, 0.0, 0.999) * 10.0);
    float atlas_x = mod(glyph_id, 10.0);
    vec2 local_px = mod(screen_px, cell_size);
    vec2 glyph_uv = vec2((atlas_x + local_px.x / cell_size.x) / 10.0, local_px.y / cell_size.y);
    float mask = texture(glyph_atlas, glyph_uv).r;
    vec3 ink = colorize ? source : vec3(0.86);
    COLOR = vec4(ink * mask, 1.0);
}
