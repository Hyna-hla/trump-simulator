extends Node3D

var world: WorldDirector = null
var ui: GameUI = null


func _ready() -> void:
	world = get_node_or_null("WorldDirector") as WorldDirector
	if world == null:
		world = WorldDirector.new()
		world.name = "WorldDirector"
		add_child(world)

	ui = get_node_or_null("GameUI") as GameUI
	if ui == null:
		ui = GameUI.new()
		ui.name = "GameUI"
		add_child(ui)

	ui.bind_world(world)
	ui.start_run_clicked.connect(func() -> void:
		world.start_new_run()
	)
