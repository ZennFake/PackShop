extends Node

var menu_inject
var debug = OS.has_feature("editor")

func _add(path: String, node_name: String) -> Node:
	var node: Node = (load(path) as GDScript).new()
	node.name = node_name
	node.set("co", self)
	add_child(node)
	return node

func _ready() -> void:
	print("loaded")
	DirAccess.make_dir_recursive_absolute("user://packshop_mod")
	var base: String = (get_script() as Script).resource_path.get_base_dir()
	if debug:
		base = "res://packshop_mod/"
		print("Debug")
	menu_inject = _add(base + "/modules/menu_inject.gd", "Ui")
