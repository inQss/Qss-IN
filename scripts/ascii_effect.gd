extends CanvasLayer
## Five-layer chromatic ASCII: structure, contour, glints, material texture, fine edge recovery.
@export_category("ASCII Grid")
@export_range(6, 24, 1) var cell_width: int = 8
@export_range(10, 32, 1) var cell_height: int = 12
@export_range(1, 5, 1) var layer_count: int = 5
@export_range(0.0, 1.0, 0.05) var detail_strength: float = 0.82
@export_range(0.0, 1.0, 0.05) var accent_strength: float = 0.72
@export_range(0.0, 1.0, 0.05) var texture_strength: float = 0.86
@export_range(0.0, 1.0, 0.05) var micro_contour_strength: float = 0.90
@export_range(0.0, 1.0, 0.05) var flat_noise_reduction: float = 0.62
@export_range(0.0, 1.0, 0.05) var paper_strength: float = 0.43
@export_range(0.0, 1.0, 0.05) var clarity_strength: float = 0.70

@export_category("Image Grading")
@export var colorize: bool = true
@export_range(0.5, 2.0, 0.05) var contrast: float = 1.13
@export_range(-0.25, 0.25, 0.01) var brightness: float = 0.015
@export_range(0.0, 2.0, 0.05) var saturation: float = 1.48

@export_category("Diagnostics")
@export var show_source_image: bool = false

@onready var effect: ColorRect = $ColorRect
@onready var player: Node3D = get_node_or_null("../Player")
var shader_material: ShaderMaterial
var quality_index: int = 0
var zone_mix: float = 0.0
const SIZES := [Vector2(8, 12), Vector2(10, 16), Vector2(14, 20)]
const QUALITY_NAMES := ["FINE", "BALANCED", "COARSE"]
const LAYER_NAMES := ["SINGLE", "DUAL", "TRIPLE", "QUAD", "PENTA"]
const COURT_SHADOW := Vector3(0.14, 0.17, 0.29)
const FORUM_SHADOW := Vector3(0.24, 0.16, 0.32)
const COURT_LIGHT := Vector3(1.0, 0.91, 0.76)
const FORUM_LIGHT := Vector3(0.81, 0.86, 1.0)
const COURT_PAPER := Vector3(0.035, 0.027, 0.048)
const FORUM_PAPER := Vector3(0.042, 0.026, 0.060)

func _ready() -> void:
    layer = 1
    shader_material = effect.material as ShaderMaterial
    if shader_material == null:
        push_error("AsciiEffect requires a ShaderMaterial on ColorRect.")
        return
    effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shader_material.set_shader_parameter("glyph_atlas", preload("res://assets/chromatic_glyphs.png"))
    for i in range(SIZES.size()):
        if SIZES[i] == Vector2(cell_width,cell_height): quality_index = i
    _apply()

func _process(delta: float) -> void:
    if shader_material == null or not is_instance_valid(player):
        return
    var target := smoothstep(24.0, 40.0, -player.global_position.z)
    var next := lerpf(zone_mix, target, 1.0 - exp(-3.0 * delta))
    if absf(next - zone_mix) > 0.0001:
        zone_mix = next
        _apply_palette()

func _unhandled_input(event: InputEvent) -> void:
    if shader_material == null or event.is_echo():
        return
    if event.is_action_pressed("toggle_ascii"):
        show_source_image = not show_source_image
        _apply()
    if event.is_action_pressed("ascii_quality"):
        quality_index = (quality_index + 1) % SIZES.size()
        cell_width = int(SIZES[quality_index].x)
        cell_height = int(SIZES[quality_index].y)
        _apply()
    if event.is_action_pressed("ascii_detail"):
        layer_count = 5 if layer_count <= 1 else layer_count-1
        _apply()

func mode_name() -> String:
    if show_source_image:
        return "RAW 3D"
    return LAYER_NAMES[clampi(layer_count,1,5)-1] + " / " + QUALITY_NAMES[quality_index]

func _apply_palette() -> void:
    shader_material.set_shader_parameter("shadow_ink", COURT_SHADOW.lerp(FORUM_SHADOW, zone_mix))
    shader_material.set_shader_parameter("light_ink", COURT_LIGHT.lerp(FORUM_LIGHT, zone_mix))
    shader_material.set_shader_parameter("background_color", COURT_PAPER.lerp(FORUM_PAPER, zone_mix))

func _apply() -> void:
    shader_material.set_shader_parameter("cell_size", Vector2(cell_width, cell_height))
    shader_material.set_shader_parameter("colorize", colorize)
    shader_material.set_shader_parameter("contrast", contrast)
    shader_material.set_shader_parameter("brightness", brightness)
    shader_material.set_shader_parameter("saturation", saturation)
    layer_count = clampi(layer_count,1,5)
    shader_material.set_shader_parameter("layer_count", layer_count)
    shader_material.set_shader_parameter("detail_strength", detail_strength)
    shader_material.set_shader_parameter("accent_strength", accent_strength)
    shader_material.set_shader_parameter("texture_strength", texture_strength)
    shader_material.set_shader_parameter("micro_contour_strength", micro_contour_strength)
    shader_material.set_shader_parameter("flat_noise_reduction", flat_noise_reduction)
    shader_material.set_shader_parameter("paper_strength", paper_strength)
    shader_material.set_shader_parameter("clarity_strength", clarity_strength)
    shader_material.set_shader_parameter("show_source_image", show_source_image)
    _apply_palette()
