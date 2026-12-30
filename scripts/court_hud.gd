extends CanvasLayer
const TEXT := Color(0.88, 0.92, 0.91)
const MUTED := Color(0.76, 0.76, 0.80)
const GOLD := Color(0.93, 0.70, 0.38)
const TEAL := Color(0.40, 0.83, 0.45)
var root: Control
var resources: Control
var prompt: Label
var notice: Label
var stamina: TextureProgressBar
var health_bar: TextureProgressBar
var magic_bar: TextureProgressBar
var magic_label: Label
var level_panel: Panel
var level_title: Label
var level_items: Array[Label] = []
var hud_visible: bool = true

func _ready() -> void:
    layer = 5
    root = Control.new()
    add_child(root)
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE

    resources = Control.new()
    resources.name = "Resources"
    root.add_child(resources)
    resources.position = Vector2(26,24)
    resources.size = Vector2(272,66)
    resources.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _meter_label("HP",0,Color(1.0,0.70,0.71))
    health_bar = _resource_bar(resources,Vector2(45,4),Color(0.82,0.30,0.31),224)
    _meter_label("ST",20,Color(0.71,0.95,0.72))
    stamina = _resource_bar(resources,Vector2(45,24),TEAL,224)
    magic_label = _meter_label("MP",40,Color(0.64,0.82,1.0))
    magic_bar = _resource_bar(resources,Vector2(45,44),Color(0.36,0.63,0.97),224)

    level_panel = _panel(Vector2(-235,-158), Vector2(470,316))
    level_panel.anchor_left = 0.5
    level_panel.anchor_right = 0.5
    level_panel.anchor_top = 0.5
    level_panel.anchor_bottom = 0.5
    level_panel.offset_left = -235
    level_panel.offset_right = 235
    level_panel.offset_top = -158
    level_panel.offset_bottom = 158
    _label(level_panel,"SANCTUARY · ATTRIBUTES",Vector2(18,12),20,GOLD)
    level_title = _label(level_panel,"",Vector2(18,46),16,TEXT)
    for i in range(4):
        level_items.append(_label(level_panel,"",Vector2(18,82+i*41),16,TEXT))
    _label(level_panel,"WASD / stick · Choose   F / Y · Upgrade",Vector2(18,252),14,MUTED)
    _label(level_panel,"Q / B / Esc · Return",Vector2(18,276),14,MUTED)
    level_panel.hide()

    prompt = _center_label(-78, 20, TEXT)
    notice = _center_label(-115, 16, GOLD)

func _meter_label(value: String, y: float, color: Color) -> Label:
    var label := _label(resources,value,Vector2(0,y),13,color)
    label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.95))
    label.add_theme_constant_override("shadow_offset_x",1)
    label.add_theme_constant_override("shadow_offset_y",2)
    return label

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("toggle_hud") and not event.is_echo():
        if level_panel.visible: return
        hud_visible = not hud_visible
        root.visible = hud_visible

func refresh(player, court, _seconds: float, _finished: bool, _best: float, message: String) -> void:
    var game = court.get_parent()
    health_bar.max_value = player.max_health
    health_bar.value = player.health
    stamina.max_value = player.max_stamina
    stamina.value = player.stamina
    magic_bar.max_value = player.max_magic
    magic_bar.value = player.magic if player.relic_owned else 0.0
    magic_label.modulate.a = 1.0 if player.relic_owned else 0.57
    magic_bar.modulate.a = 1.0 if player.relic_owned else 0.57
    if game.level_menu and not root.visible:
        root.show()
        hud_visible = true
    level_panel.visible = game.level_menu
    if game.level_menu:
        level_title.text = "Level %d   ·   Marks %d   ·   Cost %d" % [game.level(),game.marks,game.upgrade_cost()]
        for i in range(4):
            level_items[i].text = "%s %s  %d/5   %s" % ["›" if i == game.stat_selection else " ",game.STAT_NAMES[i],game.stats[i],game.STAT_EFFECTS[i]]
            level_items[i].add_theme_color_override("font_color",GOLD if i == game.stat_selection else TEXT)
    prompt.text = "" if game.level_menu else court.interaction_at(player.global_position)
    notice.text = message
    prompt.visible = not prompt.text.is_empty()
    notice.visible = not notice.text.is_empty()

func _resource_bar(parent: Control, where: Vector2, color: Color, width: float = 294.0) -> TextureProgressBar:
    # Explicit pixel dimensions: default ProgressBar inherits a font-height
    # minimum even when the percentage is hidden.
    var image := Image.create_empty(1,1,false,Image.FORMAT_RGBA8)
    image.fill(Color.WHITE)
    var tex := ImageTexture.create_from_image(image)
    var bar := TextureProgressBar.new()
    bar.texture_under = tex
    bar.texture_progress = tex
    bar.tint_under = Color(0.035,0.029,0.048,0.92)
    bar.tint_progress = color
    bar.nine_patch_stretch = true
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(bar)
    bar.position = where
    bar.size = Vector2(width,10)
    return bar

func _panel(offset: Vector2, dimensions: Vector2, right: bool = false, bottom: bool = false) -> Panel:
    var panel := Panel.new()
    root.add_child(panel)
    var ax := 1.0 if right else 0.0
    var ay := 1.0 if bottom else 0.0
    panel.anchor_left = ax
    panel.anchor_right = ax
    panel.anchor_top = ay
    panel.anchor_bottom = ay
    panel.offset_left = offset.x
    panel.offset_top = offset.y
    panel.offset_right = offset.x + dimensions.x
    panel.offset_bottom = offset.y + dimensions.y
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.033, 0.027, 0.042, 0.78)
    style.border_color = Color(0.65, 0.52, 0.39, 0.55)
    style.set_border_width_all(1)
    style.set_corner_radius_all(4)
    panel.add_theme_stylebox_override("panel", style)
    return panel

func _label(parent: Control, value: String, where: Vector2, font_size: int, color: Color) -> Label:
    var label := Label.new()
    parent.add_child(label)
    label.position = where
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return label

func _center_label(y: float, font_size: int, color: Color) -> Label:
    var label := _label(root, "", Vector2.ZERO, font_size, color)
    label.anchor_left = 0
    label.anchor_right = 1
    label.anchor_top = 1
    label.anchor_bottom = 1
    label.offset_top = y
    label.offset_bottom = y + 34
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
    label.add_theme_constant_override("shadow_offset_x", 2)
    label.add_theme_constant_override("shadow_offset_y", 2)
    return label
