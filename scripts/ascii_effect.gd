extends CanvasLayer

@export_range(4, 24, 1) var cell_width := 9
@export_range(6, 32, 1) var cell_height := 14
@export var colorize := true

@onready var effect: ColorRect = $ColorRect

func _ready() -> void:
    effect.material.set_shader_parameter("cell_size", Vector2(cell_width, cell_height))
    effect.material.set_shader_parameter("colorize", colorize)
