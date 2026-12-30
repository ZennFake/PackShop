extends Button

func show_dialog(txt : String):
	OS.alert(txt, "PackShop Installer")

func _unzip_file(unzipping, final_location):
	var reader = ZIPReader.new()
	var err = reader.open(unzipping)
	if err != OK:
		push_error(err)
		show_dialog("Failed to open unzip mod package.")
		$"Container/Title".text += " - Failed"
		return false
	
	var files = reader.get_files()
	
	for file_path in files:
		var parts = file_path.split("/", true, 1)
		var sub_path = parts[1] if parts.size() > 1 else ""
		var full_dest_path = final_location.path_join(sub_path) if sub_path != "" else final_location
		
		if file_path.ends_with("/"):
			DirAccess.make_dir_recursive_absolute(full_dest_path)
			continue
		
		DirAccess.make_dir_recursive_absolute(full_dest_path.get_base_dir())
		
		var file = FileAccess.open(full_dest_path, FileAccess.WRITE)
		if file:
			var buffer = reader.read_file(file_path)
			file.store_buffer(buffer)
			file.close()
	
	reader.close()
	return true

func _pressed() -> void:
	
	# Find File
	get_parent().get_node("FileDialog").show()
	
func file_picked(path : String):
	
	var dir = path.split("/")
	var game_dir = ""
	for split in dir:
		if dir.find(split) != (len(dir) - 1):
			if dir.find(split) == 0:
				game_dir += split
			else:
				game_dir += "/" + split
	
	var game_dir_obj = DirAccess.open(game_dir)
	var ticks_already = 0
	
	print("opening game dir to check for override")
	print(game_dir)
	
	if game_dir_obj.file_exists("override.cfg"):
		
		print("file found!")
		
		var file = FileAccess.get_file_as_string(game_dir + "/override.cfg")
		print(file)
		if file.find('PackShop="*user://packshop_mod/packshop_main.gd"') != -1:
			ticks_already += 1
		else:
			file += '\nPackShop="*user://packshop_mod/packshop_main.gd"'
			
			var file_opened = FileAccess.open(game_dir + "/override.cfg", FileAccess.WRITE)
			file_opened.store_string(file)
		
	else:
		
		var file_opened = FileAccess.open(game_dir + "/override.cfg", FileAccess.WRITE)
		file_opened.store_string('[autoload]\nPackShop="*user://packshop_mod/packshop_main.gd"')
		file_opened.close()
	
	var user_dir = OS.get_user_data_dir()
	print(user_dir)
	var user_split = user_dir.split("/")
	var app_data = ""
	for split in user_split:
		if split != "Roaming":
			if user_split.find(split) == 0:
				app_data += split
			else:
				app_data += "/" + split
		else:
			break
	app_data += "/Roaming/"
	print(app_data)
	var app_dir = DirAccess.open(app_data)
	if not app_dir.dir_exists("YeahMaybe"):
		show_dialog("Couldn't find data folder for Choicer Voicer, make sure to run the game atleast once before installing!")
		return
	app_dir = DirAccess.open(app_data + "YeahMaybe")
	if not app_dir.dir_exists("ChoicerVoicer"):
		show_dialog("Couldn't find data folder for Choicer Voicer, make sure to run the game atleast once before installing!")
		return
	app_dir = DirAccess.open(app_data + "YeahMaybe/ChoicerVoicer")
	if app_dir.dir_exists("packshop_mod"):
		ticks_already += 1
		if ticks_already == 2:
			show_dialog("PackShop is already installed!")
			return
	else:
		print("res://packshop_mod.zip ", app_data + "YeahMaybe/ChoicerVoicer/packshop_mod")
		var succ = _unzip_file("res://packshop_mod.zip", app_data + "YeahMaybe/ChoicerVoicer/packshop_mod")
		if not succ:
			return
	show_dialog("PackShop has been installed!")
	get_tree().quit()
	
func _ready() -> void:
	get_parent().get_node("FileDialog").current_dir = OS.get_executable_path()
