extends Button

func show_dialog(txt : String):
	OS.alert(txt, "PackShop Installer")

func remove_recursive(directory: String) -> void:
	for dir_name in DirAccess.get_directories_at(directory):
		remove_recursive(directory.path_join(dir_name))
	for file_name in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file_name))

	DirAccess.remove_absolute(directory)

func _pressed() -> void:
	
	# Find File
	get_parent().get_node("FileDialogUninstall").show()
	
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
	
	print("opening game dir to check for override")
	print(game_dir)
	
	if game_dir_obj.file_exists("override.cfg"):
		
		print("file found!")
		
		var file = FileAccess.get_file_as_string(game_dir + "/override.cfg")
		print(file)
		if file.find('PackShop="*user://packshop_mod/packshop_main.gd"') != -1:
			print("found in file")
			file = file.replace('PackShop="*user://packshop_mod/packshop_main.gd"', "")
			print(file)
			var file_opened = FileAccess.open(game_dir + "/override.cfg", FileAccess.WRITE)
			file_opened.store_string(file)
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
		show_dialog("Couldn't find data folder for Choicer Voicer.")
		return
	app_dir = DirAccess.open(app_data + "YeahMaybe")
	if not app_dir.dir_exists("ChoicerVoicer"):
		show_dialog("Couldn't find data folder for Choicer Voicer.")
		return
	app_dir = DirAccess.open(app_data + "YeahMaybe/ChoicerVoicer")
	if app_dir.dir_exists("packshop_mod"):
		remove_recursive(app_data + "YeahMaybe/ChoicerVoicer/packshop_mod")
		
	show_dialog("PackShop has been uninstalled! Thanks for checking it out.")
	get_tree().quit()
	
func _ready() -> void:
	get_parent().get_node("FileDialogUninstall").current_dir = OS.get_executable_path()
	
	var user_dir = OS.get_user_data_dir()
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
	var app_dir = DirAccess.open(app_data)
	if not app_dir.dir_exists("YeahMaybe"):
		return
	app_dir = DirAccess.open(app_data + "YeahMaybe")
	if not app_dir.dir_exists("ChoicerVoicer"):
		return
	app_dir = DirAccess.open(app_data + "YeahMaybe/ChoicerVoicer")
	if app_dir.dir_exists("packshop_mod"):
		disabled = false
		get_parent().get_node("Install").disabled = true
