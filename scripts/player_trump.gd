class_name PlayerTrump
extends Node3D

signal triggered_shockwave(origin: Vector3, radius: float)
signal requested_limo_toggle()
signal player_died()
signal shield_broken()

var hp: float = 100.0
var max_hp: float = 100.0

var in_limo: bool = false
var slow_timer: float = 0.0

var shield_ready: bool = false
var shield_timer: float = 0.0

var dodge_cd_left: float = 0.0
var iframes_left: float = 0.0
var head_tilt_anim: float = 0.0
var head_tilt_dir: float = 1.0
var fist_pump_timer: float = 0.0

var shockwave_cd_left: float = 0.0
var overdrive_cd_left: float = 0.0
var overdrive_left: float = 0.0

var vel: Vector3 = Vector3.ZERO
var facing_yaw: float = 0.0
var jumps_used: int = 0
var anim_time: float = 0.0
var is_dead: bool = false

# Articulated GLB rig references
var model_root: Node3D = null
var body_pivot: Node3D = null
var torso_node: Node3D = null
var head_pivot: Node3D = null
var tie_pivot: Node3D = null
var arm_l: Node3D = null
var arm_r: Node3D = null
var leg_l: Node3D = null
var leg_r: Node3D = null
var cape_node: Node3D = null
var eye_l: Node3D = null
var eye_r: Node3D = null

# Visual FX meshes
var shield_sphere: MeshInstance3D = null
var overdrive_sphere: MeshInstance3D = null
var flight_trail: GPUParticles3D = null
var beam_l: MeshInstance3D = null
var beam_r: MeshInstance3D = null
var beam_hit_light: OmniLight3D = null
var is_firing_laser: bool = false
var laser_target_world: Vector3 = Vector3(0.0, 1.5, -30.0)


func _ready() -> void:
	_load_character_glb()
	_build_ability_fx()
	GameData.talents_changed.connect(refresh_visual_gear)
	refresh_visual_gear()


func _load_character_glb() -> void:
	var scene: PackedScene = load("res://assets/models/trump_character.glb") as PackedScene
	if scene == null:
		return
	model_root = scene.instantiate() as Node3D
	add_child(model_root)

	body_pivot = model_root.find_child("BodyPivot", true, false) as Node3D
	torso_node = model_root.find_child("Torso", true, false) as Node3D
	head_pivot = model_root.find_child("HeadPivot", true, false) as Node3D
	tie_pivot = model_root.find_child("TiePivot", true, false) as Node3D
	arm_l = model_root.find_child("ArmL", true, false) as Node3D
	arm_r = model_root.find_child("ArmR", true, false) as Node3D
	leg_l = model_root.find_child("LegL", true, false) as Node3D
	leg_r = model_root.find_child("LegR", true, false) as Node3D
	cape_node = model_root.find_child("Gear_Cape", true, false) as Node3D
	eye_l = model_root.find_child("Gear_EyeGlowL", true, false) as Node3D
	eye_r = model_root.find_child("Gear_EyeGlowR", true, false) as Node3D


func _build_ability_fx() -> void:
	shield_sphere = MeshInstance3D.new()
	var sm: TorusMesh = TorusMesh.new()
	sm.inner_radius = 0.72
	sm.outer_radius = 0.80
	sm.rings = 32
	sm.ring_segments = 12
	shield_sphere.mesh = sm
	shield_sphere.position = Vector3(0.0, 1.02, 0.0)
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.albedo_color = Color(0.22, 0.86, 1.0, 0.65)
	shield_sphere.material_override = smat
	shield_sphere.visible = false
	add_child(shield_sphere)

	overdrive_sphere = MeshInstance3D.new()
	var om: SphereMesh = SphereMesh.new()
	om.radius = 1.25
	om.height = 2.50
	om.radial_segments = 32
	om.rings = 16
	overdrive_sphere.mesh = om
	overdrive_sphere.position = Vector3(0.0, 1.02, 0.0)
	overdrive_sphere.material_override = MaterialEnhancer.make_fresnel_aura_mat(Color(1.0, 0.80, 0.16, 0.95), 3.4, 7.0)
	overdrive_sphere.visible = false
	add_child(overdrive_sphere)

	flight_trail = GPUParticles3D.new()
	flight_trail.position = Vector3(0.0, 0.85, 0.28)
	flight_trail.amount = 42
	flight_trail.lifetime = 0.38
	flight_trail.emitting = false
	var tpm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	tpm.direction = Vector3(0.0, 0.0, 1.0)
	tpm.spread = 18.0
	tpm.initial_velocity_min = 2.0
	tpm.initial_velocity_max = 5.0
	tpm.gravity = Vector3.ZERO
	tpm.scale_min = 0.55
	tpm.scale_max = 1.15
	tpm.color = Color(1.0, 0.72, 0.20, 0.65)
	flight_trail.process_material = tpm
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(0.22, 0.22)
	qm.material = MaterialEnhancer.make_soft_particle_mat()
	flight_trail.draw_pass_1 = qm
	add_child(flight_trail)

	var bmat: ShaderMaterial = MaterialEnhancer.make_energy_beam_mat(
		Color(1.0, 0.97, 0.86, 1.0),
		Color(1.0, 0.24, 0.04, 0.95),
		20.0
	)
	beam_l = _make_beam_mesh(bmat)
	beam_r = _make_beam_mesh(bmat)
	add_child(beam_l)
	add_child(beam_r)

	beam_hit_light = OmniLight3D.new()
	beam_hit_light.top_level = true
	beam_hit_light.light_color = Color(1.0, 0.45, 0.10)
	beam_hit_light.light_energy = 4.5
	beam_hit_light.omni_range = 7.5
	beam_hit_light.visible = false
	add_child(beam_hit_light)


func _make_beam_mesh(mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.top_level = true
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.052
	cyl.bottom_radius = 0.095
	cyl.height = 1.0
	cyl.radial_segments = 14
	mi.mesh = cyl
	mi.material_override = mat
	mi.visible = false
	return mi


func refresh_visual_gear() -> void:
	if model_root == null:
		return
	var has_cap: bool = GameData.get_talent_lv("eco_merch") >= 1
	var has_gold_shoes: bool = GameData.get_talent_lv("mob_shoes") >= 1
	var has_armor: bool = GameData.get_talent_lv("def_steel") >= 1 or GameData.get_awakening_stage() >= 3
	var has_cape: bool = GameData.can_fly_3d() or GameData.get_awakening_stage() >= 4
	var has_eyes: bool = GameData.has_heat_vision()

	_set_node_vis("Gear_RedCap", has_cap)
	_set_node_vis("Gear_GoldShoeL", has_gold_shoes)
	_set_node_vis("Gear_GoldShoeR", has_gold_shoes)
	_set_node_vis("StdShoeL", not has_gold_shoes)
	_set_node_vis("StdShoeR", not has_gold_shoes)
	_set_node_vis("Gear_ArmorChest", has_armor)
	_set_node_vis("Gear_Cape", has_cape)
	_set_node_vis("Gear_EyeGlowL", has_eyes)
	_set_node_vis("Gear_EyeGlowR", has_eyes)


func _set_node_vis(nname: String, vis: bool) -> void:
	if model_root == null:
		return
	var n: Node3D = model_root.find_child(nname, true, false) as Node3D
	if n != null:
		n.visible = vis


func reset_for_new_run(start_pos: Vector3 = Vector3.ZERO) -> void:
	is_dead = false
	in_limo = false
	slow_timer = 0.0
	position = start_pos
	rotation = Vector3.ZERO
	facing_yaw = 0.0
	if model_root != null:
		model_root.visible = true
		model_root.rotation = Vector3.ZERO
	vel = Vector3.ZERO
	max_hp = GameData.get_max_hp()
	hp = max_hp
	jumps_used = 0
	dodge_cd_left = 0.0
	iframes_left = 0.8
	head_tilt_anim = 0.0
	fist_pump_timer = 0.0
	shockwave_cd_left = 0.0
	overdrive_cd_left = 0.0
	overdrive_left = 0.0
	is_firing_laser = false
	var sh_cd: float = GameData.get_shield_cooldown()
	shield_ready = sh_cd > 0.0
	shield_timer = 0.0
	if shield_sphere != null:
		shield_sphere.visible = shield_ready
	if overdrive_sphere != null:
		overdrive_sphere.visible = false
	if flight_trail != null:
		flight_trail.emitting = false
	refresh_visual_gear()
	_update_laser_visuals()


func set_in_limo_state(inside: bool) -> void:
	in_limo = inside
	if model_root != null:
		model_root.visible = not inside
	if shield_sphere != null:
		shield_sphere.visible = (not inside) and shield_ready
	if overdrive_sphere != null:
		overdrive_sphere.visible = (not inside) and overdrive_left > 0.0
	if flight_trail != null:
		flight_trail.emitting = false
	if inside:
		_hide_lasers()


func trigger_bailout_impulse(eject_vel: Vector3) -> void:
	set_in_limo_state(false)
	vel = eject_vel
	iframes_left = maxf(iframes_left, GameData.get_dodge_iframes() + 0.35)
	head_tilt_anim = 1.0
	fist_pump_timer = 0.75
	AudioMgr.play_sfx("dodge", -2.5, 0.06)


func trigger_celebrate_fist() -> void:
	fist_pump_timer = 0.85


func apply_slow(dur: float) -> void:
	slow_timer = maxf(slow_timer, dur)


# Open 360-degree 3D city movement!
# `floor_h` is the current ground or rooftop elevation at player's (x, z).
func step_player(dt: float, floor_h: float, allow_input: bool, external_input: Dictionary = {}) -> void:
	if is_dead:
		_hide_lasers()
		return

	anim_time += dt
	slow_timer = maxf(0.0, slow_timer - dt)

	var regen: float = GameData.get_hp_regen()
	if regen > 0.0 and hp < max_hp:
		hp = minf(max_hp, hp + regen * dt)

	var sh_cd: float = GameData.get_shield_cooldown()
	if sh_cd > 0.0 and not shield_ready:
		shield_timer += dt
		if shield_timer >= sh_cd:
			shield_ready = true
			shield_timer = 0.0

	dodge_cd_left = maxf(0.0, dodge_cd_left - dt)
	iframes_left = maxf(0.0, iframes_left - dt)
	head_tilt_anim = maxf(0.0, head_tilt_anim - dt * 2.6)
	fist_pump_timer = maxf(0.0, fist_pump_timer - dt)
	shockwave_cd_left = maxf(0.0, shockwave_cd_left - dt)
	overdrive_cd_left = maxf(0.0, overdrive_cd_left - dt)
	overdrive_left = maxf(0.0, overdrive_left - dt)

	var in_x: float = 0.0
	var in_z: float = 0.0
	var want_jump_hold: bool = false
	var want_jump_just: bool = false
	var want_descend: bool = false
	var want_dodge: bool = false
	var want_limo: bool = false
	var want_shock: bool = false
	var want_overdrive: bool = false

	if allow_input:
		if external_input.is_empty():
			in_x = Input.get_axis("move_left", "move_right")
			in_z = Input.get_axis("move_forward", "move_back")
			want_jump_hold = Input.is_action_pressed("jump_fly")
			want_jump_just = Input.is_action_just_pressed("jump_fly")
			want_descend = Input.is_action_pressed("descend")
			want_dodge = Input.is_action_just_pressed("dodge")
			want_limo = Input.is_action_just_pressed("interact_limo")
			want_shock = Input.is_action_just_pressed("skill_shockwave")
			want_overdrive = Input.is_action_just_pressed("skill_overdrive")
			if Input.is_action_just_pressed("toggle_auto_aim"):
				GameData.auto_aim_heat_vision = not GameData.auto_aim_heat_vision
		else:
			in_x = float(external_input.get("in_x", 0.0))
			in_z = float(external_input.get("in_z", 0.0))
			want_jump_hold = bool(external_input.get("jump_hold", false))
			want_jump_just = bool(external_input.get("jump_just", false))
			want_descend = bool(external_input.get("descend", false))
			want_dodge = bool(external_input.get("dodge", false))
			want_limo = bool(external_input.get("interact_limo", false))
			want_shock = bool(external_input.get("shock", false))
			want_overdrive = bool(external_input.get("overdrive", false))

	if want_limo:
		requested_limo_toggle.emit()

	# While seated inside Stretch Lincoln Limo, WorldDirector drives the limo & syncs player position!
	if in_limo:
		if want_dodge or want_jump_just:
			requested_limo_toggle.emit()
		return

	if shield_sphere != null:
		shield_sphere.visible = shield_ready
		if shield_ready:
			shield_sphere.rotation.y += dt * 1.6
	if overdrive_sphere != null:
		overdrive_sphere.visible = overdrive_left > 0.0

	if want_shock and GameData.has_shockwave() and shockwave_cd_left <= 0.0:
		shockwave_cd_left = GameData.get_shockwave_cooldown()
		fist_pump_timer = 0.65
		AudioMgr.play_sfx("shockwave", -2.5, 0.05)
		triggered_shockwave.emit(global_position + Vector3(0.0, 1.0, 0.0), GameData.get_shockwave_radius())

	if want_overdrive and GameData.has_overdrive() and overdrive_cd_left <= 0.0:
		overdrive_cd_left = GameData.get_overdrive_cooldown()
		overdrive_left = GameData.get_overdrive_duration()
		iframes_left = maxf(iframes_left, overdrive_left)
		AudioMgr.play_sfx("jackpot", -3.0, 0.03)

	var od_mult: float = 1.55 if overdrive_left > 0.0 else 1.0
	var slow_mult: float = 0.52 if slow_timer > 0.0 else 1.0
	var move_spd: float = GameData.get_forward_speed() * od_mult * slow_mult

	var wish_xz: Vector2 = Vector2(in_x, in_z)
	if wish_xz.length_squared() > 1.0:
		wish_xz = wish_xz.normalized()

	# Head-Tilt Matrix Dodge / Directional Dash [Shift / Right Click]
	if want_dodge and dodge_cd_left <= 0.0:
		dodge_cd_left = GameData.get_dodge_cooldown()
		iframes_left = maxf(iframes_left, GameData.get_dodge_iframes())
		head_tilt_anim = 1.0
		head_tilt_dir = 1.0 if randf() > 0.5 else -1.0
		fist_pump_timer = 0.55
		var dash_dir: Vector2 = wish_xz.normalized() if wish_xz.length_squared() > 0.04 else Vector2(sin(facing_yaw), cos(facing_yaw)) * -1.0
		vel.x = dash_dir.x * move_spd * 2.25
		vel.z = dash_dir.y * move_spd * 2.25
		AudioMgr.play_sfx("dodge", -3.5, 0.08)

	var accel_rate: float = 5.5 if head_tilt_anim > 0.35 else 13.0
	vel.x = lerpf(vel.x, wish_xz.x * move_spd, 1.0 - exp(-accel_rate * dt))
	vel.z = lerpf(vel.z, wish_xz.y * move_spd, 1.0 - exp(-accel_rate * dt))

	# Smoothly rotate model_root to face movement direction (or laser target when firing!)
	var horiz_spd: float = Vector2(vel.x, vel.z).length()
	if is_firing_laser:
		var to_l: Vector3 = laser_target_world - global_position
		if Vector2(to_l.x, to_l.z).length_squared() > 0.1:
			facing_yaw = atan2(-to_l.x, -to_l.z)
	elif horiz_spd > 0.65:
		# Remember -Z is model forward, so velocity (vx, vz) corresponds to yaw = atan2(-vx, -vz)!
		facing_yaw = atan2(-vel.x, -vel.z)
	if model_root != null:
		model_root.rotation.y = lerp_angle(model_root.rotation.y, facing_yaw, 1.0 - exp(-14.0 * dt))

	# Vertical Y: 3D Cape Skyscraper Flight vs Ground/Multi-Jump
	var flying_capable: bool = GameData.can_fly_3d() or overdrive_left > 0.0
	if flying_capable:
		var max_h: float = maxf(24.0, GameData.get_fly_max_height())
		var target_vy: float = 0.0
		if want_jump_hold:
			target_vy = 13.5 * od_mult
		elif want_descend:
			target_vy = -14.0 * od_mult
		elif position.y > floor_h + 0.35:
			target_vy = sin(anim_time * 3.2) * 0.55
		vel.y = lerpf(vel.y, target_vy, 1.0 - exp(-8.5 * dt))
		position += vel * dt
		position.y = clampf(position.y, floor_h, max_h)
	else:
		if want_jump_just and jumps_used < GameData.get_max_jumps():
			vel.y = 11.8 + float(GameData.get_talent_lv("mob_airjump")) * 1.6
			jumps_used += 1
			AudioMgr.play_sfx("dodge", -7.0, 0.12)
			if body_pivot != null:
				body_pivot.scale = Vector3(0.86, 1.18, 0.86)
		var grav: float = 28.0
		if want_jump_hold and vel.y < 0.0 and GameData.get_talent_lv("mob_airjump") >= 2:
			grav = 9.5
		vel.y -= grav * dt
		position += vel * dt
		if position.y <= floor_h:
			position.y = floor_h
			vel.y = 0.0
			jumps_used = 0

	var in_air_flight: bool = flying_capable and (position.y > floor_h + 0.45)
	if flight_trail != null:
		flight_trail.emitting = in_air_flight or head_tilt_anim > 0.25 or overdrive_left > 0.0

	_animate_character_rig(dt, horiz_spd, in_air_flight)
	_update_laser_visuals()


func _animate_character_rig(dt: float, horiz_spd: float, in_super_flight: bool) -> void:
	if body_pivot == null:
		return
	body_pivot.scale = body_pivot.scale.lerp(Vector3.ONE, 1.0 - exp(-12.0 * dt))

	var move_factor: float = clampf(horiz_spd / 10.5, 0.0, 1.6)
	var stride_phase: float = anim_time * (4.0 + 7.5 * move_factor)

	if in_super_flight:
		var pitch_fwd: float = clampf(move_factor * 0.42, 0.12, 0.62)
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, -pitch_fwd, 1.0 - exp(-9.0 * dt))
		body_pivot.rotation.z = lerpf(body_pivot.rotation.z, 0.0, 1.0 - exp(-9.0 * dt))
		if leg_l != null and leg_r != null:
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.22, 1.0 - exp(-8.0 * dt))
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.35, 1.0 - exp(-8.0 * dt))
		if arm_l != null and arm_r != null:
			arm_r.rotation.x = lerpf(arm_r.rotation.x, 2.55, 1.0 - exp(-10.0 * dt))
			arm_l.rotation.x = lerpf(arm_l.rotation.x, 2.35 if is_firing_laser else -0.35, 1.0 - exp(-10.0 * dt))
	else:
		var lean_z: float = head_tilt_dir * head_tilt_anim * 0.28
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, -0.08 * move_factor, 1.0 - exp(-10.0 * dt))
		body_pivot.rotation.z = lerpf(body_pivot.rotation.z, lean_z, 1.0 - exp(-12.0 * dt))
		body_pivot.position.y = 0.88 + absf(sin(stride_phase)) * 0.055 * move_factor

		if leg_l != null and leg_r != null:
			var leg_amp: float = 0.68 * move_factor
			leg_l.rotation.x = sin(stride_phase) * leg_amp
			leg_r.rotation.x = -sin(stride_phase) * leg_amp

		if arm_l != null and arm_r != null:
			arm_l.rotation.x = -sin(stride_phase) * 0.55 * move_factor
			if fist_pump_timer > 0.0:
				arm_r.rotation.x = lerpf(arm_r.rotation.x, 2.65, 1.0 - exp(-16.0 * dt))
				arm_r.rotation.z = lerpf(arm_r.rotation.z, -0.22, 1.0 - exp(-16.0 * dt))
			else:
				arm_r.rotation.x = sin(stride_phase) * 0.55 * move_factor
				arm_r.rotation.z = lerpf(arm_r.rotation.z, 0.0, 1.0 - exp(-10.0 * dt))

	if head_pivot != null:
		var target_head_z: float = head_tilt_dir * head_tilt_anim * 0.65
		var target_head_y: float = -head_tilt_dir * head_tilt_anim * 0.38
		head_pivot.rotation.z = lerpf(head_pivot.rotation.z, target_head_z, 1.0 - exp(-18.0 * dt))
		head_pivot.rotation.y = lerpf(head_pivot.rotation.y, target_head_y, 1.0 - exp(-18.0 * dt))
		head_pivot.rotation.x = lerpf(head_pivot.rotation.x, 0.25 if in_super_flight else 0.0, 1.0 - exp(-10.0 * dt))

	if tie_pivot != null:
		tie_pivot.rotation.z = sin(anim_time * 10.0) * 0.06 * move_factor
		tie_pivot.rotation.x = 0.08 + move_factor * 0.14
	if cape_node != null and cape_node.visible:
		var base_flap: float = 0.18 + move_factor * 0.22 if not in_super_flight else 0.12
		cape_node.rotation.x = base_flap + sin(anim_time * 15.0) * 0.10


func _update_laser_visuals() -> void:
	if not is_firing_laser or not GameData.has_heat_vision() or is_dead or in_limo:
		_hide_lasers()
		return
	var origin_l: Vector3 = eye_l.global_position if eye_l != null else (global_position + Vector3(-0.07, 1.65, 0.0))
	var origin_r: Vector3 = eye_r.global_position if eye_r != null else (global_position + Vector3(0.07, 1.65, 0.0))
	_place_beam(beam_l, origin_l, laser_target_world)
	_place_beam(beam_r, origin_r, laser_target_world)
	if beam_hit_light != null:
		beam_hit_light.visible = true
		beam_hit_light.global_position = laser_target_world + Vector3(0.0, 0.25, 0.0)


func _place_beam(beam: MeshInstance3D, p0: Vector3, p1: Vector3) -> void:
	if beam == null:
		return
	var diff: Vector3 = p1 - p0
	var dist: float = diff.length()
	if dist < 0.2:
		beam.visible = false
		return
	beam.visible = true
	var mid: Vector3 = (p0 + p1) * 0.5
	var up_dir: Vector3 = diff / dist
	var ref_v: Vector3 = Vector3.RIGHT if absf(up_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x_axis: Vector3 = up_dir.cross(ref_v).normalized()
	var z_axis: Vector3 = x_axis.cross(up_dir).normalized()
	beam.global_transform = Transform3D(Basis(x_axis, up_dir * dist, z_axis), mid)


func _hide_lasers() -> void:
	if beam_l != null:
		beam_l.visible = false
	if beam_r != null:
		beam_r.visible = false
	if beam_hit_light != null:
		beam_hit_light.visible = false


func receive_attack(raw_damage: float, can_deflect: bool = true) -> String:
	if is_dead:
		return "ignored"
	if iframes_left > 0.0 or overdrive_left > 0.0:
		return "ignored"

	if can_deflect and randf() < GameData.get_bullet_deflect_chance():
		iframes_left = 0.15
		fist_pump_timer = 0.45
		AudioMgr.play_sfx("ricochet", -3.0, 0.10)
		return "deflected"

	if shield_ready:
		shield_ready = false
		shield_timer = 0.0
		iframes_left = 0.55
		AudioMgr.play_sfx("ricochet", -2.0, 0.06)
		shield_broken.emit()
		return "shielded"

	var dmg: float = raw_damage * (1.0 - GameData.get_damage_reduction())
	hp = maxf(0.0, hp - dmg)
	iframes_left = 0.45
	if body_pivot != null:
		body_pivot.scale = Vector3(1.24, 0.78, 1.24)

	if hp <= 0.0:
		is_dead = true
		_hide_lasers()
		AudioMgr.play_sfx("hurt", -1.5, 0.04)
		player_died.emit()
		return "died"

	AudioMgr.play_sfx("hurt", -3.5, 0.08)
	return "damaged"
