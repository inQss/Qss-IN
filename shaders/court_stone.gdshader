shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// World-space masonry, consistent scale on walls, steps and floor.
uniform vec4 court_color : source_color = vec4(0.27,0.40,0.42,1.0);
uniform vec4 forum_color : source_color = vec4(0.40,0.32,0.40,1.0);
uniform float block_scale = 1.0;
uniform float weathering = 0.20;
varying vec3 world_pos;
varying vec3 world_normal;

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453);
}

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
    vec3 n = abs(normalize(world_normal));
    vec2 p = n.y > 0.65 ? world_pos.xz : (n.x > n.z ? world_pos.zy : world_pos.xy);
    p = p * block_scale;
    float row = floor(p.y);
    p.x += mod(row, 2.0) * 0.5;
    vec2 cell = floor(p);
    vec2 uv = fract(p);
    float seam_dist = min(min(uv.x, 1.0-uv.x), min(uv.y, 1.0-uv.y));
    // Anti-aliased seams suppress fine-line flicker at distance.
    float seam = smoothstep(0.020, 0.065 + min(fwidth(seam_dist), 0.13), seam_dist);
    float block = 1.0 - weathering + weathering * 2.0 * hash21(cell);
    float north = smoothstep(24.0, 40.0, -world_pos.z);
    vec3 stone = mix(court_color.rgb, forum_color.rgb, north);
    ALBEDO = stone * block * mix(0.64, 1.0, seam);
    ROUGHNESS = 0.85;
    SPECULAR = 0.28;
}
