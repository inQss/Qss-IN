extends "res://scripts/ascii_effect.gd"
## Clarity is preserved in a colder, cursed palette. Upper light is blue;
## depth turns plum. Saturated glass stays source-colored.
func _process(delta: float) -> void:
    if shader_material == null or not is_instance_valid(player): return
    var target := smoothstep(-1.0,5.0,-player.global_position.y)
    var next := lerpf(zone_mix,target,1.0-exp(-2.2*delta))
    if absf(next-zone_mix)>0.0001:
        zone_mix = next
        _apply_palette()

func _apply_palette() -> void:
    shader_material.set_shader_parameter("shadow_ink",Vector3(0.14,0.19,0.32).lerp(Vector3(0.26,0.11,0.32),zone_mix))
    shader_material.set_shader_parameter("light_ink",Vector3(0.83,0.90,1.0).lerp(Vector3(1.0,0.73,0.83),zone_mix))
    shader_material.set_shader_parameter("background_color",Vector3(0.028,0.030,0.050).lerp(Vector3(0.047,0.024,0.054),zone_mix))
