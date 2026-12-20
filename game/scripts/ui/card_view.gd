class_name CardView
extends Control

## Displays one Coup influence card (hidden back or composed Medieval role card), with dissolve shader and Slain stamp.

signal card_pressed(card_index: int)

const DISSOLVE_SHADER_PATH: String = "res://shaders/card_dissolve.gdshader"
const BURN_NOISE_PATH: String = "res://assets/ui/vfx/vfx_burn_noise.png"

@onready var _art_rect: TextureRect = $ArtRect
@onready var _slain_stamp: TextureRect = $SlainStamp
@onready var _select_outline: Panel = $SelectOutline
@onready var _hit_btn: Button = $HitButton

var card_index: int = -1
var current_role: int = CoupTypes.ROLE_HIDDEN
var is_revealed: bool = false
var is_mini: bool = false
var _is_selectable: bool = false
var _is_selected: bool = false
var _is_peekable: bool = false
var _shader_mat: ShaderMaterial
var _active_tween: Tween
var _burn_tween: Tween
var _hover_tween: Tween
var rest_local_pos: Vector2 = Vector2.ZERO
var rest_rotation_deg: float = 0.0
var _deal_serial: int = 0


func _ready() -> void:
	pivot_offset = size * 0.5
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	_hit_btn.pressed.connect(_on_hit_pressed)
	_hit_btn.button_down.connect(func() -> void:
		if _is_selectable:
			scale = Vector2(0.95, 0.95)
	)
	_hit_btn.mouse_entered.connect(_on_hover_enter)
	_hit_btn.mouse_exited.connect(_on_hover_exit)

	if ResourceLoader.exists(DISSOLVE_SHADER_PATH):
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = load(DISSOLVE_SHADER_PATH) as Shader
		_shader_mat.set_shader_parameter("dissolve_amount", 0.0)
		_shader_mat.set_shader_parameter("desaturate_amount", 0.0)
		var noise_tex: Texture2D = MedievalTheme.get_tex(BURN_NOISE_PATH)
		if noise_tex != null:
			_shader_mat.set_shader_parameter("noise_tex", noise_tex)
			_shader_mat.set_shader_parameter("use_noise_tex", true)
		_art_rect.material = _shader_mat

	_slain_stamp.texture = MedievalTheme.get_tex("res://assets/ui/exposed_stamp.png")
	_slain_stamp.visible = false
	_apply_outline_style(false)


func configure(idx: int, role: int, revealed_flag: bool, show_face: bool, mini_mode: bool = false) -> void:
	card_index = idx
	current_role = role
	is_revealed = revealed_flag
	is_mini = mini_mode
	_art_rect.texture = MedievalTheme.get_card_texture(role, show_face or revealed_flag)

	_slain_stamp.visible = revealed_flag
	_slain_stamp.rotation_degrees = -12.0 if not mini_mode else -15.0
	var stamp_scale: float = 0.48 if mini_mode else 1.0
	_slain_stamp.scale = Vector2(stamp_scale, stamp_scale)
	_slain_stamp.modulate = Color(1.0, 1.0, 1.0, 0.92)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("dissolve_amount", 0.0)
		_shader_mat.set_shader_parameter("desaturate_amount", 0.72 if revealed_flag else 0.0)


func set_selectable(enabled: bool, selected: bool = false) -> void:
	var changed_sel: bool = (_is_selected != selected)
	_is_selectable = enabled
	_is_selected = selected
	_hit_btn.disabled = not (_is_selectable or _is_peekable)
	_hit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (_is_selectable or _is_peekable) else Control.CURSOR_ARROW
	_apply_outline_style(enabled)
	if not enabled:
		if _hover_tween != null and _hover_tween.is_valid():
			_hover_tween.kill()
			_hover_tween = null
		if _active_tween == null or not _active_tween.is_valid():
			scale = Vector2.ONE
		_art_rect.position = Vector2.ZERO
	elif changed_sel or selected:
		if _hover_tween != null and _hover_tween.is_valid():
			_hover_tween.kill()
		var target_s: Vector2 = Vector2(1.06, 1.06) if selected else Vector2.ONE
		var target_y: float = -8.0 if selected else 0.0
		_hover_tween = create_tween().set_parallel(true)
		_hover_tween.tween_property(self, "scale", target_s, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_hover_tween.tween_property(_art_rect, "position:y", target_y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func set_peekable(enabled: bool) -> void:
	_is_peekable = enabled
	_hit_btn.disabled = not (_is_selectable or _is_peekable)
	_hit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (_is_selectable or _is_peekable) else Control.CURSOR_ARROW


func focus_card() -> void:
	if _hit_btn != null and not _hit_btn.disabled and _hit_btn.is_inside_tree():
		_hit_btn.grab_focus()


func play_deal_in(from_global_pos: Vector2, delay_sec: float = 0.0) -> void:
	_deal_serial += 1
	var my_serial: int = _deal_serial
	_kill_tween()
	var parent_ctrl: Control = get_parent_control()
	if from_global_pos.length_squared() < 4.0 or parent_ctrl == null or parent_ctrl.global_position.length_squared() < 4.0:
		position = rest_local_pos
		rotation_degrees = rest_rotation_deg
		scale = Vector2.ONE
		modulate.a = 1.0
		return
	var start_local: Vector2 = parent_ctrl.get_global_transform().affine_inverse() * from_global_pos
	modulate.a = 0.0
	position = start_local
	scale = Vector2(0.45, 0.45)
	rotation_degrees = rest_rotation_deg - 14.0
	if delay_sec > 0.0:
		await get_tree().create_timer(delay_sec).timeout
		if not is_inside_tree() or my_serial != _deal_serial:
			return
	_active_tween = create_tween().set_parallel(true)
	_active_tween.tween_property(self, "position", rest_local_pos, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "rotation_degrees", rest_rotation_deg, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "modulate:a", 1.0, 0.16)


func play_flip_reveal(new_role: int, midflip_cb: Callable = Callable(), start_face_down: bool = false) -> void:
	current_role = new_role
	if start_face_down:
		_art_rect.texture = MedievalTheme.get_card_texture(CoupTypes.ROLE_HIDDEN, false)
	_kill_tween()
	_active_tween = create_tween()
	_active_tween.tween_property(self, "scale:x", 0.02, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_active_tween.tween_callback(func() -> void:
		_art_rect.texture = MedievalTheme.get_card_texture(new_role, true)
		if midflip_cb.is_valid():
			midflip_cb.call()
	)
	_active_tween.tween_property(self, "scale:x", 1.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_burn_slain() -> void:
	is_revealed = true
	var target_stamp: float = 0.48 if is_mini else 1.0
	_slain_stamp.visible = true
	_slain_stamp.scale = Vector2(target_stamp * 2.1, target_stamp * 2.1)
	_slain_stamp.modulate.a = 0.0
	if _burn_tween != null and _burn_tween.is_valid():
		_burn_tween.kill()
	_burn_tween = create_tween().set_parallel(true)
	_burn_tween.tween_property(_slain_stamp, "scale", Vector2(target_stamp, target_stamp), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_burn_tween.tween_property(_slain_stamp, "modulate:a", 0.94, 0.18)
	if _shader_mat != null:
		_burn_tween.tween_method(
			func(v: float) -> void: _shader_mat.set_shader_parameter("desaturate_amount", v),
			0.0, 0.72, 0.35
		)


func play_discard_dissolve() -> void:
	if _shader_mat == null:
		return
	if _burn_tween != null and _burn_tween.is_valid():
		_burn_tween.kill()
	_burn_tween = create_tween()
	_burn_tween.tween_method(
		func(v: float) -> void: _shader_mat.set_shader_parameter("dissolve_amount", v),
		0.0, 1.0, 0.32
	)


func _on_hover_enter() -> void:
	if not _is_selectable or is_mini or DisplayServer.is_touchscreen_available():
		return
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(_art_rect, "position:y", -8.0, 0.12)


func _on_hover_exit() -> void:
	if is_mini or DisplayServer.is_touchscreen_available():
		return
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	var target_s: Vector2 = Vector2(1.04, 1.04) if _is_selected else Vector2.ONE
	var target_y: float = -6.0 if _is_selected else 0.0
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.tween_property(self, "scale", target_s, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(_art_rect, "position:y", target_y, 0.12)


func _on_hit_pressed() -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
		_hover_tween = null
	if _is_selectable or _is_peekable:
		card_pressed.emit(card_index)


func _apply_outline_style(show_border: bool) -> void:
	_select_outline.visible = show_border or _is_selected
	if not _select_outline.visible:
		return
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.border_color = MedievalTheme.COL_MINT_BRIGHT if _is_selected else MedievalTheme.COL_GOLD
	_select_outline.add_theme_stylebox_override("panel", sb)


func _kill_tween() -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = null
	_art_rect.position = Vector2.ZERO
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	if _burn_tween != null and _burn_tween.is_valid():
		_burn_tween.kill()
	_burn_tween = null
