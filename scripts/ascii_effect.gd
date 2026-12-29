extends CanvasLayer

@export_category("ASCII Grid")
@export_range(6, 24, 1) var cell_width: int = 8
@export_range(10, 28, 1) var cell_height: int = 12

@export_category("Image Grading")
@export var colorize: bool = true
@export_range(0.5, 2.0, 0.05) var contrast: float = 1.05
@export_range(-0.25, 0.25, 0.01) var brightness: float = 0.07
@export_range(0.0, 1.5, 0.05) var saturation: float = 1.05

@export_category("Diagnostics")
@export var show_source_image: bool = false

@onready var effect: ColorRect = $ColorRect
var shader_material: ShaderMaterial
var quality_index: int = 0
const SIZES := [Vector2(8, 12), Vector2(12, 18), Vector2(6, 10)]

func _ready() -> void:
    shader_material = effect.material as ShaderMaterial
    if shader_material == null:
        push_error("AsciiEffect requires a ShaderMaterial on ColorRect.")
        return
    effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shader_material.set_shader_parameter("glyph_atlas", preload("res://assets/glyph_atlas.png"))
    _apply()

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

func _apply() -> void:
    shader_material.set_shader_parameter("cell_size", Vector2(cell_width, cell_height))
    shader_material.set_shader_parameter("colorize", colorize)
    shader_material.set_shader_parameter("contrast", contrast)
    shader_material.set_shader_parameter("brightness", brightness)
    shader_material.set_shader_parameter("saturation", saturation)
    shader_material.set_shader_parameter("show_source_image", show_source_image)
