extends CanvasLayer

@export_category("ASCII Grid")
@export_range(6, 24, 1) var cell_width: int = 12
@export_range(10, 28, 1) var cell_height: int = 18

@export_category("Image Grading")
@export var colorize: bool = true
@export_range(0.5, 2.0, 0.05) var contrast: float = 1.15
@export_range(-0.25, 0.25, 0.01) var brightness: float = 0.06
@export_range(0.0, 1.5, 0.05) var saturation: float = 1.0

@export_category("Diagnostics")
@export var show_source_image: bool = false

@onready var effect: ColorRect = $ColorRect

func _ready() -> void:
	var shader_material := effect.material as ShaderMaterial
	if shader_material == null:
		push_error("AsciiEffect requires a ShaderMaterial on ColorRect.")
		return

	shader_material.set_shader_parameter("cell_size", Vector2(cell_width, cell_height))
	shader_material.set_shader_parameter("colorize", colorize)
	shader_material.set_shader_parameter("contrast", contrast)
	shader_material.set_shader_parameter("brightness", brightness)
	shader_material.set_shader_parameter("saturation", saturation)
	shader_material.set_shader_parameter("show_source_image", show_source_image)
	shader_material.set_shader_parameter("glyph_atlas", preload("res://assets/glyph_atlas.png"))
