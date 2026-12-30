shader_type canvas_item;
render_mode unshaded;

// Five complementary glyph layers from one screen snapshot. GL/WebGL2:
// no compute, HDR buffer, depth texture or Forward+ requirement.
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D glyph_atlas : filter_nearest, repeat_disable;
uniform vec2 cell_size = vec2(8.0, 12.0);
uniform bool colorize = true;
uniform int layer_count : hint_range(1, 5) = 5;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.82;
uniform float accent_strength : hint_range(0.0, 1.0) = 0.72;
// Layer 4 preserves local material texture; layer 5 restores fine color edges.
uniform float texture_strength : hint_range(0.0, 1.0) = 0.86;
uniform float micro_contour_strength : hint_range(0.0, 1.0) = 0.90;
uniform float flat_noise_reduction : hint_range(0.0, 1.0) = 0.62;
uniform float paper_strength : hint_range(0.0, 1.0) = 0.43;
uniform float clarity_strength : hint_range(0.0, 1.0) = 0.70;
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
// The smaller grids use the same alphabet but choose characters by
// signed local contrast and orientation instead of overall brightness.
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
vec3 paper_color(vec3 src, vec3 tint) {
    vec3 hue = pigment(src);
    // Raise shadow pigment, not black level, so crevices remain dark.
    return tint+mix(pow(hue,vec3(1.10)),pow(hue,vec3(0.84)),clarity_strength)*paper_strength;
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
        vec3 paper = paper_color(source,paper_tint);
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
        if (layer_count >= 4) {
            // Independent offset mid-scale grid. Sample the actual material
            // inside a coarse cell. Recover both light flecks AND dark chips;
            // flat areas become quieter rather than getting extra random ink.
            vec2 tgrid = max(grid*0.64,vec2(4.0,6.0));
            vec2 tcoord = pixel/tgrid+vec2(0.68,0.43);
            vec2 tc = (floor(tcoord)+0.5-vec2(0.68,0.43))*tgrid*SCREEN_PIXEL_SIZE;
            vec2 ts = tgrid*SCREEN_PIXEL_SIZE*0.41;
            vec3 t = tap(tc,SCREEN_PIXEL_SIZE);
            vec3 ta = tap(tc+vec2(ts.x,ts.y),SCREEN_PIXEL_SIZE);
            vec3 tb = tap(tc-vec2(ts.x,ts.y),SCREEN_PIXEL_SIZE);
            vec3 td = t-(ta+tb)*0.5;
            float local_texture = length(td);
            float coarse_difference = length(t-source);
            float activity = smoothstep(0.024,0.17,max(local_texture*1.35,coarse_difference*0.78));
            // Selective calmer background: retain the base grid in smooth
            // areas, but lower ink contrast instead of piling on more marks.
            float calm = flatness*(1.0-activity);
            result = mix(result,paper,calm*flat_noise_reduction*texture_strength);

            // Restore some local pigment in the paper between coarse strokes.
            vec3 tpaper = paper_color(t,paper_tint);
            result = mix(result,tpaper,activity*texture_strength*0.46*(1.0-structure*0.82));
            float signed_detail = luma(t)-luma(source);
            float tex_id = 9.0;
            if (local_texture<0.08) { tex_id = 3.0; }
            else if (signed_detail< -0.035) { tex_id = 8.0; }
            else if (coarse_difference>0.22) { tex_id = 13.0; }
            vec3 textured_ink = ink_color(t);
            // Negative-contrast glyphs cut into the bright coarse cell.
            if (signed_detail< -0.025 || luma(td)< -0.04) {
                textured_ink = paper_tint+pigment(t)*0.26;
            }
            float tmask = glyph(tex_id,fract(tcoord));
            float tex_alpha = tmask*activity*texture_strength*(0.78+0.22*(1.0-structure));
            result = mix(result,textured_ink,tex_alpha);
        }
        if (layer_count >= 5) {
            // Fine chromatic silhouette recovery. A thin object, seam or
            // armor edge can cross the large cell; sample the smaller grid
            // and adapt both its tiny ASCII strokes and local paper color.
            vec2 egrid = max(grid*0.38,vec2(3.0,4.0));
            vec2 ecoord = pixel/egrid+vec2(0.39,0.76);
            vec2 ec = (floor(ecoord)+0.5-vec2(0.39,0.76))*egrid*SCREEN_PIXEL_SIZE;
            vec2 es = max(egrid*0.40,vec2(1.0))*SCREEN_PIXEL_SIZE;
            vec3 e = tap(ec,SCREEN_PIXEL_SIZE);
            vec3 ex = tap(ec+vec2(es.x,0.0),SCREEN_PIXEL_SIZE)-tap(ec-vec2(es.x,0.0),SCREEN_PIXEL_SIZE);
            vec3 ey = tap(ec+vec2(0.0,es.y),SCREEN_PIXEL_SIZE)-tap(ec-vec2(0.0,es.y),SCREEN_PIXEL_SIZE);
            float gx = length(ex);
            float gy = length(ey);
            float gradient = max(gx,gy);
            float mismatch = length(e-source);
            float edge_mask = smoothstep(mix(0.050,0.030,clarity_strength),0.29,gradient+0.38*mismatch);
            // A real local edge is required; avoids speckles in the sky.
            edge_mask *= smoothstep(0.021,0.12,gradient);
            float restoration = edge_mask*micro_contour_strength;
            vec3 epaper = paper_color(e,paper_tint);
            // Correct color bleed on strong edges even under coarse glyphs.
            vec3 edge_base = mix(epaper,ink_color(e),structure*0.58);
            float repair = restoration*smoothstep(0.045,0.24,mismatch)*mix(0.74,0.95,clarity_strength);
            result = mix(result,edge_base,repair);

            float edge_id = gx>gy*1.4 ? 16.0 : (gy>gx*1.4 ? 4.0 : (luma(ex)*luma(ey)>0.0 ? 17.0 : 18.0));
            if (gradient>0.54 && gx>0.16 && gy>0.16) { edge_id = 7.0; }
            float emask = glyph(edge_id,fract(ecoord));
            vec3 edge_ink = ink_color(e);
            if (luma(e)<y-0.09) { edge_ink = paper_tint+pigment(e)*0.26; }
            // Let the thin stroke win only at a measured edge.
            result = mix(result,edge_ink,emask*restoration*mix(0.96,1.0,clarity_strength));
        }
        float shade = 1.0 - vignette*smoothstep(0.30,0.74,length(SCREEN_UV-vec2(0.5)));
        COLOR = vec4(clamp(result*shade,vec3(0.0),vec3(1.0)),1.0);
    }
}
