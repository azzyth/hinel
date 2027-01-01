class_name AnimatedPortraitUI
extends Control

## Animated 2D portrait player. All sheets are baked from the 3D models and rigs by
## tools/bake_3d_portraits.gd.
## Sheet contract (1536x1536, 256x256 cells):
##   Rows (6): neutral, smile, sad, worried, determined, surprised
##   Cols (6): idle_0, idle_1, idle_blink, talk_0, talk_1, talk_2

const CELL_SIZE: int = 256
const EXPRESSIONS: Array[String] = ["neutral", "smile", "sad", "worried", "determined", "surprised"]
const TALK_SEQUENCE: Array[int] = [3, 4, 5, 3, 4, 0]
const TALK_FPS: float = 9.5
const IDLE_BREATH_INTERVAL: float = 0.78
const BLINK_DURATION: float = 0.13

var current_char_id: String = ""
var current_expression: String = "neutral"
var is_talking: bool = false

var _bg_rect: ColorRect = null
var _tex_rect: TextureRect = null
var _atlas: AtlasTexture = null
var _sheet_cache: Dictionary = {}

var _talk_accum: float = 0.0
var _talk_idx: int = 0
var _breath_accum: float = 0.0
var _breath_alt: bool = false
var _blink_cooldown: float = 2.8
var _blink_left: float = 0.0
var _cur_col: int = 0
var _pop_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_rect.color = Color(0.11, 0.09, 0.08, 1.0)
	add_child(_bg_rect)

	_atlas = AtlasTexture.new()
	_atlas.region = Rect2(0.0, 0.0, float(CELL_SIZE), float(CELL_SIZE))

	_tex_rect = TextureRect.new()
	_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tex_rect.texture = _atlas
	add_child(_tex_rect)

	if not current_char_id.is_empty():
		_apply_sheet(current_char_id)
		_refresh_region()


func set_character(char_id: String, expression: String = "neutral", talking: bool = false) -> void:
	var changed: bool = (char_id != current_char_id) or (expression.to_lower() != current_expression)
	current_char_id = char_id
	current_expression = _normalize_expression(expression)
	is_talking = talking
	_talk_accum = 0.0
	_talk_idx = 0
	_blink_left = 0.0
	_cur_col = TALK_SEQUENCE[0] if is_talking else 0

	if is_node_ready():
		_apply_sheet(char_id)
		_refresh_region()
		if changed:
			_play_subtle_pop()


func set_expression(expression: String) -> void:
	var norm: String = _normalize_expression(expression)
	if norm == current_expression:
		return
	current_expression = norm
	if is_node_ready():
		_refresh_region()
		_play_subtle_pop()


func set_talking(talking: bool) -> void:
	if is_talking == talking:
		return
	is_talking = talking
	_talk_accum = 0.0
	_talk_idx = 0
	_cur_col = TALK_SEQUENCE[0] if is_talking else (1 if _breath_alt else 0)
	if is_node_ready():
		_refresh_region()


static func _normalize_expression(expr: String) -> String:
	var low: String = expr.strip_edges().to_lower()
	if EXPRESSIONS.has(low):
		return low
	match low:
		"happy", "grin", "warm":
			return "smile"
		"tired", "gloom", "down":
			return "sad"
		"nervous", "anxious", "tense":
			return "worried"
		"serious", "angry", "focused", "intense":
			return "determined"
		"shock", "shocked", "alert":
			return "surprised"
		_:
			return "neutral"


func _resolve_sheet_path(char_id: String) -> String:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null:
		var db_ref: Variant = gs.get("db")
		if db_ref != null:
			var chars: Dictionary = db_ref.get("characters_by_id") as Dictionary
			var cdef: Dictionary = chars.get(char_id, {})
			var p: String = str(cdef.get("portrait", ""))
			if not p.is_empty() and ResourceLoader.exists(p):
				return p
	var direct: String = "res://assets/portraits_3d/%s_sheet.png" % char_id
	if ResourceLoader.exists(direct):
		return direct
	return ""


func _backdrop_for(char_id: String) -> Color:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and gs.get("db") != null:
		var cdef: Dictionary = (gs.get("db").get("characters_by_id") as Dictionary).get(char_id, {})
		if cdef.has("backdrop"):
			return Color(str(cdef["backdrop"]))
	match char_id:
		"mc":
			return Color(0.14, 0.10, 0.08, 1.0)
		"automaton":
			return Color(0.07, 0.13, 0.13, 1.0)
		"bob-the-slayer":
			return Color(0.12, 0.08, 0.15, 1.0)
		"shopkeeper-marta":
			return Color(0.15, 0.10, 0.08, 1.0)
		"citizen-burnout":
			return Color(0.10, 0.09, 0.14, 1.0)
		"negafront-syntax":
			return Color(0.14, 0.06, 0.18, 1.0)
		"negafront-shifter":
			return Color(0.06, 0.12, 0.16, 1.0)
		"npc-nora-tides":
			return Color(0.08, 0.14, 0.18, 1.0)
		"negafront-sludge-mire":
			return Color(0.16, 0.11, 0.07, 1.0)
		"negafront-leakage-illusionist":
			return Color(0.06, 0.15, 0.16, 1.0)
		_:
			return Color(0.10, 0.09, 0.09, 1.0)


func _apply_sheet(char_id: String) -> void:
	if _bg_rect != null:
		_bg_rect.color = _backdrop_for(char_id)
	var path: String = _resolve_sheet_path(char_id)
	if path.is_empty():
		_atlas.atlas = null
		return
	if not _sheet_cache.has(path):
		_sheet_cache[path] = load(path) as Texture2D
	_atlas.atlas = _sheet_cache[path] as Texture2D


func _refresh_region() -> void:
	if _atlas == null:
		return
	var row_i: int = EXPRESSIONS.find(current_expression)
	if row_i < 0:
		row_i = 0
	var col_i: int = clampi(_cur_col, 0, 5)
	_atlas.region = Rect2(
		float(col_i * CELL_SIZE),
		float(row_i * CELL_SIZE),
		float(CELL_SIZE),
		float(CELL_SIZE)
	)


func _play_subtle_pop() -> void:
	if _tex_rect == null or not is_inside_tree():
		return
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_tex_rect.pivot_offset = _tex_rect.size * 0.5
	_tex_rect.scale = Vector2(0.95, 0.95)
	_pop_tween = create_tween()
	_pop_tween.set_ignore_time_scale(true)
	_pop_tween.tween_property(_tex_rect, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _atlas == null or _atlas.atlas == null:
		return

	var prev_col: int = _cur_col
	if is_talking:
		_talk_accum += delta
		var step: float = 1.0 / TALK_FPS
		if _talk_accum >= step:
			_talk_accum = fmod(_talk_accum, step)
			_talk_idx = (_talk_idx + 1) % TALK_SEQUENCE.size()
		_cur_col = TALK_SEQUENCE[_talk_idx]
	else:
		if _blink_left > 0.0:
			_blink_left -= delta
			_cur_col = 2
		else:
			_blink_cooldown -= delta
			if _blink_cooldown <= 0.0:
				_blink_left = BLINK_DURATION
				_blink_cooldown = 2.6 + fmod(float(Time.get_ticks_msec()) * 0.0017, 1.7)
				_cur_col = 2
			else:
				_breath_accum += delta
				if _breath_accum >= IDLE_BREATH_INTERVAL:
					_breath_accum = fmod(_breath_accum, IDLE_BREATH_INTERVAL)
					_breath_alt = not _breath_alt
				_cur_col = 1 if _breath_alt else 0

	if _cur_col != prev_col:
		_refresh_region()
