## (G)lobal tool functions.
## [br][br]
## Completely static Swiss Army Knife. No Autoload required!
@tool
class_name G
extends Object

## The path to the project settings where the auto scale is stored
const AUTO_SCALE_SETTING_PATH:String = "coldrock/toolbox/auto_scale_content"

## Advanced check for editor mode. Also queries the [DisplayServer]'s name if we are
## running in "headless" mode. Many [code]@tool[/code] scripts might to want to stop being active
## if in headless mode (as no editor will be visible anyways).
static var is_editor_context = Engine.is_editor_hint() or DisplayServer.get_name() == "headless"


## [color=red]DO NOT INSTANTIATE THIS CLASS.[/color][br]
## This is a static utility class. Calling [code]G.new()[/code] will crash the game in debug mode.
func _init() -> void:
	push_error("FATAL: G is a static class and must not be instantiated!")
	assert(false, "Architecture Violation: Do not instantiate G. Use the static methods.")


#region persistent memory
static var _mem:Dictionary = {}


## Remember any value under a specified [param key] name for later use.[br]
## Most common pattern for this a scene change where you want to keep some
## setting or variable and carry it over to the new scene where you can [method recall] it.
static func remember(key:String, value:Variant) -> void:
	_mem[key] = value


## Recall a value stored with [method remember] or receive a [param default]
## if the value is not in memory.
static func recall(key:String, default:Variant = null) -> Variant:
	return _mem.get(key, default)


## Similar to [method recall] but it will automatically remove the value from
## memory after returning it (keeps the RAM clean).
static func recall_and_forget(key:String, default:Variant = null) -> Variant:
	var rv:Variant = _mem.get(key, default)
	_mem.erase(key)
	return rv


## Check whether a specified memory [param key] exists.
static func has_memory(key:String) -> bool:
	return _mem.has(key)
#endregion

#region utility methods
## [color=orange]awaitable[/color][br]
## Convenience for [code]await get_tree().create_timer(secs).timeout[/code].
static func delay(secs:float) -> void:
	var tree:=Engine.get_main_loop() as SceneTree
	if tree:
		await tree.create_timer(secs).timeout


## [color=orange]awaitable[/color][br]
## Convenience for [code]await get_tree().process_frame[/code].[br]
## Requires a [param node] node to ensure it is actually part of the tree.
static func wait_for_scene(node:Node) -> bool:
	if !node || !node.is_inside_tree():
		return false
	await node.get_tree().process_frame
	return true


## [color=orange]awaitable[/color][br]
## Await the safe-rendering time for embedded windows (takes up to 3 frames in Godot).
static func wait_for_window(window:Window) -> void:
	for i in 3:
		await G.wait_for_scene(window)


## Call remove_child and queue_free() on all children of [param node].[br]
## This function detects whether [param node] is a [Container].[br]
## [param remove_instant] also does a [code]node.remove_child(child)[/code]
## and not only a [code].queue_free()[/code] on each child.
static func clear_children(node:Node, remove_instant:bool = true) -> void:
	for child in node.get_children():
		if remove_instant: 
			node.remove_child(child)
		child.queue_free()


## Let a control steal the focus and trap it.[br]
## Trapping means, all navigation paths of the control are locked
## and point back to the control. So the user can not leave focus,
## neither with the Tab key nor with Arrow keys.[br]
## [color=orange]NOTE:[/color] If you created the node dynamically,
## make sure it is already added to the tree via [method Node.add_child]
## as grabbing the focus only works for nodes that are part of a tree.
static func lock_focus_to(to:Control) -> void:
	var path:NodePath = to.get_path()
	to.focus_next = path
	to.focus_previous = path
	to.focus_neighbor_top = path
	to.focus_neighbor_bottom = path
	to.focus_neighbor_left = path
	to.focus_neighbor_right = path
	to.grab_focus()


## Find a specified node type ([param parent_type]) anywhere in the tree above.[br]
## If found, the node is returned, otherwise [code]null[/code] is returned.
static func find_parent(myself:Node, parent_type) -> Node:
	var p:Node = myself.get_parent()
	while p != null:
		if is_instance_of(p, parent_type) and is_instance_valid(p):
			return p
		p = p.get_parent()
	return null


## Find all children of a specified node type ([param child_type]) anywhere in the tree
## children of [param myself]. This function collects all children of the specified type,
## regardless of their nesting depth and returns an [Array] of them.
static func find_children(myself:Node, child_type) -> Array[Node]:
	var results:Array[Node] = []
	for child in myself.get_children():
		if is_instance_of(child, child_type):
			results.append(child)
		results.append_array(find_children(child, child_type))
	return results
#endregion

#region screenshots
## Offers methods to retrieve a screenshot image, raw data or even save a screenshot to disk.
class screenshot:
	## [color=orange]awaitable[/color][br]
	## Grabs the raw pixel data of the main root viewport.
	## Must be awaited to ensure the rendering pipeline has finished the current frame.
	static func get_image() -> Image:
		await RenderingServer.frame_post_draw
		var tree := Engine.get_main_loop() as SceneTree
		var rv:Image = tree.root.get_texture().get_image()
		return rv


	## [color=orange]awaitable[/color][br]
	## Grabs a screenshot and immediately pushes it to VRAM so it can be drawn.
	static func get_texture() -> ImageTexture:
		var img:Image = await get_image()
		var rv:ImageTexture = ImageTexture.create_from_image(img)
		return rv


	## [color=orange]awaitable[/color][br]
	## Takes a screenshot of the main window and saves it to the specified path.
	## Supported formats are .png, .jpg or .webp.
	static func save_to_disk(path:String) -> void:
		var image:Image = await get_image()
		await Task.run(func(img:Image, file_path:String):
			if file_path.ends_with(".png"):
				img.save_png(file_path)
			elif file_path.ends_with(".jpg"):
				img.save_jpg(file_path)
			elif file_path.ends_with(".webp"):
				img.save_webp(file_path)
		, [image, path]).finished
#endregion

#region screen
## Gets information about the physical screen (the computer monitor).
class screen:
	## Returns the absolute OS X coordinate of the physical monitor's top-left corner.
	static var x:float:
		get:
			var idx:int = DisplayServer.window_get_current_screen()
			var rv:float = float(DisplayServer.screen_get_position(idx).x)
			return rv
	## Returns the absolute OS Y coordinate of the physical monitor's top-left corner.
	static var y:float:
		get:
			var idx:int = DisplayServer.window_get_current_screen()
			var rv:float = float(DisplayServer.screen_get_position(idx).y)
			return rv
	## Returns the physical pixel width of the current monitor.
	static var width:float:
		get:
			var idx:int = DisplayServer.window_get_current_screen()
			var rv:float = float(DisplayServer.screen_get_size(idx).x)
			return rv
	## Returns the physical pixel height of the current monitor.
	static var height:float:
		get:
			var idx:int = DisplayServer.window_get_current_screen()
			var rv:float = float(DisplayServer.screen_get_size(idx).y)
			return rv
	## Returns the horizontal center of the physical monitor in absolute OS coordinates.
	static var hcenter:float:
		get:
			var rv:float = x + (width * 0.5)
			return rv
	## Returns the vertical center of the physical monitor in absolute OS coordinates.
	static var vcenter:float:
		get:
			var rv:float = y + (height * 0.5)
			return rv
#endregion

#region game window
## Holds information about the game window (the window, the current game is running in).
class window:
	## Returns the absolute X position of the OS window on the user desktop.
	static var x:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var rv:float = float(tree.root.position.x)
			return rv
	## Returns the absolute Y position of the OS window on the user desktop.
	static var y:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var rv:float = float(tree.root.position.y)
			return rv
	## Returns the width of the OS window client area.
	static var width:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var rv:float = float(tree.root.size.x)
			return rv
	## Returns the height of the OS window client area.
	static var height:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var rv:float = float(tree.root.size.y)
			return rv
	## Returns the horizontal center of the OS window client area.
	static var hcenter:float:
		get:
			var rv:float = width * 0.5
			return rv
	## Returns the vertical center of the OS window client area.
	static var vcenter:float:
		get:
			var rv:float = height * 0.5
			return rv
	## Returns the width of the OS window including borders/decorations.
	static var width_with_borders:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var rv:float = float(tree.root.get_size_with_decorations().x)
			return rv
	## Returns the height of the OS window including titlebar and borders.
	static var height_with_borders:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var rv:float = float(tree.root.get_size_with_decorations().y)
			return rv
#endregion

#region camera
## [color=orange]2D only![/color][br]
## Holds information about the 2D camera.
class camera2D:
	## Returns the width of the area the camera currently sees (factoring in zoom).
	static var width:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var cam:Camera2D = tree.root.get_camera_2d()
			if not cam:
				var rv:float = tree.root.get_visible_rect().size.x
				return rv
			var rv:float = tree.root.get_visible_rect().size.x / cam.zoom.x
			return rv
	## Returns the height of the area the camera currently sees (factoring in zoom).
	static var height:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var cam:Camera2D = tree.root.get_camera_2d()
			if not cam:
				var rv:float = tree.root.get_visible_rect().size.y
				return rv
			var rv:float = tree.root.get_visible_rect().size.y / cam.zoom.y
			return rv
	## Returns the horizontal center of the camera in world coordinates.
	static var hcenter:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var cam:Camera2D = tree.root.get_camera_2d()
			if not cam:
				var rv:float = tree.root.get_visible_rect().size.x * 0.5
				return rv
			var rv:float = cam.global_position.x
			return rv
	## Returns the vertical center of the camera in world coordinates.
	static var vcenter:float:
		get:
			var tree := Engine.get_main_loop() as SceneTree
			var cam:Camera2D = tree.root.get_camera_2d()
			if not cam:
				var rv:float = tree.root.get_visible_rect().size.y * 0.5
				return rv
			var rv:float = cam.global_position.y
			return rv
	## Returns the left edge of the camera in world coordinates.
	static var left_edge:float:
		get:
			var rv:float = hcenter - (width * 0.5)
			return rv
	## Returns the right edge of the camera in world coordinates.
	static var right_edge:float:
		get:
			var rv:float = hcenter + (width * 0.5)
			return rv
	## Returns the top edge of the camera in world coordinates.
	static var top_edge:float:
		get:
			var rv:float = vcenter - (height * 0.5)
			return rv
	## Returns the bottom edge of the camera in world coordinates.
	static var bottom_edge:float:
		get:
			var rv:float = vcenter + (height * 0.5)
			return rv
#endregion

#region build detection
## Holds detection methods for runtime mode (IDE or not, DEBUG or not).
class build:
	## Returns [code]true[/code] if this is running as a standalone exe (without IDE).
	static var is_export:bool = not OS.has_feature("editor")
	## Returns [code]true[/code] if this is [i]either[/i] running in the editor [i]or[/i]
	## as export build but with the [code]Debug[/code] flag set to true.
	static var is_release:bool = not OS.is_debug_build()
#endregion

#region platform detection
## Holds information about the platform we are running on (mobile, desktop, etc)
class platform:
	## Returns [code]true[/code] on Android and iOS.
	static var is_os_mobile:bool  = OS.get_name() == "Android" or OS.get_name() == "iOS"
	## Returns [code]true[/code] on a BSD/Linux distribution.
	static var is_os_bsd:bool     = OS.get_name() == "FreeBSD" or OS.get_name() == "NetBSD" or OS.get_name() == "OpenBSD" or OS.get_name() == "BSD"
	## Returns [code]true[/code] on any Linux system (incl. [member is_os_bsd]).
	static var is_os_linux:bool   = OS.get_name() == "Linux" or is_os_bsd
	## Returns [code]true[/code] on Windows.
	static var is_os_windows:bool = OS.get_name() == "Windows"
	## Returns [code]true[/code] on a Mac.
	static var is_os_mac:bool     = OS.get_name() == "macOS"
	## Returns [code]true[/code] when running in a browser.
	static var is_os_browser:bool = OS.get_name() == "Web"
	## Returns [code]true[/code] on any Desktop system ([member is_os_windows],
	## [member is_os_mac], [member is_os_linux])
	static var is_os_desktop:bool = is_os_windows or is_os_mac or is_os_linux
	
	static var _computer_name:String = ""
	
	## Returns the [param local computer name].[br]
	## If it could not be retrieved, the [param local username] is returned.[br]
	## If also the local username fails, [code]"Unknown"[/code] is returned.
	static func get_computer_name() -> String:
		if not _computer_name.is_empty():
			return _computer_name
		_computer_name = OS.get_environment("COMPUTERNAME")
		if _computer_name != "":
			return _computer_name
		_computer_name = OS.get_environment("HOSTNAME")
		if _computer_name != "":
			return _computer_name
		var linux_hostname_path = "/proc/sys/kernel/hostname"
		if FileAccess.file_exists(linux_hostname_path):
			var file = FileAccess.open(linux_hostname_path, FileAccess.READ)
			if file:
				_computer_name = file.get_as_text().strip_edges()
				if _computer_name != "":
					return _computer_name
		if FileAccess.file_exists("/etc/hostname"):
			var file = FileAccess.open("/etc/hostname", FileAccess.READ)
			if file:
				_computer_name = file.get_as_text().strip_edges()
				if _computer_name != "":
					return _computer_name
		_computer_name = OS.get_environment("USER") # Linux/macOS
		if _computer_name == "":
			_computer_name = OS.get_environment("USERNAME") # Windows Fallback
		_computer_name = _computer_name if _computer_name != "" else "Unknown"
		return _computer_name
#endregion

#region device content scaling
## Reads the project settings and applies scaling if auto-scale is enabled.[br]
## [color=orange]NOTE:[/color] Since G is no longer an Autoload, you must call this manually in your boot scene!
static func check_content_scaling(window:Window = null) -> void:
	var do_auto_scale:bool = ProjectSettings.get_setting(AUTO_SCALE_SETTING_PATH, true)
	if do_auto_scale:
		apply_device_scaling(window)


## Applies automatic UI scaling based on the device's physical screen DPI.[br]
## This calculates a scaling factor relative to a base DPI of 96 (standard desktop)
## and applies a safety multiplier for mobile devices to ensure touch targets remain accessible (fat fingers).[br][br]
## [color=orange]NOTE:[/color] You must call this function manually within the new window's context or pass a [param window].
static func apply_device_scaling(window:Window = null) -> void:
	if !window:
		var tree:=Engine.get_main_loop() as SceneTree
		if tree:
			window = tree.root
	if !window:
		return
	const BASE_DPI:float = 96.0
	var current_dpi:float = DisplayServer.screen_get_dpi()
	if current_dpi <= 0:
		current_dpi = BASE_DPI
	var scale_factor:float = current_dpi / BASE_DPI
	if platform.is_os_mobile:
		scale_factor *= 1.2
	print("UI Scaling applied: DPI=%s | Factor=%s" % [current_dpi, scale_factor])
	window.content_scale_factor = scale_factor
#endregion

#region daemons
static var _daemons:Array[Node] = []

## Creates a new daemon instance of the given type and adds it to the root viewport.[br]
## If a daemon of this type already exists, the existing instance is returned instead.[br]
## [param type] The class script or type to instantiate.[br]
## [param name] The required unique name for the daemon node.
static func create_daemon(type:Variant, name:String) -> Node:
	var rv:Node = get_daemon(type)
	if rv:
		return rv
	if !type:
		return null
	var tree := Engine.get_main_loop() as SceneTree
	if !tree:
		return null
	var instance:Variant = type.new()
	if !(instance is Node):
		push_error("Tried to create a non-Node type class as daemon")
		if instance is Object:
			instance.free()
		return null
	rv = instance as Node
	if name.is_empty():
		push_error("Daemons must have a name. Empty string supplied")
		rv.free()
		return null
	rv.name = name
	_daemons.append(rv)
	tree.root.add_child(rv)
	return rv


## Removes a specific daemon instance from the scene tree and frees it.[br]
## [param daemon] The node instance to remove.[br]
## Returns true if the daemon was found and removed, false otherwise.
static func remove_daemon(daemon:Node) -> bool:
	if !daemon:
		return false
	if _daemons.has(daemon):
		_daemons.erase(daemon)
		var tree := Engine.get_main_loop() as SceneTree
		if tree && daemon.is_inside_tree():
			tree.root.remove_child(daemon)
		daemon.queue_free()
		return true
	return false


## Removes a daemon by its class type.[br]
## [param type] The class script or type of the daemon to remove.[br]
## Returns true if a daemon of this type was found and removed.
static func remove_daemon_by_type(type:Variant) -> bool:
	var rv:Node = get_daemon(type)
	if rv:
		return remove_daemon(rv)
	return false


## Retrieves an active daemon instance by its class type.[br]
## [param type] The class script or type to look for.[br]
## Returns the daemon [Node] if found, or null if it doesn't exist.
static func get_daemon(type:Variant) -> Node:
	for d:Node in _daemons:
		if is_instance_of(d, type):
			return d
	return null
#endregion

#region random translation
# Caches discovered valid translation keys per base key.[br]
# Format: { "GREETING": ["GREETING_01", "GREETING_05"] }
static var _translate_key_cache:Dictionary = {}

## Clears the translation key cache.[br]
## Useful if the language changes at runtime and you need to re-evaluate missing keys.
static func clear_translation_cache() -> void:
	_translate_key_cache.clear()


## [color=orange]awaitable[/color][br]
## Finds all valid translation keys for [param base_key] using [param digits] and returns a random one.[br]
## This is useful for random greetings, curses or just a random "tip of the day" in your game.[br]
## Heavy discovery is offloaded to a background thread using [Task].[br]
## [color=orange]NOTE:[/color] The [param base_key] is [code]"NPC/GREETING"[/code] 
## if your key in the [b]csv[/b] file reads[br]
## [code]"NPC/GREETING_01"[/code],[br]
## [code]"NPC/GREETING_02"[/code],[br]
## [code]"NPC/GREETING_03"[/code]...
static func translate_random(base_key:String, digits:int = 2) -> String:
	if digits <= 0:
		push_error("G.translate_random: digits must be > 0.")
		return base_key
	if not _translate_key_cache.has(base_key):
		var res:Variant = await Task.run(_discover_translation_keys, [base_key, digits]).finished
		if res == null:
			return base_key
		_translate_key_cache[base_key] = res as Array[String]
	var cached_keys:Array[String] = _translate_key_cache[base_key]
	if cached_keys.is_empty():
		return base_key
	var rand_idx:int = randi() % cached_keys.size()
	var rv:String = TranslationServer.translate(cached_keys[rand_idx])
	return rv


## Internal worker function to brute-force available translation keys.[br]
## Runs on a background thread via [Task].
static func _discover_translation_keys(_t:Task.AsyncTask, base_key:String, digits:int) -> Array[String]:
	var rv:Array[String] = []
	var max_val:int = int(pow(10.0, float(digits)))
	for i in range(max_val):
		if _t.is_cancelled:
			break
		var test_key:String = base_key + "_" + str(i).pad_zeros(digits)
		if TranslationServer.translate(test_key) != test_key:
			rv.append(test_key)
	return rv
#endregion
