shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Warm sandstone / cool slate; coherent color patches and subtle chipped seams.
uniform vec4 court_color : source_color = vec4(0.65,0.47,0.32,1.0);
uniform vec4 forum_color : source_color = vec4(0.36,0.33,0.50,1.0);
uniform float block_scale = 1.0;
uniform float weathering = 0.20;
uniform float fine_surface_detail : hint_range(0.0, 1.0) = 0.74;
varying vec3 world_pos;
varying vec3 world_normal;

float hash21(vec2 p) {
    return fract(sin(dot(mod(p, 127.0), vec2(127.1,311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 s = f*f*(3.0-2.0*f);
    return mix(mix(hash21(i), hash21(i+vec2(1.0,0.0)),s.x),
        mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0,1.0)),s.x),s.y);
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
    float seam = smoothstep(0.018, 0.065 + min(fwidth(seam_dist), 0.12), seam_dist);
    float block = 1.0-weathering+weathering*2.0*hash21(cell);
    float north = smoothstep(24.0,40.0,-world_pos.z);
    vec3 stone = mix(court_color.rgb,forum_color.rgb,north);
    float patch = noise2(p*0.36+17.0);
    float mineral = smoothstep(0.57,0.86,patch);
    vec3 mineral_tint = mix(vec3(0.90,0.60,0.31),vec3(0.31,0.35,0.71),north);
    stone = mix(stone,mineral_tint,mineral*0.30);
    float patina = smoothstep(0.56,0.81,noise2(world_pos.xz*0.42+23.0));
    if (n.y>0.65) {
        vec3 moss = mix(vec3(0.23,0.43,0.17),vec3(0.22,0.31,0.38),north);
        stone = mix(stone,moss,patina*0.28);
    }
    // Broad world-space mineral grain and tiny eroded veins feed the
    // renderer with REAL local contrast. Fade below screen resolution
    // to avoid moire/flicker on distant surfaces.
    vec2 grit_pos = p*vec2(4.4,6.8)+vec2(6.7,13.2);
    float footprint = max(length(dFdx(grit_pos)),length(dFdy(grit_pos)));
    float resolved = (1.0-smoothstep(0.15,0.85,footprint))*fine_surface_detail;
    float grit = noise2(grit_pos);
    float vein = 1.0-smoothstep(0.025,0.115,abs(grit-0.36));
    float stone_grain = 1.0+resolved*((grit-0.50)*0.46-vein*0.17);
    // Narrow lighter worn shoulder next to the mortar.
    float shoulder = smoothstep(0.025,0.065,seam_dist)*(1.0-smoothstep(0.075,0.14,seam_dist));
    ALBEDO = stone*block*mix(0.62,1.0,seam)*stone_grain*(1.0+shoulder*0.10*resolved);
    ROUGHNESS = 0.87;
    SPECULAR = 0.26;
}
