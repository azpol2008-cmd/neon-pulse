extends Node2D

enum State { TITLE, PLAYING, LEVEL_UP, PAUSED, GAME_OVER, VICTORY }

var state: State = State.TITLE
var run_time: float = 0.0
var score: int = 0
var kills: int = 0
var endless_mode: bool = false
var victory_triggered: bool = false
var new_record: bool = false

# Spawn & boss director
var spawn_timer: float = 0.0
var next_boss_time: float = 120.0
var boss_count: int = 0
var max_enemies: int = 180

# Juice
var shake_mag: float = 0.0
var hitstop_timer: float = 0.0
var pulse_energy: float = 0.0
var hurt_flash: float = 0.0
var _ghost_cd: float = 0.0
var _title_cam_pos: Vector2 = Vector2.ZERO
var _ambient_time: float = 0.0

# Scene layers
var bg_layer: CanvasLayer
var bg_rect: ColorRect
var bg_mat: ShaderMaterial
var crt_layer: CanvasLayer
var crt_rect: ColorRect
var crt_mat: ShaderMaterial
var ui_layer: CanvasLayer

var world: Node2D
var pickups_node: Node2D
var enemies_node: Node2D
var projectiles_node: Node2D
var texts_node: Node2D
var vfx: VfxLayer
var player: Player
var cam: Camera2D

# Active entity arrays
var enemies: Array[Enemy] = []
var projectiles: Array[Projectile] = []
var pickups: Array[Pickup] = []
var texts: Array[FloatingText] = []
var pending_level_ups: int = 0
var current_choices: Array[Dictionary] = []

# UI nodes
var title_panel: Control
var title_best_label: Label
var hud_root: Control
var xp_bar: ProgressBar
var level_label: Label
var timer_label: Label
var score_label: Label
var kills_label: Label
var hp_bar: ProgressBar
var hp_label: Label
var dash_label: Label
var weapons_box: HBoxContainer
var boss_bar_container: VBoxContainer
var boss_name_label: Label
var boss_hp_bar: ProgressBar
var banner_label: Label
var banner_timer: float = 0.0

var levelup_panel: Control
var cards_box: HBoxContainer
var pause_panel: Control
var pause_mute_btn: Button
var pause_crt_btn: Button
var end_panel: Control
var end_title_label: Label
var end_subtitle_label: Label
var end_stats_label: Label
var end_continue_btn: Button
var touch_controls: TouchControls
var is_mobile: bool = false

func _ready() -> void:
	randomize()
	is_mobile = OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()
	_setup_shaders_and_world()
	_setup_ui()
	_setup_touch_controls()
	_show_title()

func _setup_shaders_and_world() -> void:
	# Background shader layer
	bg_layer = CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)

	bg_rect = ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/grid_bg.gdshader")
	bg_rect.material = bg_mat
	bg_layer.add_child(bg_rect)

	# World nodes
	world = Node2D.new()
	add_child(world)

	pickups_node = Node2D.new()
	world.add_child(pickups_node)

	enemies_node = Node2D.new()
	world.add_child(enemies_node)

	player = Player.new()
	player.damaged.connect(_on_player_damaged)
	player.died.connect(_on_player_died)
	player.leveled_up.connect(_on_player_leveled_up)
	player.xp_changed.connect(_on_player_xp_changed)
	world.add_child(player)

	projectiles_node = Node2D.new()
	world.add_child(projectiles_node)

	vfx = VfxLayer.new()
	world.add_child(vfx)

	texts_node = Node2D.new()
	world.add_child(texts_node)

	cam = Camera2D.new()
	cam.enabled = true
	cam.position_smoothing_enabled = false
	add_child(cam)

	# CRT overlay layer
	crt_layer = CanvasLayer.new()
	crt_layer.layer = 5
	add_child(crt_layer)

	crt_rect = ColorRect.new()
	crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crt_mat = ShaderMaterial.new()
	crt_mat.shader = load("res://shaders/crt_overlay.gdshader")
	crt_rect.material = crt_mat
	crt_layer.add_child(crt_rect)
	_apply_crt_setting()

	# UI layer
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

func _make_style(bg: Color, border: Color, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border_w)
	s.shadow_color = Color(border.r, border.g, border.b, 0.22)
	s.shadow_size = 8
	return s

func _make_button(text: String, accent: Color, min_size: Vector2 = Vector2(240, 50), font_size: int = 20) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _make_style(Color(0.05, 0.08, 0.18, 0.88), accent, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_style(Color(accent.r * 0.26, accent.g * 0.26, accent.b * 0.34, 0.95), Color.WHITE, 10, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(Color(accent.r * 0.42, accent.g * 0.42, accent.b * 0.48, 1.0), accent, 10, 2))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn

func _make_label(text: String, size: int, color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl

func _setup_ui() -> void:
	_build_title_ui()
	_build_hud_ui()
	_build_levelup_ui()
	_build_pause_ui()
	_build_end_ui()

func _build_title_ui() -> void:
	title_panel = Control.new()
	title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(title_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_panel.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	var title := _make_label("NEON PULSE", 78, Color(0.22, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_shadow_color", Color(0.95, 0.22, 0.85, 0.75))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 4)
	vbox.add_child(title)

	var sub := _make_label("SURVIE • ROGUELITE • 2D", 19, Color(0.96, 0.45, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	vbox.add_child(spacer)

	var play_btn := _make_button("JOUER", Color(0.18, 0.94, 1.0), Vector2(280, 62), 26)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.pressed.connect(func():
		AudioManager.play("select")
		start_game()
	)
	vbox.add_child(play_btn)

	title_best_label = _make_label("", 16, Color(0.75, 0.88, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(title_best_label)

	var controls_box := PanelContainer.new()
	controls_box.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.06, 0.14, 0.72), Color(0.24, 0.52, 0.78, 0.65), 12, 1))
	controls_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(controls_box)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	controls_box.add_child(margin)

	var ctrl_lbl := _make_label("ZQSD / WASD / Flèches : Bouger    •    Espace / Maj : Dash    •    Échap : Pause    •    M : Son", 14, Color(0.78, 0.88, 0.98), HORIZONTAL_ALIGNMENT_CENTER)
	margin.add_child(ctrl_lbl)

func _build_hud_ui() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_root)

	# Top XP bar
	xp_bar = ProgressBar.new()
	xp_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	xp_bar.offset_left = 0
	xp_bar.offset_right = 0
	xp_bar.offset_top = 0
	xp_bar.offset_bottom = 14
	xp_bar.show_percentage = false
	xp_bar.add_theme_stylebox_override("background", _make_style(Color(0.04, 0.06, 0.14, 0.92), Color(0.15, 0.28, 0.45), 0, 0))
	xp_bar.add_theme_stylebox_override("fill", _make_style(Color(0.18, 0.92, 1.0), Color(0.75, 1.0, 1.0), 0, 0))
	hud_root.add_child(xp_bar)

	# Top info bar
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 22
	top_bar.offset_right = -22
	top_bar.offset_top = 22
	top_bar.offset_bottom = 66
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(top_bar)

	level_label = _make_label("NIV. 1", 20, Color(0.24, 0.95, 1.0))
	level_label.custom_minimum_size = Vector2(180, 0)
	top_bar.add_child(level_label)

	var left_sp := Control.new()
	left_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(left_sp)

	timer_label = _make_label("00:00", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	top_bar.add_child(timer_label)

	var right_sp := Control.new()
	right_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(right_sp)

	var stats_box := VBoxContainer.new()
	stats_box.custom_minimum_size = Vector2(200, 0)
	stats_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(stats_box)

	score_label = _make_label("SCORE : 0", 17, Color(1.0, 0.88, 0.35), HORIZONTAL_ALIGNMENT_RIGHT)
	stats_box.add_child(score_label)
	kills_label = _make_label("ÉLIM. : 0", 14, Color(0.96, 0.45, 0.78), HORIZONTAL_ALIGNMENT_RIGHT)
	stats_box.add_child(kills_label)

	# Boss HP bar
	boss_bar_container = VBoxContainer.new()
	boss_bar_container.set_anchors_preset(Control.PRESET_TOP_WIDE)
	boss_bar_container.offset_left = 260
	boss_bar_container.offset_right = -260
	boss_bar_container.offset_top = 74
	boss_bar_container.offset_bottom = 114
	boss_bar_container.visible = false
	hud_root.add_child(boss_bar_container)

	boss_name_label = _make_label("GARDIEN NÉON", 15, Color(1.0, 0.35, 0.48), HORIZONTAL_ALIGNMENT_CENTER)
	boss_bar_container.add_child(boss_name_label)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.custom_minimum_size = Vector2(0, 14)
	boss_hp_bar.show_percentage = false
	boss_hp_bar.add_theme_stylebox_override("background", _make_style(Color(0.12, 0.03, 0.06, 0.9), Color(1.0, 0.25, 0.42), 6, 1))
	boss_hp_bar.add_theme_stylebox_override("fill", _make_style(Color(1.0, 0.16, 0.38), Color(1.0, 0.75, 0.4), 6, 0))
	boss_bar_container.add_child(boss_hp_bar)

	# Center announcement banner
	banner_label = _make_label("", 28, Color(1.0, 0.85, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	banner_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	banner_label.offset_top = 132
	banner_label.offset_bottom = 176
	banner_label.visible = false
	hud_root.add_child(banner_label)

	# Bottom HUD: HP bar, Dash, Active weapons
	var bot_left := VBoxContainer.new()
	bot_left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bot_left.offset_left = 22
	bot_left.offset_right = 310
	bot_left.offset_top = -94
	bot_left.offset_bottom = -20
	bot_left.add_theme_constant_override("separation", 6)
	hud_root.add_child(bot_left)

	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(260, 22)
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", _make_style(Color(0.08, 0.05, 0.12, 0.88), Color(0.32, 0.95, 0.56), 8, 2))
	hp_bar.add_theme_stylebox_override("fill", _make_style(Color(0.24, 0.94, 0.52), Color(0.85, 1.0, 0.9), 8, 0))
	bot_left.add_child(hp_bar)

	var hp_row := HBoxContainer.new()
	bot_left.add_child(hp_row)
	hp_label = _make_label("100 / 100 PV", 14, Color(0.75, 1.0, 0.84))
	hp_row.add_child(hp_label)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(sp)
	dash_label = _make_label("DASH PRÊT", 13, Color(0.22, 0.95, 1.0))
	hp_row.add_child(dash_label)

	# Bottom right: active weapons & passives badges
	weapons_box = HBoxContainer.new()
	weapons_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	weapons_box.offset_left = -560
	weapons_box.offset_right = -22
	weapons_box.offset_top = -62
	weapons_box.offset_bottom = -20
	weapons_box.alignment = BoxContainer.ALIGNMENT_END
	weapons_box.add_theme_constant_override("separation", 8)
	hud_root.add_child(weapons_box)

func _build_levelup_ui() -> void:
	levelup_panel = ColorRect.new()
	levelup_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	levelup_panel.color = Color(0.02, 0.03, 0.09, 0.78)
	ui_layer.add_child(levelup_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	levelup_panel.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 22)
	center.add_child(vbox)

	var header := _make_label("NIVEAU SUPÉRIEUR !", 42, Color(0.24, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(header)

	var hint := _make_label("Choisis une amélioration (clic ou touches 1, 2, 3)", 16, Color(0.82, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(hint)

	cards_box = HBoxContainer.new()
	cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_box.add_theme_constant_override("separation", 20)
	vbox.add_child(cards_box)

func _build_pause_ui() -> void:
	pause_panel = ColorRect.new()
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.color = Color(0.02, 0.03, 0.09, 0.76)
	ui_layer.add_child(pause_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.07, 0.16, 0.94), Color(0.2, 0.92, 1.0), 16, 2))
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	vbox.add_child(_make_label("PAUSE", 40, Color(0.22, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER))

	var resume_btn := _make_button("REPRENDRE", Color(0.22, 0.94, 0.56))
	resume_btn.pressed.connect(func():
		AudioManager.play("click")
		toggle_pause()
	)
	vbox.add_child(resume_btn)

	var restart_btn := _make_button("RECOMMENCER", Color(0.18, 0.88, 1.0))
	restart_btn.pressed.connect(func():
		AudioManager.play("select")
		start_game()
	)
	vbox.add_child(restart_btn)

	pause_mute_btn = _make_button("SON : ACTIF", Color(0.82, 0.44, 1.0))
	pause_mute_btn.pressed.connect(func():
		AudioManager.toggle_mute()
		_refresh_pause_buttons()
	)
	vbox.add_child(pause_mute_btn)

	pause_crt_btn = _make_button("EFFET CRT : ACTIF", Color(1.0, 0.72, 0.22))
	pause_crt_btn.pressed.connect(func():
		SaveManager.crt_enabled = not SaveManager.crt_enabled
		SaveManager.save_data()
		_apply_crt_setting()
		_refresh_pause_buttons()
		AudioManager.play("click")
	)
	vbox.add_child(pause_crt_btn)

	var menu_btn := _make_button("MENU PRINCIPAL", Color(1.0, 0.34, 0.54))
	menu_btn.pressed.connect(func():
		AudioManager.play("click")
		_show_title()
	)
	vbox.add_child(menu_btn)

func _build_end_ui() -> void:
	end_panel = ColorRect.new()
	end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_panel.color = Color(0.02, 0.03, 0.09, 0.84)
	ui_layer.add_child(end_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_panel.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.07, 0.16, 0.95), Color(1.0, 0.28, 0.56), 16, 2))
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 46)
	margin.add_theme_constant_override("margin_right", 46)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 34)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	end_title_label = _make_label("SYSTÈME DÉTRUIT", 44, Color(1.0, 0.26, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(end_title_label)

	end_subtitle_label = _make_label("", 18, Color(1.0, 0.88, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(end_subtitle_label)

	end_stats_label = _make_label("", 19, Color(0.9, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(end_stats_label)

	end_continue_btn = _make_button("CONTINUER (MODE INFINI)", Color(1.0, 0.84, 0.22), Vector2(300, 52), 18)
	end_continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	end_continue_btn.visible = false
	end_continue_btn.pressed.connect(func():
		AudioManager.play("select")
		endless_mode = true
		end_panel.visible = false
		hud_root.visible = true
		state = State.PLAYING
		_show_banner("MODE INFINI ACTIVÉ !", Color(1.0, 0.85, 0.25), 2.5)
	)
	vbox.add_child(end_continue_btn)

	var retry_btn := _make_button("REJOUER", Color(0.18, 0.94, 1.0), Vector2(260, 52), 21)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.pressed.connect(func():
		AudioManager.play("select")
		start_game()
	)
	vbox.add_child(retry_btn)

	var menu_btn := _make_button("MENU PRINCIPAL", Color(0.82, 0.42, 1.0), Vector2(260, 46), 18)
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(func():
		AudioManager.play("click")
		_show_title()
	)
	vbox.add_child(menu_btn)

func _apply_crt_setting() -> void:
	crt_mat.set_shader_parameter("intensity", 0.36 if SaveManager.crt_enabled else 0.0)

func _refresh_pause_buttons() -> void:
	pause_mute_btn.text = "SON : MUET" if AudioManager.muted else "SON : ACTIF"
	pause_crt_btn.text = "EFFET CRT : ACTIF" if SaveManager.crt_enabled else "EFFET CRT : OFF"

func _clear_entities() -> void:
	for e in enemies:
		e.queue_free()
	enemies.clear()
	for p in projectiles:
		p.queue_free()
	projectiles.clear()
	for g in pickups:
		g.queue_free()
	pickups.clear()
	for t in texts:
		t.queue_free()
	texts.clear()
	vfx.clear()

func _show_title() -> void:
	_clear_entities()
	state = State.TITLE
	player.visible = false
	title_panel.visible = true
	hud_root.visible = false
	levelup_panel.visible = false
	pause_panel.visible = false
	end_panel.visible = false
	if SaveManager.best_score > 0:
		title_best_label.text = "RECORD : %d pts  •  MEILLEUR TEMPS : %s  •  TOTAL ÉLIM. : %d" % [
			SaveManager.best_score, GameData.format_time(SaveManager.best_time), SaveManager.total_kills
		]
	else:
		title_best_label.text = "Survis 10 minutes et bats le Gardien Final !"

func start_game() -> void:
	_clear_entities()
	run_time = 0.0
	score = 0
	kills = 0
	endless_mode = false
	victory_triggered = false
	new_record = false
	spawn_timer = 0.25
	next_boss_time = 120.0
	boss_count = 0
	pending_level_ups = 0
	shake_mag = 0.0
	hitstop_timer = 0.0
	hurt_flash = 0.0
	pulse_energy = 0.35
	banner_timer = 0.0
	banner_label.visible = false

	player.visible = true
	player.reset()
	cam.position = Vector2.ZERO
	title_panel.visible = false
	hud_root.visible = true
	levelup_panel.visible = false
	pause_panel.visible = false
	end_panel.visible = false
	boss_bar_container.visible = false
	state = State.PLAYING
	_refresh_weapons_hud()
	_refresh_hud()
	_show_banner("SURVIS !", Color(0.22, 0.96, 1.0), 1.6)

func toggle_pause() -> void:
	if state == State.PLAYING:
		state = State.PAUSED
		_refresh_pause_buttons()
		pause_panel.visible = true
	elif state == State.PAUSED:
		state = State.PLAYING
		pause_panel.visible = false

func _show_banner(text: String, color: Color, duration: float = 2.0) -> void:
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", color)
	banner_label.visible = true
	banner_timer = duration

func _setup_touch_controls() -> void:
	touch_controls = TouchControls.new()
	touch_controls.visible = false
	touch_controls.dash_pressed.connect(func():
		if state == State.PLAYING:
			_trigger_dash()
	)
	touch_controls.pause_pressed.connect(func():
		if state == State.PLAYING or state == State.PAUSED:
			toggle_pause()
	)
	ui_layer.add_child(touch_controls)

func _trigger_dash() -> void:
	if player.try_dash():
		AudioManager.play("dash", -4.0, randf_range(0.92, 1.12))
		pulse_energy = minf(1.0, pulse_energy + 0.35)
		vfx.spawn_ring(player.position, 56.0, Color(0.2, 0.95, 1.0), 3.5, 0.25)

func _unhandled_input(event: InputEvent) -> void:
	if is_mobile and state == State.PLAYING and touch_controls != null:
		if touch_controls.handle_input(event):
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.keycode
		if code == KEY_M:
			AudioManager.toggle_mute()
			if state == State.PAUSED:
				_refresh_pause_buttons()
			return
		if code == KEY_ESCAPE or code == KEY_P:
			if state == State.PLAYING or state == State.PAUSED:
				toggle_pause()
			return
		if state == State.PLAYING and (code == KEY_SPACE or code == KEY_SHIFT):
			_trigger_dash()
			return
		if state == State.LEVEL_UP:
			if code == KEY_1 and current_choices.size() >= 1:
				_choose_upgrade(0)
			elif code == KEY_2 and current_choices.size() >= 2:
				_choose_upgrade(1)
			elif code == KEY_3 and current_choices.size() >= 3:
				_choose_upgrade(2)
			return
		if (state == State.GAME_OVER or state == State.VICTORY) and code == KEY_R:
			AudioManager.play("select")
			start_game()
			return

func _process(delta: float) -> void:
	_ambient_time += delta
	var vp_size := get_viewport_rect().size
	bg_mat.set_shader_parameter("viewport_size", vp_size)
	bg_mat.set_shader_parameter("time_sec", _ambient_time)

	pulse_energy = maxf(0.0, pulse_energy - delta * 1.4)
	hurt_flash = maxf(0.0, hurt_flash - delta * 2.8)
	crt_mat.set_shader_parameter("hurt_flash", hurt_flash)

	if state == State.TITLE:
		_title_cam_pos += Vector2(28.0, 18.0) * delta
		bg_mat.set_shader_parameter("cam_offset", _title_cam_pos)
		bg_mat.set_shader_parameter("pulse_energy", 0.2 + 0.12 * sin(_ambient_time * 2.0))
		bg_mat.set_shader_parameter("danger_tint", 0.18 + 0.12 * sin(_ambient_time * 0.7))
		if randf() < delta * 6.0:
			var p := _title_cam_pos + Vector2(randf_range(-640, 640), randf_range(-360, 360))
			vfx.spawn_burst(p, Color(0.2, 0.9, 1.0) if randf() < 0.6 else Color(1.0, 0.26, 0.78), 3, 20, 75, 2.8)
		cam.position = _title_cam_pos
		vfx.tick(delta)
		return

	if touch_controls != null:
		var show_touch := is_mobile and state == State.PLAYING
		if touch_controls.visible != show_touch:
			touch_controls.visible = show_touch
			if not show_touch:
				touch_controls.reset()
				player.touch_move = Vector2.ZERO

	if state != State.PLAYING:
		return

	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		return

	run_time += delta

	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0:
			banner_label.visible = false

	# Victory trigger at 10:00
	if not endless_mode and not victory_triggered and run_time >= GameData.VICTORY_TIME:
		victory_triggered = true
		_trigger_end(true)
		return

	# Player update
	if is_mobile and touch_controls != null:
		player.touch_move = touch_controls.move_vector
		touch_controls.set_dash_state(player.dash_timer <= 0.0, player.dash_timer / maxf(player.dash_cooldown, 0.01))
	player.tick(delta)
	if player.dash_active_timer > 0.0:
		_ghost_cd -= delta
		if _ghost_cd <= 0.0:
			_ghost_cd = 0.032
			vfx.spawn_ghost(player.position, player.facing_angle, Color(0.18, 0.96, 1.0))

	# Camera smooth follow + look-ahead + shake
	shake_mag = maxf(0.0, shake_mag - delta * 28.0)
	var look_ahead := player.velocity * 0.14
	var target_cam := player.position + look_ahead
	cam.position = cam.position.lerp(target_cam, minf(1.0, delta * 9.0))
	if shake_mag > 0.1:
		cam.offset = Vector2(randf_range(-shake_mag, shake_mag), randf_range(-shake_mag, shake_mag))
	else:
		cam.offset = Vector2.ZERO

	bg_mat.set_shader_parameter("cam_offset", cam.position)
	bg_mat.set_shader_parameter("pulse_energy", pulse_energy)
	var danger := 1.0 if _has_boss() else clampf(run_time / 600.0 * 0.45, 0.0, 0.45)
	bg_mat.set_shader_parameter("danger_tint", danger)

	# Systems
	_update_spawner(delta)
	_update_weapons(delta)
	_update_enemies(delta)
	_update_projectiles(delta)
	_update_pickups(delta)
	_update_texts(delta)
	vfx.tick(delta)
	_refresh_hud()

	# Process queued level-ups
	if pending_level_ups > 0 and state == State.PLAYING:
		pending_level_ups -= 1
		_open_level_up()

func _has_boss() -> bool:
	for e in enemies:
		if e.is_boss:
			return true
	return false

func _get_spawn_pos(min_dist: float = 540.0, max_dist: float = 700.0) -> Vector2:
	var a := randf() * TAU
	var d := randf_range(min_dist, max_dist)
	return player.position + Vector2.from_angle(a) * d

func _update_spawner(delta: float) -> void:
	# Boss spawns every 2 minutes
	if run_time >= next_boss_time:
		boss_count += 1
		next_boss_time += 120.0
		var b_scale := 1.0 + (boss_count - 1) * 0.72
		var boss := Enemy.new()
		boss.setup("boss", b_scale, _get_spawn_pos(560.0, 620.0))
		boss.boss_name = "GARDIEN NÉON MK-%d" % boss_count
		enemies_node.add_child(boss)
		enemies.append(boss)
		AudioManager.play("boss_spawn", -2.0)
		shake_mag = maxf(shake_mag, 10.0)
		_show_banner("⚠ %s ⚠" % boss.boss_name, Color(1.0, 0.25, 0.42), 2.8)

	spawn_timer -= delta
	if spawn_timer > 0.0:
		return

	var difficulty := 1.0 + (run_time / 60.0) * 0.48
	var batch_size := mini(1 + int(run_time / 48.0), 7)
	spawn_timer = maxf(0.28, 1.08 - (run_time / 60.0) * 0.085)

	if enemies.size() >= max_enemies:
		return

	for i in range(batch_size):
		if enemies.size() >= max_enemies:
			break
		var r := randf()
		var kind := "chaser"
		if run_time > 75.0 and r < 0.14:
			kind = "dasher"
		elif run_time > 45.0 and r < 0.30:
			kind = "tank"
		elif r < 0.56:
			kind = "swarmer"
		var e := Enemy.new()
		e.setup(kind, difficulty, _get_spawn_pos())
		enemies_node.add_child(e)
		enemies.append(e)

func _find_nearest_enemy(origin: Vector2, max_range: float = 900.0, exclude: Dictionary = {}) -> Enemy:
	var best: Enemy = null
	var best_d2 := max_range * max_range
	for e in enemies:
		if exclude.has(e.get_instance_id()):
			continue
		var d2 := origin.distance_squared_to(e.position)
		if d2 < best_d2:
			best_d2 = d2
			best = e
	return best

func _roll_damage(base_dmg: float) -> Array:
	var dmg := base_dmg * player.damage_mult
	var is_crit := randf() < player.crit_chance
	if is_crit:
		dmg *= player.crit_mult
	return [dmg, is_crit]

func _damage_enemy(e: Enemy, base_dmg: float, kb_dir: Vector2, kb_force: float) -> bool:
	var rolled := _roll_damage(base_dmg)
	var dmg: float = rolled[0]
	var is_crit: bool = rolled[1]
	var killed := e.apply_hit(dmg, kb_dir, kb_force)

	var ft := FloatingText.new()
	var txt := "%d!" % int(round(dmg)) if is_crit else "%d" % int(round(dmg))
	var col := Color(1.0, 0.9, 0.22) if is_crit else Color(0.96, 0.98, 1.0)
	ft.setup(e.position, txt, col, 20 if is_crit else 14, 0.55)
	texts_node.add_child(ft)
	texts.append(ft)

	if is_crit:
		shake_mag = maxf(shake_mag, 2.2)

	if killed:
		_on_enemy_killed(e)
		return true
	AudioManager.play_hit()
	return false

func _on_enemy_killed(e: Enemy) -> void:
	kills += 1
	score += e.score_value
	vfx.spawn_burst(e.position, e.color, 26 if e.is_boss else 10, 75.0, 320.0 if e.is_boss else 210.0, 4.5 if e.is_boss else 3.2)
	if e.is_boss:
		vfx.spawn_ring(e.position, 190.0, Color(1.0, 0.3, 0.45), 8.0, 0.48)
		shake_mag = maxf(shake_mag, 14.0)
		hitstop_timer = 0.045
		pulse_energy = 1.0
		AudioManager.play("nova", -2.0, 0.9)
		_show_banner("BOSS ÉLIMINÉ ! +2500", Color(1.0, 0.88, 0.25), 2.2)
		# Drop big gold gems + heal orb
		for i in range(5):
			_spawn_pickup(e.position + Vector2.from_angle(TAU * i / 5.0) * 28.0, "xp", 35.0)
		_spawn_pickup(e.position, "heal", 35.0)
	else:
		AudioManager.play("kill", -10.0, randf_range(0.85, 1.25))
		_spawn_pickup(e.position, "xp", e.xp_value)
		var drop_r := randf()
		if drop_r < 0.022:
			_spawn_pickup(e.position, "heal", 26.0)
		elif drop_r < 0.032:
			_spawn_pickup(e.position, "magnet", 1.0)

	enemies.erase(e)
	e.queue_free()

func _spawn_pickup(pos: Vector2, kind: String, value: float) -> void:
	var pk := Pickup.new()
	pk.setup(pos, kind, value)
	pickups_node.add_child(pk)
	pickups.append(pk)

func _update_weapons(delta: float) -> void:
	# 1. Canon Pulse
	var p_lvl := int(player.upgrades.get("pulse_blaster", 0))
	if p_lvl > 0:
		player.pulse_timer -= delta
		if player.pulse_timer <= 0.0:
			var target := _find_nearest_enemy(player.position, 680.0)
			if target != null:
				var cd: float = [0.46, 0.41, 0.40, 0.34, 0.32, 0.24][mini(p_lvl - 1, 5)]
				var dmg: float = [18.0, 19.0, 26.0, 28.0, 39.0, 44.0][mini(p_lvl - 1, 5)]
				var count: int = [1, 2, 2, 3, 3, 5][mini(p_lvl - 1, 5)]
				var pierce: int = [0, 0, 1, 1, 2, 3][mini(p_lvl - 1, 5)]
				player.pulse_timer = cd
				var base_dir := (target.position - player.position).normalized()
				var spread := 0.14
				for i in range(count):
					var offset := (float(i) - float(count - 1) * 0.5) * spread
					var pr := Projectile.new()
					pr.setup_bullet(player.position, base_dir.rotated(offset), 760.0, dmg, pierce, Color(0.16, 0.94, 1.0), 6.0, false)
					projectiles_node.add_child(pr)
					projectiles.append(pr)
				AudioManager.play("shoot", -11.0, randf_range(0.92, 1.12))
				pulse_energy = minf(1.0, pulse_energy + 0.08)

	# 2. Lames Orbitales
	var o_lvl := int(player.upgrades.get("orbit_blades", 0))
	if o_lvl > 0:
		var rot_spd: float = [2.8, 3.3, 3.5, 3.8, 4.6, 5.2][mini(o_lvl - 1, 5)]
		player.orbit_angle += rot_spd * delta
		var blade_dmg: float = [16.0, 18.0, 25.0, 28.0, 40.0, 52.0][mini(o_lvl - 1, 5)]
		var blade_rad := 22.0 if o_lvl >= 6 else 17.0
		var blade_positions := player.get_orbit_blade_positions()
		for bp in blade_positions:
			for e: Enemy in enemies.duplicate():
				if not is_instance_valid(e):
					continue
				var eid: int = e.get_instance_id()
				if player.orbit_hit_cooldowns.has(eid):
					continue
				if bp.distance_to(e.position) <= blade_rad + e.radius:
					player.orbit_hit_cooldowns[eid] = 0.28
					var kb: Vector2 = (e.position - player.position).normalized()
					_damage_enemy(e, blade_dmg, kb, 140.0)

	# 3. Onde Nova
	var n_lvl := int(player.upgrades.get("nova_ring", 0))
	if n_lvl > 0:
		player.nova_timer -= delta
		if player.nova_timer <= 0.0:
			var cd: float = [4.2, 4.0, 3.3, 3.1, 2.65, 2.2][mini(n_lvl - 1, 5)]
			var rad: float = [135.0, 168.0, 175.0, 218.0, 225.0, 280.0][mini(n_lvl - 1, 5)]
			var dmg: float = [28.0, 36.0, 40.0, 48.0, 68.0, 88.0][mini(n_lvl - 1, 5)]
			var kb_f: float = [220.0, 250.0, 260.0, 380.0, 400.0, 480.0][mini(n_lvl - 1, 5)]
			player.nova_timer = cd
			_trigger_nova(rad, dmg, kb_f)
			if n_lvl >= 6:
				_trigger_nova(rad * 0.65, dmg * 0.6, kb_f * 0.8)

	# 4. Arc Foudroyant
	var l_lvl := int(player.upgrades.get("arc_lightning", 0))
	if l_lvl > 0:
		player.lightning_timer -= delta
		if player.lightning_timer <= 0.0:
			var first := _find_nearest_enemy(player.position, 440.0)
			if first != null:
				var cd: float = [2.8, 2.65, 2.15, 2.05, 1.75, 1.35][mini(l_lvl - 1, 5)]
				var dmg: float = [26.0, 33.0, 36.0, 42.0, 60.0, 74.0][mini(l_lvl - 1, 5)]
				var jumps: int = [3, 5, 5, 7, 7, 10][mini(l_lvl - 1, 5)]
				var j_range: float = [190.0, 200.0, 210.0, 265.0, 275.0, 320.0][mini(l_lvl - 1, 5)]
				player.lightning_timer = cd
				_fire_lightning(first, dmg, jumps, j_range)

	# 5. Micro-Missiles
	var m_lvl := int(player.upgrades.get("homing_missiles", 0))
	if m_lvl > 0:
		player.missile_timer -= delta
		if player.missile_timer <= 0.0 and enemies.size() > 0:
			var cd: float = [3.1, 2.95, 2.38, 2.25, 1.98, 1.65][mini(m_lvl - 1, 5)]
			var count: int = [2, 3, 3, 5, 5, 7][mini(m_lvl - 1, 5)]
			var dmg: float = [32.0, 40.0, 44.0, 48.0, 68.0, 76.0][mini(m_lvl - 1, 5)]
			var splash: float = [48.0, 52.0, 68.0, 72.0, 82.0, 96.0][mini(m_lvl - 1, 5)]
			var spd := 490.0 if m_lvl >= 5 else 420.0
			player.missile_timer = cd
			for i in range(count):
				var a := player.facing_angle + TAU * float(i) / float(count)
				var pr := Projectile.new()
				pr.setup_missile(player.position, Vector2.from_angle(a), spd, dmg, splash, Color(0.28, 1.0, 0.56))
				projectiles_node.add_child(pr)
				projectiles.append(pr)
			AudioManager.play("missile", -8.0, randf_range(0.9, 1.15))

	# 6. Rayon Prisme
	var b_lvl := int(player.upgrades.get("prism_beam", 0))
	if b_lvl > 0:
		player.beam_timer -= delta
		if player.beam_timer <= 0.0:
			var target := _find_nearest_enemy(player.position, 640.0)
			if target != null:
				var cd: float = [3.6, 3.4, 2.75, 2.65, 2.25, 1.85][mini(b_lvl - 1, 5)]
				var dmg: float = [42.0, 54.0, 58.0, 65.0, 96.0, 112.0][mini(b_lvl - 1, 5)]
				var width: float = [16.0, 22.0, 24.0, 26.0, 30.0, 34.0][mini(b_lvl - 1, 5)]
				var length := 780.0 if b_lvl >= 3 else 620.0
				player.beam_timer = cd
				var dir := (target.position - player.position).normalized()
				var dirs: Array[Vector2] = [dir]
				if b_lvl >= 4:
					dirs.append(-dir)
				if b_lvl >= 6:
					dirs.append(dir.rotated(PI * 0.5))
					dirs.append(dir.rotated(-PI * 0.5))
				for d in dirs:
					_fire_beam(d, length, width, dmg)
				AudioManager.play("beam", -6.0, randf_range(0.92, 1.08))
				shake_mag = maxf(shake_mag, 4.5)

func _trigger_nova(radius: float, dmg: float, kb_force: float) -> void:
	vfx.spawn_ring(player.position, radius, Color(1.0, 0.58, 0.16), 7.5, 0.36)
	AudioManager.play("nova", -8.0, randf_range(0.95, 1.12))
	pulse_energy = minf(1.0, pulse_energy + 0.45)
	shake_mag = maxf(shake_mag, 4.0)
	for e: Enemy in enemies.duplicate():
		if not is_instance_valid(e):
			continue
		var d := player.position.distance_to(e.position)
		if d <= radius + e.radius:
			var kb: Vector2 = (e.position - player.position).normalized()
			_damage_enemy(e, dmg, kb, kb_force)

func _fire_lightning(first: Enemy, dmg: float, jumps: int, jump_range: float) -> void:
	var hit_set := {}
	var pts := PackedVector2Array([player.position])
	var current: Enemy = first
	for i in range(jumps):
		if current == null or not is_instance_valid(current):
			break
		var cid := current.get_instance_id()
		hit_set[cid] = true
		pts.append(current.position)
		var next_origin := current.position
		var kb := (current.position - player.position).normalized()
		_damage_enemy(current, dmg, kb, 75.0)
		current = _find_nearest_enemy(next_origin, jump_range, hit_set)
	vfx.spawn_lightning(pts, Color(0.55, 0.7, 1.0))
	AudioManager.play("lightning", -7.0, randf_range(0.95, 1.2))

func _fire_beam(dir: Vector2, length: float, width: float, dmg: float) -> void:
	var start := player.position
	var end := start + dir * length
	vfx.spawn_beam(start, end, width, Color(1.0, 0.92, 0.25), 0.26)
	for e: Enemy in enemies.duplicate():
		if not is_instance_valid(e):
			continue
		var rel: Vector2 = e.position - start
		var proj: float = rel.dot(dir)
		if proj < -e.radius or proj > length + e.radius:
			continue
		var perp: float = absf(rel.cross(dir))
		if perp <= width * 0.65 + e.radius:
			_damage_enemy(e, dmg, dir, 140.0)

func _update_enemies(delta: float) -> void:
	for i in range(enemies.size()):
		var e := enemies[i]
		# Light separation from nearby enemies
		var sep := Vector2.ZERO
		var checks := 0
		var start_idx := maxi(0, i - 10)
		var end_idx := mini(enemies.size(), i + 10)
		for j in range(start_idx, end_idx):
			if i == j:
				continue
			var o := enemies[j]
			var diff := e.position - o.position
			var min_d := e.radius + o.radius
			var d2 := diff.length_squared()
			if d2 > 0.01 and d2 < min_d * min_d:
				sep += diff.normalized() * 68.0
				checks += 1
				if checks >= 4:
					break

		var events := e.tick(delta, player.position, sep)
		for ev in events:
			if ev["type"] == "boss_volley":
				_spawn_boss_volley(e.position, ev["dir"], int(ev["pattern"]))

		# Despawn way-too-far non-boss enemies and wrap them
		if not e.is_boss and e.position.distance_squared_to(player.position) > 1150.0 * 1150.0:
			e.position = _get_spawn_pos(540.0, 640.0)

		# Contact damage with player
		var min_p_d := e.radius + player.radius * 0.85
		if e.position.distance_squared_to(player.position) <= min_p_d * min_p_d:
			if player.take_damage(e.damage):
				hurt_flash = 0.9
				shake_mag = maxf(shake_mag, 9.0)
				hitstop_timer = 0.032
				AudioManager.play("player_hurt", -3.0)
				vfx.spawn_burst(player.position, Color(1.0, 0.25, 0.42), 14, 90, 260, 4.0)

func _spawn_boss_volley(pos: Vector2, dir: Vector2, pattern: int) -> void:
	if pattern == 0:
		var count := 12
		var base_a := dir.angle()
		for i in range(count):
			var d := Vector2.from_angle(base_a + TAU * float(i) / float(count))
			var pr := Projectile.new()
			pr.setup_bullet(pos, d, 215.0, 14.0, 0, Color(1.0, 0.24, 0.48), 7.5, true)
			projectiles_node.add_child(pr)
			projectiles.append(pr)
	else:
		for i in range(-2, 3):
			var d := dir.rotated(i * 0.16)
			var pr := Projectile.new()
			pr.setup_bullet(pos, d, 270.0, 15.0, 0, Color(1.0, 0.72, 0.18), 7.0, true)
			projectiles_node.add_child(pr)
			projectiles.append(pr)
	AudioManager.play("shoot", -6.0, 0.55)

func _update_projectiles(delta: float) -> void:
	var i := projectiles.size() - 1
	while i >= 0:
		var pr := projectiles[i]
		var target_pos := Vector2.ZERO
		var has_target := false
		if pr.is_missile:
			var t := _find_nearest_enemy(pr.position, 640.0)
			if t != null:
				target_pos = t.position
				has_target = true

		if not pr.tick(delta, target_pos, has_target):
			projectiles.remove_at(i)
			pr.queue_free()
			i -= 1
			continue

		if pr.is_enemy:
			if pr.position.distance_squared_to(player.position) <= pow(pr.radius + player.radius * 0.75, 2.0):
				if player.take_damage(pr.damage):
					hurt_flash = 0.85
					shake_mag = maxf(shake_mag, 7.5)
					AudioManager.play("player_hurt", -4.0)
				projectiles.remove_at(i)
				pr.queue_free()
		else:
			var removed := false
			for e: Enemy in enemies.duplicate():
				if not is_instance_valid(e):
					continue
				var eid: int = e.get_instance_id()
				if pr.hit_ids.has(eid):
					continue
				if pr.position.distance_squared_to(e.position) <= pow(pr.radius + e.radius, 2.0):
					if pr.is_missile:
						vfx.spawn_ring(pr.position, pr.splash_radius, pr.color, 4.0, 0.25)
						vfx.spawn_burst(pr.position, pr.color, 10, 60, 210, 3.4)
						for oe: Enemy in enemies.duplicate():
							if is_instance_valid(oe) and oe.position.distance_to(pr.position) <= pr.splash_radius + oe.radius:
								_damage_enemy(oe, pr.damage, (oe.position - pr.position).normalized(), 170.0)
						AudioManager.play("kill", -10.0, 1.35)
						projectiles.remove_at(i)
						pr.queue_free()
						removed = true
						break
					else:
						pr.hit_ids[eid] = true
						_damage_enemy(e, pr.damage, pr.velocity.normalized(), 105.0)
						if pr.pierce <= 0:
							projectiles.remove_at(i)
							pr.queue_free()
							removed = true
							break
						else:
							pr.pierce -= 1
			if removed:
				i -= 1
				continue
		i -= 1

func _update_pickups(delta: float) -> void:
	var i := pickups.size() - 1
	while i >= 0:
		var pk := pickups[i]
		if pk.tick(delta, player.position, player.magnet_radius, player.magnet_speed_bonus):
			match pk.kind:
				"heal":
					player.heal(pk.value)
					AudioManager.play("heal", -5.0)
					var ft := FloatingText.new()
					ft.setup(player.position, "+%d PV" % int(pk.value), Color(0.32, 1.0, 0.56), 17, 0.75)
					texts_node.add_child(ft)
					texts.append(ft)
				"magnet":
					for other in pickups:
						if other.kind == "xp":
							other.magnetized = true
					vfx.spawn_ring(player.position, 260.0, Color(0.8, 0.45, 1.0), 5.0, 0.4)
					AudioManager.play("level_up", -6.0, 1.25)
					_show_banner("AIMANT QUANTIQUE !", Color(0.82, 0.48, 1.0), 1.4)
				_:
					player.add_xp(pk.value)
					score += int(pk.value * 5.0)
					AudioManager.play_gem()
			pickups.remove_at(i)
			pk.queue_free()
		i -= 1

func _update_texts(delta: float) -> void:
	var i := texts.size() - 1
	while i >= 0:
		var ft := texts[i]
		if not ft.tick(delta):
			texts.remove_at(i)
			ft.queue_free()
		i -= 1

func _on_player_damaged(cur_hp: float, mx_hp: float) -> void:
	hp_bar.max_value = mx_hp
	hp_bar.value = cur_hp
	hp_label.text = "%d / %d PV" % [int(ceil(cur_hp)), int(mx_hp)]

func _on_player_xp_changed(cur_xp: float, needed: float, lvl: int) -> void:
	xp_bar.max_value = needed
	xp_bar.value = cur_xp
	level_label.text = "NIV. %d" % lvl

func _on_player_leveled_up(_new_lvl: int) -> void:
	pending_level_ups += 1
	vfx.spawn_ring(player.position, 180.0, Color(0.22, 0.96, 1.0), 6.0, 0.45)
	pulse_energy = 1.0
	AudioManager.play("level_up", -4.0)

func _on_player_died() -> void:
	_trigger_end(false)

func _trigger_end(is_victory: bool) -> void:
	new_record = SaveManager.record_run(score, run_time, kills, player.level)
	hud_root.visible = false
	levelup_panel.visible = false
	pause_panel.visible = false
	end_panel.visible = true
	if is_victory:
		state = State.VICTORY
		end_title_label.text = "VICTOIRE !"
		end_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
		end_subtitle_label.text = "Tu as survécu 10 minutes !" + ("  •  NOUVEAU RECORD !" if new_record else "")
		end_continue_btn.visible = true
		AudioManager.play("victory", -2.0)
	else:
		state = State.GAME_OVER
		end_title_label.text = "SYSTÈME DÉTRUIT"
		end_title_label.add_theme_color_override("font_color", Color(1.0, 0.26, 0.45))
		end_subtitle_label.text = "NOUVEAU RECORD !" if new_record else "Record : %d pts (%s)" % [SaveManager.best_score, GameData.format_time(SaveManager.best_time)]
		end_continue_btn.visible = false
		AudioManager.play("gameover", -2.0)

	end_stats_label.text = "Temps : %s   •   Niveau : %d\nÉliminations : %d   •   Score : %d pts" % [
		GameData.format_time(run_time), player.level, kills, score
	]

func _open_level_up() -> void:
	current_choices = GameData.get_choices(player.upgrades, 3)
	if current_choices.is_empty():
		# Everything maxed -> bonus heal + score!
		player.heal(35.0)
		score += 1000
		_show_banner("TOUT AU MAX ! +35 PV & +1000", Color(1.0, 0.88, 0.25), 1.6)
		return

	state = State.LEVEL_UP
	for child in cards_box.get_children():
		child.queue_free()

	for idx in range(current_choices.size()):
		var info: Dictionary = current_choices[idx]
		var id: String = info["id"]
		var cur_lvl := int(player.upgrades.get(id, 0))
		var next_lvl := cur_lvl + 1
		var col: Color = info["color"]
		var descs: Array = info["descriptions"]
		var desc_text: String = descs[mini(cur_lvl, descs.size() - 1)]

		var card := Button.new()
		card.custom_minimum_size = Vector2(270, 260)
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("normal", _make_style(Color(0.05, 0.08, 0.19, 0.94), col, 14, 2))
		card.add_theme_stylebox_override("hover", _make_style(Color(col.r * 0.22, col.g * 0.22, col.b * 0.30, 0.98), Color.WHITE, 14, 3))
		card.add_theme_stylebox_override("pressed", _make_style(Color(col.r * 0.36, col.g * 0.36, col.b * 0.44, 1.0), col, 14, 2))

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 18)
		margin.add_theme_constant_override("margin_right", 18)
		margin.add_theme_constant_override("margin_top", 18)
		margin.add_theme_constant_override("margin_bottom", 18)
		card.add_child(margin)

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 10)
		margin.add_child(cv)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(top_row)

		var tag_lbl := _make_label(info["tag"], 12, col)
		top_row.add_child(tag_lbl)
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_child(sp)
		var key_lbl := _make_label("[%d]" % (idx + 1), 13, Color(0.7, 0.8, 0.95))
		top_row.add_child(key_lbl)

		var name_lbl := _make_label(info["name"], 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		cv.add_child(name_lbl)

		var lvl_lbl := _make_label("NOUVEAU !" if cur_lvl == 0 else "NIV. %d  →  NIV. %d" % [cur_lvl, next_lvl], 14, col, HORIZONTAL_ALIGNMENT_CENTER)
		cv.add_child(lvl_lbl)

		var sep := ColorRect.new()
		sep.custom_minimum_size = Vector2(0, 2)
		sep.color = Color(col.r, col.g, col.b, 0.5)
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(sep)

		var desc_lbl := _make_label(desc_text, 15, Color(0.86, 0.92, 0.99), HORIZONTAL_ALIGNMENT_CENTER)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(desc_lbl)

		var choice_idx := idx
		card.pressed.connect(func(): _choose_upgrade(choice_idx))
		cards_box.add_child(card)

	levelup_panel.visible = true

func _choose_upgrade(idx: int) -> void:
	var info: Dictionary = current_choices[idx]
	player.apply_upgrade(info["id"])
	AudioManager.play("select", -4.0)
	_refresh_weapons_hud()
	levelup_panel.visible = false
	state = State.PLAYING

func _refresh_weapons_hud() -> void:
	for child in weapons_box.get_children():
		child.queue_free()
	for id in player.upgrades.keys():
		var lvl := int(player.upgrades[id])
		var info: Dictionary = GameData.UPGRADES[id]
		var col: Color = info["color"]
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.08, 0.18, 0.86), col, 8, 2))
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 8)
		m.add_theme_constant_override("margin_right", 8)
		m.add_theme_constant_override("margin_top", 4)
		m.add_theme_constant_override("margin_bottom", 4)
		badge.add_child(m)
		var short_name := String(info["name"]).left(4).to_upper()
		var lbl := _make_label("%s %d" % [short_name, lvl], 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		m.add_child(lbl)
		weapons_box.add_child(badge)

func _refresh_hud() -> void:
	timer_label.text = GameData.format_time(run_time)
	score_label.text = "SCORE : %d" % score
	kills_label.text = "ÉLIM. : %d" % kills
	hp_bar.max_value = player.max_hp
	hp_bar.value = player.hp
	hp_label.text = "%d / %d PV" % [int(ceil(player.hp)), int(player.max_hp)]
	if player.dash_timer > 0.0:
		dash_label.text = "DASH %.1fs" % player.dash_timer
		dash_label.add_theme_color_override("font_color", Color(0.65, 0.72, 0.82))
	else:
		dash_label.text = "DASH PRÊT"
		dash_label.add_theme_color_override("font_color", Color(0.22, 0.96, 1.0))

	var boss: Enemy = null
	for e in enemies:
		if e.is_boss:
			boss = e
			break
	if boss != null:
		boss_bar_container.visible = true
		boss_name_label.text = boss.boss_name
		boss_hp_bar.max_value = boss.max_hp
		boss_hp_bar.value = boss.hp
	else:
		boss_bar_container.visible = false
