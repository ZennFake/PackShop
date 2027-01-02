extends Node

const HOME_SCENE: String = "res://scene/menu/home/menu_home.tscn"
var path : String = "user://packshop_mod/"
var _home : WeakRef
var built = false
var debug = OS.has_feature("editor")

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_node_added)
	get_tree().node_removed.connect(_node_removed)
	print("HIIIIII")
	if debug:
		path = "res://packshop_mod/"

func _node_added(node: Node) -> void:
	if node.scene_file_path == HOME_SCENE: 
		_home = weakref(node) 
		print("MENU FOUND")
	
func _node_removed(node: Node) -> void:
	if node.scene_file_path == HOME_SCENE: 
		built = false

func _process(_delta: float) -> void:
	var home: Node = _home.get_ref() if _home else null
	if home != null and home.is_inside_tree() and built == false:
		print("Lets le build it...")
		inject_menu(home)

func open_packshop():
	print("Entering PackShop")
	
	if not get_tree().root.has_node("Packshop_Runtime"):
		var packshop_packed : PackedScene = load(path + "scenes/packshop_main.tscn")
		var packshop = packshop_packed.instantiate()
		get_tree().root.add_child(packshop)
		packshop.set_script(load(path + "scene_scripts/packshop_scene.gd"))
		packshop._ready()
		packshop.set_process(true)
		packshop.name = "Packshop_Runtime"
		# KILL MENU
	else:
		print("already exists")
		get_tree().root.get_node("Packshop_Runtime").visible = true
	print("PAUSING")
	get_tree().root.get_node("World").process_mode = Node.PROCESS_MODE_DISABLED
	var current_child = get_tree().root.get_node("World").get_node("PrimaryCapsule").get_child(0)
	if current_child:
		current_child.visible = false
	
func inject_menu(home_node : MenuBase):
	
	var button_list : VBoxContainer = home_node.get_node("MarginContainer").get_node("VBoxContainer")
	var button_scene : PackedScene = load(path + "scenes/menu_button.tscn")
	var new_button = button_scene.instantiate()
	var button : ButtonCV = new_button.get_node("BtnPackShop")
	
	button.reparent(button_list)
	button_list.move_child.call_deferred(button, 3)
	button.button_clicked.connect(open_packshop)
	
	built = true
