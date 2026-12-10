extends SceneTree

var frame_idx: int = 0
var main_inst: Node3D = null
var world: Node3D = null
var ui: CanvasLayer = null
var gdata: Node = null


func _initialize() -> void:
	gdata = root.get_node_or_null("GameData")
	if gdata != null:
		gdata.call("reset_all_progress")

	var sc: PackedScene = load("res://scenes/main.tscn") as PackedScene
	main_inst = sc.instantiate() as Node3D
	root.add_child(main_inst)


func _process(_dt: float) -> bool:
	if world == null and main_inst != null:
		world = main_inst.get_node_or_null("WorldDirector") as Node3D
		ui = main_inst.get_node_or_null("GameUI") as CanvasLayer
		if world != null:
			world.set("capture_override_mode", true)

	if world == null or ui == null or gdata == null:
		frame_idx += 1
		return false

	# Phase 1 (0..18): Title Screen at White House with Stretch Lincoln Limo parked behind!
	if frame_idx == 18:
		ui.call("_on_play_pressed")

	# Phase 2A (19..54): Driving the Stretch Armored Lincoln Limousine through Open City Blocks while Bomb Ticks!
	if frame_idx >= 19 and frame_idx < 55:
		var turn_n: bool = frame_idx >= 38
		world.set("capture_input", {
			"in_x": 0.65 if turn_n else 1.0,
			"in_z": -1.0 if turn_n else -0.35,
			"jump_hold": false,
			"jump_just": false,
			"descend": false,
			"dodge": false,
			"interact_limo": false,
			"shock": false,
			"overdrive": false,
		})

	# Phase 2B (55..84): Action Bailout [F] out of speeding Lincoln Limo! Navigating alleys, traps & rooftop sniper lasers on foot!
	if frame_idx >= 55 and frame_idx < 85:
		var bail_now: bool = (frame_idx == 55)
		if frame_idx == 57:
			# Detonate driverless limo right ahead for dramatic action verification!
			world.set("limo_bomb_timer", 0.15)
		world.set("capture_input", {
			"in_x": 0.85,
			"in_z": -0.85,
			"jump_hold": frame_idx >= 66 and frame_idx <= 72,
			"jump_just": frame_idx == 66,
			"descend": false,
			"dodge": frame_idx == 74,
			"interact_limo": bail_now,
			"shock": false,
			"overdrive": false,
		})

	# Phase 3 (85..109): 4-Branch Superman Talent Tree & Receipt!
	if frame_idx == 85:
		gdata.set("total_runs", 4)
		gdata.set("best_distance", 342.0)
		gdata.set("last_receipt", {
			"distance_m": 342.0,
			"dist_cash": 1120,
			"mic_jackpot": 640,
			"pickup_cash": 780,
			"graze_cash": 450,
			"bounty_cash": 390,
			"sponsor_cash": 180,
			"total_cash": 3560,
			"mics_reached": 1,
		})
		gdata.call("add_funds", 28000)
		var upgrade_list: Array[String] = [
			"def_suit", "def_suit", "def_shield", "def_regen", "def_steel", "def_steel",
			"mob_shoes", "mob_shoes", "mob_headtilt", "mob_airjump", "mob_cape_fly", "mob_cape_fly", "mob_cape_fly",
			"pow_shockwave", "pow_shockwave", "pow_heatvision", "pow_heatvision", "pow_melt", "pow_overdrive",
			"eco_mic", "eco_merch", "eco_viral", "eco_magnet", "eco_magnet",
		]
		for tid: String in upgrade_list:
			gdata.call("buy_talent", tid)
		ui.call("show_tree_screen", true)

	# Phase 4 (110..174): Awakened SUPERMAN soaring over 3D City Skyscrapers, melting Rooftop Snipers, Street Mechs & Alien UFOs toward the Podium Plaza!
	if frame_idx == 110:
		ui.call("_on_play_pressed")
		world.call("_on_player_toggle_limo") # Step out & take to the skies!
		world.set("next_podium_stage", 2)
		world.call("_populate_city_stage_contents", 2)
		world.call("_spawn_orbital_strike")
		var p_sup: Node3D = world.get("player") as Node3D
		p_sup.position = Vector3(28.0, 14.5, -28.0)

	if frame_idx >= 111:
		world.set("capture_input", {
			"in_x": 0.72,
			"in_z": -0.72,
			"jump_hold": frame_idx < 145,
			"jump_just": false,
			"descend": frame_idx >= 152,
			"dodge": frame_idx == 135,
			"interact_limo": false,
			"shock": frame_idx == 150,
			"overdrive": frame_idx == 114,
		})

	frame_idx += 1
	return false


func _finalize() -> void:
	if gdata != null:
		gdata.call("reset_all_progress")
