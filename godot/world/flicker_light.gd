class_name FlickerLight3D
extends OmniLight3D

## Warm steampunk oil-lantern OmniLight3D with gentle organic flicker.
## Respects GameState.reduce_flash for accessibility.

@export var base_energy: float = 2.6
@export var flicker_amplitude: float = 0.22
@export var flicker_speed: float = 5.5
@export var phase_offset: float = 0.0

var _t: float = 0.0


func _ready() -> void:
	light_energy = base_energy
	_t = phase_offset


func _process(delta: float) -> void:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and bool(gs.get("reduce_flash")):
		light_energy = base_energy
		return
	_t += delta * flicker_speed
	var wave: float = sin(_t) * 0.55 + sin(_t * 2.31 + 1.4) * 0.30 + sin(_t * 4.13) * 0.15
	light_energy = maxf(0.2, base_energy + wave * flicker_amplitude)
