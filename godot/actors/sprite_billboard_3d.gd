class_name SpriteBillboard3D
extends Sprite3D

## Renders HINEL's extracted 4x4 directional 8-bit sprite sheets (400x540, 100x135 cells)
## as crisp nearest-neighbor HD-2D billboards with shadows and 4-frame walk animation.
## Row layout: 0 = up (atas), 1 = down (bawah), 2 = left (kiri), 3 = right (kanan).

const FRAME_COUNT: int = 4
const FRAME_DURATION: float = 0.14
const CELL_WIDTH: int = 100
const CELL_HEIGHT: int = 135
const CELL_TRIM_HEIGHT: int = 131 # trims 4px off bottom to remove 2px black sheet border artifact

@export var sprite_sheet_path: String = ""
@export var facing_row: int = 1 # default facing camera (bawah)
@export var is_walking: bool = false

var _frame_col: int = 0
var _anim_timer: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _flash_timer: float = 0.0


func _ready() -> void:
	hframes = 1
	vframes = 1
	region_enabled = true
	centered = true
	pixel_size = 0.0155
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = true
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	offset = Vector2(0.0, 65.5) # bottom-anchored (131 / 2) so feet rest cleanly on y = 0
	_base_scale = scale
	if not sprite_sheet_path.is_empty():
		load_sheet(sprite_sheet_path)
	_apply_frame()


func load_sheet(path: String) -> void:
	sprite_sheet_path = path
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D


func set_direction_from_vector(move_xz: Vector2) -> void:
	if move_xz.length_squared() < 0.001:
		return
	if absf(move_xz.x) > absf(move_xz.y):
		facing_row = 3 if move_xz.x > 0.0 else 2
	else:
		facing_row = 1 if move_xz.y > 0.0 else 0
	_apply_frame()


func pop_squash(stretch: Vector3 = Vector3(1.18, 0.84, 1.18)) -> void:
	scale = _base_scale * stretch
	var tw: Tween = create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(self, "scale", _base_scale, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func flash_tint(tint: Color, duration: float = 0.16) -> void:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and bool(gs.get("reduce_flash")):
		modulate = tint.lerp(Color.WHITE, 0.65)
	else:
		modulate = tint
	_flash_timer = duration


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			modulate = Color.WHITE

	if is_walking:
		_anim_timer += delta
		if _anim_timer >= FRAME_DURATION:
			_anim_timer = fmod(_anim_timer, FRAME_DURATION)
			_frame_col = (_frame_col + 1) % FRAME_COUNT
			_apply_frame()
	elif _frame_col != 0:
		_frame_col = 0
		_anim_timer = 0.0
		_apply_frame()


func _apply_frame() -> void:
	var row: int = clampi(facing_row, 0, 3)
	var col: int = clampi(_frame_col, 0, FRAME_COUNT - 1)
	region_rect = Rect2(
		float(col * CELL_WIDTH),
		float(row * CELL_HEIGHT),
		float(CELL_WIDTH),
		float(CELL_TRIM_HEIGHT)
	)
