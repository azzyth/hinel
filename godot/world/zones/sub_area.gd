class_name ZoneSubArea
extends ZoneBase

## Data-driven sub-map. zones.json supplies the layout, landmark, theme, lore point and resident,
## so adding another side area needs no new script. The owner sets "zone_meta" before add_child.

const WATER_Y: float = -2.4

# [stone_a, stone_b, seam, seam_glow, rock]
const GROUND: Dictionary = {
	"dawn_city": ["#A86F55", "#C9946A", "#4A6B3E", 0.0, "#5A4048"],
	"neon_city": ["#2C3358", "#434A76", "#2C8C98", 0.15, "#1A1C38"],
	"harbor": ["#8A7A62", "#B3A184", "#2F6A5E", 0.0, "#3F4E56"],
	"forest": ["#5C7A48", "#87985C", "#2E5A30", 0.0, "#3A4A38"],
	"lotus": ["#7E93A0", "#B7BFB6", "#3E7A56", 0.0, "#4A5E66"],
	"falls": ["#7D8A62", "#B3A46E", "#3F6E3A", 0.0, "#4C5A52"],
	"alpine": ["#A9AEC4", "#D9CFCB", "#F4F6FF", 0.0, "#6A6E8C"],
	"forge": ["#3E2A2C", "#5A3A34", "#C2481A", 0.35, "#221418"],
	"void": ["#2A1E54", "#453080", "#5AAEC8", 0.4, "#150E30"],
}
const TREE_THEMES: Array[String] = ["dawn_city", "harbor", "forest", "lotus", "falls", "alpine"]

var _meta: Dictionary = {}
var _theme: Dictionary = {}
var _scenery: String = "forest"
var _rects: Array[Rect2] = []
var _heights: Array[float] = []
var _edges: Array = [] # [center: Vector3, size_xz: Vector2, inward: Vector2]
var _spinners: Array[Node3D] = []
var _floaters: Array[Node3D] = []
var _t: float = 0.0
var _seed: int = 1


func _ready() -> void:
	_meta = get_meta("zone_meta", {}) as Dictionary
	var sub: Dictionary = _meta.get("sub", {}) as Dictionary
	_scenery = str(_meta.get("scenery", "forest"))
	_theme = PainterlyScenery.theme(_scenery)
	_seed = int(absi(hash(str(_meta.get("id", "sub")))) % 10000)
	var layout: String = str(sub.get("layout", "courtyard"))
	zone_id = str(_meta.get("id", "sub_area"))
	zone_title = str(_meta.get("name", "Sub Area"))
	zone_subtitle = str(_meta.get("subtitle", ""))
	camera_bounds_xz = Rect2(-10.0, -3.0, 20.0, 5.5)

	var sun_data: Array = _theme["sun"]
	var amb: Array = _theme["ambient"]
	setup_steampunk_environment(
		Color(str(_theme["sky"][1])), Color(str(amb[0])), float(amb[1]),
		Color(str(_theme["fog"])), 0.012, Color(str(sun_data[0])), float(sun_data[1]),
		Vector3(-38.0, -36.0, 0.0))

	var lore_pos: Vector3 = _build_layout(layout)
	_build_walls()
	_build_water()
	_build_plants()
	if TREE_THEMES.has(_scenery):
		_build_trees()
	_build_lanterns()
	_build_landmark(str(sub.get("landmark", "garden")))
	_build_lore(lore_pos, str(sub.get("lore_id", "")), str(sub.get("lore_label", "Inspect")))
	_build_resident(sub.get("npc", {}) as Dictionary)
	_build_exit()


func _process(delta: float) -> void:
	_t += delta
	for s: Node3D in _spinners:
		s.rotate_object_local(Vector3.FORWARD, delta * float(s.get_meta("spin", 0.3)))
	for f: Node3D in _floaters:
		f.position.y = float(f.get_meta("base_y", 0.0)) + sin(_t * 0.9 + f.position.x) * 0.22
		f.rotate_y(delta * 0.2)


# ---------------------------------------------------------------- layout

func _build_layout(layout: String) -> Vector3:
	var exit_pos: Vector3
	var spawn: Vector3
	var lore: Vector3
	match layout:
		"causeway":
			_platform(Rect2(-15.0, -1.5, 30.0, 4.5), 0.0)
			_platform(Rect2(-10.0, -5.0, 7.0, 3.5), 0.0)
			_platform(Rect2(3.0, -5.0, 8.0, 3.5), 0.0)
			exit_pos = Vector3(-13.8, 0.0, 0.8)
			spawn = Vector3(-11.4, 0.0, 0.8)
			lore = Vector3(7.0, 0.0, -3.4)
		"islands":
			_platform(Rect2(-15.0, -3.0, 9.0, 8.0), 0.0)
			_platform(Rect2(-6.0, -0.5, 4.0, 2.5), 0.0)
			_platform(Rect2(-2.0, -5.0, 10.0, 10.0), 0.0)
			_platform(Rect2(8.0, -0.5, 3.0, 2.5), 0.0)
			_platform(Rect2(11.0, -4.0, 5.0, 8.0), 0.0)
			exit_pos = Vector3(-13.6, 0.0, 1.0)
			spawn = Vector3(-11.2, 0.0, 1.0)
			lore = Vector3(3.0, 0.0, -3.0)
		"terraces":
			_platform(Rect2(-15.0, -3.5, 12.0, 8.0), 0.0)
			_platform(Rect2(2.0, -5.0, 13.0, 10.0), 1.2)
			var ramp_mat: Material = _ground_mat()
			add_walkable_ramp(-3.0, 0.0, 2.0, 1.2, 0.5, 5.0, ramp_mat, "TerraceRamp")
			_rects.append(Rect2(-3.0, -2.0, 5.0, 5.0))
			_heights.append(0.6)
			exit_pos = Vector3(-13.6, 0.0, 0.5)
			spawn = Vector3(-11.2, 0.0, 0.5)
			lore = Vector3(9.0, 1.2, -2.6)
		_:
			_platform(Rect2(-11.0, -5.0, 22.0, 10.0), 0.0)
			_platform(Rect2(-14.0, -1.0, 3.0, 4.0), 0.0)
			exit_pos = Vector3(-12.6, 0.0, 1.0)
			spawn = Vector3(-10.2, 0.0, 1.0)
			lore = Vector3(4.0, 0.0, -2.6)
	spawn_points = {"default": spawn}
	set_meta("exit_pos", exit_pos)
	return lore


func _ground_mat() -> Material:
	var g: Array = GROUND.get(_scenery, GROUND["forest"])
	return PainterlyScenery.ground_material(Color(str(g[0])), Color(str(g[1])), Color(str(g[2])), float(g[3]))


func _platform(rect: Rect2, top: float) -> void:
	var g: Array = GROUND.get(_scenery, GROUND["forest"])
	var c: Vector2 = rect.get_center()
	add_solid_box(Vector3(c.x, top - 0.5, c.y), Vector3(rect.size.x, 1.0, rect.size.y), _ground_mat(), "Platform%d" % _rects.size())
	# rock footing down into the water or cloud sea
	var under: float = top - 1.0 - (WATER_Y - 0.6)
	add_decor_box(Vector3(c.x, top - 1.0 - under * 0.5, c.y), Vector3(rect.size.x - 0.5, under, rect.size.y - 0.5), _flat(Color(str(g[4]))))
	_rects.append(rect)
	_heights.append(top)


func _inside(p: Vector2, skip: int) -> bool:
	for i: int in _rects.size():
		if i != skip and _rects[i].has_point(p):
			return true
	return false


## Walks every platform edge and closes the parts that no other platform continues.
func _build_walls() -> void:
	var brass: Material = ProceduralMaterials.brushed_brass()
	for i: int in _rects.size():
		var r: Rect2 = _rects[i]
		var sides: Array = [
			[r.position, Vector2(1, 0), r.size.x, Vector2(0, -1)],
			[Vector2(r.position.x, r.end.y), Vector2(1, 0), r.size.x, Vector2(0, 1)],
			[r.position, Vector2(0, 1), r.size.y, Vector2(-1, 0)],
			[Vector2(r.end.x, r.position.y), Vector2(0, 1), r.size.y, Vector2(1, 0)],
		]
		var is_ramp: bool = i == _rects.size() - 1 and str((_meta.get("sub", {}) as Dictionary).get("layout", "")) == "terraces"
		for s: Array in sides:
			var start: Vector2 = s[0]
			var dir: Vector2 = s[1]
			var out: Vector2 = s[3]
			var steps: int = int(ceil(float(s[2]) / 0.5))
			var step_len: float = float(s[2]) / float(steps)
			var run_from: int = -1
			for k: int in steps + 1:
				var open: bool = k < steps and not _inside(start + dir * (float(k) + 0.5) * step_len + out * 0.15, i)
				if open and run_from < 0:
					run_from = k
				elif not open and run_from >= 0:
					var length: float = float(k - run_from) * step_len
					var mid: Vector2 = start + dir * (float(run_from) * step_len + length * 0.5)
					var top: float = _heights[i]
					var size_xz: Vector2 = Vector2(length + 0.5, 0.5) if dir.x > 0.5 else Vector2(0.5, length + 0.5)
					var wall_c: Vector2 = mid + out * 0.12
					add_invisible_boundary(Vector3(wall_c.x, top + 1.5, wall_c.y), Vector3(size_xz.x, 4.4, size_xz.y), "Rim")
					if not is_ramp:
						var trim: Vector2 = Vector2(length, 0.16) if dir.x > 0.5 else Vector2(0.16, length)
						var trim_c: Vector2 = mid - out * 0.08
						add_decor_box(Vector3(trim_c.x, top + 0.06, trim_c.y), Vector3(trim.x, 0.12, trim.y), brass)
						_edges.append([Vector3(mid.x, top, mid.y), Vector2(length, 0.0) if dir.x > 0.5 else Vector2(0.0, length), -out])
					run_from = -1


func _build_water() -> void:
	var water: MeshInstance3D = MeshInstance3D.new()
	water.name = "SubAreaWater"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(150.0, 50.0)
	water.mesh = plane
	water.position = Vector3(0.0, WATER_Y - 0.01, 18.0)
	var wc: Array = _theme["water"]
	water.material_override = PainterlyScenery._shader_mat("painted_water.gdshader", {
		"near_color": Color(str(wc[0])), "far_color": Color(str(wc[1])), "glint_color": Color(str(wc[2])),
		"cloud_sea": float(_theme.get("cloud_sea", 0.0)),
	})
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


# ---------------------------------------------------------------- dressing

func _rand(i: int) -> float:
	return Rng.random_at(_seed, i)


func _flat(col: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m


func _mesh(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _cyl(top_r: float, bottom_r: float, height: float, sides: int = 10) -> CylinderMesh:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bottom_r
	c.height = height
	c.radial_segments = sides
	return c


func _ring(inner: float, outer: float) -> TorusMesh:
	var t: TorusMesh = TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t


func _sphere(r: float) -> SphereMesh:
	var s: SphereMesh = SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


## Painted tufts and flowers hugging the rim, so the walking space stays clear.
func _build_plants() -> void:
	var plant: Array = _theme["plant"]
	var grass: Material = PainterlyScenery.foliage_material(0, Color(str(plant[0])), Color(str(plant[1])))
	var bloom: Material = PainterlyScenery.foliage_material(2, Color(str(plant[0])), Color(str(plant[1])), Color(str(plant[2])))
	var groups: Array = [[], []]
	var n: int = 0
	for e: Array in _edges:
		var mid: Vector3 = e[0]
		var along: Vector2 = e[1]
		var inward: Vector2 = e[2]
		var count: int = int(along.length() * 1.6)
		for k: int in count:
			n += 7
			var f: float = (float(k) + _rand(n)) / float(maxi(count, 1)) - 0.5
			var inset: float = 0.25 + _rand(n + 1) * 0.65
			var p: Vector3 = mid + Vector3(along.x * f + inward.x * inset, 0.0, along.y * f + inward.y * inset)
			var south: bool = inward.y < -0.5
			var sc: float = lerpf(0.55, 1.15, _rand(n + 2)) * (0.65 if south else 1.0)
			var basis: Basis = Basis(Vector3.UP, (_rand(n + 3) - 0.5) * 0.9).scaled(Vector3(sc, sc, sc))
			(groups[1 if _rand(n + 4) > 0.72 else 0] as Array).append(Transform3D(basis, p))
	for g: int in 2:
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(0.8, 0.7)
		quad.center_offset = Vector3(0.0, 0.35, 0.0)
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		var list: Array = groups[g]
		mm.instance_count = list.size()
		for i: int in list.size():
			mm.set_instance_transform(i, list[i] as Transform3D)
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "RimPlants%d" % g
		mmi.multimesh = mm
		mmi.material_override = grass if g == 0 else bloom
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _tree(base: Vector3, height: float, idx: int) -> void:
	var plant: Array = _theme["plant"]
	var bark: Material = _flat(Color("#5A3A2E"))
	_mesh(_cyl(0.18, 0.42, height, 8), base + Vector3(0.0, height * 0.5, 0.0), bark, self)
	var dark: Color = Color(str(plant[0]))
	var light: Color = Color(str(plant[1]))
	var mat_dark: Material = PainterlyScenery.foliage_material(1, dark, dark.lerp(light, 0.55), Color.WHITE, 0.1)
	var mat_light: Material = PainterlyScenery.foliage_material(1, dark.lerp(light, 0.35), light.lightened(0.12), Color.WHITE, 0.12)
	var top: Vector3 = base + Vector3(0.0, height, 0.0)
	add_child(PainterlyScenery.leaf_crown(top, Vector3(1.7, 1.1, 1.3), mat_dark, 20, _seed + idx * 31))
	add_child(PainterlyScenery.leaf_crown(top + Vector3(-0.5, 0.65, 0.3), Vector3(1.1, 0.7, 0.9), mat_light, 14, _seed + idx * 47))
	if str((_meta.get("sub", {}) as Dictionary).get("landmark", "")) == "mangrove":
		for a: int in 4:
			var ang: float = float(a) * TAU / 4.0 + 0.4
			_mesh(_cyl(0.05, 0.09, 1.9, 5), base + Vector3(cos(ang) * 0.55, 0.7, sin(ang) * 0.55), bark, self, Vector3(sin(ang) * 32.0, 0.0, -cos(ang) * 32.0))


func _build_trees() -> void:
	var idx: int = 0
	for e: Array in _edges:
		var mid: Vector3 = e[0]
		var along: Vector2 = e[1]
		var inward: Vector2 = e[2]
		if inward.y < 0.5 or along.x < 2.5:
			continue # only behind the north rim, never between the camera and the player
		var count: int = maxi(1, int(along.x / 6.0))
		for k: int in count:
			idx += 1
			var x: float = mid.x - along.x * 0.5 + along.x * (float(k) + 0.25 + 0.5 * _rand(idx * 3)) / float(count)
			if absf(x - 1.0) < 3.2 and mid.z < -4.0:
				continue # keep the landmark visible
			var base: Vector3 = Vector3(x, WATER_Y, mid.z - 1.3 - _rand(idx * 3 + 1))
			_tree(base, mid.y - WATER_Y + 2.6 + _rand(idx * 3 + 2), idx)


func _build_lanterns() -> void:
	var glow_col: Color = Color("#FFC76A")
	if _scenery == "neon_city" or _scenery == "void":
		glow_col = Color("#6CF6FF")
	elif _scenery == "forge":
		glow_col = Color("#FF7A2E")
	var iron: Material = ProceduralMaterials.forged_iron()
	var brass: Material = ProceduralMaterials.brushed_brass()
	var placed: int = 0
	for e: Array in _edges:
		var mid: Vector3 = e[0]
		var along: Vector2 = e[1]
		if placed >= 6 or (e[2] as Vector2).y < 0.5 or along.x < 3.0:
			continue
		for side: float in [-0.42, 0.42]:
			var base: Vector3 = mid + Vector3(along.x * side, 0.0, 0.35)
			_mesh(_cyl(0.07, 0.11, 1.7, 8), base + Vector3(0.0, 0.85, 0.0), iron, self)
			_mesh(_sphere(0.2), base + Vector3(0.0, 1.85, 0.0), _flat(glow_col, 2.4), self)
			_mesh(_ring(0.24, 0.3), base + Vector3(0.0, 1.85, 0.0), brass, self)
			var lamp: OmniLight3D = OmniLight3D.new()
			lamp.position = base + Vector3(0.0, 1.9, 0.4)
			lamp.light_color = glow_col
			lamp.light_energy = 0.9
			lamp.omni_range = 5.0
			add_child(lamp)
			placed += 1


# ---------------------------------------------------------------- landmarks (scenery behind the walkable area)

func _build_landmark(kind: String) -> void:
	var root: Node3D = Node3D.new()
	root.name = "Landmark_" + kind
	root.position = Vector3(1.0, WATER_Y, -8.4)
	add_child(root)
	var brass: Material = ProceduralMaterials.brushed_brass()
	var iron: Material = ProceduralMaterials.forged_iron()
	var stone: Material = _flat(Color(str((GROUND.get(_scenery, GROUND["forest"]) as Array)[1])))
	match kind:
		"waterwheel":
			_mesh(_cyl(2.4, 2.9, 1.6, 12), Vector3(0.0, 0.4, -0.6), stone, root)
			var wheel: Node3D = Node3D.new()
			wheel.position = Vector3(0.0, 3.2, 0.3)
			wheel.set_meta("spin", 0.35)
			root.add_child(wheel)
			_mesh(_ring(2.35, 2.7), Vector3.ZERO, brass, wheel, Vector3(90.0, 0.0, 0.0))
			_mesh(_ring(1.5, 1.66), Vector3.ZERO, iron, wheel, Vector3(90.0, 0.0, 0.0))
			for a: int in 8:
				var spoke: BoxMesh = BoxMesh.new()
				spoke.size = Vector3(0.16, 5.4, 0.16)
				_mesh(spoke, Vector3.ZERO, iron, wheel, Vector3(0.0, 0.0, float(a) * 22.5))
			_spinners.append(wheel)
		"clocktower":
			for tier: int in 3:
				var w: float = 3.4 - float(tier) * 0.7
				var box: BoxMesh = BoxMesh.new()
				box.size = Vector3(w, 2.2, w)
				_mesh(box, Vector3(0.0, 1.1 + float(tier) * 2.2, 0.0), _flat(Color("#6A4456")), root)
				_mesh(_cyl(w * 0.75, w * 0.75, 0.18, 4), Vector3(0.0, 2.25 + float(tier) * 2.2, 0.0), brass, root, Vector3(0.0, 45.0, 0.0))
			_mesh(_cyl(0.05, 1.5, 1.8, 8), Vector3(0.0, 7.6, 0.0), brass, root)
			_mesh(_cyl(0.85, 0.85, 0.1, 24), Vector3(0.0, 5.4, 1.06), _flat(Color("#FFE7B0"), 1.4), root, Vector3(90.0, 0.0, 0.0))
			var hand: BoxMesh = BoxMesh.new()
			hand.size = Vector3(0.08, 0.72, 0.04)
			_mesh(hand, Vector3(0.0, 5.72, 1.15), iron, root)
		"lighthouse":
			_mesh(_cyl(2.6, 3.4, 1.4, 9), Vector3(0.0, 0.5, 0.0), stone, root)
			for band: int in 5:
				var col: Color = Color("#E9E2D0") if band % 2 == 0 else Color("#B6473C")
				_mesh(_cyl(1.25 - float(band + 1) * 0.11, 1.25 - float(band) * 0.11, 1.1, 14), Vector3(0.0, 1.75 + float(band) * 1.1, 0.0), _flat(col), root)
			_mesh(_cyl(0.55, 0.55, 0.9, 10), Vector3(0.0, 7.45, 0.0), _flat(Color("#FFF0B0"), 2.6), root)
			_mesh(_cyl(0.05, 0.85, 0.8, 10), Vector3(0.0, 8.3, 0.0), brass, root)
		"windmill":
			_mesh(_cyl(0.8, 1.5, 6.4, 8), Vector3(0.0, 3.2, 0.0), stone, root)
			_mesh(_cyl(0.05, 1.05, 1.2, 8), Vector3(0.0, 7.0, 0.0), _flat(Color("#8A4A52")), root)
			var blades: Node3D = Node3D.new()
			blades.position = Vector3(0.0, 5.6, 1.25)
			blades.set_meta("spin", 0.5)
			root.add_child(blades)
			_mesh(_sphere(0.28), Vector3.ZERO, brass, blades)
			for a: int in 4:
				var arm: Node3D = Node3D.new()
				arm.rotation_degrees = Vector3(0.0, 0.0, float(a) * 90.0)
				blades.add_child(arm)
				var blade: BoxMesh = BoxMesh.new()
				blade.size = Vector3(0.55, 2.9, 0.08)
				_mesh(blade, Vector3(0.2, 1.65, 0.0), _flat(Color("#F2E6D2")), arm)
			_spinners.append(blades)
		"gears":
			var spots: Array = [[Vector3(-2.6, 3.0, 0.0), 2.0, 0.25], [Vector3(1.0, 4.4, -0.5), 1.5, -0.4], [Vector3(3.6, 2.6, 0.2), 1.2, 0.5]]
			for g: Array in spots:
				var gear: Node3D = Node3D.new()
				gear.position = g[0]
				gear.set_meta("spin", g[2])
				root.add_child(gear)
				var rad: float = g[1]
				_mesh(_ring(rad * 0.65, rad), Vector3.ZERO, brass, gear, Vector3(90.0, 0.0, 0.0))
				_mesh(_cyl(rad * 0.22, rad * 0.22, 0.4, 10), Vector3.ZERO, iron, gear, Vector3(90.0, 0.0, 0.0))
				for a: int in 10:
					var ang: float = float(a) * TAU / 10.0
					var tooth: BoxMesh = BoxMesh.new()
					tooth.size = Vector3(rad * 0.24, rad * 0.24, 0.3)
					_mesh(tooth, Vector3(cos(ang), sin(ang), 0.0) * (rad * 1.06), brass, gear, Vector3(0.0, 0.0, rad_to_deg(ang)))
					if a % 3 == 0:
						var spoke: BoxMesh = BoxMesh.new()
						spoke.size = Vector3(rad * 1.5, 0.14, 0.14)
						_mesh(spoke, Vector3.ZERO, iron, gear, Vector3(0.0, 0.0, rad_to_deg(ang)))
				_spinners.append(gear)
		"shards":
			var tints: Array[Color] = [Color("#9A6CFF"), Color("#5EF0E0"), Color("#FF7AD8")]
			for s: int in 11:
				var shard: Node3D = Node3D.new()
				var pos: Vector3 = Vector3(-10.0 + float(s) * 2.0 + _rand(s * 5), 3.0 + _rand(s * 5 + 1) * 3.6, -_rand(s * 5 + 2) * 4.0)
				shard.position = pos
				shard.set_meta("base_y", pos.y)
				root.add_child(shard)
				var size: float = 0.4 + _rand(s * 5 + 3) * 0.8
				var mat: Material = _flat(tints[s % 3], 0.9)
				_mesh(_cyl(0.0, size * 0.55, size * 1.5, 4), Vector3(0.0, size * 0.75, 0.0), mat, shard)
				_mesh(_cyl(size * 0.55, 0.0, size * 0.9, 4), Vector3(0.0, -size * 0.45, 0.0), mat, shard)
				_floaters.append(shard)
			_mesh(_ring(2.6, 2.85), Vector3(0.0, 4.6, -1.5), _flat(Color("#C9A8FF"), 1.6), root, Vector3(90.0, 0.0, 0.0))
		"roots":
			var bark: Material = _flat(Color("#4E3528"))
			for seg: int in 13:
				var ang: float = PI * float(seg) / 12.0
				var p: Vector3 = Vector3(-cos(ang) * 4.6, 0.8 + sin(ang) * 5.2, 0.0)
				_mesh(_cyl(0.42, 0.5, 1.75, 7), p, bark, root, Vector3(0.0, 0.0, -rad_to_deg(ang)))
			var plant: Array = _theme["plant"]
			var moss: Material = PainterlyScenery.foliage_material(3, Color(str(plant[0])), Color(str(plant[1])), Color.WHITE, 0.2)
			for v: int in 7:
				var quad: QuadMesh = QuadMesh.new()
				quad.size = Vector2(0.7, 2.2)
				var vx: float = -3.0 + float(v)
				_mesh(quad, Vector3(vx, 5.9 - absf(vx) * 0.55 - 1.1, 0.4), moss, root)
		"falls":
			var quad: QuadMesh = QuadMesh.new()
			quad.size = Vector2(18.0, 8.0)
			var mat: ShaderMaterial = PainterlyScenery._shader_mat("painted_layer.gdshader", {
				"kind": 7, "card_size": quad.size, "seed": float(_seed % 29),
				"lit_color": Color("#A7B27A"), "shade_color": Color("#35504A"), "accent_color": Color("#F2FFFF"),
				"haze": 0.05, "haze_color": Color(str(_theme["haze"])),
			})
			_mesh(quad, Vector3(0.0, 4.0, -0.5), mat, root)
		"stalls":
			var cloth: Array[Color] = [Color("#C8465A"), Color("#2F9C95"), Color("#D99A36")]
			for s: int in 3:
				var x: float = -6.0 + float(s) * 5.6
				var deck: BoxMesh = BoxMesh.new()
				deck.size = Vector3(4.2, 2.4, 2.4)
				_mesh(deck, Vector3(x, 1.0, 0.0), _flat(Color("#4A3040")), root)
				for post: float in [-1.8, 1.8]:
					_mesh(_cyl(0.08, 0.08, 2.2, 6), Vector3(x + post, 3.2, 0.9), iron, root)
				var awning: BoxMesh = BoxMesh.new()
				awning.size = Vector3(4.4, 0.12, 1.9)
				_mesh(awning, Vector3(x, 4.35, 0.5), _flat(cloth[s]), root, Vector3(16.0, 0.0, 0.0))
				for l: int in 4:
					_mesh(_sphere(0.17), Vector3(x - 1.5 + float(l), 3.85, 1.35), _flat(Color("#FFB45A"), 2.2), root)
		_:
			# "garden" and "mangrove": a brass pergola with hanging vines
			for post: float in [-3.4, 3.4]:
				_mesh(_cyl(0.16, 0.22, 5.4, 8), Vector3(post, 2.7, 0.0), brass, root)
			_mesh(_ring(3.2, 3.45), Vector3(0.0, 5.3, 0.0), brass, root, Vector3(90.0, 0.0, 0.0))
			var plant: Array = _theme["plant"]
			var vine: Material = PainterlyScenery.foliage_material(3, Color(str(plant[0])), Color(str(plant[1])), Color.WHITE, 0.2)
			for v: int in 7:
				var quad: QuadMesh = QuadMesh.new()
				quad.size = Vector2(0.7, 2.4)
				var vx: float = -2.7 + float(v) * 0.9
				_mesh(quad, Vector3(vx, 4.1 + sqrt(maxf(0.0, 10.9 - vx * vx)) * 0.4, 0.2), vine, root)


# ---------------------------------------------------------------- interactables

func _build_lore(pos: Vector3, lore_id: String, label: String) -> void:
	if lore_id.is_empty():
		return
	var stand: Node3D = Node3D.new()
	stand.name = "LoreStand"
	stand.position = pos
	add_child(stand)
	_mesh(_cyl(0.34, 0.5, 0.5, 8), Vector3(0.0, 0.25, 0.0), ProceduralMaterials.forged_iron(), stand)
	var slab: BoxMesh = BoxMesh.new()
	slab.size = Vector3(0.75, 0.95, 0.14)
	_mesh(slab, Vector3(0.0, 0.95, 0.0), ProceduralMaterials.brushed_brass(), stand, Vector3(-14.0, 0.0, 0.0))
	_mesh(_sphere(0.14), Vector3(0.0, 1.62, 0.0), _flat(Color("#6CF6FF"), 2.2), stand)
	add_interactable(pos, lore_id, label, "dialogue", lore_id, {}, "default", 1.85, stand)


func _build_resident(data: Dictionary) -> void:
	var cid: String = str(data.get("id", ""))
	var at: Array = data.get("pos", []) as Array
	if cid.is_empty() or at.size() != 3:
		return
	var pos: Vector3 = Vector3(float(at[0]), float(at[1]), float(at[2]))
	var npc: NpcBillboard = NpcBillboard.new()
	npc.name = "Resident"
	npc.character_id = cid
	npc.position = pos
	add_child(npc)
	var cdef: Dictionary = GameState.db.characters_by_id.get(cid, {})
	add_interactable(pos + Vector3(0.0, 0.0, 0.9), cid, str(cdef.get("name", cid)), "dialogue",
		str(data.get("dialogue", "")), {}, "default", 1.7, npc, pos + Vector3(0.0, 2.45, 0.0))


func _build_exit() -> void:
	var pos: Vector3 = get_meta("exit_pos", Vector3.ZERO)
	var portals: Array = _meta.get("portals", []) as Array
	if portals.is_empty():
		return
	var portal: Dictionary = portals[0] as Dictionary
	var gate: Node3D = PainterlyScenery.build_gate(_scenery)
	gate.position = pos
	gate.rotation_degrees.y = 55.0
	add_child(gate)
	add_interactable(pos, str(portal.get("id", "back")), str(portal.get("label", "Back")), "zone",
		str(portal.get("target_zone", "")), {}, str(portal.get("target_spawn", "default")), 1.85, gate)
