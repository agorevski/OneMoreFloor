extends RefCounted

var path: String
var _valid_primary := false


func _init(filename: String) -> void:
	path = ProjectSettings.globalize_path(filename)


func load_data(defaults: Dictionary, valid: Callable) -> Dictionary:
	for source in [path, path + ".bak"]:
		if not FileAccess.file_exists(source):
			continue
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(source)) != OK:
			continue
		if _normalize(parser.data, defaults) and valid.call(parser.data):
			_valid_primary = source == path
			return parser.data
	return defaults


func _normalize(value: Variant, schema: Dictionary) -> bool:
	if not value is Dictionary:
		return false
	for key in schema:
		if not value.has(key):
			return false
		var item: Variant = value[key]
		match typeof(schema[key]):
			TYPE_DICTIONARY:
				if not _normalize(item, schema[key]):
					return false
			TYPE_INT:
				if not (item is float or item is int) or not (0 <= item and item <= 9007199254740991 and item == int(item)):
					return false
				value[key] = int(item)
			_:
				if typeof(item) != typeof(schema[key]):
					return false
	return true


func save_data(data: Dictionary) -> bool:
	var pending := path + ".new"
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return false
	# Keep the known-good backup intact when recovering a damaged primary.
	if _valid_primary:
		if DirAccess.copy_absolute(path, path + ".bak.new") != OK:
			return false
		if DirAccess.rename_absolute(path + ".bak.new", path + ".bak") != OK:
			return false
	if DirAccess.rename_absolute(pending, path) != OK:
		return false
	_valid_primary = true
	return true
