shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
    // Opaque shallow water: no extra scene capture or transparency sorting.
    // Stylized moving bands, not a physical mirror reflection.
    vec2 p = world_pos.xz;
    float a = sin(p.x*3.2 + p.y*7.0 + TIME*0.75);
    float b = sin(p.x*1.1 - p.y*3.6 - TIME*0.48);
    float ripple = smoothstep(0.75, 1.6, a + b);
    vec3 water = mix(vec3(0.024,0.105,0.116), vec3(0.13,0.39,0.40), ripple);
    ALBEDO = water;
    EMISSION = vec3(0.075,0.25,0.23) * ripple * 0.20;
    ROUGHNESS = 0.28;
    SPECULAR = 0.65;
}
