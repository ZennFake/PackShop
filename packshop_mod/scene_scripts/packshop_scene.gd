## // SPRITE // ##
extends CanvasLayer

## // VARIABLES // ## 

var path : String = "user://packshop_mod/"
var debug = OS.has_feature("editor")

# sorry i barely use these
const GAME_ID = 20674
var API_LINK = "https://gamebanana.com/apiv11/Game/" + str(GAME_ID)

var active_download = false
var active_manager : HTTPRequest

var download_progress = 0
var download_size = 0
var downloaded_this_session = 0
var downloading_file = 0

var total_queue = 0
var queue = []

var current_page = 1
var page_count = 0
var loading_page = false
var active_section = ""

var current_file

var setup = false

var version = "1.1.0"

## // CONNECTIONS // ##

func _return_to_menu():
	visible = false
	
	var current_child = get_tree().root.get_node("World").get_node("PrimaryCapsule").get_child(0)
	if current_child:
		current_child.visible = true
	get_tree().root.get_node("World").process_mode = Node.PROCESS_MODE_INHERIT

## // FUNCTIONS // ##

## -- UPDATE ROUTINE ## 

func check_update():
	
	var request = HTTPRequest.new()
	add_child(request)
	request.request("https://raw.githubusercontent.com/ZennFake/PackShop/refs/heads/main/version_info%2Cjson")
	
	var response = await request.request_completed
	var result = response[0]
	var body = response[3]
	if result != HTTPRequest.RESULT_SUCCESS:
		print("COULDNT GET UPDATE INFO")
		return
	var info : Dictionary = JSON.parse_string(body.get_string_from_utf8())
	
	print(info)
	
	if info.has("Version"):
		if info["Version"] != version:
			print("UPDATE NOWWWW")
			$"Container2/Update".visible = true
			$"VersionUpdateInfo".visible = true
			$"VersionUpdateInfo/MarginContainer/VersionInfo/MarginContainer/VBoxContainer/VersionLabel".text = "Version " + info["Version"] + " is available. This is version " + version
			$"VersionUpdateInfo/MarginContainer/VersionInfo/MarginContainer/VBoxContainer/LblRef".text = info["Changelog"]
	
			# setup menu (god i am so sorry)
			
			get_window().files_dropped.connect(func(files):
				if not $"VersionUpdateInfo/MarginContainer/InstallInstructions".visible:
					return
				var file : String = files[0]
				var dir = DirAccess.open("user://")
				if not file.ends_with(".zip"):
					OS.alert("Update files aren't zipped, make sure to drop the zip in!", "PackShop Update Manager")
					return
				var succ = _unzip_file(file, "user://packshop_mod_new")
				if not succ:
					OS.alert("Couldn't unzip file. You can replace update files manually in your user/appdata directory.", "PackShop Update Manager")
					return
				remove_recursive(OS.get_user_data_dir() + "/packshop_mod")
				dir.rename("packshop_mod_new", "packshop_mod")
				OS.alert("Updated! Restart your game.", "PackShop Update Manager")
				get_tree().quit()
				)
			
			var image = Image.new()
			image.load(path + "assets/drag_files.png")
			
			$"Container2/Update".button_clicked.connect(func():
				$"VersionUpdateInfo".visible = true
				$"VersionUpdateInfo/MarginContainer/InstallInstructions".visible = false
				$"VersionUpdateInfo/MarginContainer/VersionInfo".visible = true
				)
			
			var drag = ImageTexture.create_from_image(image)
			$"VersionUpdateInfo/MarginContainer/InstallInstructions/MarginContainer/VBoxContainer/DragFiles".texture = drag
			$"VersionUpdateInfo/MarginContainer/InstallInstructions/MarginContainer/VBoxContainer/BtnCancel".button_clicked.connect(func():
				$"VersionUpdateInfo".visible = false
				)
			$"VersionUpdateInfo/MarginContainer/InstallInstructions/MarginContainer/VBoxContainer/BtnReleasePage".button_clicked.connect(func():
				OS.shell_open("https://github.com/ZennFake/PackShop/releases")
				)
			$"VersionUpdateInfo/MarginContainer/VersionInfo/MarginContainer/VBoxContainer/BtnCancel".button_clicked.connect(func():
				$"VersionUpdateInfo".visible = false
				)
			$"VersionUpdateInfo/MarginContainer/VersionInfo/MarginContainer/VBoxContainer/BtnUpdate".button_clicked.connect(func():
				$"VersionUpdateInfo/MarginContainer/InstallInstructions".visible = true
				$"VersionUpdateInfo/MarginContainer/VersionInfo".visible = false
				)
	

## -- PAGE FUNCTIONS -- ##

func update_page_vis():
	$"PageControls/Number/Label".text = str(current_page)
	$"PageControls/ArrowLeft".disabled = current_page == 1
	$"PageControls/ArrowRight".disabled = current_page >= page_count
	print(current_page == 1, current_page >= page_count)

func step_page(back):
	
	if back:
		if current_page > 1:
			current_page -= 1
		else:
			return
	else:
		if current_page < page_count:
			current_page += 1
		else:
			return
	
	update_page_vis()
	$"PageRequest".cancel_request()
	load_section()
	$"ScrollContainer".set_v_scroll(0)
	
func load_section():
	if active_section == "Recent":
		_request_recent()
	elif active_section == "Installed":
		_request_installed()
	elif active_section == "Search":
		_search()
	
func switch_section(new_section):
	
	current_page = 1
	update_page_vis()
	active_section = new_section
	$"ColorRect/Title".text = "Pack Shop Channel • " + new_section
	load_section()
	

## -- PACKSHOP FUNCTIONS -- ##

# Thank you random github user
func remove_recursive(directory: String) -> void:
	for dir_name in DirAccess.get_directories_at(directory):
		remove_recursive(directory.path_join(dir_name))
	for file_name in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file_name))

	DirAccess.remove_absolute(directory)

func _show_notif(title, desc):
	var notif_packed : PackedScene = load(path + "scenes/notification.tscn")
	var notif = notif_packed.instantiate()
	get_tree().root.add_child.call_deferred(notif)
	
	notif.tree_entered.connect(func():
		notif.layer = 92
		var node : ColorRect = notif.get_node("ButtonCV")
		node.get_node("Title").text = title
		node.get_node("Desc").text = desc
		if not visible:
			node.get_node("Open").visible = true
		var tween = get_tree().create_tween()
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_EXPO)
		tween.tween_property(node, "position", Vector2(961, 12), .5)
		await get_tree().create_timer(5).timeout
		tween = get_tree().create_tween()
		tween.set_ease(Tween.EASE_IN)
		tween.set_trans(Tween.TRANS_CIRC)
		tween.tween_property(node, "position", Vector2(961, -62), 1)
		await tween.finished
		notif.queue_free()
		)

func _mod_state(mod_id, mod_name):
	
	if downloading_file == mod_id:
		return 1
	
	for item in queue:
		if item[2] == mod_id:
			return 1
	
	var dir = DirAccess.open("user://game/packs_voice/")
	
	if dir.dir_exists(mod_name.validate_filename() + " (" + str(int(mod_id)) + "_PackShop)"):
		return 2
	
	return 0

func _unzip_file(unzipping, final_location):
	var reader = ZIPReader.new()
	var err = reader.open(unzipping)
	if err != OK:
		_show_notif("Error", "Failed to open zip file")
		$"Container/Title".text += " - Failed"
		DirAccess.remove_absolute(unzipping)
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

func _get_download_info(mod_id):
	var download_link = HTTPRequest.new()
	add_child(download_link)
	
	var final_download_link : String
	var final_download_size : int
	# get download link
	#print("https://gamebanana.com/apiv7/Mod/" + str(int(mod_id)) + "?_csvProperties=_aFiles")
	download_link.request("https://gamebanana.com/apiv7/Mod/" + str(int(mod_id)) + "?_csvProperties=_aFiles")
	var response = await download_link.request_completed
	var result = response[0]
	var body = response[3]
	if result != HTTPRequest.RESULT_SUCCESS:
		print("COULDNT GET LINK")
		return
	body = JSON.parse_string(body.get_string_from_utf8())
	download_link.queue_free()
	if not body or not body.has("_aFiles") or not body["_aFiles"]:
		return ["", 0]
	#print(body)
	# pick one with highest downloads
	var index_with_most = 0
	var cur_highest = 0
	for part in body["_aFiles"]:
		if part["_nDownloadCount"] > cur_highest:
			cur_highest = part["_nDownloadCount"]
			index_with_most = body["_aFiles"].find(part)
	final_download_link = body["_aFiles"][index_with_most]["_sDownloadUrl"]
	final_download_size = body["_aFiles"][index_with_most]["_nFilesize"]
	if not final_download_link:
		_show_notif("Error", "Download link not found.")
		return [null, null]
		
	return [final_download_link, final_download_size]

func _add_to_queue(mod_tile, mod_id):
	
	$"Container/Title".visible = true
	$"Container/ModImage".visible = true
	
	var image = mod_tile.get_node("TextureRect").texture
	var mod_name = (mod_tile.get_node("Name").text).validate_filename()
	
	total_queue += 1
	queue.append([image, mod_name, mod_id])

func _retrieve_info_from_data_table(data_table):
	var id = data_table["_idRow"]
	var mod_name = data_table["_sName"]
	var creator_name = data_table["_aSubmitter"]["_sName"]
	var image = "https://images.gamebanana.com/img/ss/mods/" + data_table["_aPreviewMedia"]["_aImages"][0]["_sFile530"]
	
	return [id, mod_name, creator_name, image]

func _handle_mod(id, mod_name, creator_name, image, use_webp):
	
	var new_tile = $"ScrollContainer/GridContainer/BasePack".duplicate()
	new_tile.get_node("Name").text = mod_name
	new_tile.get_node("Creator").text = creator_name
	new_tile.visible = true
	new_tile.name = "ActiveTile"
	$"ScrollContainer/GridContainer".add_child(new_tile)
	
	var image_request = HTTPRequest.new()
	add_child(image_request)
	
	var cert := X509Certificate.new()
	cert.load(path + "certs/cacert.crt")
	image_request.set_tls_options(TLSOptions.client(cert))
	#print(image)
	image_request.request(image)
	
	image_request.request_completed.connect(func(result, _response_code, _headers, body):
		if result != HTTPRequest.RESULT_SUCCESS or not new_tile or not new_tile.has_node("TextureRect"):
			image_request.queue_free.call_deferred()
			return
			
			
		var image_object = Image.new()
		var error
		
		if use_webp:
			error = image_object.load_webp_from_buffer(body)
		else:
			error = image_object.load_jpg_from_buffer(body)
		if error != OK:
			push_error("Couldn't load the image.")

		var texture = ImageTexture.create_from_image(image_object)
		
		new_tile.get_node("TextureRect").texture = texture
		image_request.queue_free.call_deferred()
		)
	
	new_tile.get_node("Button").pressed.connect(func():
		var state = _mod_state(id, mod_name)
		if state == 0:
			_add_to_queue(new_tile, id)
			new_tile.get_node("Button").get_node("Plus").visible = false
			
			if not active_download:
				new_tile.get_node("Button").get_node("Remove").visible = false
				new_tile.get_node("Button").text = "INSTALLING"
			else:
				new_tile.get_node("Button").get_node("Remove").visible = true
		elif state == 1:
			if downloading_file != id:
				for item in queue:
					if item[2] == id:
						queue.remove_at(queue.find(item))
						new_tile.get_node("Button").get_node("Remove").visible = false
						new_tile.get_node("Button").get_node("Plus").visible = true
						total_queue -= 1
		elif state == 2:
			remove_recursive(OS.get_user_data_dir() + "/game/packs_voice/" + mod_name + " (" + str(int(id)) + "_PackShop)")
			new_tile.get_node("Button").get_node("Plus").visible = true
			new_tile.get_node("Button").get_node("Remove").visible = false
		)
	new_tile.get_node("Button").mouse_entered.connect(func():
		$"Hover".play()
		var state = _mod_state(id, mod_name)
		if state == 0:
			new_tile.get_node("Button").get_node("Plus").visible = true
			new_tile.get_node("Button").get_node("Remove").visible = false
			new_tile.get_node("Button").text = ""
		elif state == 1:
			new_tile.get_node("Button").get_node("Plus").visible = false
			new_tile.get_node("Button").get_node("Remove").visible = false
			new_tile.get_node("Button").text = "INSTALLING"
			if downloading_file != id:
				for item in queue:
					print(item)
					if item[2] == id:
						new_tile.get_node("Button").get_node("Remove").visible = true
						new_tile.get_node("Button").text = ""
		elif state == 2:
			new_tile.get_node("Button").get_node("Plus").visible = false
			new_tile.get_node("Button").get_node("Remove").visible = true
			new_tile.get_node("Button").text = ""
		
		var tween = get_tree().create_tween()
		tween.tween_property(new_tile.get_node("Button"), "modulate", Color(1.0, 1.0, 1.0, 1.0), .05)
		)
	new_tile.get_node("Button").mouse_exited.connect(func():
		var tween = get_tree().create_tween()
		tween.tween_property(new_tile.get_node("Button"), "modulate", Color(1.0, 1.0, 1.0, 0.0), .05)
		)
		
	var info = await _get_download_info(id)
	
	if not new_tile or not new_tile.has_node("Size"): return
	
	var size = (info[1] / 1024) / 1024
	if size > 1:
		if size > 1024:
			new_tile.get_node("Size").text = str(size / 1024) + " GB"
		else:
			new_tile.get_node("Size").text = str(size) + " MB"
	else:
		new_tile.get_node("Size").text = "<1 MB"

func _request_individual(mod_id):
	# api.gamebanana.com/Core/Item/Data?itemtype=Mod&itemid=765527&fields=name,Owner().name,Preview().sStructuredDataFullsizeUrl()
	var retrive = HTTPRequest.new()
	add_child(retrive)
	var link = "https://api.gamebanana.com/Core/Item/Data?itemtype=Mod&itemid=" + str(int(mod_id)) + "&fields=name,Owner().name,Preview().sStructuredDataFullsizeUrl()"
	retrive.request(link)
	
	var response = await retrive.request_completed
	var result = response[0]
	var body = response[3]
	if result != HTTPRequest.RESULT_SUCCESS:
		print("COULDNT GET LINK")
		return
	var info = JSON.parse_string(body.get_string_from_utf8())
	
	_handle_mod(int(mod_id), info[0], info[1], info[2], true)
	
	return info


## -- LIVE PAGE FUNCITONS -- ##
	
func _request_recent():
	
	if loading_page != true:
		for node in $"ScrollContainer/GridContainer".get_children():
			if node.name != "BasePack":
				for n in node.get_children(): n.queue_free()
	
	loading_page = true
	
	$"PageRequest".cancel_request()
	var request_link = API_LINK + "/Subfeed?_nPage=" + str(int(current_page)) + "&_sSort=default"
	var errored = $"PageRequest".request(request_link)
	
	if errored:
		loading_page = false
		print("ERROR OCCURED WITH REQUEST")

func _download_mod(image, mod_name, mod_id):
	
	var download_title = $"Container/Title"
	var download_image = $"Container/ModImage"
	
	download_image.texture = image
	download_title.text = mod_name
	
	var download_manager = HTTPRequest.new()
	
	add_child(download_manager)
	
	var download_info = await _get_download_info(mod_id)
	var final_download_link : String = download_info[0]
	var final_download_size : int = download_info[1]
	
	if final_download_link == "":
		active_download = false
		_show_notif("Error", "Couldn't get download link.")
		return
		
	active_manager = download_manager
	download_size = final_download_size
	active_download = true
	
	var cert := X509Certificate.new()
	cert.load(path + "certs/cacert.crt")
	download_manager.set_tls_options(TLSOptions.client(cert))
	
	var location = "user://game/packs_voice/" + mod_name + " (" + str(int(mod_id)) + "_PackShop)"
	current_file = mod_name + " (" + str(int(mod_id)) + "_PackShop).part"
	downloading_file = mod_id
	download_manager.download_file = location + ".part"
	download_manager.use_threads = true
	download_manager.keep_partial_download = false
	download_manager.request(final_download_link)
	print("STARTING DOWNLOAD!!!")
	
	download_manager.request_completed.connect(func(_a, _b, _c, _d):
		_show_notif("Pack Installed", mod_name)
		current_file = null
		downloading_file = 0
		_unzip_file(location + ".part", location)
		DirAccess.remove_absolute(location + ".part")
		active_download = false
		download_manager.queue_free()
		active_manager = null
		downloaded_this_session += 1
		)

func _on_page_load(_result, response_code, _headers, body):
			
	if response_code != 200:
		_show_notif("Error", "Page failed to load.")
		return
	body = JSON.parse_string(body.get_string_from_utf8())
	
	for node in $"ScrollContainer/GridContainer".get_children():
		if node.name != "BasePack":
			node.queue_free()
	loading_page = false
	
	page_count = ceili(body["_aMetadata"]["_nRecordCount"] / body["_aMetadata"]["_nPerpage"])
	$"Container/Pages".text = str(int(body["_aMetadata"]["_nRecordCount"])) + " Packs (" + str(page_count) + " Pages)"
	update_page_vis()
	
	for mod in body["_aRecords"]:
		if mod["_aRootCategory"]["_sName"] != 'Dub Mode': continue
		var info = _retrieve_info_from_data_table(mod)
		_handle_mod(info[0], info[1], info[2], info[3], false)

## -- INSTALLED FUNCTIONS HANDLER -- ##

func _request_installed():
	page_count = 1
	var packs_installed = DirAccess.open("user://game/packs_voice").get_directories()
	var ids_to_load = []
	
	for pack_name in packs_installed:
		if pack_name.ends_with("_PackShop)"):
			var split = pack_name.split("(")
			for s in split:
				if s.ends_with("_PackShop)"):
					ids_to_load.append(s.split("_")[0])
					
	if loading_page != true:
		for node in $"ScrollContainer/GridContainer".get_children():
			if node.name != "BasePack":
				node.queue_free()
	
	loading_page = true
	
	for id in ids_to_load:
		_request_individual(id)
		
	update_page_vis()
	loading_page = false

## -- SEARCH FUNCTION HANDLER -- ##

func _search():
	var to_search = $"Search/Holder/LineEdit".text.uri_encode()
	
	if loading_page != true:
		for node in $"ScrollContainer/GridContainer".get_children():
			if node.name != "BasePack":
				for n in node.get_children(): n.queue_free()
	
	loading_page = true
	#https://gamebanana.com/apiv11/Util/Search/Results?_sModelName=Mod&_sOrder=best_match&_sSearchString=sonic&_idGameRow=20674
	var request_link = "https://gamebanana.com/apiv11/Util/Search/Results?_sModelName=Mod&_sOrder=best_match&_sSearchString=" + to_search + "&_nPage=" + str(int(current_page)) + "&_idGameRow=" + str(int(GAME_ID))
	print(request_link)
	var errored = $"PageRequest".request(request_link)
	
	if errored:
		loading_page = false
		print("ERROR OCCURED WITH REQUEST")
	

func _stop_search(used_esc):
	
	if used_esc:
		$"Search/Holder/LineEdit".text = ""
	else:
		switch_section("Search")
	
	$"Search/Holder/LineEdit".release_focus()
	$"Search".visible = false
	

func _start_search():
	if $"Search".visible: return
	
	$"Search".visible = true
	$"Search/Holder/LineEdit".grab_focus()

## -- MAIN CLIENT STUFF -- ##

func _enter_tree() -> void:
	print("Hi")

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if current_file:
			var dir = DirAccess.open("user://game/packs_voice")
			dir.remove(current_file)
		get_tree().quit() # default behavior

func _ready() -> void:
	
	if setup: return
	setup = true
	
	get_tree().set_auto_accept_quit(false)
	
	process_mode = Node.PROCESS_MODE_ALWAYS
	if debug:
		path = "res://packshop_mod/"
	
	set_process_input(true)
	# load song
	var song = AudioStreamMP3.load_from_file(path + "assets/menu.mp3")
		
	$"Music".stream = song
	$"Music".bus = "Music"
	$"Music".play()
	
	$"Container2/Version".text = version
	
	var hover = AudioStreamWAV.load_from_file(path + "assets/hover.wav")
		
	$"Hover".stream = hover
	$"Hover".bus = "SfxButton"
	
	$"BtnBack".button_clicked.connect(_return_to_menu)
	
	# BIND CONNECTIONS
	$"PageRequest".request_completed.connect(_on_page_load)
	$"PageControls/ArrowRight".pressed.connect(func():
		step_page(false)
		)
	$"PageControls/ArrowLeft".pressed.connect(func():
		step_page(true)
		)
	
	$"Container2/Search".button_clicked.connect(func():
		print("NOT DONE")
		)
	$"Container2/Installed".button_clicked.connect(func():
		switch_section("Installed")
		)
	$"Container2/Recent".button_clicked.connect(func():
		switch_section("Recent")
		)
	$"Container2/Search".button_clicked.connect(func():
		_start_search()
		)
	$"Search".pressed.connect(func():
		_stop_search(true)
		)
		
	$"SubViewport/ModularBackground/SpinDisc".visible = false
	
	# ADD TEXTURES
	var image = Image.new()
	image.load(path + "assets/arrow.png")
	
	var arrow = ImageTexture.create_from_image(image)
	$"PageControls/ArrowRight".set_texture_pressed(arrow)
	$"PageControls/ArrowRight".set_texture_focused(arrow)
	$"PageControls/ArrowRight".set_texture_hover(arrow)
	$"PageControls/ArrowRight".set_texture_normal(arrow)
	$"PageControls/ArrowLeft".set_texture_pressed(arrow)
	$"PageControls/ArrowLeft".set_texture_focused(arrow)
	$"PageControls/ArrowLeft".set_texture_hover(arrow)
	$"PageControls/ArrowLeft".set_texture_normal(arrow)
	
	var image2 = Image.new()
	image2.load(path + "assets/ball.png")
	
	var ball = ImageTexture.create_from_image(image2)
	$"PageControls/Number/TextureRect".texture = ball
	
	var image3 = Image.new()
	image3.load(path + "assets/download.png")
	
	var download = ImageTexture.create_from_image(image3)
	$"ScrollContainer/GridContainer/BasePack/Button/Plus".texture = download
	
	var image4 = Image.new()
	image4.load(path + "assets/remove.png")
	
	var remove = ImageTexture.create_from_image(image4)
	$"ScrollContainer/GridContainer/BasePack/Button/Remove".texture = remove
	
	# Initial Load
	switch_section("Recent")
	load_section()
	check_update()
	_show_notif("Hi", "HIHUIIHIH")

func _process(_dt):
	
	if $"Music".playing != visible:
		$"Music".playing = visible
	$"Container/Queue".text = str(int(downloaded_this_session)) + "/" + str(int(total_queue))
	if active_download and active_manager:
		var current_progress = active_manager.get_downloaded_bytes()
		$"Container/ProgressBar".max_value = download_size
		$"Container/ProgressBar".value = current_progress
		var percentage = roundi(($"Container/ProgressBar".value / $"Container/ProgressBar".max_value) * 100)
		$"Container/Percentage".text = str(percentage) + "%"
	if len(queue) > 0 and not active_download:
		active_download = true
		var queue_info = queue[0]
		print("stepping queue!")
		queue.remove_at(0)
		_download_mod(queue_info[0], queue_info[1], queue_info[2])
		
func _input(event: InputEvent) -> void:
	
	if not event is InputEventKey: return
	
	if event.is_pressed() and event.keycode == KEY_ESCAPE and $"Search".visible:
		_stop_search(true)
	elif event.is_pressed() and event.keycode == KEY_ENTER and $"Search".visible:
		_stop_search(false)
	elif event.is_pressed() and event.keycode == KEY_F12:
		if visible == false:
			visible = true
			get_tree().root.get_node("World").process_mode = Node.PROCESS_MODE_DISABLED
			var current_child = get_tree().root.get_node("World").get_node("PrimaryCapsule").get_child(0)
			if current_child:
				current_child.visible = false
		else:
			_return_to_menu()
	
	
