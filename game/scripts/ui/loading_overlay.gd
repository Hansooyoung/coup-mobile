class_name LoadingOverlay
extends Control

## Clean dark-slate tabletop loading stage highlighting the illustrated Crayon cards in an interactive 5-card fan.

signal loading_finished()

const WARMUP_PATHS: Array[String] = [
	"res://scenes/main_menu.tscn",
	"res://scenes/lan_lobby.tscn",
	"res://scenes/game_table.tscn",
	"res://assets/branding/wordmark.png",
	"res://assets/cards/png/card_back.png",
	"res://assets/cards/composed/duke_card.png",
	"res://assets/cards/composed/assassin_card.png",
	"res://assets/cards/composed/captain_card.png",
	"res://assets/cards/composed/ambassador_card.png",
	"res://assets/cards/composed/contessa_card.png",
]

const SPOTLIGHT_ROLES: Array[Array] = [
	[CoupTypes.Role.DUKE, "Duke", "role_tip_duke"],
	[CoupTypes.Role.ASSASSIN, "Assassin", "role_tip_assassin"],
	[CoupTypes.Role.CAPTAIN, "Captain", "role_tip_captain"],
	[CoupTypes.Role.AMBASSADOR, "Ambassador", "role_tip_ambassador"],
	[CoupTypes.Role.CONTESSA, "Contessa", "role_tip_contessa"],
]

var _wordmark: TextureRect
var _mode_lbl: Label
var _fan_stage: Control
var _fan_backs: Array[TextureRect] = []
var _center_card: TextureRect
var _card_btn: Button
var _role_banner: PanelContainer
var _role_title: Label
var _tip_lbl: Label
var _status_lbl: Label
var _progress_bar: ProgressBar
var _pct_lbl: Label

var _audio: AudioController
var _active: bool = false
var _elapsed: float = 0.0
var _min_duration: float = 1.6
var _warmup_idx: int = 0
var _finishing: bool = false
var _role_cursor: int = 0
var _flip_accum: float = 0.0
var _flipping: bool = false
var _fan_bob: float = 0.0
var _on_done: Callable = Callable()
var _fade_tween: Tween
var _flip_tween: Tween
var _fan_tween: Tween
var _warm_resources: Array[Resource] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	MedievalTheme.apply_clean_backdrop(bg, false)
	add_child(bg)
	MedievalTheme.add_court_frame_overlay(self, 16.0, 1)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vbox.add_theme_constant_override("separation", 18)
	add_child(root_vbox)

	_wordmark = TextureRect.new()
	_wordmark.custom_minimum_size = Vector2(320.0, 96.0)
	_wordmark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wordmark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wordmark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wordmark.texture = MedievalTheme.get_tex("res://assets/branding/wordmark.png")
	root_vbox.add_child(_wordmark)

	_mode_lbl = Label.new()
	_mode_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_lbl.text = "Loading Game"
	MedievalTheme.style_label(_mode_lbl, 21, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 2, true)
	root_vbox.add_child(_mode_lbl)

	# 5-card interactive fan stage (crayon art stays strictly on cards)
	_fan_stage = Control.new()
	_fan_stage.custom_minimum_size = Vector2(460.0, 212.0)
	_fan_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root_vbox.add_child(_fan_stage)

	var back_tex: Texture2D = MedievalTheme.get_tex("res://assets/cards/png/card_back.png")
	var fan_angles: Array[float] = [-18.0, -9.0, 9.0, 18.0]
	var fan_offsets: Array[Vector2] = [Vector2(68.0, 26.0), Vector2(118.0, 16.0), Vector2(236.0, 16.0), Vector2(286.0, 26.0)]
	for i: int in range(4):
		var fb: TextureRect = TextureRect.new()
		fb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fb.custom_minimum_size = Vector2(104.0, 146.0)
		fb.size = Vector2(104.0, 146.0)
		fb.pivot_offset = Vector2(52.0, 73.0)
		fb.position = fan_offsets[i]
		fb.rotation_degrees = fan_angles[i]
		fb.modulate = Color(0.84, 0.84, 0.86, 0.85)
		fb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fb.texture = back_tex
		_fan_stage.add_child(fb)
		_fan_backs.append(fb)

	_center_card = TextureRect.new()
	_center_card.size = Vector2(134.0, 188.0)
	_center_card.pivot_offset = Vector2(67.0, 94.0)
	_center_card.position = Vector2(163.0, 10.0)
	_center_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_center_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_center_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fan_stage.add_child(_center_card)

	_card_btn = Button.new()
	_card_btn.flat = true
	_card_btn.position = Vector2(158.0, 6.0)
	_card_btn.size = Vector2(144.0, 196.0)
	_card_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_card_btn.pressed.connect(_on_center_card_clicked)
	_fan_stage.add_child(_card_btn)

	# Clean dark-slate card spotlight box
	_role_banner = PanelContainer.new()
	_role_banner.custom_minimum_size = Vector2(600.0, 92.0)
	_role_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_role_banner.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 26.0, 16.0))
	root_vbox.add_child(_role_banner)

	var lore_box: VBoxContainer = VBoxContainer.new()
	lore_box.alignment = BoxContainer.ALIGNMENT_CENTER
	lore_box.add_theme_constant_override("separation", 6)
	_role_banner.add_child(lore_box)

	_role_title = Label.new()
	_role_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalTheme.style_label(_role_title, 22, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 2, true)
	lore_box.add_child(_role_title)

	_tip_lbl = Label.new()
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MedievalTheme.style_label(_tip_lbl, 15, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_MED_PATH)
	lore_box.add_child(_tip_lbl)

	# Clean progress bar track
	var prog_wrap: VBoxContainer = VBoxContainer.new()
	prog_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	prog_wrap.add_theme_constant_override("separation", 8)
	root_vbox.add_child(prog_wrap)

	var bar_row: HBoxContainer = HBoxContainer.new()
	bar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_row.add_theme_constant_override("separation", 12)
	prog_wrap.add_child(bar_row)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(390.0, 10.0)
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	MedievalTheme.style_progress_bar(_progress_bar, MedievalTheme.COL_MINT)
	bar_row.add_child(_progress_bar)

	_pct_lbl = Label.new()
	_pct_lbl.custom_minimum_size = Vector2(46.0, 0.0)
	_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pct_lbl.text = "0%"
	MedievalTheme.style_label(_pct_lbl, 15, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
	bar_row.add_child(_pct_lbl)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalTheme.style_label(_status_lbl, 13, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_MED_PATH)
	prog_wrap.add_child(_status_lbl)

	set_process(false)


func bind_audio(audio: AudioController) -> void:
	_audio = audio


func _exit_tree() -> void:
	_kill_overlay_tweens()
	_warm_resources.clear()


func _kill_overlay_tweens() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
		_fade_tween = null
	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
		_flip_tween = null
	if _fan_tween != null and _fan_tween.is_valid():
		_fan_tween.kill()
		_fan_tween = null
	_flipping = false
	if is_instance_valid(_center_card):
		_center_card.scale = Vector2.ONE


func start_boot_sequence(done_cb: Callable = Callable()) -> void:
	_kill_overlay_tweens()
	_on_done = done_cb
	_mode_lbl.text = CoupLocale.t("loading_game")
	_status_lbl.text = CoupLocale.t("loading_tip")
	_role_cursor = randi() % SPOTLIGHT_ROLES.size()
	_apply_spotlight_role(_role_cursor)
	var is_headless: bool = (DisplayServer.get_name() == "headless")
	_min_duration = 0.08 if is_headless else 1.75
	_warmup_idx = 0
	_elapsed = 0.0
	_flip_accum = 0.0
	_finishing = false
	_active = true
	_update_progress(0.0)
	modulate.a = 1.0
	visible = true
	_animate_fan_enter()
	set_process(true)


func start_match_transition(title_text: String, status_text: String, mid_cb: Callable = Callable(), done_cb: Callable = Callable()) -> void:
	_kill_overlay_tweens()
	_on_done = done_cb
	_mode_lbl.text = title_text
	_status_lbl.text = status_text
	_role_cursor = randi() % SPOTLIGHT_ROLES.size()
	_apply_spotlight_role(_role_cursor)
	var is_headless: bool = (DisplayServer.get_name() == "headless")
	_min_duration = 0.08 if is_headless else 0.95
	_warmup_idx = WARMUP_PATHS.size()
	_elapsed = 0.0
	_flip_accum = 0.0
	_finishing = false
	_active = true
	_update_progress(0.0)
	modulate.a = 1.0
	visible = true
	_animate_fan_enter()
	set_process(true)
	if mid_cb.is_valid():
		mid_cb.call()


func _process(delta: float) -> void:
	if not _active or _finishing:
		return
	var dt: float = minf(delta, 0.05)
	_elapsed += dt
	_flip_accum += dt
	_fan_bob += dt * 1.8
	_center_card.position.y = 10.0 + sin(_fan_bob) * 3.0

	if _flip_accum >= 1.25 and not _flipping:
		_flip_accum = 0.0
		_flip_to_next_role(false)

	if _warmup_idx < WARMUP_PATHS.size():
		var path: String = WARMUP_PATHS[_warmup_idx]
		if ResourceLoader.exists(path):
			var res: Resource = ResourceLoader.load(path)
			if res != null:
				_warm_resources.append(res)
		_warmup_idx += 1

	var res_ratio: float = float(_warmup_idx) / float(maxi(1, WARMUP_PATHS.size()))
	var time_ratio: float = clampf(_elapsed / maxf(0.05, _min_duration), 0.0, 1.0)
	var pct: float = roundf(minf(res_ratio, time_ratio) * 100.0) if _warmup_idx < WARMUP_PATHS.size() else roundf(time_ratio * 100.0)
	_update_progress(pct)

	if _warmup_idx >= WARMUP_PATHS.size() and _elapsed >= _min_duration:
		_finish_loading()


func _animate_fan_enter() -> void:
	if _fan_tween != null and _fan_tween.is_valid():
		_fan_tween.kill()
	_fan_stage.scale = Vector2(0.92, 0.92)
	_fan_stage.pivot_offset = Vector2(230.0, 106.0)
	_fan_tween = create_tween()
	_fan_tween.tween_property(_fan_stage, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_center_card_clicked() -> void:
	if _active and not _finishing:
		_flip_accum = 0.0
		_flip_to_next_role(true)


func _flip_to_next_role(with_sfx: bool) -> void:
	if _flipping:
		return
	_flipping = true
	_role_cursor = (_role_cursor + 1) % SPOTLIGHT_ROLES.size()
	if with_sfx and _audio != null:
		_audio.play_sfx("card_deal")
	var next_idx: int = _role_cursor
	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	_flip_tween = create_tween()
	_flip_tween.tween_property(_center_card, "scale:x", 0.06, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_flip_tween.tween_callback(func() -> void: _apply_spotlight_role(next_idx))
	_flip_tween.tween_property(_center_card, "scale:x", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_flip_tween.tween_callback(func() -> void: _flipping = false)


func _apply_spotlight_role(idx: int) -> void:
	var row: Array = SPOTLIGHT_ROLES[idx]
	var role_id: int = int(row[0])
	_center_card.texture = MedievalTheme.get_card_texture(role_id, true)
	_role_title.text = str(row[1])
	MedievalTheme.style_label(_role_title, 22, MedievalTheme.get_role_color(role_id), MedievalTheme.FONT_DISPLAY_PATH, 2, true)
	_tip_lbl.text = CoupLocale.t(str(row[2]))


func _update_progress(pct: float) -> void:
	_progress_bar.value = pct
	_pct_lbl.text = "%d%%" % int(pct)


func _finish_loading() -> void:
	_finishing = true
	_update_progress(100.0)
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.22)
	_fade_tween.tween_callback(func() -> void:
		_active = false
		visible = false
		modulate.a = 1.0
		set_process(false)
		if _on_done.is_valid():
			_on_done.call()
		loading_finished.emit()
	)
