extends CanvasLayer
## Layered color direction; preserves the proven canvas screen-copy path.
@export_category("ASCII Grid")
@export_range(6, 24, 1) var cell_width: int = 10
@export_range(10, 32, 1) var cell_height: int = 16
@export var detail_enabled: bool = true
@export_range(0.0, 1.0, 0.05) var detail_strength: float = 0.83

@export_category("Image Grading")
@export var colorize: bool = true
@export_range(0.5, 2.0, 0.05) var contrast: float = 1.05
@export_range(-0.25, 0.25, 0.01) var brightness: float = 0.11
@export_range(0.0, 1.5, 0.05) var saturation: float = 1.12

@export_category("Diagnostics")
@export var show_source_image: bool = false

@onready var effect: ColorRect = $ColorRect
@onready var player: Node3D = get_node_or_null("../Player")
var shader_material: ShaderMaterial
var quality_index: int = 0
var zone_mix: float = 0.0
const SIZES := [Vector2(10, 16), Vector2(14, 20), Vector2(8, 12)]
const QUALITY_NAMES := ["BALANCED", "COARSE", "FINE"]
const COURT_SHADOW := Vector3(0.25, 0.52, 0.51)
const FORUM_SHADOW := Vector3(0.47, 0.36, 0.54)
const COURT_LIGHT := Vector3(0.80, 0.97, 0.89)
const FORUM_LIGHT := Vector3(1.0, 0.88, 0.72)
const COURT_PAPER := Vector3(0.030, 0.052, 0.061)
const FORUM_PAPER := Vector3(0.057, 0.037, 0.063)

func _ready() -> void:
    layer = 1
    shader_material = effect.material as ShaderMaterial
    if shader_material == null:
        push_error("AsciiEffect requires a ShaderMaterial on ColorRect.")
        return
    effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shader_material.set_shader_parameter("glyph_atlas", preload("res://assets/glyph_atlas.png"))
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
        detail_enabled = not detail_enabled
        _apply()

func mode_name() -> String:
    if show_source_image:
        return "RAW 3D"
    return ("DUAL" if detail_enabled else "SINGLE") + " / " + QUALITY_NAMES[quality_index]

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
    shader_material.set_shader_parameter("detail_enabled", detail_enabled)
    shader_material.set_shader_parameter("detail_strength", detail_strength)
    shader_material.set_shader_parameter("show_source_image", show_source_image)
    _apply_palette()
