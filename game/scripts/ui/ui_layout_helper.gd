class_name UiLayoutHelper
extends RefCounted

## Responsive mobile SafeArea insets, multi-aspect seat layout, and handheld haptics for Godot 4.7.


static func attach_safe_area(margin: MarginContainer, base_left: int, base_top: int, base_right: int, base_bottom: int) -> void:
	if margin == null:
		return
	var apply_fn: Callable = func() -> void:
		if is_instance_valid(margin):
			apply_safe_area_margins(margin, base_left, base_top, base_right, base_bottom)
	apply_fn.call()
	var vp: Viewport = margin.get_viewport()
	if vp != null:
		vp.size_changed.connect(apply_fn)
		margin.tree_exiting.connect(func() -> void:
			if is_instance_valid(vp) and vp.size_changed.is_connected(apply_fn):
				vp.size_changed.disconnect(apply_fn)
		, Object.CONNECT_ONE_SHOT)


static func apply_safe_area_margins(margin: MarginContainer, base_left: int, base_top: int, base_right: int, base_bottom: int) -> void:
	if margin == null:
		return
	var inset_l: int = 0
	var inset_t: int = 0
	var inset_r: int = 0
	var inset_b: int = 0

	if not OS.has_feature("desktop") and OS.has_feature("mobile"):
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var win_pos: Vector2i = DisplayServer.window_get_position()
		var win_size: Vector2i = DisplayServer.window_get_size()
		if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0.0 and safe.size.y > 0.0:
			var win: Rect2 = Rect2(Vector2(win_pos), Vector2(win_size))
			var inner: Rect2 = safe.intersection(win)
			if inner.size.x > 0.0 and inner.size.y > 0.0:
				var vp_size: Vector2 = margin.get_viewport_rect().size
				var to_ui: Vector2 = vp_size / Vector2(win_size)
				inset_l = maxi(0, int((inner.position.x - win.position.x) * to_ui.x))
				inset_t = maxi(0, int((inner.position.y - win.position.y) * to_ui.y))
				inset_r = maxi(0, int((win.end.x - inner.end.x) * to_ui.x))
				inset_b = maxi(0, int((win.end.y - inner.end.y) * to_ui.y))

	margin.add_theme_constant_override("margin_left", base_left + inset_l)
	margin.add_theme_constant_override("margin_top", base_top + inset_t)
	margin.add_theme_constant_override("margin_right", base_right + inset_r)
	margin.add_theme_constant_override("margin_bottom", base_bottom + inset_b)


static func compute_opponent_seat_rects(opp_count: int, safe_size: Vector2) -> Array[Rect2]:
	var w: float = safe_size.x if safe_size.x > 100.0 else 1224.0
	var h: float = safe_size.y if safe_size.y > 100.0 else 672.0
	var pw: float = 236.0 if w >= 1140.0 else 206.0
	var ph: float = 104.0
	var top_y: float = 62.0
	var mid_y: float = clampf(h * 0.25, 166.0, 184.0)
	var left_x: float = 10.0
	var right_x: float = maxf(left_x, w - pw - 10.0)
	var mid_cx: float = (w - pw) * 0.5

	match opp_count:
		1:
			return [Rect2(mid_cx, top_y, pw, ph)]
		2:
			return [
				Rect2(w * 0.28 - pw * 0.5, top_y, pw, ph),
				Rect2(w * 0.72 - pw * 0.5, top_y, pw, ph),
			]
		3:
			return [
				Rect2(left_x, mid_y, pw, ph),
				Rect2(mid_cx, top_y, pw, ph),
				Rect2(right_x, mid_y, pw, ph),
			]
		4:
			return [
				Rect2(left_x, mid_y + 10.0, pw, ph),
				Rect2(w * 0.34 - pw * 0.5, top_y, pw, ph),
				Rect2(w * 0.66 - pw * 0.5, top_y, pw, ph),
				Rect2(right_x, mid_y + 10.0, pw, ph),
			]
		5:
			return [
				Rect2(left_x, mid_y + 14.0, pw, ph),
				Rect2(w * 0.28 - pw * 0.5, top_y + 8.0, pw, ph),
				Rect2(mid_cx, top_y, pw, ph),
				Rect2(w * 0.72 - pw * 0.5, top_y + 8.0, pw, ph),
				Rect2(right_x, mid_y + 14.0, pw, ph),
			]
		_:
			return []


static func haptic_ms(duration_ms: int) -> void:
	if duration_ms > 0 and OS.has_feature("mobile") and CoupLocale.is_haptics_enabled():
		Input.vibrate_handheld(duration_ms)
