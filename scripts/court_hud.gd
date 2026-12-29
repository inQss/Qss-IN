extends CanvasLayer
const CourtMinimap = preload("res://scripts/court_minimap.gd")
const TEXT := Color(0.88, 0.92, 0.91)
const MUTED := Color(0.57, 0.72, 0.72)
const GOLD := Color(0.93, 0.70, 0.38)
const TEAL := Color(0.44, 0.91, 0.77)
var root: Control
var objective: Label
var clock: Label
var status: Label
var prompt: Label
var notice: Label
var stamina: ProgressBar
var stamina_label: Label
var health_label: Label
var boss_panel: Panel
var boss_bar: ProgressBar
var boss_name: Label
var map: Control
var hud_visible: bool = true
var ui_elapsed: float = 0.0

func _ready() -> void:
    layer = 5
    root = Control.new()
    add_child(root)
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var heading := _panel(Vector2(24, 22), Vector2(367, 116))
    _label(heading, "Qss:in", Vector2(14, 7), 27, TEXT)
    _label(heading, "QSS:IN  /  THE SILENT FORUM", Vector2(15, 43), 15, GOLD)
    objective = _label(heading, "", Vector2(15, 72), 15, MUTED)
    var right := _panel(Vector2(-226, 22), Vector2(202, 282), true)
    clock = _label(right, "00:00.00", Vector2(12, 8), 22, TEXT)
    map = CourtMinimap.new()
    right.add_child(map)
    map.position = Vector2(11, 42)
    map.size = Vector2(180, 214)
    _label(right, "◇ Resonance   ● Start", Vector2(12, 258), 12, MUTED)

    var bottom := _panel(Vector2(24, -122), Vector2(306, 98), false, true)
    status = _label(bottom, "STILL", Vector2(14, 5), 14, TEAL)
    stamina_label = _label(bottom, "100 / 100", Vector2(216, 5), 14, TEXT)
    stamina = ProgressBar.new()
    bottom.add_child(stamina)
    stamina.position = Vector2(14, 30)
    stamina.size = Vector2(278, 10)
    stamina.show_percentage = false
    stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var bar_bg := StyleBoxFlat.new()
    bar_bg.bg_color = Color(0.15, 0.24, 0.26)
    var bar_fill := StyleBoxFlat.new()
    bar_fill.bg_color = TEAL
    stamina.add_theme_stylebox_override("background", bar_bg)
    stamina.add_theme_stylebox_override("fill", bar_fill)
    _label(bottom, "STAMINA", Vector2(14, 48), 11, MUTED)
    health_label = _label(bottom, "", Vector2(14, 70), 14, GOLD)

    var controls := _panel(Vector2(-302, -133), Vector2(278, 109), true, true)
    _label(controls, "WASD · Q step · E glide · C roll", Vector2(12, 8), 13, TEXT)
    _label(controls, "Shift sprint · Space jump · T heal", Vector2(12, 27), 13, MUTED)
    _label(controls, "LMB cut · RMB guard · X lock", Vector2(12, 46), 12, MUTED)
    _label(controls, "F1 3D · F2 ASCII scale · H HUD", Vector2(12, 65), 11, MUTED)
    _label(controls, "F interact · Z stance · K save · L load · R reset", Vector2(12,84),11,MUTED)

    boss_panel = _panel(Vector2(-210,22),Vector2(420,60))
    boss_panel.anchor_left = 0.5
    boss_panel.anchor_right = 0.5
    boss_panel.offset_left = -210
    boss_panel.offset_right = 210
    boss_name = _label(boss_panel,"THE HOLLOW CONDUCTOR",Vector2(12,7),16,GOLD)
    boss_bar = ProgressBar.new()
    boss_panel.add_child(boss_bar)
    boss_bar.position = Vector2(12,35)
    boss_bar.size = Vector2(396,12)
    boss_bar.show_percentage = false
    boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var boss_fill := StyleBoxFlat.new()
    boss_fill.bg_color = Color(0.73,0.27,0.26)
    boss_bar.add_theme_stylebox_override("fill",boss_fill)
    boss_panel.hide()
    prompt = _center_label(-139, 20, TEXT)
    notice = _center_label(-180, 16, GOLD)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("toggle_hud") and not event.is_echo():
        hud_visible = not hud_visible
        root.visible = hud_visible

func refresh(player, court, seconds: float, finished: bool, best: float, message: String) -> void:
    ui_elapsed += get_process_delta_time()
    var count: int = court.sigil_count()
    if finished:
        objective.text = "COURT COMPLETE  ·  Best " + _time(best)
    elif court.boss_defeated and not court.north_gate_open:
        objective.text = "Raise the northern shortcut"
    elif court.boss_defeated and court.gate_open:
        objective.text = "Return to the arrival marker"
    elif court.gate_open:
        objective.text = "Explore the northern forum"
    elif count == 3:
        objective.text = "3 / 3  ·  Open the eastern shortcut"
    else:
        objective.text = "Attune resonances  " + str(count) + " / 3"
    clock.text = _time(seconds)
    status.text = player.motion_name()
    health_label.text = "HP %d/%d   Mends %d   Flow %d  %s" % [player.health, player.max_health, player.heal_charges, player.flow, "II" if player.weapon_mode else "I"]
    stamina.max_value = player.max_stamina
    stamina.value = player.stamina
    stamina_label.text = str(int(round(player.stamina))) + " / " + str(int(player.max_stamina))
    prompt.text = court.interaction_at(player.global_position)
    notice.text = message
    var encounter = court.get_parent().encounters
    var boss = encounter.boss if is_instance_valid(encounter) else null
    boss_panel.visible = is_instance_valid(boss) and boss.enabled and boss.health > 0.0 and player.global_position.distance_to(boss.global_position)<22.0
    if boss_panel.visible:
        boss_name.text = "THE HOLLOW CONDUCTOR  ·  PHASE " + ("II" if boss.phase_two else "I")
        boss_bar.max_value = boss.max_health
        boss_bar.value = boss.health
    map.north_open = court.north_gate_open
    map.player_position = player.global_position
    map.player_heading = player.facing_yaw
    map.collected = court.collected
    map.gate_open = court.gate_open
    if ui_elapsed >= 0.10:
        ui_elapsed = 0.0
        map.queue_redraw()

func _time(seconds: float) -> String:
    var minutes := int(seconds / 60.0)
    var sec := int(seconds) % 60
    var centis := int(seconds * 100.0) % 100
    return "%02d:%02d.%02d" % [minutes, sec, centis]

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
    style.bg_color = Color(0.025, 0.04, 0.055, 0.88)
    style.border_color = Color(0.29, 0.44, 0.45, 0.72)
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
