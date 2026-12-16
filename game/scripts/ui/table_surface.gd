class_name TableSurface
extends Control

## Modern matte tabletop board drawn behind seats and pot: felt octagon surface, warm brass hairline, center medallion, and phase accent rim.

var _tense_mode: bool = false
var _pulse: float = 0.0
var _redraw_accum: float = 0.0
var _sb_shadow: StyleBoxFlat
var _sb_rim: StyleBoxFlat
var _sb_felt: StyleBoxFlat
var _sb_trim: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sb_shadow = _make_box(Color(0.02, 0.03, 0.05, 0.55), 96)
	_sb_rim = _make_box(Color("#1C232E"), 94)
	_sb_felt = _make_box(Color("#131B24"), 84)
	_sb_trim = StyleBoxFlat.new()
	_sb_trim.draw_center = false
	_sb_trim.set_border_width_all(2)
	_sb_trim.set_corner_radius_all(78)
	set_process(false)


func _process(delta: float) -> void:
	if _tense_mode:
		_pulse += delta * 2.4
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
	var board: Rect2 = Rect2(Vector2(170.0, 128.0), Vector2(size.x - 340.0, size.y - 252.0))
	if board.size.x <= 80.0 or board.size.y <= 80.0:
		return

	draw_style_box(_sb_shadow, Rect2(board.position + Vector2(0.0, 8.0), board.size))
	draw_style_box(_sb_rim, board)
	var felt_rect: Rect2 = board.grow(-12.0)
	draw_style_box(_sb_felt, felt_rect)

	_sb_trim.border_color = Color(0.722, 0.231, 0.231, 0.45 + 0.25 * sin(_pulse)) if _tense_mode else Color(0.839, 0.714, 0.471, 0.22)
	draw_style_box(_sb_trim, felt_rect.grow(-6.0))

	var center: Vector2 = Vector2(size.x * 0.5, 310.0)
	draw_arc(center, 152.0, 0.0, TAU, 48, Color(0.839, 0.714, 0.471, 0.14 if not _tense_mode else 0.28), 1.5, true)
	draw_arc(center, 144.0, 0.0, TAU, 48, Color(0.24, 0.31, 0.40, 0.35), 1.0, true)

	draw_line(Vector2(felt_rect.position.x + 28.0, center.y), Vector2(center.x - 166.0, center.y), Color(0.839, 0.714, 0.471, 0.10), 1.0, true)
	draw_line(Vector2(center.x + 166.0, center.y), Vector2(felt_rect.end.x - 28.0, center.y), Color(0.839, 0.714, 0.471, 0.10), 1.0, true)


func _make_box(color: Color, radius: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	return sb
