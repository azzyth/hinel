class_name CortexStatusLed
extends Control

## Glowing circular steampunk Cortex Status LED bezel indicator:
## - Untrained: Slate Grey (#7A8088) steady
## - Underfit:  Steel Blue (#4E8FC7) soft pulse
## - Balanced:  Cortex Teal (#3FBF9F) warm glow
## - Overfit:   Alert Crimson (#E63950) flashing/blinking pulse

const COL_UNTRAINED: Color = Color(0.48, 0.50, 0.53, 1.0)
const COL_UNDERFIT: Color = Color(0.31, 0.56, 0.78, 1.0)
const COL_BALANCED: Color = Color(0.247, 0.749, 0.624, 1.0)
const COL_OVERFIT: Color = Color(0.902, 0.224, 0.314, 1.0)

var status: String = "untrained"
var _t: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(22.0, 22.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_status(new_status: String) -> void:
	var norm: String = new_status.strip_edges().to_lower()
	if norm != status:
		status = norm
		queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if status == "overfit" or status == "balanced" or status == "underfit":
		_t += delta
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var base_r: float = minf(size.x, size.y) * 0.44

	var col: Color = COL_UNTRAINED
	var intensity: float = 0.55
	var halo_alpha: float = 0.0

	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	var reduce_flash: bool = (gs != null and bool(gs.get("reduce_flash")))

	match status:
		"balanced":
			col = COL_BALANCED
			intensity = 0.88 + 0.12 * sin(_t * 2.8)
			halo_alpha = 0.32 * intensity
		"underfit":
			col = COL_UNDERFIT
			intensity = 0.72 + 0.16 * sin(_t * 2.0)
			halo_alpha = 0.22 * intensity
		"overfit":
			col = COL_OVERFIT
			if reduce_flash:
				intensity = 0.78 + 0.22 * sin(_t * 3.0)
			else:
				var blink: float = 0.5 + 0.5 * sin(_t * 9.5)
				intensity = 0.22 + 0.78 * blink
			halo_alpha = 0.48 * intensity
		_:
			col = COL_UNTRAINED
			intensity = 0.60
			halo_alpha = 0.0

	# Soft outer halo glow
	if halo_alpha > 0.01:
		draw_circle(c, base_r * 1.48, Color(col.r, col.g, col.b, halo_alpha * 0.45))
		draw_circle(c, base_r * 1.18, Color(col.r, col.g, col.b, halo_alpha))

	# Forged brass bezel & dark glass socket
	draw_circle(c, base_r, Color(0.788, 0.635, 0.153, 1.0))
	draw_circle(c, base_r * 0.80, Color(0.10, 0.08, 0.07, 1.0))

	# Lit glass orb dome
	var lit: Color = Color(
		clampf(col.r * (0.45 + 0.75 * intensity), 0.0, 1.0),
		clampf(col.g * (0.45 + 0.75 * intensity), 0.0, 1.0),
		clampf(col.b * (0.45 + 0.75 * intensity), 0.0, 1.0),
		1.0
	)
	draw_circle(c, base_r * 0.68, lit)

	# Crisp specular glass highlight dot
	draw_circle(c + Vector2(-base_r * 0.22, -base_r * 0.22), base_r * 0.20, Color(1.0, 1.0, 1.0, 0.42 + 0.35 * intensity))
