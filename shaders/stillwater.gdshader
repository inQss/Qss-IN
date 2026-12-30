shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
    // Opaque painterly water. No additional screen capture or sorting.
    vec2 p = world_pos.xz;
    float a = sin(p.x*3.2+p.y*7.0+TIME*0.75);
    float b = sin(p.x*1.1-p.y*3.6-TIME*0.48);
    float ripple = smoothstep(0.65,1.60,a+b);
    float pools = sin(p.x*1.6+p.y*0.8)*0.5+0.5;
    vec3 deep = mix(vec3(0.035,0.13,0.35),vec3(0.035,0.36,0.34),pools);
    vec3 water = mix(deep,vec3(0.21,0.78,0.83),ripple);
    ALBEDO = water;
    EMISSION = vec3(0.13,0.52,0.62)*ripple*0.22;
    ROUGHNESS = 0.30;
    SPECULAR = 0.60;
}
