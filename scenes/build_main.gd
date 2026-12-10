extends SceneTree


func _initialize() -> void:
	var root_node: Node3D = Node3D.new()
	root_node.name = "Main"
	var main_script: Script = load("res://scripts/main.gd") as Script
	root_node.set_script(main_script)

	var world_node: Node3D = Node3D.new()
	world_node.name = "WorldDirector"
	var world_script: Script = load("res://scripts/world_director.gd") as Script
	world_node.set_script(world_script)
	root_node.add_child(world_node)

	var ui_node: CanvasLayer = CanvasLayer.new()
	ui_node.name = "GameUI"
	var ui_script: Script = load("res://scripts/ui_hud_and_tree.gd") as Script
	ui_node.set_script(ui_script)
	root_node.add_child(ui_node)

	_pack_and_save(root_node, "res://scenes/main.tscn")


func _set_owner_recursive(node: Node, root_owner: Node) -> void:
	for child: Node in node.get_children():
		child.owner = root_owner
		if child.scene_file_path == "":
			_set_owner_recursive(child, root_owner)


func _count_nodes(node: Node) -> int:
	var c: int = 1
	for child: Node in node.get_children():
		if child.scene_file_path == "":
			c += _count_nodes(child)
		else:
			c += 1
	return c


func _pack_and_save(root_node: Node, save_path: String) -> void:
	_set_owner_recursive(root_node, root_node)
	var expected: int = _count_nodes(root_node)
	var packed: PackedScene = PackedScene.new()
	if packed.pack(root_node) != OK:
		push_error("Failed to pack main.tscn")
		quit(1)
		return
	var test_inst: Node = packed.instantiate()
	var got: int = _count_nodes(test_inst)
	test_inst.free()
	root_node.free()
	if got < expected:
		push_error("Nodes dropped during pack: expected %d, got %d" % [expected, got])
		quit(1)
		return
	var err: Error = ResourceSaver.save(packed, save_path)
	if err != OK:
		push_error("Failed to save %s: %d" % [save_path, err])
		quit(1)
		return
	print("[BUILT SCENE] ", save_path, " nodes=", got)
	quit(0)
