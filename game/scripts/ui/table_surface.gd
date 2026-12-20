class_name TableSurface
extends Control

## Clean matte charcoal court surface with double-hairline antique brass/mint frame and subtle phase ring.

var _tense_mode: bool = false
var _pulse: float = 0.0
var _redraw_accum: float = 0.0
var _sb_tension_rim: StyleBoxFlat
var _matte_bg: ColorRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_matte_bg = ColorRect.new()
	_matte_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_matte_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_matte_bg.show_behind_parent = true
	MedievalTheme.apply_clean_backdrop(_matte_bg, false)
	add_child(_matte_bg)

	_sb_tension_rim = StyleBoxFlat.new()
	_sb_tension_rim.draw_center = false
	_sb_tension_rim.set_border_width_all(3)
	_sb_tension_rim.set_corner_radius_all(18)
	set_process(false)


func _process(delta: float) -> void:
	if _tense_mode:
		_pulse += delta * 3.0
		_redraw_accum += delta
		if _redraw_accum >= 0.042:
			_redraw_accum = 0.0
			queue_redraw()


func set_tense_mode(tense: bool) -> void:
	if _tense_mode == tense:
		return
	_tense_mode = tense
	_redraw_accum = 0.0
	set_process(tense)
	queue_redraw()


func _draw() -> void:
	if size.x <= 80.0 or size.y <= 80.0:
		return

	var outer: Rect2 = Rect2(Vector2(14.0, 12.0), size - Vector2(28.0, 24.0))
	draw_rect(outer, Color(MedievalTheme.COL_GOLD.r, MedievalTheme.COL_GOLD.g, MedievalTheme.COL_GOLD.b, 0.22), false, 1.2)
	draw_rect(outer.grow(-6.0), Color(MedievalTheme.COL_MINT.r, MedievalTheme.COL_MINT.g, MedievalTheme.COL_MINT.b, 0.12), false, 1.0)

	var center: Vector2 = Vector2(size.x * 0.5, size.y * 0.43)
	var d_w: float = 176.0
	var d_h: float = 108.0
	var diamond: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -d_h),
		center + Vector2(d_w, 0.0),
		center + Vector2(0.0, d_h),
		center + Vector2(-d_w, 0.0),
		center + Vector2(0.0, -d_h),
	])
	draw_polyline(diamond, Color(MedievalTheme.COL_GOLD.r, MedievalTheme.COL_GOLD.g, MedievalTheme.COL_GOLD.b, 0.20), 1.4, true)

	var ring_alpha: float = 0.28 + 0.14 * sin(_pulse) if _tense_mode else 0.14
	var ring_col: Color = Color(MedievalTheme.COL_CRIMSON.r, MedievalTheme.COL_CRIMSON.g, MedievalTheme.COL_CRIMSON.b, ring_alpha) if _tense_mode else Color(MedievalTheme.COL_MINT.r, MedievalTheme.COL_MINT.g, MedievalTheme.COL_MINT.b, ring_alpha)
	draw_arc(center, 146.0, 0.0, TAU, 56, ring_col, 2.0 if _tense_mode else 1.2, true)

	if _tense_mode:
		_sb_tension_rim.border_color = Color(MedievalTheme.COL_CRIMSON.r, MedievalTheme.COL_CRIMSON.g, MedievalTheme.COL_CRIMSON.b, 0.42 + 0.22 * sin(_pulse))
		draw_style_box(_sb_tension_rim, Rect2(Vector2(10.0, 10.0), size - Vector2(20.0, 20.0)))
