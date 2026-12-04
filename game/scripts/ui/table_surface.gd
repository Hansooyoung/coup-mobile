class_name TableSurface
extends Control

## Modern matte tabletop board drawn behind seats and pot: felt octagon surface, warm brass hairline, center medallion, and phase accent rim.

var _tense_mode: bool = false
var _pulse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	if _tense_mode:
		_pulse += delta * 2.4
		queue_redraw()


func set_tense_mode(tense: bool) -> void:
	if _tense_mode == tense:
		return
	_tense_mode = tense
	set_process(tense)
	queue_redraw()


func _draw() -> void:
	var board: Rect2 = Rect2(Vector2(170.0, 128.0), Vector2(size.x - 340.0, size.y - 252.0))
	if board.size.x <= 80.0 or board.size.y <= 80.0:
		return

	# Soft table drop shadow
	_draw_rounded_rect_custom(Rect2(board.position + Vector2(0.0, 8.0), board.size), 96.0, Color(0.02, 0.03, 0.05, 0.55))
	# Outer dark slate-walnut rim
	_draw_rounded_rect_custom(board, 94.0, Color("#1C232E"))
	# Inner felt mat
	var felt_rect: Rect2 = board.grow(-12.0)
	_draw_rounded_rect_custom(felt_rect, 84.0, Color("#131B24"))

	# Subtle brass perimeter trim
	var rim_col: Color = Color(0.722, 0.231, 0.231, 0.45 + 0.25 * sin(_pulse)) if _tense_mode else Color(0.839, 0.714, 0.471, 0.22)
	_draw_rounded_outline(felt_rect.grow(-6.0), 78.0, rim_col, 1.5)

	# Central arena medallion around Treasury Dish & Deck
	var center: Vector2 = Vector2(size.x * 0.5, 310.0)
	draw_arc(center, 152.0, 0.0, TAU, 64, Color(0.839, 0.714, 0.471, 0.14 if not _tense_mode else 0.28), 1.5, true)
	draw_arc(center, 144.0, 0.0, TAU, 64, Color(0.24, 0.31, 0.40, 0.35), 1.0, true)

	# Subtle left/right horizontal wing accents leading out to seats
	draw_line(Vector2(felt_rect.position.x + 28.0, center.y), Vector2(center.x - 166.0, center.y), Color(0.839, 0.714, 0.471, 0.10), 1.0, true)
	draw_line(Vector2(center.x + 166.0, center.y), Vector2(felt_rect.end.x - 28.0, center.y), Color(0.839, 0.714, 0.471, 0.10), 1.0, true)


func _draw_rounded_rect_custom(rect: Rect2, radius: float, color: Color) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radius))
	draw_style_box(sb, rect)


func _draw_rounded_outline(rect: Rect2, radius: float, color: Color, width: float) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = color
	sb.set_border_width_all(maxi(1, roundi(width)))
	sb.set_corner_radius_all(int(radius))
	draw_style_box(sb, rect)
