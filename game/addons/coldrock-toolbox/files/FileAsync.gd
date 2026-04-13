## Async file operation methods.
## [br][br]
## [color=orange]Note: This is a static utility class and should not be instantiated.[/color]
class_name FileAsync
extends Object


#region json
## [color=orange]awaitable[/color][br]
## Read the contents of a text file and parse [color=lightblue]json[/color].[br]
## If an error occurs, [code]null[/code] is returned.
static func read_json(path:String) -> Variant:
	return await Task.run(func(task, path):
		if not FileAccess.file_exists(path):
			return null
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return null
		var text := file.get_as_text()
		file.close()
		var json := JSON.new()
		if json.parse(text) != OK:
			return null
		return json.data
	, path).finished


## [color=orange]awaitable[/color][br]
## Writes the specified [color=lightblue]data[/color] to a text file
## as [color=lightblue]json[/color] string.[br]
## The [color=lightblue]data[/color] object must be of a type that
## is accepted by [method JSON.stringify] (like a [color=lightblue]Dictionary[/color]).
static func write_json(path:String, data:Variant, pretty:=true
) -> bool:
	return await Task.run(func(task, path, data, pretty):
		#await _ensure_path(path)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return false
		var json := JSON.stringify(data, "\t" if pretty else "")
		file.store_string(json)
		file.close()
		return true
	, [path, data, pretty]).finished
#endregion


#region text
## [color=orange]awaitable[/color][br]
## Reads the entire contents of the specified file to a string.[br]
## No formatting is performed.
static func read_text(path:String) -> String:
	return await Task.run(func(task, path):
		return FileAccess.get_file_as_string(path)
	, path).finished


## [color=orange]awaitable[/color][br]
## Reads the entire contents of the specified file into a string array
## line by line.[br]
## If an error occurs, an empty array is returned.
static func read_text_array(path:String, ignore_empty_lines:bool = true
) -> PackedStringArray:
	return await Task.run(func(task, path, ignore_empty_lines):
		var result := PackedStringArray()
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return result
		while not file.eof_reached():
			var line = file.get_line().strip_edges()
			if !ignore_empty_lines || line != "":
				result.append(line)
		file.close()
		return result
	,[path, ignore_empty_lines]).finished


## [color=orange]awaitable[/color][br]
## Writes the specified [param string_or_array] to a text file.[br]
## In case you supply a (string-)array, the contents are written line-by-line.[br]
## No additional formatting is performed.
static func write_text(path:String, string_or_array
) -> bool:
	return await Task.run(func(task, path, string_or_array):
		DirAsync.create_tree(path, true)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return false
		if string_or_array is String:
			file.store_string(string_or_array)
		elif string_or_array is Array:
			for line in string_or_array:
				file.store_line(str(line))
		else:
			file.close()
			return false
		file.close()
		return true
	, [path, string_or_array]).finished
#endregion

#region binary
## [color=orange]awaitable[/color][br]
## Reads the entire contents of the specified file to a [PackedByteArray].[br]
## If an error occurs, an empty array is returned.
static func read_binary(path:String, cryptkey:String=""
) -> PackedByteArray:
	return await Task.run(func(task, path, cryptkey):
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return PackedByteArray()
		var data := file.get_buffer(file.get_length())
		file.close()
		_encrypt_buffer(data, cryptkey)
		return data
	, [path, cryptkey]).finished


## [color=orange]awaitable[/color][br]
## Reads a string written through [method write_binary_string] back
## to a string from a binary file.
static func read_binary_text(path:String, cryptkey:String=""
) -> String:
	return await Task.run(func(task, path, cryptkey):
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return ""
		var data := file.get_buffer(file.get_length())
		file.close()
		_encrypt_buffer(data, cryptkey)
		return data.get_string_from_utf8()
	, [path, cryptkey]).finished


## [color=orange]awaitable[/color][br]
## Reads a string written through [method write_binary_string] back
## to a string array from a binary file.
static func read_binary_text_array(
	path:String, 
	cryptkey:String="", 
	ignore_empty_lines:bool = true
) -> PackedStringArray:
	return await Task.run(func(task, path, ignore_empty_lines, cryptkey):
		var result := PackedStringArray()
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return result
		var data := file.get_buffer(file.get_length())
		file.close()
		_encrypt_buffer(data, cryptkey)
		result = data.get_string_from_utf8().split("\n", !ignore_empty_lines)
		return data.get_string_from_utf8()
	, [path, ignore_empty_lines, cryptkey]).finished


## [color=orange]awaitable[/color][br]
## Reads a json object written through [method write_binary_json] back
## to a string from a binary file.
static func read_binary_json(path:String, cryptkey:String=""
) -> Variant:
	return await Task.run(func(task, path, cryptkey):
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return null
		var data := file.get_buffer(file.get_length())
		file.close()
		_encrypt_buffer(data, cryptkey)
		var json := JSON.new()
		if json.parse(data.get_string_from_utf8()) != OK:
			return null
		return json.data
	, [path, cryptkey]).finished


## [color=orange]awaitable[/color][br]
## Writes the specified PackedByteArray to a file, optionally encrypted.
static func write_binary(path:String, data:PackedByteArray, cryptkey:String=""
) -> bool:
	return await Task.run(func(task, path, data, cryptkey):
		DirAsync.create_tree(path, true)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return false
		_encrypt_buffer(data, cryptkey)
		file.store_buffer(data)
		file.close()
		return true
	, [path, data, cryptkey]).finished


## [color=orange]awaitable[/color][br]
## Writes the specified string as binary to the specified file,
## optionally encrypted.[br]
## This is a convenience shortcut to encrypt any string data.[br]
## Symmetrically to [method write_text], this method supports either
## a [String] or an [Array] to be supplied through [param string_or_array].
static func write_binary_text(path:String, string_or_array, cryptkey:String=""
) -> bool:
	return await Task.run(func(task, path, string_or_array, cryptkey):
		DirAsync.create_tree(path, true)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return false
		var data := ""
		if string_or_array is String:
			data = string_or_array
		elif string_or_array is Array:
			data = "\n".join(string_or_array)
		else:
			file.close()
			return false
		var bin := data.to_utf8_buffer()
		_encrypt_buffer(bin, cryptkey)
		file.store_buffer(bin)
		file.close()
		return true
	, [path, string_or_array, cryptkey]).finished


## [color=orange]awaitable[/color][br]
## Converts the specified object to a json string and 
## writes it as binary to the specified file,
## optionally encrypted.[br]
## This is a convenience shortcut to encrypt any json data.
static func write_binary_json(path:String, data:Variant, cryptkey:String=""
) -> bool:
	return await Task.run(func(task, path, data, cryptkey):
		DirAsync.create_tree(path, true)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			return false
		var json := JSON.stringify(data)
		var bin := json.to_utf8_buffer()
		_encrypt_buffer(bin, cryptkey)
		file.store_buffer(bin)
		file.close()
		return true
	, [path, data, cryptkey]).finished


static func _encrypt_buffer(buffer:PackedByteArray, cryptkey:String
) -> void:
	if cryptkey == "": 
		return
	var key_idx: int = 1
	var i: int = 0
	var key_len: int = cryptkey.length()
	while i < buffer.size():
		var byte: int = buffer[i]
		# Zeichen von vorne und hinten aus dem Key holen
		var key: int = cryptkey.unicode_at(key_idx - 1)
		var endkey: int = cryptkey.unicode_at(key_len - key_idx)
		# XOR-Verschlüsselung
		var crypted: int = byte ^ key ^ endkey
		buffer[i] = crypted & 0xFF
		i += 1
		key_idx += 1
		if key_idx > key_len:
			key_idx = 1
#endregion

#region AES encryption
## [color=orange]awaitable[/color][br]
## Reads an AES encrypted file that has been saved through
## [method write_aes_encrypted].[br]
## Internally the data is written through Godot's [ConfigFile] class.
## This method is an async wrapper around it so it's awaitable.[br]
## [color=lightblue][b]This is the strongest encryption 
## Godot has to offer out-of-the-box.[/b][/color][br][br]
## [b]A NOTE on the [i]return value[/i] of this function:[/b][br]
## As this is a [Variant] type, 2 things can happen:[br]
## - It returns a [Dictionary] if you [i]saved a [Dictionary][/i] through [method write_aes_encrypted][br]
## - It returns a [ConfigFile] instance if you [i]saved a [ConfigFile][/i] through [method write_aes_encrypted][br]
static func read_aes_encrypted(path:String, cryptkey:String=""
) -> Variant:
	return await Task.run(func(task, path, cryptkey):
		var config:ConfigFile = ConfigFile.new()
		var err:Error
		if cryptkey == "":
			err = config.load(path)
		else:
			err = config.load_encrypted_pass(path, cryptkey)
		if err != Error.OK:
			return null
		var native := config.get_value("__coldrock__", "native", false)
		if native: return config.get_value("aes", "data")
		else: return config
	, [path, cryptkey]).finished


## [color=orange]awaitable[/color][br]
## Writes an AES encrypted file that can be read back through
## [method read_aes_encrypted].[br]
## Internally the data is written through Godot's [ConfigFile] class.
## This method is an async wrapper around it so it's awaitable.[br]
## [color=lightblue][b]This is the strongest encryption 
## Godot has to offer out-of-the-box.[/b][/color][br][br]
## [b]A NOTE on the [i]data[/i] parameter:[/b][br]
## As this is a [Variant] type, you have 2 choices:[br]
## - Send [i]any[/i] [Dictionary] to be saved, or[br]
## - Send an instance of the [ConfigFile] class[br]
## Both are accepted and restored accordingly when you call
## [method read_aes_encrypted].[br]
static func write_aes_encrypted(path:String, data:Variant, cryptkey:String=""
) -> bool:
	return await Task.run(func(task, path, data, cryptkey):
		var err:Error
		var config:ConfigFile
		if data is ConfigFile: 
			config = data
		else: 
			config = ConfigFile.new()
			config.set_value("__coldrock__", "native", true)
			config.set_value("aes", "data", data)
		DirAsync.create_tree(path, true)
		if cryptkey == "":
			err = config.save(path)
		else:
			err = config.save_encrypted_pass(path, cryptkey)
		return (err == Error.OK)
	, [path, data, cryptkey]).finished

#endregion
