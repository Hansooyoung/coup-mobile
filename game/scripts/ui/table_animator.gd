class_name TableAnimator
extends Control

## Orchestrates Medieval Coup animations (coins flight, target dashed cyan beam, sword clash, shield block, dagger strike, Coup stamp, banner unfurl, toast queue, confetti).

var _beam_active: bool = false
var _beam_from: Vector2 = Vector2.ZERO
var _beam_to: Vector2 = Vector2.ZERO
var _beam_phase: float = 0.0
var _beam_serial: int = 0

var _toast_queue: Array[Dictionary] = []
var _toast_busy: bool = false
var _beam_poly: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _banner_tween: Tween
var _shake_tween: Tween
var _shake_rest_positions: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	if _beam_active:
		_beam_phase += delta * 2.4
		queue_redraw()


func _draw() -> void:
	if not _beam_active:
		return
	var local_from: Vector2 = _beam_from - global_position
	var local_to: Vector2 = _beam_to - global_position
	var dir: Vector2 = (local_to - local_from)
	var dist: float = dir.length()
	if dist < 8.0:
		return
	var unit: Vector2 = dir / dist
	var dash_len: float = 14.0
	var gap_len: float = 10.0
	var step: float = dash_len + gap_len
	var offset: float = fmod(_beam_phase * 28.0, step)
	var d: float = offset
	while d < dist - 14.0:
		var p0: Vector2 = local_from + unit * d
		var p1: Vector2 = local_from + unit * minf(d + dash_len, dist - 12.0)
		draw_line(p0, p1, MedievalTheme.COL_MINT_BRIGHT, 3.5, true)
		d += step

	var perp: Vector2 = Vector2(-unit.y, unit.x) * 8.0
	var tip: Vector2 = local_to
	var base: Vector2 = local_to - unit * 16.0
	_beam_poly[0] = tip
	_beam_poly[1] = base + perp
	_beam_poly[2] = base - perp
	draw_colored_polygon(_beam_poly, MedievalTheme.COL_MINT)


func set_target_beam(from_global: Vector2, to_global: Vector2, active: bool) -> void:
	_beam_serial += 1
	_beam_active = active
	_beam_from = from_global
	_beam_to = to_global
	set_process(active)
	queue_redraw()


func spawn_coin_flight(from_global: Vector2, to_global: Vector2, visual_count: int = 1) -> void:
	var n: int = clampi(visual_count, 1, 3)
	var tex: Texture2D = MedievalTheme.get_tex("res://assets/ui/coins/coin_1.png")
	if tex == null:
		return
	for i: int in range(n):
		var sprite: TextureRect = TextureRect.new()
		sprite.texture = tex
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.size = Vector2(28.0, 28.0)
		sprite.pivot_offset = Vector2(14.0, 14.0)
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(sprite)
		sprite.global_position = from_global - Vector2(14.0, 14.0)

		var ctrl: Vector2 = (from_global + to_global) * 0.5 + Vector2(0.0, -56.0 - float(i) * 12.0)
		var delay: float = float(i) * 0.06
		var tw: Tween = create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.tween_method(
			func(t_val: float) -> void:
				if not is_instance_valid(sprite):
					return
				var p0: Vector2 = from_global.lerp(ctrl, t_val)
				var p1: Vector2 = ctrl.lerp(to_global, t_val)
				sprite.global_position = p0.lerp(p1, t_val) - Vector2(14.0, 14.0)
				sprite.rotation_degrees = t_val * 360.0,
			0.0, 1.0, 0.42
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(sprite.queue_free)


func play_challenge_clash(pos_a: Vector2, pos_b: Vector2, shake_node: Control = null) -> void:
	var mid: Vector2 = (pos_a + pos_b) * 0.5
	var clash_tex: Texture2D = MedievalTheme.get_vfx_tex("clash_swords")
	if clash_tex == null:
		clash_tex = MedievalTheme.get_ui_icon("challenge")
	if clash_tex != null:
		var crest: TextureRect = _make_fx_sprite(clash_tex, Vector2(96.0, 96.0), mid)
		crest.scale = Vector2(0.28, 0.28)
		crest.rotation_degrees = -10.0
		var tw: Tween = create_tween()
		tw.tween_property(crest, "scale", Vector2(1.22, 1.22), 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(crest, "rotation_degrees", 4.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.30)
		tw.tween_property(crest, "modulate:a", 0.0, 0.22)
		tw.tween_callback(crest.queue_free)
	_spawn_burst_particles(mid, MedievalTheme.COL_GOLD, 18)
	if shake_node != null:
		play_shake(shake_node, 7.0, 0.25)


func play_block_shield(pos: Vector2) -> void:
	var shield_tex: Texture2D = MedievalTheme.get_vfx_tex("shield_crest")
	if shield_tex == null:
		shield_tex = MedievalTheme.get_ui_icon("block")
	if shield_tex != null:
		var shield: TextureRect = _make_fx_sprite(shield_tex, Vector2(92.0, 92.0), pos)
		shield.scale = Vector2(0.38, 0.38)
		var tw: Tween = create_tween()
		tw.tween_property(shield, "scale", Vector2(1.16, 1.16), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.26)
		tw.tween_property(shield, "modulate:a", 0.0, 0.22)
		tw.tween_callback(shield.queue_free)
	_spawn_burst_particles(pos, MedievalTheme.COL_GOLD, 16)


func play_dagger_strike(from_pos: Vector2, to_pos: Vector2, shake_node: Control = null) -> void:
	var blade_tex: Texture2D = MedievalTheme.get_vfx_tex("dagger_blade")
	if blade_tex == null:
		blade_tex = MedievalTheme.get_action_icon(CoupTypes.ActionType.ASSASSINATE)
	if blade_tex == null:
		return
	var dagger: TextureRect = _make_fx_sprite(blade_tex, Vector2(64.0, 64.0), from_pos)
	dagger.rotation = (to_pos - from_pos).angle() + PI * 0.25
	var tw: Tween = create_tween()
	tw.tween_property(dagger, "global_position", to_pos - Vector2(32.0, 32.0), 0.24).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		var slash_tex: Texture2D = MedievalTheme.get_vfx_tex("slash_arc")
		if slash_tex != null:
			var slash: TextureRect = _make_fx_sprite(slash_tex, Vector2(96.0, 96.0), to_pos)
			slash.rotation = randf_range(-0.35, 0.35)
			slash.scale = Vector2(0.65, 0.65)
			var stw: Tween = create_tween().set_parallel(true)
			stw.tween_property(slash, "scale", Vector2(1.26, 1.26), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			stw.tween_property(slash, "modulate:a", 0.0, 0.24).set_delay(0.06)
			stw.chain().tween_callback(slash.queue_free)
		_spawn_burst_particles(to_pos, MedievalTheme.COL_CRIMSON, 18)
		if shake_node != null:
			play_shake(shake_node, 6.0, 0.20)
		dagger.queue_free()
	)


func play_coup_stamp(target_pos: Vector2, shake_node: Control = null) -> void:
	var coup_tex: Texture2D = MedievalTheme.get_vfx_tex("coup_seal")
	if coup_tex == null:
		coup_tex = MedievalTheme.get_action_icon(CoupTypes.ActionType.COUP)
	if coup_tex != null:
		var seal: TextureRect = _make_fx_sprite(coup_tex, Vector2(104.0, 104.0), target_pos)
		seal.scale = Vector2(2.2, 2.2)
		var tw: Tween = create_tween()
		tw.tween_property(seal, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.36)
		tw.tween_property(seal, "modulate:a", 0.0, 0.24)
		tw.tween_callback(seal.queue_free)
	_spawn_burst_particles(target_pos, MedievalTheme.COL_CRIMSON, 24)
	if shake_node != null:
		play_shake(shake_node, 10.0, 0.30)


func show_banner_unfurl(banner_panel: Control, label: Label, text: String) -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	label.text = text
	banner_panel.pivot_offset = banner_panel.size * 0.5
	banner_panel.scale = Vector2(0.45, 0.85)
	_banner_tween = create_tween()
	_banner_tween.tween_property(banner_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func push_toast(text: String, tone: String = "info") -> void:
	if text.is_empty():
		return
	_toast_queue.append({"text": text, "tone": tone})
	if not _toast_busy:
		_drain_next_toast()


func play_victory_confetti(origin: Vector2) -> void:
	var colors: Array[Color] = [MedievalTheme.COL_GOLD, MedievalTheme.COL_MINT, MedievalTheme.COL_CRIMSON, MedievalTheme.COL_CYAN, MedievalTheme.COL_PARCHMENT_LIGHT]
	var confetti_tex: Texture2D = MedievalTheme.get_vfx_tex("confetti_wax")
	for col: Color in colors:
		var p: CPUParticles2D = CPUParticles2D.new()
		p.global_position = origin
		p.texture = confetti_tex
		p.emitting = true
		p.one_shot = true
		p.amount = 24
		p.lifetime = 1.6
		p.explosiveness = 0.85
		p.direction = Vector2(0.0, -1.0)
		p.spread = 85.0
		p.gravity = Vector2(0.0, 260.0)
		p.initial_velocity_min = 140.0
		p.initial_velocity_max = 340.0
		p.angular_velocity_min = -240.0
		p.angular_velocity_max = 240.0
		p.scale_amount_min = 0.20 if confetti_tex != null else 4.0
		p.scale_amount_max = 0.42 if confetti_tex != null else 8.0
		p.color = col
		add_child(p)
		var ctw: Tween = create_tween()
		ctw.tween_interval(2.2)
		ctw.tween_callback(func() -> void:
			if is_instance_valid(p):
				p.queue_free()
		)


func play_shake(node: Control, intensity: float = 8.0, duration: float = 0.25) -> void:
	if not is_instance_valid(node):
		return
	var nid: int = node.get_instance_id()
	if not _shake_rest_positions.has(nid):
		_shake_rest_positions[nid] = node.position
	var base_pos: Vector2 = _shake_rest_positions[nid] as Vector2
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	node.position = base_pos
	_shake_tween = create_tween()
	var steps: int = 6
	for i: int in range(steps):
		var decay: float = 1.0 - float(i) / float(steps)
		var off: Vector2 = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)) * decay
		_shake_tween.tween_property(node, "position", base_pos + off, duration / float(steps))
	_shake_tween.tween_property(node, "position", base_pos, 0.04)


func _drain_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_busy = false
		return
	_toast_busy = true
	var item: Dictionary = _toast_queue.pop_front() as Dictionary
	var toast_panel: PanelContainer = PanelContainer.new()
	var t_col: Color = MedievalTheme.COL_CRIMSON if str(item.get("tone", "info")) == "warn" else (MedievalTheme.COL_MINT if str(item.get("tone", "info")) == "good" else MedievalTheme.COL_GOLD)
	toast_panel.add_theme_stylebox_override("panel", MedievalTheme.make_pill_box(Color(0.095, 0.125, 0.172, 0.96), t_col, 2, 12, 20.0, 10.0))
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl: Label = Label.new()
	lbl.text = str(item.get("text", ""))
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(minf(460.0, maxf(240.0, size.x - 80.0)), 0.0)
	var tone: String = str(item.get("tone", "info"))
	var col: Color = Color("#F28B95") if tone == "warn" else (MedievalTheme.COL_MINT_BRIGHT if tone == "good" else MedievalTheme.COL_PARCHMENT_LIGHT)
	MedievalTheme.style_label(lbl, 15, col, MedievalTheme.FONT_UI_BOLD_PATH)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(lbl)
	add_child(toast_panel)

	toast_panel.reset_size()
	var max_w: float = maxf(260.0, size.x - 48.0)
	if toast_panel.size.x > max_w:
		toast_panel.custom_minimum_size.x = max_w
		toast_panel.reset_size()
	var w: float = clampf(toast_panel.size.x, 260.0, max_w)
	var toast_y_start: float = clampf(size.y - 310.0, 180.0, 412.0)
	var toast_y_end: float = clampf(size.y - 324.0, 168.0, 398.0)
	toast_panel.position = Vector2((size.x - w) * 0.5, toast_y_start)
	toast_panel.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(toast_panel, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(toast_panel, "position:y", toast_y_end, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.45)
	tw.tween_property(toast_panel, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		toast_panel.queue_free()
		_drain_next_toast()
	)


func _make_fx_sprite(tex: Texture2D, sz: Vector2, center_global: Vector2) -> TextureRect:
	var sprite_rect: TextureRect = TextureRect.new()
	sprite_rect.texture = tex
	sprite_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite_rect.size = sz
	sprite_rect.pivot_offset = sz * 0.5
	sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sprite_rect)
	sprite_rect.global_position = center_global - sz * 0.5
	return sprite_rect


func play_action_declaration(from_pos: Vector2, to_pos: Vector2, action: int, role: int, actor_name: String = "", target_name: String = "") -> void:
	var icon_tex: Texture2D = MedievalTheme.get_medal_texture(role) if role >= 0 else MedievalTheme.get_action_icon(action)
	var action_title: String = CoupLocale.action_name(action)
	var callout_line: String = action_title
	match action:
		CoupTypes.ActionType.INCOME:
			callout_line = CoupLocale.t("callout_income")
		CoupTypes.ActionType.FOREIGN_AID:
			callout_line = CoupLocale.t("callout_aid")
		CoupTypes.ActionType.TAX:
			callout_line = CoupLocale.t("callout_tax")
		CoupTypes.ActionType.STEAL:
			var s_lbl: String = CoupLocale.t("callout_steal")
			callout_line = CoupLocale.t("callout_target_fmt", [s_lbl, target_name]) if not target_name.is_empty() else s_lbl
		CoupTypes.ActionType.ASSASSINATE:
			var a_lbl: String = CoupLocale.action_name(action)
			callout_line = CoupLocale.t("callout_target_fmt", [a_lbl, target_name]) if not target_name.is_empty() else a_lbl
		CoupTypes.ActionType.EXCHANGE:
			callout_line = CoupLocale.t("callout_exchange")
		CoupTypes.ActionType.COUP:
			var c_lbl: String = CoupLocale.t("callout_coup")
			callout_line = CoupLocale.t("callout_target_fmt", [c_lbl, target_name]) if not target_name.is_empty() else c_lbl

	var accent_col: Color = MedievalTheme.COL_CRIMSON if (action == CoupTypes.ActionType.ASSASSINATE or action == CoupTypes.ActionType.COUP) else (MedievalTheme.get_role_color(role) if role >= 0 else MedievalTheme.COL_MINT)
	var is_danger: bool = (action == CoupTypes.ActionType.ASSASSINATE or action == CoupTypes.ActionType.COUP)
	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pstyle: StyleBoxFlat = MedievalTheme.make_pill_box(Color(0.105, 0.137, 0.184, 0.96), accent_col, 2, 12, 14.0, 8.0)
	pill.add_theme_stylebox_override("panel", pstyle)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	pill.add_child(hbox)

	if icon_tex != null:
		var ic: TextureRect = TextureRect.new()
		ic.texture = icon_tex
		ic.custom_minimum_size = Vector2(28.0, 28.0)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if role < 0:
			ic.modulate = MedievalTheme.COL_PARCHMENT_LIGHT if not is_danger else Color("#F28B95")
		hbox.add_child(ic)

	var txt_col: VBoxContainer = VBoxContainer.new()
	txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.add_theme_constant_override("separation", 1)
	hbox.add_child(txt_col)

	if not actor_name.is_empty():
		var who: Label = Label.new()
		who.text = actor_name
		var who_col: Color = MedievalTheme.COL_GOLD if not is_danger else Color("#F28B95")
		MedievalTheme.style_label(who, 11, who_col, MedievalTheme.FONT_UI_MED_PATH)
		txt_col.add_child(who)

	var act_lbl: Label = Label.new()
	act_lbl.text = callout_line
	MedievalTheme.style_label(act_lbl, 14, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
	txt_col.add_child(act_lbl)

	add_child(pill)
	pill.reset_size()
	var table_mid: Vector2 = Vector2(size.x * 0.5, 290.0)
	var is_bottom_actor: bool = from_pos.y > size.y * 0.55
	var start_center: Vector2 = from_pos.lerp(table_mid, 0.48 if is_bottom_actor else 0.25)
	var drift_center: Vector2 = from_pos.lerp(table_mid, 0.68 if is_bottom_actor else 0.48) + Vector2(0.0, -14.0)
	pill.pivot_offset = pill.size * 0.5
	pill.global_position = _clamp_overlay_pos(start_center - pill.size * 0.5, pill.size)
	pill.scale = Vector2(0.55, 0.55)
	pill.modulate.a = 0.0

	var tw: Tween = create_tween()
	tw.tween_property(pill, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(pill, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pill, "global_position", _clamp_overlay_pos(drift_center - pill.size * 0.5, pill.size), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.75)
	tw.tween_property(pill, "modulate:a", 0.0, 0.24)
	tw.tween_callback(pill.queue_free)

	if to_pos != Vector2.ZERO and from_pos.distance_to(to_pos) > 20.0:
		set_target_beam(from_pos, to_pos, true)
		var captured_serial: int = _beam_serial
		var btw: Tween = create_tween()
		btw.tween_interval(0.85)
		btw.tween_callback(func() -> void:
			if is_inside_tree() and _beam_serial == captured_serial:
				set_target_beam(Vector2.ZERO, Vector2.ZERO, false)
		)


func play_seat_badge(anchor_global: Vector2, text: String, tone: String = "slate") -> void:
	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pstyle: StyleBoxFlat = MedievalTheme.make_pill_box(MedievalTheme.COL_WOOD_DARK, MedievalTheme.COL_CRIMSON if tone == "crimson" else MedievalTheme.COL_MINT, 2, 12, 12.0, 5.0)
	pill.add_theme_stylebox_override("panel", pstyle)
	var lbl: Label = Label.new()
	lbl.text = text
	MedievalTheme.style_label(lbl, 13, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH, 1)
	pill.add_child(lbl)
	add_child(pill)
	pill.reset_size()
	var y_off: float = 42.0 if anchor_global.y < 175.0 else -54.0
	var pos: Vector2 = _clamp_overlay_pos(anchor_global + Vector2(-pill.size.x * 0.5, y_off), pill.size)
	pill.global_position = pos
	pill.pivot_offset = pill.size * 0.5
	pill.scale = Vector2(0.75, 0.75)
	pill.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(pill, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(pill, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pill, "global_position:y", pos.y + (6.0 if anchor_global.y < 175.0 else -8.0), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.55)
	tw.tween_property(pill, "modulate:a", 0.0, 0.22)
	tw.tween_callback(pill.queue_free)


func play_speech_bubble(anchor_global: Vector2, sender_name: String, text: String, is_emote: bool = false, is_local: bool = false) -> void:
	var bubble: PanelContainer = PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bstyle: StyleBoxFlat = MedievalTheme.make_pill_box(MedievalTheme.COL_PARCHMENT_LIGHT if is_emote else MedievalTheme.COL_WOOD, MedievalTheme.COL_GOLD if is_emote else MedievalTheme.COL_MINT, 2 if is_emote else 1, 14, 13.0, 7.0)
	bubble.add_theme_stylebox_override("panel", bstyle)

	var v: VBoxContainer = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	bubble.add_child(v)

	if not is_emote and not sender_name.is_empty():
		var slbl: Label = Label.new()
		slbl.text = sender_name
		MedievalTheme.style_label(slbl, 11, MedievalTheme.COL_GOLD, MedievalTheme.FONT_UI_BOLD_PATH)
		v.add_child(slbl)

	var mlbl: Label = Label.new()
	mlbl.text = text
	mlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 26 else TextServer.AUTOWRAP_OFF
	if text.length() > 26:
		mlbl.custom_minimum_size = Vector2(180.0, 0.0)
	var mcol: Color = MedievalTheme.COL_INK if is_emote else MedievalTheme.COL_PARCHMENT_LIGHT
	MedievalTheme.style_label(mlbl, 14 if is_emote else 13, mcol, MedievalTheme.FONT_UI_BOLD_PATH if is_emote else MedievalTheme.FONT_UI_MED_PATH)
	v.add_child(mlbl)

	add_child(bubble)
	bubble.reset_size()
	var y_off: float = 58.0 if (not is_local and anchor_global.y < 175.0) else (-84.0 if is_local else -78.0)
	var target_pos: Vector2 = _clamp_overlay_pos(anchor_global + Vector2(-bubble.size.x * 0.5, y_off), bubble.size)
	bubble.global_position = target_pos + Vector2(0.0, 10.0)
	bubble.pivot_offset = bubble.size * 0.5
	bubble.scale = Vector2(0.65, 0.65)
	bubble.modulate.a = 0.0

	var tw: Tween = create_tween()
	tw.tween_property(bubble, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(bubble, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(bubble, "global_position:y", target_pos.y, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.35 if is_emote else 2.9)
	tw.tween_property(bubble, "modulate:a", 0.0, 0.28)
	tw.tween_callback(bubble.queue_free)


func _clamp_overlay_pos(pos: Vector2, sz: Vector2) -> Vector2:
	var max_x: float = maxf(16.0, size.x - sz.x - 16.0)
	var max_y: float = maxf(50.0, size.y - sz.y - 16.0)
	return Vector2(clampf(pos.x, 16.0, max_x), clampf(pos.y, 50.0, max_y))


func play_card_flight(from_global: Vector2, to_global: Vector2, card_count: int = 1, duration: float = 0.36) -> void:
	var tex: Texture2D = MedievalTheme.get_tex("res://assets/cards/png/card_back.png")
	if tex == null:
		return
	var n: int = clampi(card_count, 1, 3)
	for i: int in range(n):
		var card_rect: TextureRect = _make_fx_sprite(tex, Vector2(44.0, 62.0), from_global)
		card_rect.rotation_degrees = randf_range(-10.0, 10.0)
		var ctrl: Vector2 = (from_global + to_global) * 0.5 + Vector2(0.0, -48.0 - float(i) * 14.0)
		var tw: Tween = create_tween()
		if i > 0:
			tw.tween_interval(float(i) * 0.08)
		tw.tween_method(
			func(t_val: float) -> void:
				if not is_instance_valid(card_rect):
					return
				var p0: Vector2 = from_global.lerp(ctrl, t_val)
				var p1: Vector2 = ctrl.lerp(to_global, t_val)
				card_rect.global_position = p0.lerp(p1, t_val) - Vector2(22.0, 31.0)
				card_rect.rotation_degrees = lerpf(-12.0, 6.0, t_val),
			0.0, 1.0, duration
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(card_rect, "modulate:a", 0.0, 0.12)
		tw.tween_callback(card_rect.queue_free)


func play_coin_delta_popup(anchor_global: Vector2, delta: int) -> void:
	if delta == 0:
		return
	var lbl: Label = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "+%d" % delta if delta > 0 else str(delta)
	var col: Color = MedievalTheme.COL_GOLD if delta > 0 else MedievalTheme.COL_DANGER_TEXT
	MedievalTheme.style_label(lbl, 22, col, MedievalTheme.FONT_DISPLAY_PATH, 3)
	add_child(lbl)
	lbl.global_position = anchor_global + Vector2(22.0, -18.0)
	lbl.scale = Vector2(0.6, 0.6)
	var tw: Tween = create_tween()
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lbl, "global_position:y", anchor_global.y - 46.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.22)
	tw.tween_callback(lbl.queue_free)


func play_challenge_spotlight(challenger_name: String, accused_name: String, role: int, bluff_caught: bool, is_block_challenge: bool) -> void:
	var box: PanelContainer = PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("modal_dark", 22.0, 16.0))

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 16)
	box.add_child(hbox)

	var card_tex: TextureRect = TextureRect.new()
	card_tex.custom_minimum_size = Vector2(68.0, 96.0)
	card_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card_tex.pivot_offset = Vector2(34.0, 48.0)
	card_tex.texture = MedievalTheme.get_tex("res://assets/cards/png/card_back.png")
	card_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(card_tex)

	var txt_col: VBoxContainer = VBoxContainer.new()
	txt_col.alignment = BoxContainer.ALIGNMENT_CENTER
	txt_col.add_theme_constant_override("separation", 4)
	txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(txt_col)

	var role_name: String = CoupTypes.get_role_name(role)
	var head: Label = Label.new()
	head.text = CoupLocale.t("bluff_caught_hdr" if bluff_caught else "claim_proven_hdr")
	MedievalTheme.style_label(head, 20, MedievalTheme.COL_DANGER_TEXT if bluff_caught else MedievalTheme.COL_GOLD, MedievalTheme.FONT_UI_BOLD_PATH)
	txt_col.add_child(head)

	var body: Label = Label.new()
	if bluff_caught:
		body.text = CoupLocale.t("spot_caught", [challenger_name, accused_name, role_name])
	else:
		body.text = CoupLocale.t("spot_proven", [accused_name, role_name])
	MedievalTheme.style_label(body, 15, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
	txt_col.add_child(body)

	var sub: Label = Label.new()
	if bluff_caught:
		sub.text = CoupLocale.t("spot_lose_one", [accused_name])
	elif is_block_challenge:
		sub.text = CoupLocale.t("spot_block_holds", [challenger_name])
	else:
		sub.text = CoupLocale.t("spot_reshuffle", [challenger_name, accused_name])
	MedievalTheme.style_label(sub, 14, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_MED_PATH)
	txt_col.add_child(sub)

	add_child(box)
	box.reset_size()
	var w: float = maxf(380.0, box.size.x)
	box.pivot_offset = Vector2(w * 0.5, box.size.y * 0.5)
	box.position = Vector2((size.x - w) * 0.5, 210.0)
	box.scale = Vector2(0.84, 0.84)
	box.modulate.a = 0.0

	var target_tex: Texture2D = MedievalTheme.get_card_texture(role, true)
	var tw: Tween = create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.14)
	tw.parallel().tween_property(box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_tex, "scale:x", 0.05, 0.12)
	tw.tween_callback(func() -> void:
		if is_instance_valid(card_tex) and target_tex != null:
			card_tex.texture = target_tex
			if bluff_caught:
				card_tex.modulate = Color(0.70, 0.48, 0.48, 0.86)
	)
	tw.tween_property(card_tex, "scale:x", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.25)
	tw.tween_property(box, "modulate:a", 0.0, 0.24)
	tw.tween_callback(box.queue_free)


func _spawn_burst_particles(center_global: Vector2, color: Color, amount: int) -> void:
	var spark_tex: Texture2D = MedievalTheme.get_vfx_tex("spark_grain")
	var p: CPUParticles2D = CPUParticles2D.new()
	p.global_position = center_global
	p.texture = spark_tex
	p.emitting = true
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.55
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 180.0
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.scale_amount_min = 0.16 if spark_tex != null else 3.0
	p.scale_amount_max = 0.36 if spark_tex != null else 6.0
	p.color = color
	add_child(p)
	var ptw: Tween = create_tween()
	ptw.tween_interval(0.8)
	ptw.tween_callback(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)
