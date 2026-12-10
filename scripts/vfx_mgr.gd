class_name VfxMgr
extends Node3D

var _spark_mesh: QuadMesh = null
var _smoke_mesh: SphereMesh = null
var _ring_mesh: TorusMesh = null
var _laser_sparks: GPUParticles3D = null
var _fountain_jets: GPUParticles3D = null
var _timed_nodes: Array[Dictionary] = []


func _ready() -> void:
	_build_shared_particle_meshes()
	_setup_laser_hit_sparks()


func _build_shared_particle_meshes() -> void:
	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2(0.24, 0.24)
	_spark_mesh.material = MaterialEnhancer.make_soft_particle_mat()

	_smoke_mesh = SphereMesh.new()
	_smoke_mesh.radius = 0.28
	_smoke_mesh.height = 0.56
	_smoke_mesh.radial_segments = 10
	_smoke_mesh.rings = 6
	var kmat: StandardMaterial3D = StandardMaterial3D.new()
	kmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	kmat.vertex_color_use_as_albedo = true
	kmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_mesh.material = kmat

	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.82
	_ring_mesh.outer_radius = 1.00
	_ring_mesh.rings = 32
	_ring_mesh.ring_segments = 10


func setup_fountain_spray(fountain_world_pos: Vector3) -> void:
	if _fountain_jets != null and is_instance_valid(_fountain_jets):
		_fountain_jets.queue_free()
	_fountain_jets = GPUParticles3D.new()
	_fountain_jets.position = fountain_world_pos
	_fountain_jets.amount = 90
	_fountain_jets.lifetime = 1.25
	_fountain_jets.explosiveness = 0.0

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 24.0
	pm.initial_velocity_min = 4.2
	pm.initial_velocity_max = 5.6
	pm.gravity = Vector3(0.0, -9.2, 0.0)
	pm.scale_min = 0.45
	pm.scale_max = 0.85
	pm.color = Color(0.68, 0.92, 1.0, 0.65)
	_fountain_jets.process_material = pm
	_fountain_jets.draw_pass_1 = _spark_mesh
	add_child(_fountain_jets)


func _setup_laser_hit_sparks() -> void:
	_laser_sparks = GPUParticles3D.new()
	_laser_sparks.amount = 48
	_laser_sparks.lifetime = 0.32
	_laser_sparks.emitting = false

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.3)
	pm.spread = 75.0
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 13.0
	pm.gravity = Vector3(0.0, -18.0, 0.0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color = Color(1.0, 0.62, 0.16, 0.95)
	_laser_sparks.process_material = pm
	_laser_sparks.draw_pass_1 = _spark_mesh
	add_child(_laser_sparks)


func update_laser_sparks(active: bool, world_pos: Vector3) -> void:
	if _laser_sparks == null:
		return
	_laser_sparks.emitting = active
	if active:
		_laser_sparks.global_position = world_pos


func spawn_explosion(world_pos: Vector3, scale_factor: float = 1.0, tint: Color = Color(1.0, 0.55, 0.12)) -> void:
	# 1. High-velocity fiery sparks & debris burst
	var p_sparks: GPUParticles3D = GPUParticles3D.new()
	p_sparks.position = world_pos
	p_sparks.one_shot = true
	p_sparks.amount = int(round(32.0 * clampf(scale_factor, 0.8, 2.5)))
	p_sparks.lifetime = 0.55
	p_sparks.explosiveness = 0.95

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 7.0 * scale_factor
	pm.initial_velocity_max = 18.0 * scale_factor
	pm.damping_min = 8.0
	pm.damping_max = 14.0
	pm.gravity = Vector3(0.0, -14.0, 0.0)
	pm.scale_min = 0.7 * scale_factor
	pm.scale_max = 1.6 * scale_factor

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 0.96, 0.75, 1.0))
	grad.add_point(0.35, Color(tint.r, tint.g, tint.b, 0.95))
	grad.set_color(1, Color(0.25, 0.08, 0.02, 0.0))
	var gtex: GradientTexture1D = GradientTexture1D.new()
	gtex.gradient = grad
	pm.color_ramp = gtex

	p_sparks.process_material = pm
	p_sparks.draw_pass_1 = _spark_mesh
	add_child(p_sparks)
	p_sparks.emitting = true
	_timed_nodes.append({"node": p_sparks, "t": 0.0, "dur": 0.75, "kind": "particles"})

	# 2. Expanding crisp horizontal blast wave ring (never an opaque sphere!)
	spawn_shockwave_ring(world_pos, 2.8 * scale_factor, tint, 0.28)

	# 3. Brief dynamic point light flash
	var fl: OmniLight3D = OmniLight3D.new()
	fl.position = world_pos
	fl.light_color = tint
	fl.light_energy = 5.5 * scale_factor
	fl.omni_range = 9.0 * scale_factor
	add_child(fl)
	_timed_nodes.append({"node": fl, "t": 0.0, "dur": 0.18, "kind": "light", "e0": fl.light_energy})


func spawn_gold_burst(world_pos: Vector3, count: int = 24) -> void:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.position = world_pos
	p.one_shot = true
	p.amount = count
	p.lifetime = 0.70
	p.explosiveness = 0.92

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 85.0
	pm.initial_velocity_min = 5.5
	pm.initial_velocity_max = 12.0
	pm.gravity = Vector3(0.0, -15.0, 0.0)
	pm.scale_min = 0.65
	pm.scale_max = 1.25
	pm.color = Color(1.0, 0.86, 0.22, 0.98)
	p.process_material = pm
	p.draw_pass_1 = _spark_mesh
	add_child(p)
	p.emitting = true
	_timed_nodes.append({"node": p, "t": 0.0, "dur": 0.85, "kind": "particles"})


func spawn_shockwave_ring(origin: Vector3, max_radius: float, col: Color = Color(1.0, 0.84, 0.24), dur: float = 0.36) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = _ring_mesh
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.albedo_color = Color(col.r, col.g, col.b, 0.88)
	mi.material_override = rmat
	mi.position = Vector3(origin.x, maxf(0.22, origin.y), origin.z)
	add_child(mi)
	_timed_nodes.append({
		"node": mi,
		"mat": rmat,
		"t": 0.0,
		"dur": dur,
		"kind": "ring",
		"max_r": max_radius,
	})


func _process(dt: float) -> void:
	for i in range(_timed_nodes.size() - 1, -1, -1):
		var item: Dictionary = _timed_nodes[i]
		var n: Node = item["node"] as Node
		if not is_instance_valid(n):
			_timed_nodes.remove_at(i)
			continue
		var t: float = float(item["t"]) + dt
		var dur: float = float(item["dur"])
		if t >= dur:
			n.queue_free()
			_timed_nodes.remove_at(i)
			continue
		item["t"] = t
		var u: float = t / dur
		var kind: String = str(item["kind"])
		if kind == "ring":
			var mi: MeshInstance3D = n as MeshInstance3D
			var eased: float = 1.0 - pow(1.0 - u, 2.6)
			var r_cur: float = lerpf(0.6, float(item["max_r"]), eased)
			mi.scale = Vector3(r_cur, 0.45, r_cur)
			var rmat: StandardMaterial3D = item["mat"] as StandardMaterial3D
			rmat.albedo_color.a = (1.0 - u) * 0.88
		elif kind == "light":
			var fl: OmniLight3D = n as OmniLight3D
			fl.light_energy = float(item["e0"]) * (1.0 - u)
