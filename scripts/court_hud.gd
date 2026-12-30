extends CanvasLayer
const CourtMinimap = preload("res://scripts/court_minimap.gd")
const TEXT := Color(0.88, 0.92, 0.91)
const MUTED := Color(0.57, 0.72, 0.72)
const GOLD := Color(0.93, 0.70, 0.38)
const TEAL := Color(0.44, 0.91, 0.77)
var root: Control
var objective: Label
var zone_label: Label
var render_label: Label
var clock: Label
var status: Label
var prompt: Label
var notice: Label
var stamina: ProgressBar
var stamina_label: Label
var health_label: Label
var health_bar: ProgressBar
var magic_label: Label
var magic_bar: ProgressBar
var level_label: Label
var level_panel: Panel
var level_title: Label
var level_items: Array[Label] = []
var magic_hint: Label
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
    zone_label = _label(heading, "STILLWATER COURT", Vector2(15, 43), 15, GOLD)
    objective = _label(heading, "", Vector2(15, 72), 15, MUTED)
    var right := _panel(Vector2(-226, 22), Vector2(202, 282), true)
    clock = _label(right, "00:00.00", Vector2(12, 8), 22, TEXT)
    map = CourtMinimap.new()
    right.add_child(map)
    map.position = Vector2(11, 42)
    map.size = Vector2(180, 214)
    _label(right, "◇ Resonance   ● Start", Vector2(12, 258), 12, MUTED)

    var bottom := _panel(Vector2(24, -182), Vector2(322, 158), false, true)
    status = _label(bottom, "STILL", Vector2(14, 5), 14, TEAL)
    level_label = _label(bottom, "LV 1", Vector2(138,5), 14, GOLD)
    health_label = _label(bottom, "", Vector2(14, 29), 13, TEXT)
    health_bar = _resource_bar(bottom, Vector2(14,48), Color(0.82,0.30,0.31))
    stamina_label = _label(bottom, "", Vector2(14, 62), 13, TEXT)
    stamina = _resource_bar(bottom, Vector2(14,81), TEAL)
    magic_label = _label(bottom,"",Vector2(14,95),13,TEXT)
    magic_bar = _resource_bar(bottom,Vector2(14,114),Color(0.36,0.63,0.97))
    magic_hint = _label(bottom,"",Vector2(14,130),12,MUTED)

    var controls := _panel(Vector2(-322, -153), Vector2(298, 129), true, true)
    _label(controls, "WASD · Q step · E glide · C roll", Vector2(12, 8), 13, TEXT)
    _label(controls, "Shift sprint · V quiet · Space jump · T heal", Vector2(12, 27), 12, MUTED)
    _label(controls, "LMB cut · RMB guard · X lock", Vector2(12, 46), 12, MUTED)
    _label(controls, "F1 3D · F2 grid · F3 layer · H HUD", Vector2(12, 65), 11, MUTED)
    _label(controls, "F interact · Z stance · K save · L load · R reset", Vector2(12,84),11,MUTED)
    _label(controls, "G / LT · pulse (requires Silver Thread)", Vector2(12,103),11,MUTED)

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

    render_label = _label(root, "", Vector2(27, 143), 12, MUTED)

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
        if level_panel.visible: return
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
    zone_label.text = "SILENT FORUM" if player.global_position.z < -32.0 else "STILLWATER COURT"
    render_label.text = court.get_parent().get_node("AsciiEffect").mode_name()
    clock.text = _time(seconds)
    status.text = player.motion_name()
    var game = court.get_parent()
    health_label.text = "HP %d / %d    ·    Mends %d" % [player.health,player.max_health,player.heal_charges]
    health_bar.max_value = player.max_health
    health_bar.value = player.health
    level_label.text = "LV %d · Marks %d" % [game.level(),game.marks]
    magic_bar.visible = player.relic_owned
    magic_label.visible = player.relic_owned
    magic_bar.max_value = player.max_magic
    magic_bar.value = player.magic
    magic_label.text = "RESONANCE %d / %d" % [player.magic,player.max_magic]
    magic_hint.text = "G / LT · Pulse 20   |   Flow %d" % player.flow if player.relic_owned else "Flow %d  ·  Stance I" % player.flow
    if game.level_menu and not root.visible:
        root.show()
        hud_visible = true
    level_panel.visible = game.level_menu
    if game.level_menu:
        level_title.text = "Level %d   ·   Marks %d   ·   Cost %d" % [game.level(),game.marks,game.upgrade_cost()]
        for i in range(4):
            level_items[i].text = "%s %s  %d/5   %s" % ["›" if i == game.stat_selection else " ",game.STAT_NAMES[i],game.stats[i],game.STAT_EFFECTS[i]]
            level_items[i].add_theme_color_override("font_color",GOLD if i == game.stat_selection else TEXT)
    stamina.max_value = player.max_stamina
    stamina.value = player.stamina
    stamina_label.text = "STAMINA %d / %d" % [round(player.stamina),player.max_stamina]
    prompt.text = "" if game.level_menu else court.interaction_at(player.global_position)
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

func _resource_bar(parent: Control, where: Vector2, color: Color) -> ProgressBar:
    var bar := ProgressBar.new()
    parent.add_child(bar)
    bar.position = where
    bar.size = Vector2(294,10)
    bar.show_percentage = false
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.13,0.19,0.22)
    var fill := StyleBoxFlat.new()
    fill.bg_color = color
    bar.add_theme_stylebox_override("background",bg)
    bar.add_theme_stylebox_override("fill",fill)
    return bar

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
