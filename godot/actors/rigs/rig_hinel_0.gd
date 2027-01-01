class_name RigHinel0
extends CharacterVisual3D

## Articulated stylized cel-shaded 3D rig for HINEL-0 (~1.35m height).
## Iconic steampunk automaton: octagonal riveted brass boiler torso, copper endcaps,
## live Cortex-reactive glowing chest pressure gauge, beveled dome/box head with
## expressive blinking/squinting glass eye lens + forehead Data Card slot,
## copper-jointed pipe arms, sturdy legs + hover thruster, and shoulder steam vents.

const COL_UNTRAINED: Color = Color(0.84, 0.72, 0.36) # soft warm amber-teal
const COL_UNDERFIT: Color = Color(0.32, 0.58, 0.80)  # cool muted cyan-blue
const COL_BALANCED: Color = Color(0.247, 0.749, 0.624) # #3FBF9F Cortex Teal
const COL_OVERFIT: Color = Color(0.839, 0.200, 0.361)  # #D6335C urgent crimson-magenta

var cortex_status: String = "untrained"
var gauge_light: OmniLight3D = null

var _gauge_glass_mat: ShaderMaterial = null
var _eye_glass_mat: ShaderMaterial = null
var _thruster_mat: ShaderMaterial = null
var _gauge_needle: Node3D = null
var _eyelid_top: MeshInstance3D = null
var _eyelid_bottom: MeshInstance3D = null
var _eye_pupil: MeshInstance3D = null
var _steam_left: GPUParticles3D = null
var _steam_right: GPUParticles3D = null
var _filter_ring: MeshInstance3D = null
var _filter_ring_mat: ShaderMaterial = null
var _voting_crystals_pivot: Node3D = null
var _momentum_gyro_pivot: Node3D = null
var _backprop_halo_pivot: Node3D = null

var _pulse_time: float = 0.0
var _blink_timer: float = 2.6
var _blink_elapsed: float = -1.0
var _squint_timer: float = 0.0
var _portrait_override: bool = false
var _eye_smile_left: MeshInstance3D = null
var _eye_smile_right: MeshInstance3D = null


func set_portrait_expression(expression: String, talk_open: float = 0.0, blink: bool = false) -> void:
	_portrait_override = true
	var expr: String = expression.to_lower()
	var eye_col: Color = COL_BALANCED
	var gauge_col: Color = COL_BALANCED
	var lid_top: float = 0.12
	var lid_bot: float = 0.12
	var top_tilt_deg: float = 0.0
	var pupil_scale: Vector3 = Vector3(1.0, 1.0, 1.0)
	var show_smile_arc: bool = false
	var energy: float = 1.45 + talk_open * 0.75

	match expr:
		"smile":
			eye_col = Color(0.36, 0.96, 0.78)
			gauge_col = Color(0.36, 0.96, 0.78)
			lid_top = 0.10
			lid_bot = 0.44
			show_smile_arc = true
			pupil_scale = Vector3(0.01, 0.01, 0.01)
		"sad":
			eye_col = Color(0.36, 0.58, 0.88)
			gauge_col = COL_UNDERFIT
			lid_top = 0.52
			lid_bot = 0.10
			top_tilt_deg = 12.0
			pupil_scale = Vector3(0.85, 0.80, 1.0)
			energy = 1.05 + talk_open * 0.45
		"worried":
			eye_col = Color(0.95, 0.76, 0.30)
			gauge_col = COL_UNTRAINED
			lid_top = 0.34
			lid_bot = 0.24
			top_tilt_deg = -10.0
			pupil_scale = Vector3(0.70, 1.25, 1.0)
		"determined":
			eye_col = Color(0.24, 0.94, 0.84)
			gauge_col = COL_BALANCED
			lid_top = 0.52
			lid_bot = 0.46
			pupil_scale = Vector3(1.30, 0.55 + talk_open * 0.40, 1.0)
			energy = 1.75 + talk_open * 0.85
		"surprised":
			eye_col = Color(0.70, 1.0, 0.95)
			gauge_col = Color(0.60, 0.98, 0.90)
			lid_top = 0.06
			lid_bot = 0.06
			pupil_scale = Vector3(0.45, 1.65, 1.0)
			energy = 2.05 + talk_open * 0.60
		_:
			pupil_scale = Vector3(1.0 + talk_open * 0.22, 1.0 + talk_open * 0.65, 1.0)

	if blink:
		lid_top = 0.96
		lid_bot = 0.96
		show_smile_arc = false

	if _eye_glass_mat != null:
		_eye_glass_mat.set_shader_parameter("albedo_color", eye_col.darkened(0.14))
		_eye_glass_mat.set_shader_parameter("emission_color", eye_col)
		_eye_glass_mat.set_shader_parameter("emission_energy", energy)
	if _gauge_glass_mat != null:
		_gauge_glass_mat.set_shader_parameter("albedo_color", gauge_col.darkened(0.14))
		_gauge_glass_mat.set_shader_parameter("emission_color", gauge_col)
		_gauge_glass_mat.set_shader_parameter("emission_energy", 1.25 + talk_open * 0.55)
	if gauge_light != null:
		gauge_light.light_color = gauge_col
	if _eyelid_top != null:
		_eyelid_top.scale.y = clampf(lid_top, 0.06, 1.0)
		_eyelid_top.position.y = lerpf(0.072, 0.032, clampf(lid_top, 0.06, 1.0))
		_eyelid_top.rotation_degrees.z = top_tilt_deg
	if _eyelid_bottom != null:
		_eyelid_bottom.scale.y = clampf(lid_bot, 0.06, 1.0)
		_eyelid_bottom.position.y = lerpf(-0.072, -0.032, clampf(lid_bot, 0.06, 1.0))
	if _eye_pupil != null:
		_eye_pupil.visible = not show_smile_arc
		_eye_pupil.scale = pupil_scale
	if _eye_smile_left != null and _eye_smile_right != null:
		_eye_smile_left.visible = show_smile_arc
		_eye_smile_right.visible = show_smile_arc
		var smile_lift: float = talk_open * 0.008
		_eye_smile_left.position.y = 0.008 + smile_lift
		_eye_smile_right.position.y = 0.008 + smile_lift


func _build_character_meshes() -> void:
	# Compact sturdy automaton proportions (~1.35m tall, grounded cleanly at y = 0.0)
	# Matches CharacterVisual3D convention: anatomical left = +X, anatomical right = -X
	pelvis.position = Vector3(0.0, 0.42, 0.0)
	torso.position = Vector3(0.0, 0.05, 0.0)
	head.position = Vector3(0.0, 0.49, 0.0)
	left_arm.position = Vector3(0.305, 0.36, 0.0)
	right_arm.position = Vector3(-0.305, 0.36, 0.0)
	left_leg.position = Vector3(0.145, 0.0, 0.0)
	right_leg.position = Vector3(-0.145, 0.0, 0.0)
	cape_coat.position = Vector3(0.0, 0.0, -0.20)
	accessories.position = Vector3.ZERO

	var shadow_tint: Color = Color(0.169, 0.118, 0.200)
	var warm_rim: Color = Color(1.0, 0.90, 0.66)
	var teal_rim: Color = Color(0.55, 0.96, 0.86)

	var mat_brass: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.78, 0.57, 0.24), shadow_tint, warm_rim, 0.015
	)
	var mat_brass_bright: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.89, 0.70, 0.31), shadow_tint, warm_rim, 0.012
	)
	var mat_copper: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.71, 0.40, 0.22), shadow_tint, warm_rim, 0.014
	)
	var mat_iron: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.25, 0.26, 0.30), shadow_tint, warm_rim, 0.014
	)
	var mat_dark: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.12, 0.11, 0.14), shadow_tint, warm_rim, 0.008
	)
	var mat_cable_red: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.68, 0.20, 0.18), shadow_tint, warm_rim, 0.009
	)
	var mat_cable_teal: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.24, 0.68, 0.62), shadow_tint, teal_rim, 0.009
	)
	var mat_card: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(0.94, 0.89, 0.77), shadow_tint, warm_rim, 0.008
	)

	var init_col: Color = get_cortex_color(cortex_status)
	_gauge_glass_mat = ToonCharMaterials.make_toon_material(
		init_col.darkened(0.14), shadow_tint, teal_rim, 0.006, 0.0, null, init_col, 1.35
	)
	_eye_glass_mat = ToonCharMaterials.make_toon_material(
		COL_BALANCED.darkened(0.14), shadow_tint, teal_rim, 0.006, 0.0, null, COL_BALANCED, 1.45
	)
	_thruster_mat = ToonCharMaterials.make_toon_material(
		init_col, shadow_tint, teal_rim, 0.005, 0.0, null, init_col, 1.25
	)

	# --- 1. PELVIS & HOVER THRUSTER ---
	pelvis.add_child(_cyl(0.21, 0.17, 0.12, Vector3(0.0, 0.01, 0.0), mat_iron, Vector3(0.0, 22.5, 0.0), 8))
	# Under-pelvis hover thruster nozzle + glowing core
	pelvis.add_child(_cyl(0.085, 0.115, 0.11, Vector3(0.0, -0.095, -0.01), mat_copper, Vector3.ZERO, 8))
	pelvis.add_child(_cyl(0.068, 0.086, 0.03, Vector3(0.0, -0.145, -0.01), _thruster_mat, Vector3.ZERO, 8))

	# --- 2. OCTAGONAL BRASS BOILER TORSO + COPPER ENDCAPS + CORNER RIVETS ---
	# Main octagonal boiler drum (radial_segments = 8, rotated 22.5 deg for crisp front flat face)
	torso.add_child(_cyl(0.245, 0.268, 0.42, Vector3(0.0, 0.22, 0.0), mat_brass, Vector3(0.0, 22.5, 0.0), 8))
	# Copper endcaps (top & bottom octagonal bevels)
	torso.add_child(_cyl(0.205, 0.262, 0.065, Vector3(0.0, 0.455, 0.0), mat_copper, Vector3(0.0, 22.5, 0.0), 8))
	torso.add_child(_cyl(0.275, 0.225, 0.055, Vector3(0.0, 0.01, 0.0), mat_copper, Vector3(0.0, 22.5, 0.0), 8))
	# Dark iron reinforcement waist & collar bands
	torso.add_child(_cyl(0.256, 0.262, 0.04, Vector3(0.0, 0.39, 0.0), mat_iron, Vector3(0.0, 22.5, 0.0), 8))
	torso.add_child(_cyl(0.274, 0.278, 0.04, Vector3(0.0, 0.055, 0.0), mat_iron, Vector3(0.0, 22.5, 0.0), 8))

	# Corner rivets around the octagonal boiler perimeter (top + bottom rings)
	for ri in 8:
		var ang: float = (float(ri) + 0.5) * (TAU / 8.0)
		var rx: float = cos(ang) * 0.258
		var rz: float = sin(ang) * 0.258
		torso.add_child(_box(Vector3(0.026, 0.026, 0.026), Vector3(rx, 0.388, rz), mat_brass_bright, Vector3(0.0, -rad_to_deg(ang), 0.0)))
		torso.add_child(_box(Vector3(0.026, 0.026, 0.026), Vector3(rx * 1.04, 0.058, rz * 1.04), mat_brass_bright, Vector3(0.0, -rad_to_deg(ang), 0.0)))

	# Small "H-0" brass chest nameplate box & conduit cables on right flank
	torso.add_child(_box(Vector3(0.11, 0.095, 0.06), Vector3(-0.145, 0.13, 0.22), mat_brass_bright, Vector3(0.0, -24.0, 0.0)))
	torso.add_child(_cyl(0.016, 0.016, 0.24, Vector3(-0.22, 0.24, 0.15), mat_cable_red, Vector3(12.0, 0.0, 18.0), 6))
	torso.add_child(_cyl(0.016, 0.016, 0.24, Vector3(0.22, 0.24, 0.15), mat_cable_teal, Vector3(12.0, 0.0, -18.0), 6))

	# --- 3. GLOWING GLASS CHEST PRESSURE GAUGE ---
	var gauge_root: Node3D = Node3D.new()
	gauge_root.name = "ChestPressureGauge"
	gauge_root.position = Vector3(0.0, 0.23, 0.248)
	# Heavy brass bezel housing & outer rim
	gauge_root.add_child(_cyl(0.112, 0.118, 0.048, Vector3(0.0, 0.0, 0.0), mat_brass_bright, Vector3(90.0, 0.0, 0.0), 12))
	gauge_root.add_child(_cyl(0.094, 0.094, 0.054, Vector3(0.0, 0.0, 0.004), mat_iron, Vector3(90.0, 0.0, 0.0), 12))
	# Glowing Cortex-reactive glass dial face
	gauge_root.add_child(_cyl(0.084, 0.084, 0.058, Vector3(0.0, 0.0, 0.006), _gauge_glass_mat, Vector3(90.0, 0.0, 0.0), 12))
	# Animated pressure needle pivoted at dial center
	_gauge_needle = Node3D.new()
	_gauge_needle.name = "GaugeNeedle"
	_gauge_needle.position = Vector3(0.0, 0.0, 0.039)
	_gauge_needle.add_child(_box(Vector3(0.012, 0.068, 0.008), Vector3(0.0, 0.026, 0.0), mat_dark))
	_gauge_needle.add_child(_cyl(0.016, 0.016, 0.012, Vector3.ZERO, mat_brass_bright, Vector3(90.0, 0.0, 0.0), 8))
	gauge_root.add_child(_gauge_needle)

	gauge_light = OmniLight3D.new()
	gauge_light.name = "CortexGaugeLight"
	gauge_light.position = Vector3(0.0, 0.0, 0.14)
	gauge_light.light_color = init_col
	gauge_light.light_energy = 1.15
	gauge_light.omni_range = 4.5
	gauge_root.add_child(gauge_light)
	torso.add_child(gauge_root)

	# Faceted octagonal glowing teal filtration collar framing ChestPressureGauge (unlocked in Chapter 2)
	_filter_ring_mat = ToonCharMaterials.make_toon_material(
		Color(0.24, 0.90, 0.80), shadow_tint, teal_rim, 0.008, 0.0, null, Color(0.22, 0.96, 0.84), 1.75
	)
	_filter_ring = MeshInstance3D.new()
	_filter_ring.name = "TealFilterRing"
	var filter_torus: TorusMesh = TorusMesh.new()
	filter_torus.inner_radius = 0.120
	filter_torus.outer_radius = 0.148
	filter_torus.rings = 8
	filter_torus.ring_segments = 6
	_filter_ring.mesh = filter_torus
	_filter_ring.position = Vector3(0.0, 0.23, 0.252)
	_filter_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_filter_ring.material_override = _filter_ring_mat
	_filter_ring.visible = false
	torso.add_child(_filter_ring)

	# --- 4. BEVELED DOME/BOX HEAD + EXPRESSIVE EYE LENS + DATA CARD SLOT ---
	# Ringed iron piston neck
	head.add_child(_cyl(0.068, 0.078, 0.085, Vector3(0.0, 0.035, 0.0), mat_iron, Vector3.ZERO, 8))
	head.add_child(_cyl(0.088, 0.088, 0.022, Vector3(0.0, 0.045, 0.0), mat_copper, Vector3.ZERO, 8))

	# Main beveled brass & iron automaton head chassis
	head.add_child(_box(Vector3(0.32, 0.25, 0.28), Vector3(0.0, 0.20, 0.0), mat_iron))
	# Chamfered brass side & front armor plates
	head.add_child(_box(Vector3(0.34, 0.19, 0.22), Vector3(0.0, 0.20, 0.0), mat_brass))
	head.add_child(_box(Vector3(0.26, 0.27, 0.24), Vector3(0.0, 0.205, 0.0), mat_brass))
	# Beveled dome cap on top
	head.add_child(_cyl(0.11, 0.175, 0.075, Vector3(0.0, 0.35, -0.01), mat_brass_bright, Vector3(0.0, 22.5, 0.0), 8))
	# Riveted brow visor plate
	head.add_child(_box(Vector3(0.28, 0.042, 0.08), Vector3(0.0, 0.305, 0.135), mat_copper, Vector3(14.0, 0.0, 0.0)))

	# Chunky brass ear-dial caps on both sides of the head
	for side_f: float in [-1.0, 1.0]:
		head.add_child(_cyl(0.074, 0.078, 0.055, Vector3(side_f * 0.185, 0.205, -0.01), mat_brass_bright, Vector3(0.0, 0.0, 90.0), 10))
		head.add_child(_cyl(0.042, 0.042, 0.068, Vector3(side_f * 0.195, 0.205, -0.01), mat_copper, Vector3(0.0, 0.0, 90.0), 8))

	# Large expressive round Glass Eye Lens (blinks & squints!)
	var eye_root: Node3D = Node3D.new()
	eye_root.name = "ExpressiveEyeLens"
	eye_root.position = Vector3(0.0, 0.20, 0.148)
	eye_root.add_child(_cyl(0.105, 0.114, 0.062, Vector3(0.0, 0.0, 0.0), mat_brass_bright, Vector3(90.0, 0.0, 0.0), 12))
	eye_root.add_child(_cyl(0.088, 0.088, 0.068, Vector3(0.0, 0.0, 0.004), mat_iron, Vector3(90.0, 0.0, 0.0), 12))
	eye_root.add_child(_cyl(0.076, 0.076, 0.072, Vector3(0.0, 0.0, 0.008), _eye_glass_mat, Vector3(90.0, 0.0, 0.0), 12))

	# Horizontal expressive pupil bar + smile chevron + top/bottom mechanical shutters for blinking/squinting
	_eye_pupil = _box(Vector3(0.078, 0.020, 0.012), Vector3(0.0, 0.0, 0.047), mat_dark)
	eye_root.add_child(_eye_pupil)
	_eye_smile_left = _box(Vector3(0.056, 0.016, 0.012), Vector3(-0.022, 0.008, 0.048), mat_dark, Vector3(0.0, 0.0, 32.0))
	_eye_smile_left.visible = false
	eye_root.add_child(_eye_smile_left)
	_eye_smile_right = _box(Vector3(0.056, 0.016, 0.012), Vector3(0.022, 0.008, 0.048), mat_dark, Vector3(0.0, 0.0, -32.0))
	_eye_smile_right.visible = false
	eye_root.add_child(_eye_smile_right)
	_eyelid_top = _box(Vector3(0.155, 0.075, 0.016), Vector3(0.0, 0.068, 0.049), mat_iron)
	_eyelid_top.scale = Vector3(1.0, 0.08, 1.0)
	eye_root.add_child(_eyelid_top)
	_eyelid_bottom = _box(Vector3(0.155, 0.075, 0.016), Vector3(0.0, -0.068, 0.049), mat_iron)
	_eyelid_bottom.scale = Vector3(1.0, 0.08, 1.0)
	eye_root.add_child(_eyelid_bottom)
	head.add_child(eye_root)

	# Forehead Data Card Slot + peeking Cortex punch-card
	var card_slot: Node3D = Node3D.new()
	card_slot.name = "DataCardSlot"
	card_slot.position = Vector3(0.055, 0.365, 0.065)
	card_slot.rotation_degrees = Vector3(-16.0, -10.0, -14.0)
	card_slot.add_child(_box(Vector3(0.135, 0.036, 0.042), Vector3.ZERO, mat_brass_bright))
	card_slot.add_child(_box(Vector3(0.115, 0.042, 0.016), Vector3(0.0, 0.006, 0.0), mat_dark))
	# Parchment punch-card peeking out of the slot
	card_slot.add_child(_box(Vector3(0.095, 0.105, 0.010), Vector3(0.0, 0.062, 0.0), mat_card))
	card_slot.add_child(_box(Vector3(0.052, 0.052, 0.013), Vector3(0.0, 0.068, 0.0), mat_cable_teal))
	head.add_child(card_slot)

	# --- 5. FLEXIBLE COPPER-JOINTED PIPE ARMS (left_arm = +X, right_arm = -X) ---
	for side_f: float in [-1.0, 1.0]:
		var arm_root: Node3D = left_arm if side_f > 0.0 else right_arm
		# Riveted brass shoulder pauldron
		arm_root.add_child(_cyl(0.085, 0.105, 0.075, Vector3(0.0, 0.02, 0.0), mat_brass_bright, Vector3(0.0, 0.0, -side_f * 26.0), 8))
		# Upper flexible copper pipe with 3 bellows rings
		arm_root.add_child(_cyl(0.042, 0.042, 0.19, Vector3(0.0, -0.10, 0.0), mat_copper, Vector3.ZERO, 8))
		for bi in 3:
			arm_root.add_child(_cyl(0.054, 0.054, 0.022, Vector3(0.0, -0.055 - float(bi) * 0.045, 0.0), mat_iron, Vector3.ZERO, 8))
		# Brass elbow hinge sphere/cylinder
		arm_root.add_child(_cyl(0.055, 0.055, 0.065, Vector3(0.0, -0.21, 0.0), mat_brass_bright, Vector3(0.0, 0.0, 90.0), 8))
		# Lower forearm brass tube + teal energy conduit
		arm_root.add_child(_cyl(0.045, 0.050, 0.16, Vector3(0.0, -0.30, 0.015), mat_brass, Vector3(-10.0, 0.0, 0.0), 8))
		arm_root.add_child(_cyl(0.015, 0.015, 0.14, Vector3(side_f * 0.048, -0.29, 0.02), mat_cable_teal, Vector3(-10.0, 0.0, 0.0), 6))
		# Mechanical brass pincer claw / articulated hand
		arm_root.add_child(_box(Vector3(0.075, 0.055, 0.075), Vector3(0.0, -0.395, 0.03), mat_iron))
		arm_root.add_child(_box(Vector3(0.022, 0.065, 0.032), Vector3(-0.028, -0.445, 0.045), mat_brass_bright, Vector3(0.0, 0.0, 12.0)))
		arm_root.add_child(_box(Vector3(0.022, 0.065, 0.032), Vector3(0.028, -0.445, 0.045), mat_brass_bright, Vector3(0.0, 0.0, -12.0)))

	# --- 6. STURDY BRASS LEGS (left_leg = +X, right_leg = -X) ---
	for side_f: float in [-1.0, 1.0]:
		var leg_root: Node3D = left_leg if side_f > 0.0 else right_leg
		leg_root.add_child(_cyl(0.062, 0.054, 0.18, Vector3(0.0, -0.09, 0.0), mat_brass, Vector3.ZERO, 8))
		leg_root.add_child(_cyl(0.064, 0.064, 0.052, Vector3(0.0, -0.19, 0.0), mat_copper, Vector3(0.0, 0.0, 90.0), 8))
		leg_root.add_child(_cyl(0.052, 0.064, 0.15, Vector3(0.0, -0.28, 0.0), mat_iron, Vector3.ZERO, 8))
		# Heavy riveted brass footplate resting cleanly at y = -0.42 (world y = 0.0)
		leg_root.add_child(_box(Vector3(0.135, 0.075, 0.195), Vector3(0.0, -0.382, 0.028), mat_brass_bright))

	# --- 7. SHOULDER EXHAUST VENTS + LIGHTWEIGHT STEAM PUFFS ---
	for side_f: float in [-1.0, 1.0]:
		var vent: Node3D = Node3D.new()
		vent.position = Vector3(side_f * 0.21, 0.43, -0.13)
		vent.rotation_degrees = Vector3(-22.0, 0.0, -side_f * 18.0)
		vent.add_child(_cyl(0.034, 0.042, 0.16, Vector3(0.0, 0.07, 0.0), mat_brass, Vector3.ZERO, 8))
		vent.add_child(_cyl(0.046, 0.038, 0.035, Vector3(0.0, 0.155, 0.0), mat_copper, Vector3.ZERO, 8))

		var steam: GPUParticles3D = _make_steam_emitter()
		steam.position = Vector3(0.0, 0.175, 0.0)
		vent.add_child(steam)
		if side_f < 0.0:
			_steam_left = steam
		else:
			_steam_right = steam
		accessories.add_child(vent)

	# --- 8. CHAPTER 3 UPGRADE: 3 ORBITING MINI VOTING CRYSTALS (hidden until ensemble_vote(3)) ---
	_voting_crystals_pivot = Node3D.new()
	_voting_crystals_pivot.name = "VotingCrystalsPivot"
	_voting_crystals_pivot.position = Vector3(0.0, 0.56, 0.0)
	_voting_crystals_pivot.visible = false
	var crystal_cols: Array[Color] = [
		Color(0.28, 0.96, 0.78),
		Color(0.98, 0.84, 0.34),
		Color(0.46, 0.92, 0.56),
	]
	for ci: int in 3:
		var ang_c: float = float(ci) * (TAU / 3.0)
		var cmat: ShaderMaterial = ToonCharMaterials.make_toon_material(
			crystal_cols[ci], shadow_tint, teal_rim, 0.008, 0.0, null, crystal_cols[ci], 1.75
		)
		var c_mesh: MeshInstance3D = MeshInstance3D.new()
		c_mesh.mesh = EnemyActor3D.make_octahedron_mesh(0.075)
		c_mesh.position = Vector3(cos(ang_c) * 0.48, 0.05 + sin(float(ci) * 1.4) * 0.06, sin(ang_c) * 0.48)
		c_mesh.material_override = cmat
		_voting_crystals_pivot.add_child(c_mesh)
	torso.add_child(_voting_crystals_pivot)

	# --- 9. CHAPTER 4 UPGRADE: BRASS MOMENTUM GYRO-RING (behind boiler, unlocked via l2_anchor()) ---
	_momentum_gyro_pivot = Node3D.new()
	_momentum_gyro_pivot.name = "MomentumGyroPivot"
	_momentum_gyro_pivot.position = Vector3(0.0, 0.28, -0.32)
	_momentum_gyro_pivot.visible = false
	var gm: MeshInstance3D = MeshInstance3D.new()
	var gtm: TorusMesh = TorusMesh.new()
	gtm.inner_radius = 0.28
	gtm.outer_radius = 0.34
	gm.mesh = gtm
	gm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	gm.material_override = mat_brass_bright
	_momentum_gyro_pivot.add_child(gm)
	torso.add_child(_momentum_gyro_pivot)

	# --- 10. CHAPTER 5 UPGRADE: GOLDEN BACKPROP SPINE HALO (unlocked via backprop_chain()) ---
	_backprop_halo_pivot = Node3D.new()
	_backprop_halo_pivot.name = "BackpropHaloPivot"
	_backprop_halo_pivot.position = Vector3(0.0, 0.56, -0.36)
	_backprop_halo_pivot.visible = false
	var halo_gold: ShaderMaterial = ToonCharMaterials.make_toon_material(
		Color(1.0, 0.82, 0.32), shadow_tint, warm_rim, 0.008, 0.0, null, Color(1.0, 0.78, 0.26), 1.9
	)
	var hm: MeshInstance3D = MeshInstance3D.new()
	var htm: TorusMesh = TorusMesh.new()
	htm.inner_radius = 0.44
	htm.outer_radius = 0.49
	hm.mesh = htm
	hm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	hm.material_override = halo_gold
	_backprop_halo_pivot.add_child(hm)
	torso.add_child(_backprop_halo_pivot)

	set_cortex_status(cortex_status)


func set_cortex_status(status: String) -> void:
	var normalized: String = status.to_lower()
	if normalized != "untrained" and normalized != "underfit" and normalized != "balanced" and normalized != "overfit":
		normalized = "untrained"
	cortex_status = normalized
	var col: Color = get_cortex_color(cortex_status)
	if _gauge_glass_mat != null:
		_gauge_glass_mat.set_shader_parameter("albedo_color", col.darkened(0.16))
		_gauge_glass_mat.set_shader_parameter("emission_color", col)
	if _thruster_mat != null:
		_thruster_mat.set_shader_parameter("albedo_color", col)
		_thruster_mat.set_shader_parameter("emission_color", col)
	if _eye_glass_mat != null:
		var eye_col: Color = COL_OVERFIT if cortex_status == "overfit" else (COL_UNDERFIT if cortex_status == "underfit" else COL_BALANCED)
		_eye_glass_mat.set_shader_parameter("albedo_color", eye_col.darkened(0.16))
		_eye_glass_mat.set_shader_parameter("emission_color", eye_col)
		_eye_glass_mat.set_shader_parameter("emission_energy", 1.55 if cortex_status == "overfit" else 1.25)
	if gauge_light != null:
		gauge_light.light_color = col
	# Vent steam speeds up noticeably when overheating/overfitting!
	var steam_scale: float = 1.65 if cortex_status == "overfit" else (0.75 if cortex_status == "underfit" else 1.0)
	if _steam_left != null:
		_steam_left.speed_scale = steam_scale
	if _steam_right != null:
		_steam_right.speed_scale = steam_scale


func set_filter_ring_unlocked(unlocked: bool) -> void:
	if _filter_ring != null:
		_filter_ring.visible = unlocked


func set_voting_crystals_unlocked(unlocked: bool) -> void:
	if _voting_crystals_pivot != null:
		_voting_crystals_pivot.visible = unlocked


func set_momentum_gyro_unlocked(unlocked: bool) -> void:
	if _momentum_gyro_pivot != null:
		_momentum_gyro_pivot.visible = unlocked


func set_backprop_halo_unlocked(unlocked: bool) -> void:
	if _backprop_halo_pivot != null:
		_backprop_halo_pivot.visible = unlocked


func trigger_eye_squint(duration: float = 0.35) -> void:
	_squint_timer = maxf(_squint_timer, duration)


func trigger_attack_recoil() -> void:
	super.trigger_attack_recoil()
	trigger_eye_squint(0.32)


static func get_cortex_color(status: String) -> Color:
	match status:
		"underfit":
			return COL_UNDERFIT
		"balanced":
			return COL_BALANCED
		"overfit":
			return COL_OVERFIT
		_:
			return COL_UNTRAINED


func _process(delta: float) -> void:
	super._process(delta)
	if _portrait_override:
		return
	_pulse_time += delta

	# 1. Live chest pressure gauge pulse & needle choreography per Cortex status
	var pulse_val: float = 0.5
	var base_energy: float = 1.6
	var needle_deg: float = -35.0
	match cortex_status:
		"untrained":
			pulse_val = 0.5 + 0.5 * sin(_pulse_time * 2.0)
			base_energy = 0.95 + pulse_val * 0.40
			needle_deg = -48.0 + sin(_pulse_time * 1.4) * 10.0
		"underfit":
			pulse_val = 0.5 + 0.5 * sin(_pulse_time * 1.6)
			base_energy = 0.85 + pulse_val * 0.35
			needle_deg = -62.0 + sin(_pulse_time * 1.1) * 6.0
		"balanced":
			pulse_val = 0.5 + 0.5 * sin(_pulse_time * 3.8)
			base_energy = 1.15 + pulse_val * 0.55
			needle_deg = 4.0 + sin(_pulse_time * 2.2) * 5.0
		"overfit":
			var erratic: float = sin(_pulse_time * 16.0) * 0.55 + cos(_pulse_time * 27.3) * 0.45
			pulse_val = clampf(0.5 + 0.5 * erratic, 0.0, 1.0)
			base_energy = 1.10 + pulse_val * 1.15
			needle_deg = 66.0 + sin(_pulse_time * 24.0) * 14.0

	if _gauge_glass_mat != null:
		_gauge_glass_mat.set_shader_parameter("emission_energy", base_energy)
	if _filter_ring != null and _filter_ring.visible and _filter_ring_mat != null:
		_filter_ring_mat.set_shader_parameter("emission_energy", 1.45 + pulse_val * 0.65)
	if _voting_crystals_pivot != null and _voting_crystals_pivot.visible:
		_voting_crystals_pivot.rotate_y(delta * 1.45)
		_voting_crystals_pivot.position.y = 0.56 + sin(_pulse_time * 2.4) * 0.04
	if _momentum_gyro_pivot != null and _momentum_gyro_pivot.visible:
		_momentum_gyro_pivot.rotate_z(delta * 2.4)
		_momentum_gyro_pivot.rotate_x(delta * 1.1)
	if _backprop_halo_pivot != null and _backprop_halo_pivot.visible:
		_backprop_halo_pivot.rotate_z(-delta * 0.9)
	if _thruster_mat != null:
		_thruster_mat.set_shader_parameter("emission_energy", 1.1 + pulse_val * 0.7)
	if gauge_light != null:
		gauge_light.light_energy = 0.85 + pulse_val * (1.05 if cortex_status == "overfit" else 0.55)
	if _gauge_needle != null:
		_gauge_needle.rotation_degrees.z = -needle_deg

	# 2. Periodic eye blink & combat/overfit squint
	if _squint_timer > 0.0:
		_squint_timer = maxf(0.0, _squint_timer - delta)

	var lid_close: float = 0.08
	if cortex_status == "overfit" or _squint_timer > 0.0:
		lid_close = 0.48

	if _blink_elapsed >= 0.0:
		_blink_elapsed += delta
		var blink_dur: float = 0.14
		if _blink_elapsed >= blink_dur:
			_blink_elapsed = -1.0
			_blink_timer = 2.6 + fmod(_pulse_time * 1.73, 2.2)
		else:
			var t_b: float = sin((_blink_elapsed / blink_dur) * PI)
			lid_close = maxf(lid_close, t_b)
	else:
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_elapsed = 0.0

	if _eyelid_top != null and _eyelid_bottom != null:
		var clamped_lid: float = clampf(lid_close, 0.06, 1.0)
		_eyelid_top.scale.y = clamped_lid
		_eyelid_bottom.scale.y = clamped_lid
		_eyelid_top.position.y = lerpf(0.072, 0.032, clamped_lid)
		_eyelid_bottom.position.y = lerpf(-0.072, -0.032, clamped_lid)
	if _eye_pupil != null:
		_eye_pupil.scale.y = 0.65 if (cortex_status == "overfit" or _squint_timer > 0.0) else 1.0


static func _make_steam_emitter() -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = 7
	p.lifetime = 1.05
	p.randomness = 0.35
	p.local_coords = false
	p.emitting = true

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, -0.25)
	pm.spread = 24.0
	pm.initial_velocity_min = 0.32
	pm.initial_velocity_max = 0.58
	pm.gravity = Vector3(0.0, 0.25, 0.0)
	pm.damping_min = 0.2
	pm.damping_max = 0.45
	pm.scale_min = 0.45
	pm.scale_max = 1.15
	p.process_material = pm

	var puff_mesh: SphereMesh = SphereMesh.new()
	puff_mesh.radius = 0.042
	puff_mesh.height = 0.075
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 3
	var puff_mat: StandardMaterial3D = StandardMaterial3D.new()
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.albedo_color = Color(0.93, 0.91, 0.87, 0.48)
	puff_mesh.material = puff_mat
	p.draw_pass_1 = puff_mesh
	return p


static func _box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi


static func _cyl(top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 8) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	return mi
