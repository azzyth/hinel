class_name SteampunkPanel
extends PanelContainer

## Forged Steampunk HUD & modal panel:
## - Translucent dark-iron plate (#16110E, alpha 0.88)
## - Beveled outer brass border (#C9A227) + inset inner bronze border (#4A3B2E)
## - 4 metallic brass corner rivets with specular pinpoint highlights
## - Soft drop shadow (shadow_size = 8)

const COL_IRON_BG: Color = Color(0.086, 0.067, 0.055, 0.88)     # #16110E @ 0.88
const COL_BRASS_OUTER: Color = Color(0.788, 0.635, 0.153, 1.0)  # #C9A227
const COL_BRONZE_INNER: Color = Color(0.290, 0.231, 0.180, 0.92) # #4A3B2E
const COL_RIVET_HI: Color = Color(1.0, 0.92, 0.62, 0.95)
const COL_RIVET_SHADE: Color = Color(0.18, 0.13, 0.08, 0.95)

@export var bg_color: Color = COL_IRON_BG
@export var outer_border_color: Color = COL_BRASS_OUTER
@export var inner_border_color: Color = COL_BRONZE_INNER
@export var content_pad: int = 12
@export var show_rivets: bool = true
@export var corner_radius: int = 6


func _ready() -> void:
	apply_style()


func apply_style() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = outer_border_color
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_blend = true
	sb.corner_radius_top_left = corner_radius
	sb.corner_radius_top_right = corner_radius
	sb.corner_radius_bottom_left = corner_radius
	sb.corner_radius_bottom_right = corner_radius
	sb.shadow_size = 8
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.56)
	sb.shadow_offset = Vector2(0.0, 3.0)
	sb.content_margin_left = float(content_pad)
	sb.content_margin_right = float(content_pad)
	sb.content_margin_top = float(content_pad)
	sb.content_margin_bottom = float(content_pad)
	add_theme_stylebox_override("panel", sb)
	queue_redraw()


func _draw() -> void:
	var sz: Vector2 = size
	if sz.x < 18.0 or sz.y < 18.0:
		return

	# Subtle metallic top bevel highlight
	draw_line(Vector2(6.0, 2.5), Vector2(sz.x - 6.0, 2.5), Color(1.0, 0.90, 0.58, 0.24), 1.0, true)

	# Inset inner bronze double-border (#4A3B2E)
	var inset: float = 5.0
	var inner_rect: Rect2 = Rect2(Vector2(inset, inset), sz - Vector2(inset * 2.0, inset * 2.0))
	if inner_rect.size.x > 6.0 and inner_rect.size.y > 6.0:
		draw_rect(inner_rect, inner_border_color, false, 1.2)

	# 4 Forged brass corner rivets
	if show_rivets and sz.x >= 44.0 and sz.y >= 32.0:
		var r_off: float = 8.0
		var corners: Array[Vector2] = [
			Vector2(r_off, r_off),
			Vector2(sz.x - r_off, r_off),
			Vector2(r_off, sz.y - r_off),
			Vector2(sz.x - r_off, sz.y - r_off),
		]
		for pt: Vector2 in corners:
			draw_circle(pt + Vector2(0.5, 0.8), 2.9, COL_RIVET_SHADE)
			draw_circle(pt, 2.3, outer_border_color)
			draw_circle(pt + Vector2(-0.6, -0.6), 0.9, COL_RIVET_HI)
