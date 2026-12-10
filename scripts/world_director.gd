class_name WorldDirector
extends Node3D

signal floating_text_requested(world_pos: Vector3, text: String, color: Color, big: bool)
signal milestone_reached(stage_idx: int, bonus_cash: int, next_dist: float)
signal limo_status_changed()
signal run_ended()

const CELL_PITCH: float = 36.0
const GRID_HALF: int = 2
const CITY_BOUND: float = 108.0

enum RunState {
	TITLE,
	PLAYING,
	UPGRADE_TREE,
}

var state: int = RunState.TITLE
var capture_override_mode: bool = false
var capture_input: Dictionary = {}

# Preloaded GLB PackedScenes
var sc_white_house: PackedScene = null
var sc_skyline: PackedScene = null
var sc_podium: PackedScene = null
var sc_limo: PackedScene = null

var sc_bldg_glass: PackedScene = null
var sc_bldg_neo: PackedScene = null
var sc_bldg_alley: PackedScene = null
var sc_bldg_park: PackedScene = null

var sc_trap_mine: PackedScene = null
var sc_trap_spikes: PackedScene = null
var sc_trap_laser: PackedScene = null
var sc_trap_barrels: PackedScene = null

var sc_coin: PackedScene = null
var sc_briefcase: PackedScene = null
var sc_shield: PackedScene = null
var sc_sniper: PackedScene = null
var sc_drone: PackedScene = null
var sc_gunship: PackedScene = null
var sc_mech: PackedScene = null
var sc_ufo: PackedScene = null
var sc_bullet: PackedScene = null
var sc_missile: PackedScene = null

# Shared materials
var mat_sniper_sight: StandardMaterial3D = null
var mat_sniper_lock: StandardMaterial3D = null
var mat_warn_ring: StandardMaterial3D = null
var mat_orbital_warn: Material = null
var mat_orbital_beam: Material = null
var mat_plasma_orb: StandardMaterial3D = null
var mat_podium_beacon: Material = null
var mat_compass_gold: StandardMaterial3D = null

var player: PlayerTrump = null
var vfx: VfxMgr = null
var cam_rig: Node3D = null
var cam_shake_piv: Node3D = null
var camera: Camera3D = null
var portrait_key_light: OmniLight3D = null
var sun_light: DirectionalLight3D = null

# Static city ground & landmarks
var ground_mesh: MeshInstance3D = null
var white_house_inst: Node3D = null
var compass_arrow: Node3D = null
var podium_beacon_mesh: MeshInstance3D = null

# Generated City Blocks, Colliders & Minimap Data
var city_nodes: Array[Node3D] = []
var city_aabbs: Array[AABB] = []
var minimap_blocks: Array[Dictionary] = []
var rooftop_perches: Array[Vector3] = []

# Active Podium Target
var podium_inst: Node3D = null
var podium_pos: Vector3 = Vector3(72.0, 0.0, -72.0)
var stage_start_pos: Vector3 = Vector3(-60.0, 0.0, 72.0)
var stage_total_span: float = 200.0
var stage_best_closeness: float = 0.0
var completed_stage_meters: float = 0.0
var next_podium_stage: int = 0

# Stretch Presidential Lincoln Limousine ("The Beast") with Underbody C4 Bomb!
var limo_node: Node3D = null
var limo_under_light: OmniLight3D = null
var limo_alive: bool = false
var limo_pos: Vector3 = Vector3.ZERO
var limo_vel: Vector3 = Vector3.ZERO
var limo_yaw: float = 0.0
var limo_hp: float = 240.0
var limo_max_hp: float = 240.0
var limo_bomb_armed: bool = false
var limo_grace_left: float = 2.5
var limo_bomb_timer: float = 14.5
var limo_bomb_max: float = 14.5
var limo_beep_accum: float = 0.0

# Dynamic City Entities
var traps: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var orbital_strikes: Array[Dictionary] = []

# Run economy & stats (compatible with HUD & Receipt!)
var current_dist: float = 0.0
var prev_dist: float = 0.0
var dist_cash_accum: float = 0.0
var run_dist_cash: int = 0
var run_mic_cash: int = 0
var run_pickup_cash: int = 0
var run_graze_cash: int = 0
var run_bounty_cash: int = 0
var mics_cleared: int = 0

var hype_combo: int = 0
var hype_timer: float = 0.0

var dynamic_wave_timer: float = 5.0
var orbital_timer: float = 4.5
var laser_sfx_accum: float = 0.0

var trauma: float = 0.0
var shake_clock: float = 0.0
var _hit_stop_id: int = 0
var title_orbit_angle: float = 0.0


func _ready() -> void:
	_load_glb_resources()
	_init_shared_materials()
	_setup_environment_and_lights()
	vfx = VfxMgr.new()
	vfx.name = "VfxMgr"
	add_child(vfx)
	_setup_camera_rig()
	_setup_city_ground_and_landmarks()
	_setup_player()
	prepare_showcase_scene()


func _load_glb_resources() -> void:
	sc_white_house = load("res://assets/models/white_house.glb") as PackedScene
	sc_skyline = load("res://assets/models/skyline_vista.glb") as PackedScene
	sc_podium = load("res://assets/models/rally_podium.glb") as PackedScene
	sc_limo = load("res://assets/models/limo_lincoln.glb") as PackedScene

	sc_bldg_glass = load("res://assets/models/bldg_glass_tower.glb") as PackedScene
	sc_bldg_neo = load("res://assets/models/bldg_neoclassical.glb") as PackedScene
	sc_bldg_alley = load("res://assets/models/bldg_alley_complex.glb") as PackedScene
	sc_bldg_park = load("res://assets/models/bldg_park_block.glb") as PackedScene

	sc_trap_mine = load("res://assets/models/trap_landmine.glb") as PackedScene
	sc_trap_spikes = load("res://assets/models/trap_spikes.glb") as PackedScene
	sc_trap_laser = load("res://assets/models/trap_laser_gate.glb") as PackedScene
	sc_trap_barrels = load("res://assets/models/trap_barrels.glb") as PackedScene

	sc_coin = load("res://assets/models/coin_dollar.glb") as PackedScene
	sc_briefcase = load("res://assets/models/cash_briefcase.glb") as PackedScene
	sc_shield = load("res://assets/models/shield_pickup.glb") as PackedScene
	sc_sniper = load("res://assets/models/enemy_sniper.glb") as PackedScene
	sc_drone = load("res://assets/models/enemy_drone.glb") as PackedScene
	sc_gunship = load("res://assets/models/enemy_gunship.glb") as PackedScene
	sc_mech = load("res://assets/models/enemy_mech.glb") as PackedScene
	sc_ufo = load("res://assets/models/enemy_ufo.glb") as PackedScene
	sc_bullet = load("res://assets/models/proj_bullet.glb") as PackedScene
	sc_missile = load("res://assets/models/proj_missile.glb") as PackedScene


func _make_unshaded_mat(col: Color, additive: bool = true) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	return m


func _init_shared_materials() -> void:
	mat_sniper_sight = _make_unshaded_mat(Color(1.0, 0.12, 0.10, 0.58), true)
	mat_sniper_lock = _make_unshaded_mat(Color(1.0, 0.92, 0.42, 0.98), true)
	mat_warn_ring = _make_unshaded_mat(Color(1.0, 0.20, 0.08, 0.85), true)
	mat_orbital_warn = MaterialEnhancer.make_energy_beam_mat(Color(0.85, 0.65, 1.0, 0.7), Color(0.45, 0.15, 0.95, 0.38), 8.0)
	mat_orbital_beam = MaterialEnhancer.make_energy_beam_mat(Color(1.0, 0.98, 0.95, 1.0), Color(0.18, 0.85, 1.0, 0.92), 24.0)
	mat_podium_beacon = MaterialEnhancer.make_energy_beam_mat(Color(1.0, 0.96, 0.72, 0.85), Color(1.0, 0.78, 0.12, 0.42), 6.0)
	mat_plasma_orb = _make_unshaded_mat(Color(0.25, 0.95, 0.88, 0.95), true)
	mat_compass_gold = _make_unshaded_mat(Color(1.0, 0.85, 0.18, 0.92), false)


func _setup_environment_and_lights() -> void:
	var world_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.11, 0.32, 0.72)
	sky_mat.sky_horizon_color = Color(0.85, 0.78, 0.70)
	sky_mat.ground_horizon_color = Color(0.48, 0.50, 0.54)
	sky_mat.ground_bottom_color = Color(0.15, 0.18, 0.22)
	sky_mat.sun_angle_max = 24.0
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.48
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.00
	env.ssao_enabled = true
	env.ssao_radius = 1.35
	env.ssao_intensity = 1.85
	env.glow_enabled = true
	env.glow_intensity = 0.52
	env.glow_bloom = 0.07
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color(0.84, 0.82, 0.78)
	env.fog_density = 0.0009
	env.fog_sky_affect = 0.20
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.light_color = Color(1.0, 0.93, 0.80)
	sun_light.light_energy = 1.78
	sun_light.rotation_degrees = Vector3(-48.0, 34.0, 0.0)
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.045
	sun_light.shadow_normal_bias = 1.6
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_blend_splits = true
	sun_light.directional_shadow_max_distance = 165.0
	add_child(sun_light)


func _setup_camera_rig() -> void:
	cam_rig = Node3D.new()
	cam_rig.name = "CameraRig"
	add_child(cam_rig)

	cam_shake_piv = Node3D.new()
	cam_shake_piv.name = "CameraShakePivot"
	cam_rig.add_child(cam_shake_piv)

	camera = Camera3D.new()
	camera.near = 0.30
	camera.far = 520.0
	camera.fov = 52.0
	camera.current = true
	cam_shake_piv.add_child(camera)

	portrait_key_light = OmniLight3D.new()
	portrait_key_light.light_color = Color(1.0, 0.96, 0.90)
	portrait_key_light.light_energy = 1.35
	portrait_key_light.omni_range = 8.5
	portrait_key_light.position = Vector3(0.8, 0.55, -0.4)
	cam_rig.add_child(portrait_key_light)


func _setup_city_ground_and_landmarks() -> void:
	# 1. Single Zero-Z-Fighting Shader-Driven City Road & Crosswalk Plane (480m x 480m)
	ground_mesh = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(480.0, 480.0)
	pm.subdivide_width = 32
	pm.subdivide_depth = 32
	ground_mesh.mesh = pm
	ground_mesh.material_override = MaterialEnhancer.get_city_grid_mat()
	add_child(ground_mesh)

	# 2. White House Compound at South-West Departure Gate (-72, 0, +104)
	if sc_white_house != null:
		white_house_inst = sc_white_house.instantiate() as Node3D
		white_house_inst.position = Vector3(-72.0, 0.0, 106.0)
		add_child(white_house_inst)
		MaterialEnhancer.enhance_hierarchy(white_house_inst)
		if vfx != null:
			vfx.setup_fountain_spray(Vector3(-72.0, 2.42, 95.8))

	# Distant Capital Skyline Vista North of the City
	if sc_skyline != null:
		var sky_v: Node3D = sc_skyline.instantiate() as Node3D
		sky_v.position = Vector3(0.0, 0.0, -195.0)
		add_child(sky_v)

	# 3. Towering Golden Sky Beacon over Target Microphone Plaza
	podium_beacon_mesh = MeshInstance3D.new()
	var bcyl: CylinderMesh = CylinderMesh.new()
	bcyl.top_radius = 1.2
	bcyl.bottom_radius = 1.8
	bcyl.height = 55.0
	bcyl.radial_segments = 20
	podium_beacon_mesh.mesh = bcyl
	podium_beacon_mesh.material_override = mat_podium_beacon
	podium_beacon_mesh.visible = false
	add_child(podium_beacon_mesh)

	# 4. 3D Golden Direction Compass Arrow floating around Player/Limo pointing to Microphone!
	compass_arrow = Node3D.new()
	var arrow_mi: MeshInstance3D = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(0.85, 0.95, 0.22)
	arrow_mi.mesh = prism
	arrow_mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	arrow_mi.position = Vector3(0.0, 0.35, -2.55)
	arrow_mi.material_override = mat_compass_gold
	compass_arrow.add_child(arrow_mi)
	compass_arrow.visible = false
	add_child(compass_arrow)


func _setup_player() -> void:
	player = PlayerTrump.new()
	player.name = "PlayerTrump"
	add_child(player)
	player.triggered_shockwave.connect(_on_player_shockwave)
	player.requested_limo_toggle.connect(_on_player_toggle_limo)
	player.player_died.connect(_on_player_died)
	player.shield_broken.connect(_on_player_shield_broken)


func prepare_showcase_scene() -> void:
	_clear_dynamic_entities()
	_generate_city_district(0)
	var wh_start: Vector3 = Vector3(-72.0, 0.0, 82.0)
	player.reset_for_new_run(wh_start)
	_spawn_lincoln_limo(Vector3(-64.5, 0.0, 80.5), -PI * 0.5, false)
	podium_beacon_mesh.visible = false
	compass_arrow.visible = false


func start_new_run() -> void:
	_clear_dynamic_entities()
	Engine.time_scale = 1.0
	state = RunState.PLAYING

	current_dist = 0.0
	prev_dist = 0.0
	completed_stage_meters = 0.0
	dist_cash_accum = 0.0
	run_dist_cash = 0
	run_mic_cash = 0
	run_pickup_cash = 0
	run_graze_cash = 0
	run_bounty_cash = 0
	mics_cleared = 0
	hype_combo = 0
	hype_timer = 0.0
	next_podium_stage = 0
	dynamic_wave_timer = 4.0
	orbital_timer = 4.5

	_generate_city_district(0)
	_place_stage_podium(0)

	# Spawn Stretch Armored Lincoln Limo at White House Departure Avenue with ticking bomb underneath!
	var limo_start: Vector3 = Vector3(-54.0, 0.0, 72.0)
	player.reset_for_new_run(limo_start)
	_spawn_lincoln_limo(limo_start, -PI * 0.5, true)

	_populate_city_stage_contents(0)


func _clear_dynamic_entities() -> void:
	for cn: Node3D in city_nodes:
		if is_instance_valid(cn):
			cn.queue_free()
	city_nodes.clear()
	city_aabbs.clear()
	minimap_blocks.clear()
	rooftop_perches.clear()

	if is_instance_valid(podium_inst):
		podium_inst.queue_free()
	podium_inst = null

	if is_instance_valid(limo_node):
		limo_node.queue_free()
	limo_node = null
	limo_alive = false

	for tr: Dictionary in traps:
		var n: Node3D = tr["node"] as Node3D
		if is_instance_valid(n):
			n.queue_free()
		if tr.has("warn_mesh"):
			var wm: Node3D = tr["warn_mesh"] as Node3D
			if is_instance_valid(wm):
				wm.queue_free()
	traps.clear()

	for pk: Dictionary in pickups:
		var n: Node3D = pk["node"] as Node3D
		if is_instance_valid(n):
			n.queue_free()
	pickups.clear()

	for e: Dictionary in enemies:
		var n: Node3D = e["node"] as Node3D
		if is_instance_valid(n):
			n.queue_free()
		if e.has("sight_mesh"):
			var sm: Node3D = e["sight_mesh"] as Node3D
			if is_instance_valid(sm):
				sm.queue_free()
	enemies.clear()

	for pr: Dictionary in projectiles:
		var n: Node3D = pr["node"] as Node3D
		if is_instance_valid(n):
			n.queue_free()
		if pr.has("warn_mesh"):
			var wm: Node3D = pr["warn_mesh"] as Node3D
			if is_instance_valid(wm):
				wm.queue_free()
	projectiles.clear()

	for ob: Dictionary in orbital_strikes:
		var n: Node3D = ob["node"] as Node3D
		if is_instance_valid(n):
			n.queue_free()
	orbital_strikes.clear()


func _get_podium_grid_cell(stage_idx: int) -> Vector2i:
	var cycle: Array[Vector2i] = [
		Vector2i(2, -2),   # Stage 1: North-East Grand Plaza
		Vector2i(-2, -2),  # Stage 2: North-West Financial District
		Vector2i(2, 2),    # Stage 3: South-East Harbor District
		Vector2i(0, 0),    # Stage 4: Central Metropolis Park
	]
	return cycle[stage_idx % cycle.size()]


func _generate_city_district(_seed_stage: int) -> void:
	# Reserved landmark cells: (-2, 2) White House Start, plus the 4 Podium Plaza cells kept as open parks/plazas!
	var open_plaza_cells: Array[Vector2i] = [
		Vector2i(-2, 2),
		Vector2i(2, -2),
		Vector2i(-2, -2),
		Vector2i(2, 2),
	]

	for gx in range(-GRID_HALF, GRID_HALF + 1):
		for gz in range(-GRID_HALF, GRID_HALF + 1):
			var cell: Vector2i = Vector2i(gx, gz)
			var cx: float = float(gx) * CELL_PITCH
			var cz: float = float(gz) * CELL_PITCH

			if cell == Vector2i(-2, 2):
				# White House Departure Courtyard — keep completely open!
				minimap_blocks.append({"pos": Vector2(cx, cz), "size": Vector2(20, 20), "kind": "plaza"})
				continue

			if open_plaza_cells.has(cell):
				minimap_blocks.append({"pos": Vector2(cx, cz), "size": Vector2(20, 20), "kind": "plaza"})
				continue

			# Randomly choose block archetype: Glass Skyscraper, Neoclassical Mid-rise, Shortcut Alley Complex, or Pocket Park!
			var roll: float = randf()
			if cell == Vector2i(0, 0) or roll < 0.18:
				if sc_bldg_park != null:
					var pk_n: Node3D = sc_bldg_park.instantiate() as Node3D
					pk_n.position = Vector3(cx, 0.0, cz)
					add_child(pk_n)
					MaterialEnhancer.enhance_hierarchy(pk_n)
					city_nodes.append(pk_n)
					minimap_blocks.append({"pos": Vector2(cx, cz), "size": Vector2(21, 21), "kind": "park"})
			elif roll < 0.48:
				# Twin Buildings with Walkable 5.6m Secret Shortcut Alley!
				if sc_bldg_alley != null:
					var al_n: Node3D = sc_bldg_alley.instantiate() as Node3D
					var rot_ew: bool = randf() < 0.5
					al_n.position = Vector3(cx, 0.0, cz)
					if rot_ew:
						al_n.rotation.y = PI * 0.5
					add_child(al_n)
					MaterialEnhancer.enhance_hierarchy(al_n)
					city_nodes.append(al_n)
					if not rot_ew:
						# Alley runs N-S along Z; Twin towers at cx - 6.6 and cx + 6.6
						city_aabbs.append(AABB(Vector3(cx - 10.1, 0.0, cz - 9.0), Vector3(7.0, 14.3, 18.0)))
						city_aabbs.append(AABB(Vector3(cx + 3.1, 0.0, cz - 9.0), Vector3(7.0, 13.1, 18.0)))
						rooftop_perches.append(Vector3(cx - 6.6, 14.35, cz + 7.5))
						rooftop_perches.append(Vector3(cx + 6.6, 13.15, cz - 7.5))
					else:
						# Alley runs E-W along X; Twin towers at cz - 6.6 and cz + 6.6
						city_aabbs.append(AABB(Vector3(cx - 9.0, 0.0, cz - 10.1), Vector3(18.0, 14.3, 7.0)))
						city_aabbs.append(AABB(Vector3(cx - 9.0, 0.0, cz + 3.1), Vector3(18.0, 13.1, 7.0)))
						rooftop_perches.append(Vector3(cx + 7.5, 14.35, cz - 6.6))
						rooftop_perches.append(Vector3(cx - 7.5, 13.15, cz + 6.6))
					minimap_blocks.append({"pos": Vector2(cx, cz), "size": Vector2(20, 20), "kind": "alley", "ew": rot_ew})
			elif roll < 0.76:
				# Neoclassical Mid-Rise Building (11.7m tall)
				if sc_bldg_neo != null:
					var neo_n: Node3D = sc_bldg_neo.instantiate() as Node3D
					neo_n.position = Vector3(cx, 0.0, cz)
					add_child(neo_n)
					MaterialEnhancer.enhance_hierarchy(neo_n)
					city_nodes.append(neo_n)
					city_aabbs.append(AABB(Vector3(cx - 9.0, 0.0, cz - 9.0), Vector3(18.0, 11.7, 18.0)))
					rooftop_perches.append(Vector3(cx + 7.4, 11.75, cz + 7.4))
					rooftop_perches.append(Vector3(cx - 7.4, 11.75, cz - 7.4))
					minimap_blocks.append({"pos": Vector2(cx, cz), "size": Vector2(18, 18), "kind": "bldg"})
			else:
				# Sapphire Glass High-Rise Skyscraper (19.7m tall!)
				if sc_bldg_glass != null:
					var gl_n: Node3D = sc_bldg_glass.instantiate() as Node3D
					gl_n.position = Vector3(cx, 0.0, cz)
					add_child(gl_n)
					MaterialEnhancer.enhance_hierarchy(gl_n)
					city_nodes.append(gl_n)
					city_aabbs.append(AABB(Vector3(cx - 8.7, 0.0, cz - 8.7), Vector3(17.4, 19.7, 17.4)))
					rooftop_perches.append(Vector3(cx + 6.8, 19.75, cz + 6.8))
					rooftop_perches.append(Vector3(cx - 6.8, 19.75, cz - 6.8))
					minimap_blocks.append({"pos": Vector2(cx, cz), "size": Vector2(18, 18), "kind": "tower"})


func _place_stage_podium(stage_idx: int) -> void:
	if is_instance_valid(podium_inst):
		podium_inst.queue_free()
	var pcell: Vector2i = _get_podium_grid_cell(stage_idx)
	podium_pos = Vector3(float(pcell.x) * CELL_PITCH, 0.0, float(pcell.y) * CELL_PITCH)
	if sc_podium != null:
		podium_inst = sc_podium.instantiate() as Node3D
		podium_inst.position = podium_pos
		add_child(podium_inst)
	podium_beacon_mesh.position = podium_pos + Vector3(0.0, 27.5, 0.0)
	podium_beacon_mesh.visible = true
	compass_arrow.visible = true

	stage_start_pos = get_focus_world_pos()
	stage_total_span = maxf(80.0, Vector2(stage_start_pos.x - podium_pos.x, stage_start_pos.z - podium_pos.z).length())
	stage_best_closeness = 0.0


func _spawn_lincoln_limo(pos: Vector3, yaw: float, seat_player_inside: bool) -> void:
	if is_instance_valid(limo_node):
		limo_node.queue_free()
	if sc_limo == null:
		return
	limo_node = sc_limo.instantiate() as Node3D
	limo_node.position = pos
	limo_node.rotation.y = yaw
	add_child(limo_node)

	limo_under_light = OmniLight3D.new()
	limo_under_light.light_color = Color(1.0, 0.08, 0.05)
	limo_under_light.light_energy = 3.2
	limo_under_light.omni_range = 5.5
	limo_under_light.position = Vector3(0.0, 0.35, 0.0)
	limo_node.add_child(limo_under_light)

	limo_alive = true
	limo_pos = pos
	limo_vel = Vector3.ZERO
	limo_yaw = yaw
	limo_max_hp = 240.0 + float(GameData.get_talent_lv("def_suit")) * 40.0
	limo_hp = limo_max_hp
	limo_bomb_max = 14.5
	limo_bomb_timer = limo_bomb_max
	limo_grace_left = 2.5
	limo_bomb_armed = false
	limo_beep_accum = 0.0

	player.set_in_limo_state(seat_player_inside)
	if seat_player_inside:
		player.position = pos
	limo_status_changed.emit()


func _on_player_toggle_limo() -> void:
	if state != RunState.PLAYING or player.is_dead:
		return
	if player.in_limo:
		# Action Bailout or Immediate Step-Out ("选择不上车 / 飞身跳车")!
		var side_dir: Vector3 = Vector3(cos(limo_yaw), 0.0, -sin(limo_yaw))
		var exit_pos: Vector3 = _resolve_horizontal_aabb(limo_pos + side_dir * 2.45, 0.55, 0.1)
		player.position = Vector3(exit_pos.x, 0.0, exit_pos.z)
		var limo_spd: float = limo_vel.length()
		if limo_spd > 4.0:
			limo_bomb_armed = true
			player.trigger_bailout_impulse(side_dir * 9.5 + Vector3(0.0, 6.2, 0.0))
			floating_text_requested.emit(player.global_position + Vector3(0.0, 1.8, 0.0), "🕶️ 潇洒飞身弃车！专车继续冲向敌群！", Color(1.0, 0.90, 0.30), true)
		else:
			player.set_in_limo_state(false)
			AudioMgr.play_sfx("ui_click", -4.0, 0.05)
			floating_text_requested.emit(player.global_position + Vector3(0.0, 1.8, 0.0), "🚶 已放弃炸弹专车，自由选择街区小巷路线！", Color(0.45, 0.95, 1.0), true)
		limo_status_changed.emit()
	elif limo_alive and player.global_position.distance_to(limo_pos) < 4.8 and player.global_position.y < 2.2:
		player.set_in_limo_state(true)
		player.position = limo_pos
		AudioMgr.play_sfx("ui_click", -3.0, 0.04)
		limo_status_changed.emit()


func _populate_city_stage_contents(stage_idx: int) -> void:
	var endless_mult: float = pow(1.45, float(stage_idx))

	# 1. Spawn Randomized Street Traps across avenues & intersections!
	var road_coords: Array[float] = [-90.0, -54.0, -18.0, 18.0, 54.0, 90.0]
	var trap_count: int = 26 + stage_idx * 5
	for _t in range(trap_count):
		var on_ns: bool = randf() < 0.5
		var tx: float = road_coords[randi() % road_coords.size()] if on_ns else randf_range(-95.0, 95.0)
		var tz: float = randf_range(-95.0, 95.0) if on_ns else road_coords[randi() % road_coords.size()]
		var tpos: Vector3 = Vector3(tx + randf_range(-2.2, 2.2), 0.0, tz + randf_range(-2.2, 2.2))

		# Keep immediate White House spawn & Podium center clear
		if tpos.distance_to(stage_start_pos) < 20.0 or tpos.distance_to(podium_pos) < 13.0:
			continue
		if _is_point_inside_building(tpos, 1.2):
			continue

		var r_kind: float = randf()
		var tkind: String = "mine"
		if r_kind < 0.36:
			tkind = "mine"
		elif r_kind < 0.64:
			tkind = "spikes"
		elif r_kind < 0.82:
			tkind = "laser_gate"
		else:
			tkind = "barrels"
		_spawn_street_trap(tkind, tpos, 0.0 if on_ns else PI * 0.5)

	# 2. Spawn Randomized High-Rise Rooftop Snipers perched on Skyscrapers & Buildings!
	var shuffled_perches: Array[Vector3] = rooftop_perches.duplicate()
	shuffled_perches.shuffle()
	var sniper_cnt: int = mini(shuffled_perches.size(), 10 + stage_idx * 3)
	for s_i in range(sniper_cnt):
		var perch: Vector3 = shuffled_perches[s_i]
		if perch.distance_to(stage_start_pos) < 26.0:
			continue
		_create_enemy("sniper", perch, 55.0 * endless_mult)

	# 3. Spawn Street Coins, Alley Shortcut Coin Trails, Rooftop Sky Briefcases & Shield Cores!
	for _c in range(38):
		var on_ns_c: bool = randf() < 0.5
		var cx: float = road_coords[randi() % road_coords.size()] if on_ns_c else randf_range(-92.0, 92.0)
		var cz: float = randf_range(-92.0, 92.0) if on_ns_c else road_coords[randi() % road_coords.size()]
		var cpos: Vector3 = Vector3(cx, 0.05, cz)
		if _is_point_inside_building(cpos, 0.8):
			continue
		for k in range(3):
			var step_v: Vector3 = Vector3(0.0, 0.0, float(k) * 2.6) if on_ns_c else Vector3(float(k) * 2.6, 0.0, 0.0)
			_add_pickup("coin", cpos + step_v)
		if randf() < 0.25:
			_add_pickup("briefcase", cpos + Vector3(randf_range(-2.0, 2.0), 0.25, randf_range(-2.0, 2.0)))
		elif randf() < 0.12:
			_add_pickup("shield", cpos + Vector3(0.0, 0.35, 0.0))

	# Skyscraper Rooftop & High-Air Super-Coins (rewarding Multi-Jump & Superman 3D Flight!)
	for p_idx in range(mini(12, rooftop_perches.size())):
		var rp: Vector3 = rooftop_perches[p_idx]
		_add_pickup("briefcase", rp + Vector3(-2.5, 0.35, -2.5))
		for sky_k in range(4):
			_add_pickup("sky_coin", rp + Vector3(float(sky_k - 1.5) * 2.5, 3.2, 0.0))

	# 4. Spawn Patrol Drones, Gunships, Street Titan Mechs & Alien UFOs based on Stage & Distance!
	var drone_cnt: int = 5 + stage_idx * 2
	for _d in range(drone_cnt):
		var dp: Vector3 = Vector3(randf_range(-85.0, 85.0), randf_range(2.2, 6.5), randf_range(-85.0, 85.0))
		if dp.distance_to(stage_start_pos) > 28.0:
			_create_enemy("drone", dp, 70.0 * endless_mult)

	if stage_idx >= 1 or GameData.get_awakening_stage() >= 2:
		for _g in range(2 + stage_idx):
			_create_enemy("gunship", Vector3(randf_range(-80.0, 80.0), randf_range(14.0, 21.0), randf_range(-80.0, 80.0)), 210.0 * endless_mult)

	if stage_idx >= 1 or GameData.get_awakening_stage() >= 3:
		for _m in range(2 + stage_idx * 2):
			var mx: float = road_coords[randi() % road_coords.size()]
			var mz: float = road_coords[randi() % road_coords.size()]
			var mp: Vector3 = Vector3(mx, 0.0, mz)
			if mp.distance_to(stage_start_pos) > 36.0:
				_create_enemy("mech", mp, 380.0 * endless_mult)

	if stage_idx >= 2 or GameData.get_awakening_stage() >= 4:
		for _u in range(2 + stage_idx * 2):
			_create_enemy("ufo", Vector3(randf_range(-88.0, 88.0), randf_range(18.0, 26.0), randf_range(-88.0, 88.0)), 520.0 * endless_mult)


func _spawn_street_trap(kind: String, pos: Vector3, yaw: float) -> void:
	var sc: PackedScene = sc_trap_mine
	if kind == "spikes":
		sc = sc_trap_spikes
	elif kind == "laser_gate":
		sc = sc_trap_laser
	elif kind == "barrels":
		sc = sc_trap_barrels
	if sc == null:
		return
	var n: Node3D = sc.instantiate() as Node3D
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	traps.append({
		"kind": kind,
		"node": n,
		"armed": false,
		"timer": 0.52,
		"hp": 60.0,
	})


func get_focus_world_pos() -> Vector3:
	if player != null and player.in_limo and limo_alive:
		return limo_pos
	if player != null:
		return player.global_position
	return Vector3.ZERO


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func trigger_hit_stop(duration: float = 0.055, slow_scale: float = 0.08) -> void:
	if capture_override_mode:
		return
	_hit_stop_id += 1
	var my_id: int = _hit_stop_id
	Engine.time_scale = slow_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0


func _process(dt: float) -> void:
	var real_dt: float = dt / maxf(Engine.time_scale, 0.0001)
	_update_camera_shake(real_dt)

	if state == RunState.TITLE or state == RunState.UPGRADE_TREE:
		if portrait_key_light != null:
			portrait_key_light.visible = true
		title_orbit_angle += real_dt * 0.48
		player.refresh_visual_gear()
		var base_wh: Vector3 = Vector3(-72.0, 0.0, 82.0)
		var hover_y: float = (0.65 + sin(title_orbit_angle * 3.0) * 0.14) if GameData.can_fly_3d() else 0.0
		player.position = player.position.lerp(base_wh + Vector3(0.0, hover_y, 0.0), 1.0 - exp(-8.0 * real_dt))
		if state == RunState.TITLE:
			var cam_x: float = sin(title_orbit_angle) * 2.2 + 0.9
			var cam_z: float = -3.8 + cos(title_orbit_angle) * 0.45
			var target_cam_pos: Vector3 = player.position + Vector3(cam_x, 1.58, cam_z)
			cam_rig.look_at_from_position(target_cam_pos, player.position + Vector3(-0.45, 1.28, 3.0), Vector3.UP)
			camera.fov = lerpf(camera.fov, 52.0, 1.0 - exp(-6.0 * real_dt))
		else:
			var tree_cam_pos: Vector3 = player.position + Vector3(sin(title_orbit_angle) * 0.45, 1.32, -3.65)
			cam_rig.look_at_from_position(tree_cam_pos, player.position + Vector3(-1.28, 1.02, 0.0), Vector3.UP)
			camera.fov = lerpf(camera.fov, 48.0, 1.0 - exp(-10.0 * real_dt))
		return

	# PLAYING state in Open 3D City District!
	if portrait_key_light != null:
		portrait_key_light.visible = false

	var ext_in: Dictionary = capture_input if capture_override_mode else {}
	var floor_h: float = _get_supporting_roof_height(player.position.x, player.position.z, player.position.y)
	player.step_player(dt, floor_h, true, ext_in)
	if not player.in_limo:
		var resolved_p: Vector3 = _resolve_horizontal_aabb(player.position, 0.52, player.position.y)
		player.position.x = clampf(resolved_p.x, -CITY_BOUND, CITY_BOUND)
		player.position.z = clampf(resolved_p.z, -CITY_BOUND, CITY_BOUND)

	_step_lincoln_limo(dt, ext_in)
	_update_distance_and_mic_progress(dt)
	_update_compass_arrow()

	_step_heat_vision(dt)
	_step_traps(dt)
	_step_pickups(dt)
	_step_enemies(dt)
	_step_projectiles(dt)
	_step_orbital_strikes(dt)
	_step_dynamic_reinforcements(dt)
	_update_city_camera(real_dt)


func _step_lincoln_limo(dt: float, ext_in: Dictionary) -> void:
	if not limo_alive or not is_instance_valid(limo_node):
		return

	var in_x: float = 0.0
	var in_z: float = 0.0
	if player.in_limo:
		if ext_in.is_empty():
			in_x = Input.get_axis("move_left", "move_right")
			in_z = Input.get_axis("move_forward", "move_back")
		else:
			in_x = float(ext_in.get("in_x", 0.0))
			in_z = float(ext_in.get("in_z", 0.0))

		var wish: Vector2 = Vector2(in_x, in_z)
		if wish.length_squared() > 0.04:
			limo_bomb_armed = true
			if wish.length_squared() > 1.0:
				wish = wish.normalized()
			var limo_top_spd: float = 24.5 * (1.0 + float(GameData.get_talent_lv("mob_shoes")) * 0.06)
			limo_vel.x = lerpf(limo_vel.x, wish.x * limo_top_spd, 1.0 - exp(-6.5 * dt))
			limo_vel.z = lerpf(limo_vel.z, wish.y * limo_top_spd, 1.0 - exp(-6.5 * dt))
			var target_yaw: float = atan2(-limo_vel.x, -limo_vel.z)
			limo_yaw = lerp_angle(limo_yaw, target_yaw, 1.0 - exp(-8.5 * dt))
		else:
			limo_vel *= exp(-5.0 * dt)
			if limo_grace_left > 0.0:
				limo_grace_left -= dt
				if limo_grace_left <= 0.0:
					limo_bomb_armed = true
	else:
		# Driverless inertia after bailout!
		limo_vel *= exp(-1.6 * dt)

	var next_lp: Vector3 = limo_pos + limo_vel * dt
	var res_lp: Vector3 = _resolve_horizontal_aabb(next_lp, 1.65, 0.2)
	# If driverless fast limo slams into a skyscraper wall, detonate immediately!
	if not player.in_limo and limo_bomb_armed and limo_vel.length() > 9.0 and res_lp.distance_to(next_lp) > 0.08:
		_detonate_lincoln_limo()
		return

	limo_pos = Vector3(clampf(res_lp.x, -CITY_BOUND, CITY_BOUND), 0.0, clampf(res_lp.z, -CITY_BOUND, CITY_BOUND))
	limo_node.position = limo_pos
	limo_node.rotation.y = limo_yaw
	if player.in_limo:
		player.position = limo_pos

	# Spin all 4 chrome wheels based on speed
	var spd_w: float = Vector2(limo_vel.x, limo_vel.z).length()
	for wname: String in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var wn: Node3D = limo_node.find_child(wname, true, false) as Node3D
		if wn != null:
			wn.rotation.x -= spd_w * 2.2 * dt

	# Ticking C4 Underbody Bomb Countdown!
	if limo_bomb_armed:
		limo_bomb_timer -= dt
		var urgency: float = clampf(1.0 - limo_bomb_timer / limo_bomb_max, 0.0, 1.0)
		var beep_interval: float = lerpf(0.85, 0.14, urgency * urgency)
		limo_beep_accum += dt
		if limo_beep_accum >= beep_interval:
			limo_beep_accum = 0.0
			if limo_under_light != null:
				limo_under_light.visible = not limo_under_light.visible
			if player.in_limo or limo_pos.distance_to(player.global_position) < 28.0:
				AudioMgr.play_sfx("ui_click", -8.0 + urgency * 4.5, 0.02, 80)

		if limo_bomb_timer <= 0.0 or limo_hp <= 0.0:
			_detonate_lincoln_limo()


func _detonate_lincoln_limo() -> void:
	if not limo_alive:
		return
	limo_alive = false
	var blast_pos: Vector3 = limo_pos + Vector3(0.0, 1.0, 0.0)
	var was_inside: bool = player.in_limo
	if was_inside:
		player.set_in_limo_state(false)
		player.position = limo_pos + Vector3(0.0, 0.5, 0.0)

	if is_instance_valid(limo_node):
		limo_node.queue_free()
	limo_node = null

	if vfx != null:
		vfx.spawn_explosion(blast_pos, 2.5, Color(1.0, 0.45, 0.08))
		vfx.spawn_shockwave_ring(blast_pos, 15.0, Color(1.0, 0.55, 0.12), 0.48)
	AudioMgr.play_sfx("explosion", -1.0, 0.05)
	add_trauma(0.90)
	trigger_hit_stop(0.09, 0.05)

	# Obliterate nearby enemies & traps in 15m blast radius!
	for i in range(enemies.size() - 1, -1, -1):
		var en: Node3D = enemies[i]["node"] as Node3D
		if is_instance_valid(en) and en.global_position.distance_to(blast_pos) < 15.5:
			_damage_enemy(i, 520.0)

	for t_i in range(traps.size() - 1, -1, -1):
		var tn: Node3D = traps[t_i]["node"] as Node3D
		if is_instance_valid(tn) and tn.global_position.distance_to(blast_pos) < 14.0:
			tn.queue_free()
			traps.remove_at(t_i)

	if was_inside:
		var outcome: String = player.receive_attack(135.0, false)
		if outcome != "died":
			player.vel = Vector3(0.0, 13.0, 0.0)
			floating_text_requested.emit(blast_pos + Vector3(0.0, 2.5, 0.0), "🦸 钢铁之躯硬抗专车炸弹破火而出！", Color(1.0, 0.86, 0.22), true)
	elif player.global_position.distance_to(blast_pos) < 5.5:
		player.receive_attack(45.0, false)

	limo_status_changed.emit()


func _update_distance_and_mic_progress(dt: float) -> void:
	var focus: Vector3 = get_focus_world_pos()
	var d_to_mic: float = Vector2(focus.x - podium_pos.x, focus.z - podium_pos.z).length()
	var closeness: float = maxf(0.0, stage_total_span - d_to_mic)
	if closeness > stage_best_closeness:
		stage_best_closeness = closeness

	current_dist = completed_stage_meters + stage_best_closeness
	if current_dist > prev_dist:
		var delta_m: float = current_dist - prev_dist
		prev_dist = current_dist
		var prox_mult: float = get_live_mic_multiplier()
		dist_cash_accum += delta_m * 1.65 * prox_mult
		if dist_cash_accum >= 1.0:
			var gained: int = int(floor(dist_cash_accum))
			dist_cash_accum -= float(gained)
			run_dist_cash += gained

	if hype_combo > 0:
		var combo_dur: float = 4.5 + float(GameData.get_talent_lv("eco_viral")) * 0.7
		hype_timer -= dt
		if hype_timer <= 0.0:
			hype_combo = 0
			hype_timer = combo_dur

	# Check if Player / Limo reached the Golden Microphone Plaza!
	if d_to_mic < 6.2 and focus.y < 11.5:
		_claim_city_podium_milestone()


func get_live_mic_multiplier() -> float:
	var focus: Vector3 = get_focus_world_pos()
	var d_to_mic: float = Vector2(focus.x - podium_pos.x, focus.z - podium_pos.z).length()
	var ratio: float = clampf(1.0 - d_to_mic / maxf(1.0, stage_total_span), 0.0, 1.0)
	var stage_base: float = pow(1.95, float(next_podium_stage))
	var prox_curve: float = 1.0 + 3.2 * pow(ratio, 1.35)
	var talent_boost: float = 1.0 + float(GameData.get_talent_lv("eco_mic")) * 0.38
	return stage_base * prox_curve * talent_boost


func get_remaining_meters_to_mic() -> float:
	var focus: Vector3 = get_focus_world_pos()
	return Vector2(focus.x - podium_pos.x, focus.z - podium_pos.z).length()


func _claim_city_podium_milestone() -> void:
	completed_stage_meters += stage_total_span
	var st_num: int = next_podium_stage + 1
	var stage_scale: float = pow(2.15, float(next_podium_stage))
	var mic_boost: float = 1.0 + float(GameData.get_talent_lv("eco_mic")) * 0.42
	var bonus: int = int(round(320.0 * stage_scale * mic_boost))
	run_mic_cash += bonus
	mics_cleared += 1
	next_podium_stage += 1

	var heal_pct: float = 0.28 + float(GameData.get_talent_lv("def_regen")) * 0.08
	player.hp = minf(player.max_hp, player.hp + player.max_hp * heal_pct)
	player.trigger_celebrate_fist()
	add_trauma(0.55)
	AudioMgr.play_sfx("jackpot", -1.5, 0.02)

	var fpos: Vector3 = get_focus_world_pos()
	if vfx != null:
		vfx.spawn_shockwave_ring(fpos + Vector3(0.0, 1.0, 0.0), 18.0, Color(1.0, 0.86, 0.22), 0.45)
		vfx.spawn_gold_burst(fpos + Vector3(0.0, 1.5, 0.0), 36)
	_clear_projectiles_near(fpos, 20.0)

	# Relocate next Golden Microphone across the city & deploy fresh threats + optional fresh rigged Limo!
	_place_stage_podium(next_podium_stage)
	_populate_city_stage_contents(next_podium_stage)
	if not limo_alive:
		var limo_drop: Vector3 = _resolve_horizontal_aabb(fpos + Vector3(9.0, 0.0, 0.0), 1.8, 0.1)
		_spawn_lincoln_limo(Vector3(limo_drop.x, 0.0, limo_drop.z), 0.0, false)

	milestone_reached.emit(st_num, bonus, stage_total_span)
	floating_text_requested.emit(
		fpos + Vector3(0.0, 2.8, 0.0),
		"🎤 第 %d 场街区演讲大捷！+$%d！下一处麦克风已刷新！" % [st_num, bonus],
		Color(1.0, 0.90, 0.22),
		true
	)


func _update_compass_arrow() -> void:
	if compass_arrow == null or not compass_arrow.visible:
		return
	var focus: Vector3 = get_focus_world_pos()
	compass_arrow.position = focus + Vector3(0.0, 0.25, 0.0)
	var to_mic: Vector3 = Vector3(podium_pos.x - focus.x, 0.0, podium_pos.z - focus.z)
	if to_mic.length_squared() > 1.0:
		compass_arrow.rotation.y = atan2(-to_mic.x, -to_mic.z)


func _update_camera_shake(real_dt: float) -> void:
	if trauma <= 0.0:
		cam_shake_piv.position = Vector3.ZERO
		cam_shake_piv.rotation = Vector3.ZERO
		return
	trauma = maxf(0.0, trauma - 1.55 * real_dt)
	var sh: float = trauma * trauma * GameData.shake_strength
	shake_clock += real_dt * 32.0
	cam_shake_piv.position = Vector3(0.38 * sh * sin(shake_clock * 1.7), 0.28 * sh * sin(shake_clock * 2.3), 0.0)
	cam_shake_piv.rotation = Vector3(0.025 * sh * sin(shake_clock * 1.9), 0.0, 0.042 * sh * sin(shake_clock * 1.1))


func _update_city_camera(real_dt: float) -> void:
	# Hole.io-style elevated 360-degree Open City District Camera!
	var focus: Vector3 = get_focus_world_pos()
	var vel_lead: Vector3 = limo_vel * 0.28 if player.in_limo else player.vel * 0.22
	var high_mode: bool = player.in_limo or focus.y > 4.5
	var cam_h: float = (23.5 if high_mode else 19.5) + focus.y * 0.65
	var cam_back_z: float = 19.5 if high_mode else 16.5

	var desired_pos: Vector3 = Vector3(
		focus.x + vel_lead.x,
		cam_h,
		focus.z + vel_lead.z + cam_back_z
	)
	cam_rig.position = cam_rig.position.lerp(desired_pos, 1.0 - exp(-9.0 * real_dt))
	var look_pt: Vector3 = Vector3(focus.x + vel_lead.x * 1.1, focus.y * 0.65 + 1.0, focus.z + vel_lead.z * 1.1 - 1.8)
	var desired_basis: Basis = Transform3D(Basis.IDENTITY, cam_rig.position).looking_at(look_pt, Vector3.UP).basis
	cam_rig.basis = cam_rig.basis.slerp(desired_basis, 1.0 - exp(-11.0 * real_dt))
	camera.fov = lerpf(camera.fov, 54.0 if high_mode else 50.0, 1.0 - exp(-5.0 * real_dt))


# Building AABB Collision & Line-of-Sight Occlusion Helpers
func _get_supporting_roof_height(px: float, pz: float, cur_y: float) -> float:
	var h: float = 0.0
	for box: AABB in city_aabbs:
		if px > box.position.x - 0.35 and px < box.end.x + 0.35 and pz > box.position.z - 0.35 and pz < box.end.z + 0.35:
			var top_y: float = box.end.y
			if cur_y >= top_y - 0.85:
				h = maxf(h, top_y)
	return h


func _is_point_inside_building(pt: Vector3, pad: float = 0.5) -> bool:
	for box: AABB in city_aabbs:
		if pt.y < box.end.y - 0.2:
			if pt.x > box.position.x - pad and pt.x < box.end.x + pad and pt.z > box.position.z - pad and pt.z < box.end.z + pad:
				return true
	return false


func _resolve_horizontal_aabb(pos: Vector3, radius: float, y_foot: float) -> Vector3:
	var out: Vector3 = pos
	for box: AABB in city_aabbs:
		if y_foot >= box.end.y - 0.45:
			continue
		var min_x: float = box.position.x - radius
		var max_x: float = box.end.x + radius
		var min_z: float = box.position.z - radius
		var max_z: float = box.end.z + radius
		if out.x > min_x and out.x < max_x and out.z > min_z and out.z < max_z:
			var d_left: float = out.x - min_x
			var d_right: float = max_x - out.x
			var d_front: float = out.z - min_z
			var d_back: float = max_z - out.z
			var m: float = minf(minf(d_left, d_right), minf(d_front, d_back))
			if m == d_left:
				out.x = min_x
			elif m == d_right:
				out.x = max_x
			elif m == d_front:
				out.z = min_z
			else:
				out.z = max_z
	return out


# Returns hit fraction t in [0, 1] along segment p0 -> p1 against any building AABB (< 1.0 means blocked!)
func _raycast_buildings_fraction(p0: Vector3, p1: Vector3) -> float:
	var dir: Vector3 = p1 - p0
	var best_t: float = 1.0
	for box: AABB in city_aabbs:
		# Shrink top by 0.15m so sniper standing ON top of roof doesn't clip own roof edge
		var bmin: Vector3 = box.position
		var bmax: Vector3 = Vector3(box.end.x, box.end.y - 0.18, box.end.z)
		var tmin: float = 0.0
		var tmax: float = 1.0
		var hit: bool = true
		for axis in range(3):
			var o_a: float = p0[axis]
			var d_a: float = dir[axis]
			var mn_a: float = bmin[axis]
			var mx_a: float = bmax[axis]
			if absf(d_a) < 0.00001:
				if o_a < mn_a or o_a > mx_a:
					hit = false
					break
			else:
				var t1: float = (mn_a - o_a) / d_a
				var t2: float = (mx_a - o_a) / d_a
				if t1 > t2:
					var tmp: float = t1
					t1 = t2
					t2 = tmp
				tmin = maxf(tmin, t1)
				tmax = minf(tmax, t2)
				if tmin > tmax:
					hit = false
					break
		if hit and tmin > 0.02 and tmin < best_t:
			best_t = tmin
	return best_t


func _step_traps(dt: float) -> void:
	var focus: Vector3 = get_focus_world_pos()
	for i in range(traps.size() - 1, -1, -1):
		var tr: Dictionary = traps[i]
		var n: Node3D = tr["node"] as Node3D
		if not is_instance_valid(n):
			traps.remove_at(i)
			continue

		var kind: String = str(tr["kind"])
		var tpos: Vector3 = n.global_position
		var flat_d: float = Vector2(focus.x - tpos.x, focus.z - tpos.z).length()

		if kind == "mine":
			if bool(tr["armed"]):
				var t_rem: float = float(tr["timer"]) - dt
				tr["timer"] = t_rem
				if t_rem <= 0.0:
					if vfx != null:
						vfx.spawn_explosion(tpos + Vector3(0.0, 0.4, 0.0), 1.6, Color(1.0, 0.35, 0.06))
					AudioMgr.play_sfx("explosion", -4.0, 0.08)
					if flat_d < 3.8 and focus.y < 2.8:
						if player.in_limo and limo_alive:
							limo_hp -= 85.0
							add_trauma(0.45)
						else:
							var mres: String = player.receive_attack(36.0, false)
							if mres == "damaged" or mres == "died":
								add_trauma(0.55)
								trigger_hit_stop(0.065, 0.06)
					if tr.has("warn_mesh"):
						var wm: Node3D = tr["warn_mesh"] as Node3D
						if is_instance_valid(wm):
							wm.queue_free()
					n.queue_free()
					traps.remove_at(i)
			elif flat_d < 3.6 and focus.y < 2.2:
				tr["armed"] = true
				AudioMgr.play_sfx("ui_click", -3.0, 0.15)
				var wm_new: MeshInstance3D = MeshInstance3D.new()
				var tor: TorusMesh = TorusMesh.new()
				tor.inner_radius = 3.2
				tor.outer_radius = 3.55
				wm_new.mesh = tor
				wm_new.material_override = mat_warn_ring
				wm_new.position = tpos + Vector3(0.0, 0.16, 0.0)
				add_child(wm_new)
				tr["warn_mesh"] = wm_new

		elif kind == "spikes":
			if flat_d < 2.65 and focus.y < 0.55:
				if player.in_limo and limo_alive:
					limo_hp -= 65.0
					limo_vel *= 0.35
					add_trauma(0.35)
					AudioMgr.play_sfx("hurt", -4.0, 0.10)
					floating_text_requested.emit(tpos + Vector3(0.0, 1.5, 0.0), "⚠️ 专车碾压破胎地刺！装甲受损！", Color(1.0, 0.55, 0.20), false)
					n.queue_free()
					traps.remove_at(i)
				else:
					player.apply_slow(1.6)
					var sres: String = player.receive_attack(18.0, false)
					if sres == "damaged":
						add_trauma(0.30)
						floating_text_requested.emit(tpos + Vector3(0.0, 1.5, 0.0), "⚠️ 踩中地刺减速！（可按 Space 跳过）", Color(1.0, 0.55, 0.20), false)

		elif kind == "laser_gate":
			if flat_d < 2.45 and focus.y < 1.68:
				if player.in_limo and limo_alive:
					limo_hp -= 45.0
					if vfx != null:
						vfx.spawn_explosion(tpos + Vector3(0.0, 1.0, 0.0), 1.1, Color(1.0, 0.25, 0.15))
					n.queue_free()
					traps.remove_at(i)
				else:
					var lres: String = player.receive_attack(24.0, false)
					if lres == "damaged":
						add_trauma(0.38)

		elif kind == "barrels":
			if player.in_limo and limo_alive and flat_d < 2.5 and limo_vel.length() > 6.0:
				_detonate_barrel_trap(i)


func _detonate_barrel_trap(idx: int) -> void:
	if idx < 0 or idx >= traps.size():
		return
	var tr: Dictionary = traps[idx]
	var n: Node3D = tr["node"] as Node3D
	var bpos: Vector3 = n.global_position if is_instance_valid(n) else Vector3.ZERO
	if is_instance_valid(n):
		n.queue_free()
	traps.remove_at(idx)

	if vfx != null:
		vfx.spawn_explosion(bpos + Vector3(0.0, 0.8, 0.0), 2.0, Color(1.0, 0.48, 0.08))
	AudioMgr.play_sfx("explosion", -3.0, 0.08)
	add_trauma(0.45)

	for e_i in range(enemies.size() - 1, -1, -1):
		var en: Node3D = enemies[e_i]["node"] as Node3D
		if is_instance_valid(en) and en.global_position.distance_to(bpos) < 8.5:
			_damage_enemy(e_i, 260.0)
	if player.in_limo and limo_alive and limo_pos.distance_to(bpos) < 4.5:
		limo_hp -= 55.0
	elif not player.in_limo and player.global_position.distance_to(bpos) < 4.2:
		player.receive_attack(28.0, false)


func _add_pickup(kind: String, pos: Vector3) -> void:
	var sc: PackedScene = sc_coin
	if kind == "briefcase":
		sc = sc_briefcase
	elif kind == "shield":
		sc = sc_shield
	if sc == null:
		return
	var n: Node3D = sc.instantiate() as Node3D
	n.position = pos
	if kind == "sky_coin":
		n.scale = Vector3(1.25, 1.25, 1.25)
	add_child(n)
	pickups.append({"kind": kind, "node": n, "spin": randf_range(2.4, 3.8)})


func _create_enemy(kind: String, pos: Vector3, max_health: float) -> void:
	var sc: PackedScene = null
	var bounty_base: int = 50
	match kind:
		"sniper":
			sc = sc_sniper
			bounty_base = 60
		"drone":
			sc = sc_drone
			bounty_base = 85
		"gunship":
			sc = sc_gunship
			bounty_base = 210
		"mech":
			sc = sc_mech
			bounty_base = 380
		"ufo":
			sc = sc_ufo
			bounty_base = 620
	if sc == null:
		return
	var node: Node3D = sc.instantiate() as Node3D
	node.position = pos
	add_child(node)

	var edata: Dictionary = {
		"kind": kind,
		"node": node,
		"hp": max_health,
		"max_hp": max_health,
		"bounty": bounty_base,
		"timer": randf_range(0.55, 1.45),
		"phase": randf() * TAU,
		"locked_dir": Vector3.FORWARD,
		"lock_timer": 0.0,
	}

	if kind == "sniper":
		var sight: MeshInstance3D = MeshInstance3D.new()
		sight.top_level = true
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.025
		cyl.bottom_radius = 0.025
		cyl.height = 1.0
		cyl.radial_segments = 8
		sight.mesh = cyl
		sight.material_override = mat_sniper_sight
		sight.visible = false
		add_child(sight)
		edata["sight_mesh"] = sight

	enemies.append(edata)


func _step_heat_vision(dt: float) -> void:
	if not GameData.has_heat_vision() or player.is_dead or player.in_limo:
		player.is_firing_laser = false
		if vfx != null:
			vfx.update_laser_sparks(false, Vector3.ZERO)
		return

	var manual_fire: bool = Input.is_action_pressed("fire_laser")
	var want_fire: bool = manual_fire or GameData.auto_aim_heat_vision or player.overdrive_left > 0.0
	if not want_fire:
		player.is_firing_laser = false
		if vfx != null:
			vfx.update_laser_sparks(false, Vector3.ZERO)
		return

	var p_pos: Vector3 = player.global_position + Vector3(0.0, 1.5, 0.0)
	var best_pos: Vector3 = Vector3.ZERO
	var best_enemy_idx: int = -1
	var best_proj_idx: int = -1
	var best_trap_idx: int = -1
	var best_score: float = 999999.0

	if GameData.can_melt_missiles():
		for i in range(projectiles.size()):
			var pr: Dictionary = projectiles[i]
			if str(pr["kind"]) != "missile":
				continue
			var pn: Node3D = pr["node"] as Node3D
			if is_instance_valid(pn):
				var d: float = p_pos.distance_to(pn.global_position)
				if d < 42.0 and d < best_score:
					best_score = d
					best_pos = pn.global_position
					best_proj_idx = i

	if best_proj_idx < 0:
		for i in range(enemies.size()):
			var e: Dictionary = enemies[i]
			var en: Node3D = e["node"] as Node3D
			if not is_instance_valid(en):
				continue
			var cy: float = 2.4 if str(e["kind"]) == "mech" else (1.3 if str(e["kind"]) == "sniper" else 0.0)
			var tpos: Vector3 = en.global_position + Vector3(0.0, cy, 0.0)
			var d: float = p_pos.distance_to(tpos)
			if d < 48.0 and d < best_score and _raycast_buildings_fraction(p_pos, tpos) >= 0.98:
				best_score = d
				best_pos = tpos
				best_enemy_idx = i

	if best_proj_idx < 0 and best_enemy_idx < 0:
		for i in range(traps.size()):
			if str(traps[i]["kind"]) == "barrels":
				var tn: Node3D = traps[i]["node"] as Node3D
				if is_instance_valid(tn):
					var d_t: float = p_pos.distance_to(tn.global_position)
					if d_t < 32.0 and d_t < best_score and _raycast_buildings_fraction(p_pos, tn.global_position + Vector3(0, 0.8, 0)) >= 0.98:
						best_score = d_t
						best_pos = tn.global_position + Vector3(0.0, 0.7, 0.0)
						best_trap_idx = i

	if best_proj_idx < 0 and best_enemy_idx < 0 and best_trap_idx < 0:
		if manual_fire:
			var vp: Viewport = get_viewport()
			var mp: Vector2 = vp.get_mouse_position()
			var ray_o: Vector3 = camera.project_ray_origin(mp)
			var ray_d: Vector3 = camera.project_ray_normal(mp)
			if absf(ray_d.y) > 0.01:
				var t_g: float = (player.global_position.y + 0.5 - ray_o.y) / ray_d.y
				if t_g > 1.0 and t_g < 120.0:
					best_pos = ray_o + ray_d * t_g
				else:
					best_pos = p_pos + Vector3(0.0, -0.5, -18.0)
			else:
				best_pos = p_pos + Vector3(0.0, -0.5, -18.0)
		else:
			player.is_firing_laser = false
			if vfx != null:
				vfx.update_laser_sparks(false, Vector3.ZERO)
			return

	player.is_firing_laser = true
	player.laser_target_world = best_pos
	if vfx != null:
		vfx.update_laser_sparks(true, best_pos)

	laser_sfx_accum -= dt
	if laser_sfx_accum <= 0.0:
		laser_sfx_accum = 0.28
		AudioMgr.play_sfx("laser_fire", -10.5, 0.08, 120)

	var dps: float = GameData.get_heat_vision_dps() * (1.75 if player.overdrive_left > 0.0 else 1.0)
	if best_proj_idx >= 0 and best_proj_idx < projectiles.size():
		var pr_kill: Dictionary = projectiles[best_proj_idx]
		var pn_kill: Node3D = pr_kill["node"] as Node3D
		if is_instance_valid(pn_kill) and vfx != null:
			vfx.spawn_explosion(pn_kill.global_position, 1.1, Color(1.0, 0.65, 0.15))
		_free_projectile_at(best_proj_idx)
		run_bounty_cash += GameData.get_coin_unit_value(current_dist) * 2
	elif best_enemy_idx >= 0 and best_enemy_idx < enemies.size():
		_damage_enemy(best_enemy_idx, dps * dt)
	elif best_trap_idx >= 0 and best_trap_idx < traps.size():
		_detonate_barrel_trap(best_trap_idx)


func _damage_enemy(idx: int, dmg: float) -> void:
	if idx < 0 or idx >= enemies.size():
		return
	var e: Dictionary = enemies[idx]
	var cur_hp: float = float(e["hp"]) - dmg
	e["hp"] = cur_hp
	if cur_hp <= 0.0:
		var en: Node3D = e["node"] as Node3D
		var pos: Vector3 = en.global_position if is_instance_valid(en) else get_focus_world_pos()
		var kind: String = str(e["kind"])
		var mult: float = get_live_mic_multiplier()
		var reward: int = int(round(float(e["bounty"]) * (0.65 + 0.35 * mult)))
		run_bounty_cash += reward

		var big_kill: bool = (kind == "mech" or kind == "ufo" or kind == "gunship")
		if vfx != null:
			vfx.spawn_explosion(pos + Vector3(0.0, 1.0, 0.0), 2.1 if big_kill else 1.2, Color(1.0, 0.52, 0.12))
		add_trauma(0.32 if big_kill else 0.16)
		AudioMgr.play_sfx("explosion", -4.5, 0.10)

		for _c in range(4 if big_kill else 2):
			_add_pickup("coin", pos + Vector3(randf_range(-1.8, 1.8), 0.25, randf_range(-1.8, 1.8)))

		floating_text_requested.emit(pos + Vector3(0.0, 2.2, 0.0), "💥 摧毁敌军 +$%d" % reward, Color(1.0, 0.62, 0.18), big_kill)
		if is_instance_valid(en):
			en.queue_free()
		if e.has("sight_mesh"):
			var sm: Node3D = e["sight_mesh"] as Node3D
			if is_instance_valid(sm):
				sm.queue_free()
		enemies.remove_at(idx)


func _step_pickups(dt: float) -> void:
	var focus: Vector3 = get_focus_world_pos() + Vector3(0.0, 1.0, 0.0)
	var mag_r: float = GameData.get_magnet_radius() * (1.8 if player.overdrive_left > 0.0 else 1.0)
	if player.in_limo:
		mag_r = maxf(mag_r, 4.8)

	for i in range(pickups.size() - 1, -1, -1):
		var pk: Dictionary = pickups[i]
		var n: Node3D = pk["node"] as Node3D
		if not is_instance_valid(n):
			pickups.remove_at(i)
			continue
		n.rotation.y += float(pk["spin"]) * dt
		var d: float = focus.distance_to(n.global_position + Vector3(0.0, 0.45, 0.0))
		if d < mag_r:
			n.global_position = n.global_position.lerp(focus, 1.0 - exp(-14.0 * dt))
		if d < (2.5 if player.in_limo else 1.65):
			var kind: String = str(pk["kind"])
			var mult: float = get_live_mic_multiplier()
			var merch_boost: float = 1.0 + float(GameData.get_talent_lv("eco_merch")) * 0.30
			var base_coin: int = maxi(6, int(round(9.0 * mult * merch_boost)))
			if kind == "coin" or kind == "sky_coin":
				var val: int = int(round(float(base_coin) * (1.85 if kind == "sky_coin" else 1.0)))
				run_pickup_cash += val
				AudioMgr.play_sfx("coin", -7.5, 0.10, 35)
			elif kind == "briefcase":
				var bval: int = base_coin * 9
				run_pickup_cash += bval
				AudioMgr.play_sfx("jackpot", -4.5, 0.06)
				if vfx != null:
					vfx.spawn_gold_burst(n.global_position + Vector3(0.0, 0.6, 0.0), 22)
				floating_text_requested.emit(n.global_position + Vector3(0.0, 1.4, 0.0), "💼 街区竞选金箱 +$%d" % bval, Color(0.35, 1.0, 0.48), true)
			elif kind == "shield":
				player.shield_ready = true
				player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.20)
				AudioMgr.play_sfx("ui_upgrade", -3.0, 0.04)
				floating_text_requested.emit(n.global_position + Vector3(0.0, 1.4, 0.0), "🛡️ 特勤护盾充能 & 回血!", Color(0.28, 0.92, 1.0), false)
			n.queue_free()
			pickups.remove_at(i)


func _step_enemies(dt: float) -> void:
	var p_target: Vector3 = get_focus_world_pos() + Vector3(0.0, 1.15, 0.0)
	var spd_scale: float = 1.0 + float(next_podium_stage) * 0.16

	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		var n: Node3D = e["node"] as Node3D
		if not is_instance_valid(n):
			enemies.remove_at(i)
			continue

		var kind: String = str(e["kind"])
		var dist_to_p: float = n.global_position.distance_to(p_target)
		var ph: float = float(e["phase"]) + dt * 2.2
		e["phase"] = ph

		match kind:
			"sniper":
				# Perched on Skyscraper & Building Rooftops with True Building Sightline Occlusion!
				var muzzle: Vector3 = n.global_position + Vector3(0.0, 1.42, 0.0)
				var sm: MeshInstance3D = e["sight_mesh"] as MeshInstance3D
				if dist_to_p < 74.0:
					var lock_t: float = float(e["lock_timer"])
					if lock_t > 0.0:
						lock_t -= dt
						e["lock_timer"] = lock_t
						var ldir: Vector3 = e["locked_dir"] as Vector3
						var end_pt: Vector3 = muzzle + ldir * 75.0
						var hit_frac: float = _raycast_buildings_fraction(muzzle, end_pt)
						if is_instance_valid(sm):
							sm.material_override = mat_sniper_lock
							_place_cylinder_between(sm, muzzle, muzzle.lerp(end_pt, hit_frac))
						if lock_t <= 0.0:
							_spawn_projectile("bullet", muzzle, ldir * (48.0 * spd_scale), 24.0)
							AudioMgr.play_sfx("gunshot", -6.5, 0.08, 70)
							e["timer"] = randf_range(1.75, 2.65)
					else:
						var flat_t: Vector3 = Vector3(p_target.x, n.global_position.y, p_target.z)
						if flat_t.distance_squared_to(n.global_position) > 0.5:
							n.look_at(flat_t, Vector3.UP)
						var blocked_frac: float = _raycast_buildings_fraction(muzzle, p_target)
						if is_instance_valid(sm):
							sm.material_override = mat_sniper_sight
							_place_cylinder_between(sm, muzzle, muzzle.lerp(p_target, blocked_frac))
						# Only advance lock-on timer if line-of-sight is UNBLOCKED by skyscrapers!
						if blocked_frac >= 0.97:
							var t_rem: float = float(e["timer"]) - dt
							e["timer"] = t_rem
							if t_rem <= 0.0:
								e["locked_dir"] = (p_target - muzzle).normalized()
								e["lock_timer"] = 0.30
						else:
							e["timer"] = maxf(float(e["timer"]), 0.65)
				else:
					if is_instance_valid(sm):
						sm.visible = false

			"drone":
				if dist_to_p < 68.0:
					var to_p: Vector3 = p_target - n.global_position
					var dir_xz: Vector2 = Vector2(to_p.x, to_p.z).normalized()
					var next_dp: Vector3 = n.position + Vector3(dir_xz.x * 5.2 + sin(ph) * 2.5, cos(ph * 1.5) * 0.8, dir_xz.y * 5.2) * dt
					next_dp.y = clampf(next_dp.y, 1.8, 8.0)
					if not _is_point_inside_building(next_dp, 0.9):
						n.position = next_dp
					if p_target.distance_squared_to(n.global_position) > 0.5:
						n.look_at(p_target, Vector3.UP)
					# Ramming drone with Stretch Lincoln Limo smashes it!
					if player.in_limo and limo_alive and dist_to_p < 3.2 and limo_vel.length() > 6.0:
						_damage_enemy(i, 999.0)
						continue
					var dt_t: float = float(e["timer"]) - dt
					e["timer"] = dt_t
					if dt_t <= 0.0 and dist_to_p < 45.0 and _raycast_buildings_fraction(n.global_position, p_target) >= 0.97:
						var pdir: Vector3 = (p_target - n.global_position).normalized()
						_spawn_projectile("plasma", n.global_position + pdir * 0.7, pdir * (27.0 * spd_scale), 16.0)
						e["timer"] = randf_range(1.45, 2.25)

			"gunship":
				var rotor: Node3D = n.find_child("MainRotor", true, false) as Node3D
				if rotor != null:
					rotor.rotation.y += 22.0 * dt
				var g_to_p: Vector2 = Vector2(p_target.x - n.position.x, p_target.z - n.position.z)
				if g_to_p.length() > 14.0:
					var gdir: Vector2 = g_to_p.normalized()
					n.position.x = clampf(n.position.x + gdir.x * 7.5 * dt, -CITY_BOUND, CITY_BOUND)
					n.position.z = clampf(n.position.z + gdir.y * 7.5 * dt, -CITY_BOUND, CITY_BOUND)
				var flat_p: Vector3 = Vector3(p_target.x, n.global_position.y - 1.5, p_target.z)
				if flat_p.distance_squared_to(n.global_position) > 1.0:
					n.look_at(flat_p, Vector3.UP)
				if dist_to_p < 68.0:
					var gt: float = float(e["timer"]) - dt
					e["timer"] = gt
					if gt <= 0.0:
						var target_pt: Vector3 = Vector3(p_target.x + randf_range(-2.5, 2.5), maxf(0.18, p_target.y - 1.0), p_target.z + randf_range(-2.5, 2.5))
						var mdir: Vector3 = (target_pt - n.global_position).normalized()
						_spawn_projectile("missile", n.global_position + Vector3(0.0, -0.6, 0.0), mdir * (29.0 * spd_scale), 34.0, target_pt)
						e["timer"] = randf_range(2.1, 3.1)

			"mech":
				if dist_to_p < 64.0:
					var m_to_p: Vector2 = Vector2(p_target.x - n.position.x, p_target.z - n.position.z)
					if m_to_p.length() > 8.0:
						var md: Vector2 = m_to_p.normalized()
						var next_mp: Vector3 = _resolve_horizontal_aabb(n.position + Vector3(md.x, 0.0, md.y) * 4.2 * dt, 1.5, 0.1)
						n.position = next_mp
					var flat_m: Vector3 = Vector3(p_target.x, n.global_position.y, p_target.z)
					if flat_m.distance_squared_to(n.global_position) > 1.0:
						n.look_at(flat_m, Vector3.UP)
					var mt: float = float(e["timer"]) - dt
					e["timer"] = mt
					if mt <= 0.0 and _raycast_buildings_fraction(n.global_position + Vector3(0, 3.0, 0), p_target) >= 0.96:
						for side_x in [-1.35, 1.35]:
							var m_origin: Vector3 = n.global_position + n.global_transform.basis.x * side_x + Vector3(0.0, 3.1, 0.0)
							var m_aim: Vector3 = (p_target - m_origin).normalized()
							_spawn_projectile("plasma", m_origin, m_aim * (30.0 * spd_scale), 26.0)
						AudioMgr.play_sfx("laser_fire", -6.0, 0.10, 90)
						e["timer"] = randf_range(1.45, 2.15)

			"ufo":
				var ring_p: Node3D = n.find_child("OuterRingPivot", true, false) as Node3D
				if ring_p != null:
					ring_p.rotation.y += 4.5 * dt
				var u_to_p: Vector2 = Vector2(p_target.x - n.position.x, p_target.z - n.position.z)
				if u_to_p.length() > 10.0:
					var ud: Vector2 = u_to_p.normalized()
					n.position.x = clampf(n.position.x + ud.x * 8.5 * dt, -CITY_BOUND, CITY_BOUND)
					n.position.z = clampf(n.position.z + ud.y * 8.5 * dt, -CITY_BOUND, CITY_BOUND)
				if dist_to_p < 72.0:
					var ut: float = float(e["timer"]) - dt
					e["timer"] = ut
					if ut <= 0.0:
						var base_dir: Vector3 = (p_target - n.global_position).normalized()
						for spread_k in [-0.22, 0.0, 0.22]:
							var sdir: Vector3 = base_dir.rotated(Vector3.UP, spread_k).normalized()
							_spawn_projectile("plasma", n.global_position + Vector3(0.0, -0.6, 0.0), sdir * (31.0 * spd_scale), 30.0)
						e["timer"] = randf_range(1.65, 2.45)


func _step_dynamic_reinforcements(dt: float) -> void:
	# Escalating Orbital Satellite Lasers in later stages / Awakened Superman!
	if next_podium_stage >= 2 or GameData.get_awakening_stage() >= 4:
		orbital_timer -= dt
		if orbital_timer <= 0.0:
			orbital_timer = maxf(1.8, 4.5 - float(next_podium_stage) * 0.45)
			_spawn_orbital_strike()

	dynamic_wave_timer -= dt
	if dynamic_wave_timer <= 0.0 and enemies.size() < 28:
		dynamic_wave_timer = maxf(3.0, 7.5 - float(next_podium_stage) * 0.7)
		var focus: Vector3 = get_focus_world_pos()
		var ang: float = randf() * TAU
		var sp_pos: Vector3 = Vector3(clampf(focus.x + cos(ang) * 52.0, -96.0, 96.0), 4.5, clampf(focus.z + sin(ang) * 52.0, -96.0, 96.0))
		if next_podium_stage >= 2 and randf() < 0.45:
			_create_enemy("ufo", Vector3(sp_pos.x, 21.0, sp_pos.z), 520.0)
		else:
			_create_enemy("drone", sp_pos, 75.0)


func _spawn_projectile(kind: String, origin: Vector3, velocity: Vector3, damage: float, warn_target: Vector3 = Vector3.INF) -> void:
	var n: Node3D = null
	if kind == "bullet" and sc_bullet != null:
		n = sc_bullet.instantiate() as Node3D
	elif kind == "missile" and sc_missile != null:
		n = sc_missile.instantiate() as Node3D
	else:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 0.24
		sp.height = 0.48
		mi.mesh = sp
		mi.material_override = mat_plasma_orb
		n = mi

	n.position = origin
	add_child(n)
	if velocity.length_squared() > 0.01:
		n.look_at(origin + velocity, Vector3.UP)

	var pdata: Dictionary = {
		"kind": kind,
		"node": n,
		"vel": velocity,
		"damage": damage,
		"life": 3.8,
		"grazed": false,
		"friendly": false,
	}

	if kind == "missile" and warn_target != Vector3.INF:
		var wm: MeshInstance3D = MeshInstance3D.new()
		var tor: TorusMesh = TorusMesh.new()
		tor.inner_radius = 1.45
		tor.outer_radius = 1.75
		wm.mesh = tor
		wm.material_override = mat_warn_ring
		wm.position = Vector3(warn_target.x, maxf(0.18, warn_target.y), warn_target.z)
		add_child(wm)
		pdata["warn_mesh"] = wm

	projectiles.append(pdata)


func _step_projectiles(dt: float) -> void:
	var focus: Vector3 = get_focus_world_pos() + Vector3(0.0, 1.05, 0.0)
	var graze_r: float = GameData.get_graze_radius()

	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		var n: Node3D = pr["node"] as Node3D
		if not is_instance_valid(n):
			projectiles.remove_at(i)
			continue

		var life: float = float(pr["life"]) - dt
		pr["life"] = life
		var vel_p: Vector3 = pr["vel"] as Vector3
		var old_pos: Vector3 = n.global_position
		var new_pos: Vector3 = old_pos + vel_p * dt

		# Stop enemy bullets/plasma against city skyscrapers!
		if _raycast_buildings_fraction(old_pos, new_pos) < 0.99:
			_free_projectile_at(i)
			continue

		n.global_position = new_pos
		var friendly: bool = bool(pr["friendly"])
		if friendly:
			var hit_e: bool = false
			for e_i in range(enemies.size() - 1, -1, -1):
				var en: Node3D = enemies[e_i]["node"] as Node3D
				if is_instance_valid(en) and new_pos.distance_to(en.global_position + Vector3(0.0, 1.2, 0.0)) < 2.4:
					_damage_enemy(e_i, 130.0)
					hit_e = true
					break
			if hit_e or life <= 0.0:
				_free_projectile_at(i)
			continue

		var kind: String = str(pr["kind"])
		if kind == "missile" and new_pos.y <= 0.18:
			if vfx != null:
				vfx.spawn_explosion(Vector3(new_pos.x, 0.4, new_pos.z), 1.8, Color(1.0, 0.38, 0.08))
			AudioMgr.play_sfx("explosion", -5.5, 0.10, 60)
			if focus.distance_to(Vector3(new_pos.x, 1.0, new_pos.z)) < 3.0:
				if player.in_limo and limo_alive:
					limo_hp -= 75.0
					add_trauma(0.45)
				else:
					var mres: String = player.receive_attack(float(pr["damage"]), false)
					if mres == "damaged" or mres == "died":
						add_trauma(0.60)
						trigger_hit_stop(0.075, 0.05)
			_free_projectile_at(i)
			continue

		if life <= 0.0 or new_pos.y < -1.0:
			_free_projectile_at(i)
			continue

		var seg: Vector3 = new_pos - old_pos
		var seg_len_sq: float = seg.length_squared()
		var u: float = clampf((focus - old_pos).dot(seg) / seg_len_sq, 0.0, 1.0) if seg_len_sq > 0.0001 else 0.0
		var closest: Vector3 = old_pos + seg * u
		var dist: float = closest.distance_to(focus)

		# Bulletproof Stretch Lincoln Limo absorbs gunfire on its armored hull!
		if player.in_limo and limo_alive:
			if dist < 2.2:
				limo_hp -= float(pr["damage"]) * 0.38
				AudioMgr.play_sfx("ricochet", -6.5, 0.12, 80)
				_free_projectile_at(i)
			continue

		var hit_r: float = 0.72 if kind != "missile" else 1.05
		if dist < hit_r:
			var outcome: String = player.receive_attack(float(pr["damage"]), kind != "missile")
			if outcome == "deflected":
				pr["friendly"] = true
				pr["vel"] = -vel_p.normalized() * 54.0
				pr["life"] = 1.6
				n.look_at(new_pos + (pr["vel"] as Vector3), Vector3.UP)
				floating_text_requested.emit(focus + Vector3(0.0, 1.1, 0.0), "🛡️ 钢铁胸膛弹反!", Color(1.0, 0.88, 0.30), false)
				continue
			elif outcome == "shielded":
				add_trauma(0.25)
				_free_projectile_at(i)
				continue
			elif outcome == "ignored":
				_trigger_graze_bonus(pr, focus)
				continue
			else:
				add_trauma(0.55 if outcome == "damaged" else 0.85)
				trigger_hit_stop(0.065 if outcome == "damaged" else 0.12, 0.06)
				_free_projectile_at(i)
				continue
		elif dist < graze_r and not bool(pr["grazed"]):
			_trigger_graze_bonus(pr, focus)


func _trigger_graze_bonus(pr: Dictionary, p_center: Vector3) -> void:
	if bool(pr["grazed"]):
		return
	pr["grazed"] = true
	hype_combo = mini(hype_combo + 1, 50)
	hype_timer = 4.5 + float(GameData.get_talent_lv("eco_viral")) * 0.7

	var mult: float = get_live_mic_multiplier()
	var viral_boost: float = 1.0 + float(GameData.get_talent_lv("eco_viral")) * 0.45
	var combo_boost: float = 1.0 + float(hype_combo) * 0.12
	var cash: int = maxi(14, int(round(20.0 * mult * viral_boost * combo_boost)))
	run_graze_cash += cash

	player.trigger_celebrate_fist()
	add_trauma(0.14)
	AudioMgr.play_sfx("graze_shutter", -5.0, 0.08, 90)
	floating_text_requested.emit(
		p_center + Vector3(randf_range(-0.6, 0.6), 1.35, 0.0),
		"📸 歪头名场面 x%d! +$%d" % [hype_combo, cash],
		Color(1.0, 0.92, 0.28),
		hype_combo >= 5
	)


func _free_projectile_at(idx: int) -> void:
	var pr: Dictionary = projectiles[idx]
	var n: Node3D = pr["node"] as Node3D
	if is_instance_valid(n):
		n.queue_free()
	if pr.has("warn_mesh"):
		var wm: Node3D = pr["warn_mesh"] as Node3D
		if is_instance_valid(wm):
			wm.queue_free()
	projectiles.remove_at(idx)


func _spawn_orbital_strike() -> void:
	var focus: Vector3 = get_focus_world_pos()
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.30
	cyl.bottom_radius = 0.30
	cyl.height = 36.0
	cyl.radial_segments = 20
	mi.mesh = cyl
	mi.material_override = mat_orbital_warn
	mi.position = Vector3(clampf(focus.x + randf_range(-10.0, 10.0), -98.0, 98.0), 18.0, clampf(focus.z + randf_range(-10.0, 10.0), -98.0, 98.0))
	add_child(mi)

	var dir_ang: float = randf() * TAU
	orbital_strikes.append({
		"node": mi,
		"mesh_res": cyl,
		"phase": "warn",
		"timer": 1.05,
		"vel_xz": Vector2(cos(dir_ang), sin(dir_ang)) * 6.2,
	})


func _step_orbital_strikes(dt: float) -> void:
	var focus: Vector3 = get_focus_world_pos()
	for i in range(orbital_strikes.size() - 1, -1, -1):
		var ob: Dictionary = orbital_strikes[i]
		var n: MeshInstance3D = ob["node"] as MeshInstance3D
		if not is_instance_valid(n):
			orbital_strikes.remove_at(i)
			continue
		var t_rem: float = float(ob["timer"]) - dt
		ob["timer"] = t_rem
		if str(ob["phase"]) == "warn":
			if t_rem <= 0.0:
				ob["phase"] = "active"
				ob["timer"] = 1.65
				var cyl: CylinderMesh = ob["mesh_res"] as CylinderMesh
				cyl.top_radius = 1.65
				cyl.bottom_radius = 1.65
				n.material_override = mat_orbital_beam
				add_trauma(0.35)
				AudioMgr.play_sfx("shockwave", -5.0, 0.08, 120)
		else:
			var vxz: Vector2 = ob["vel_xz"] as Vector2
			n.position.x = clampf(n.position.x + vxz.x * dt, -CITY_BOUND, CITY_BOUND)
			n.position.z = clampf(n.position.z + vxz.y * dt, -CITY_BOUND, CITY_BOUND)
			var dxz: float = Vector2(focus.x - n.position.x, focus.z - n.position.z).length()
			if dxz < 1.75:
				if player.in_limo and limo_alive:
					limo_hp -= 120.0 * dt
				else:
					var ores: String = player.receive_attack(36.0, false)
					if ores == "damaged" or ores == "died":
						add_trauma(0.65)
						trigger_hit_stop(0.08, 0.05)
			if t_rem <= 0.0:
				n.queue_free()
				orbital_strikes.remove_at(i)


func _on_player_shockwave(origin: Vector3, radius: float) -> void:
	add_trauma(0.48)
	if vfx != null:
		vfx.spawn_shockwave_ring(origin, radius, Color(1.0, 0.84, 0.22), 0.42)
		vfx.spawn_gold_burst(origin, 24)
	_clear_projectiles_near(origin, radius)
	for i in range(enemies.size() - 1, -1, -1):
		var en: Node3D = enemies[i]["node"] as Node3D
		if is_instance_valid(en) and en.global_position.distance_to(origin) <= radius:
			_damage_enemy(i, 175.0 + float(GameData.get_talent_lv("pow_shockwave")) * 65.0)
	for t_i in range(traps.size() - 1, -1, -1):
		var tn: Node3D = traps[t_i]["node"] as Node3D
		if is_instance_valid(tn) and tn.global_position.distance_to(origin) <= radius:
			if str(traps[t_i]["kind"]) == "barrels":
				_detonate_barrel_trap(t_i)
			else:
				tn.queue_free()
				traps.remove_at(t_i)


func _clear_projectiles_near(origin: Vector3, radius: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var n: Node3D = projectiles[i]["node"] as Node3D
		if is_instance_valid(n) and n.global_position.distance_to(origin) <= radius:
			_free_projectile_at(i)


func _on_player_shield_broken() -> void:
	floating_text_requested.emit(
		get_focus_world_pos() + Vector3(0.0, 2.0, 0.0),
		"🛡️ 特勤护盾抵挡致命一击！",
		Color(0.30, 0.90, 1.0),
		true
	)


func _on_player_died() -> void:
	if state != RunState.PLAYING:
		return
	Engine.time_scale = 1.0
	add_trauma(0.80)

	var sponsor: int = GameData.get_sponsor_dividend()
	var total_earned: int = run_dist_cash + run_mic_cash + run_pickup_cash + run_graze_cash + run_bounty_cash + sponsor

	GameData.total_runs += 1
	if current_dist > GameData.best_distance:
		GameData.best_distance = current_dist

	GameData.last_receipt = {
		"distance_m": current_dist,
		"dist_cash": run_dist_cash,
		"mic_jackpot": run_mic_cash,
		"pickup_cash": run_pickup_cash,
		"graze_cash": run_graze_cash,
		"bounty_cash": run_bounty_cash,
		"sponsor_cash": sponsor,
		"total_cash": total_earned,
		"mics_reached": mics_cleared,
	}
	GameData.add_funds(total_earned)

	state = RunState.UPGRADE_TREE
	prepare_showcase_scene()
	run_ended.emit()


func _place_cylinder_between(mi: MeshInstance3D, p0: Vector3, p1: Vector3) -> void:
	var diff: Vector3 = p1 - p0
	var dist: float = diff.length()
	if dist < 0.1:
		mi.visible = false
		return
	mi.visible = true
	var mid: Vector3 = (p0 + p1) * 0.5
	var up_dir: Vector3 = diff / dist
	var ref_v: Vector3 = Vector3.RIGHT if absf(up_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x_axis: Vector3 = up_dir.cross(ref_v).normalized()
	var z_axis: Vector3 = x_axis.cross(up_dir).normalized()
	mi.global_transform = Transform3D(Basis(x_axis, up_dir * dist, z_axis), mid)
