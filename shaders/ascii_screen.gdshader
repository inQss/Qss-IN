shader_type canvas_item;
render_mode unshaded;

// Three distinct scales from one screen snapshot. Compatibility/WebGL2:
// no compute, HDR buffer, depth texture or Forward+ requirement.
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D glyph_atlas : filter_nearest, repeat_disable;
uniform vec2 cell_size = vec2(10.0, 16.0);
uniform bool colorize = true;
uniform int layer_count : hint_range(1, 3) = 3;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.82;
uniform float accent_strength : hint_range(0.0, 1.0) = 0.72;
uniform float paper_strength : hint_range(0.0, 1.0) = 0.43;
uniform float vignette = 0.10;
uniform bool show_source_image = false;
uniform float contrast = 1.13;
uniform float brightness = 0.015;
uniform float saturation = 1.48;
uniform vec3 shadow_ink = vec3(0.14, 0.17, 0.29);
uniform vec3 light_ink = vec3(1.0, 0.91, 0.76);
uniform vec3 background_color = vec3(0.035, 0.027, 0.048);

float luma(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}
float hash_cell(vec2 p) {
    // Stable variation in the grid, never time-dependent flicker.
    return fract(sin(dot(mod(p, 127.0), vec2(12.9898, 78.233))) * 43758.5453);
}
vec3 tap(vec2 uv, vec2 px) {
    return texture(screen_texture, clamp(uv, px * 0.5, vec2(1.0) - px * 0.5)).rgb;
}
float glyph(float id, vec2 local_uv) {
    vec2 tile_uv = (vec2(0.5) + local_uv * vec2(11.0,17.0)) / vec2(12.0,18.0);
    return texture(glyph_atlas, vec2((id + tile_uv.x) / 24.0, tile_uv.y)).r;
}
vec3 pigment(vec3 src) {
    float y = luma(src);
    vec3 chroma = src - vec3(y);
    // Keep source hues (rather than tint every material mint).
    return colorize ? clamp(vec3(y) + chroma*saturation, vec3(0.0), vec3(1.0)) : vec3(y);
}
vec3 ink_color(vec3 src) {
    vec3 hue = pigment(src);
    float y = luma(src);
    vec3 boosted = clamp(pow(hue, vec3(0.70)) * 1.19, vec3(0.0), vec3(1.0));
    // Mostly material pigment; subtle split-toned shadows and warm highlights.
    if (colorize) {
        boosted = mix(boosted, shadow_ink, (1.0-smoothstep(0.02,0.27,y))*0.16);
        boosted = mix(boosted, light_ink, smoothstep(0.70,0.98,y)*0.12);
    }
    return boosted;
}

void fragment() {
    if (show_source_image) {
        COLOR = vec4(texture(screen_texture, SCREEN_UV).rgb, 1.0);
    } else {
        vec2 pixel = SCREEN_UV / SCREEN_PIXEL_SIZE;
        vec2 grid = max(cell_size, vec2(2.0));
        vec2 cell = floor(pixel/grid);
        vec2 center = (cell+0.5)*grid*SCREEN_PIXEL_SIZE;
        vec2 stride = grid*SCREEN_PIXEL_SIZE*0.32;
        vec3 c = tap(center,SCREEN_PIXEL_SIZE);
        vec3 r = tap(center+vec2(stride.x,0.0),SCREEN_PIXEL_SIZE);
        vec3 l = tap(center-vec2(stride.x,0.0),SCREEN_PIXEL_SIZE);
        vec3 u = tap(center-vec2(0.0,stride.y),SCREEN_PIXEL_SIZE);
        vec3 d = tap(center+vec2(0.0,stride.y),SCREEN_PIXEL_SIZE);
        vec3 source = c*0.44 + (r+l+u+d)*0.14;
        float y = luma(source);
        float edge = clamp(length(r-l)+length(u-d),0.0,1.0);
        float level = clamp((y-0.47)*contrast+0.47+brightness,0.0,1.0);
        float random = hash_cell(cell);
        float flatness = 1.0-smoothstep(0.018,0.090,edge);
        // Flat areas remain quieter, and the density ramp is not a uniform carpet.
        float id = floor(clamp(level*0.88+edge*0.24+(random-0.5)*0.12,0.0,1.0)*15.0+0.5);
        id = max(0.0,id-flatness*floor(1.0+random*3.0));
        // Flat color fields get a mixture of punctuation and gaps, not rows
        // of identical dashes. Contrasting silhouettes retain the dense ramp.
        if (flatness>0.73 && id>=3.0 && id<=8.0) {
            if (random<0.24) { id = 0.0; }
            else if (random>0.79) { id = 20.0; }
            else if (random>0.63) { id = 22.0; }
        }
        if (y<0.055 && edge<0.10) { id = 0.0; }
        float structure = glyph(id,fract(pixel/grid));
        vec3 paper_tint = colorize ? background_color : vec3(luma(background_color));
        // A colored underpainting gives separate masses readable local values.
        // Cell-center color keeps that underpainting consistent with the text grid.
        vec3 paper = paper_tint + pow(pigment(source),vec3(1.10))*paper_strength;
        vec3 result = mix(paper,ink_color(source),structure*(0.78+0.22*level)*(1.0-flatness*0.16));

        if (layer_count >= 2) {
            // Offset half-scale grid: local edges, not a second brightness carpet.
            vec2 fine_grid = max(grid*0.5,vec2(3.0,5.0));
            vec2 fcoord = pixel/fine_grid+vec2(0.23,0.19);
            vec2 fc = (floor(fcoord)+0.5-vec2(0.23,0.19))*fine_grid*SCREEN_PIXEL_SIZE;
            vec2 fs = fine_grid*SCREEN_PIXEL_SIZE*0.38;
            vec3 f = tap(fc,SCREEN_PIXEL_SIZE);
            vec3 fx = tap(fc+vec2(fs.x,0.0),SCREEN_PIXEL_SIZE)-tap(fc-vec2(fs.x,0.0),SCREEN_PIXEL_SIZE);
            vec3 fy = tap(fc+vec2(0.0,fs.y),SCREEN_PIXEL_SIZE)-tap(fc-vec2(0.0,fs.y),SCREEN_PIXEL_SIZE);
            float horizontal = length(fx);
            float vertical = length(fy);
            float signal = max(horizontal,vertical)+length(f-source)*0.58;
            float fine_id = horizontal>vertical*1.6 ? 16.0 : (vertical>horizontal*1.6 ? 19.0 : (luma(fx)*luma(fy)>0.0 ? 17.0 : 18.0));
            if (signal<0.14) { fine_id = 23.0; }
            float mask = glyph(fine_id,fract(fcoord));
            float visible = smoothstep(0.023,0.19,signal)*smoothstep(0.035,0.16,luma(f));
            result = mix(result,ink_color(f),mask*visible*detail_strength*(1.0-structure*0.76));
        }
        if (layer_count >= 3) {
            // Quarter-scale, sparse points in high-contrast bright material.
            vec2 micro_grid = max(grid*0.29,vec2(3.0,4.0));
            vec2 mcoord = pixel/micro_grid+vec2(0.57,0.31);
            vec2 mc = (floor(mcoord)+0.5-vec2(0.57,0.31))*micro_grid*SCREEN_PIXEL_SIZE;
            vec3 m = tap(mc,SCREEN_PIXEL_SIZE);
            float bright = max(max(m.r,m.g),m.b);
            float local = length(m-source);
            float spark = smoothstep(0.51,0.83,bright)*smoothstep(0.055,0.27,local+edge*0.55);
            float sparse = step(0.49,hash_cell(floor(mcoord)+41.0));
            float micro_id = bright>0.88 && local>0.24 ? 21.0 : 1.0;
            vec3 accent = mix(ink_color(m),vec3(1.0),0.18);
            result = mix(result,accent,glyph(micro_id,fract(mcoord))*spark*sparse*accent_strength);
        }
        float shade = 1.0 - vignette*smoothstep(0.30,0.74,length(SCREEN_UV-vec2(0.5)));
        COLOR = vec4(clamp(result*shade,vec3(0.0),vec3(1.0)),1.0);
    }
}
