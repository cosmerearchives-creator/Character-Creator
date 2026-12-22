extends RefCounted

var root: String

func _init(path := "user://profiles"):
	root = path

func prepare() -> Error:
	for folder in ["characters", "packs"]:
		var result := DirAccess.make_dir_recursive_absolute(root.path_join(folder))
		if result != OK:
			return result
	return OK

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	return parser.data

func save_record(record: Dictionary) -> Error:
	var id = record.get("id")
	if not id is String or not id.is_valid_identifier() or record.get("schema") != 1:
		return ERR_INVALID_DATA
	if not record.get("ruleset") is String or not record.get("choices") is Dictionary:
		return ERR_INVALID_DATA
	var path := root.path_join("characters").path_join(id + ".json")
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var ok := file.store_string(JSON.stringify(record, "\t"))
	file.close()
	if not ok or read(path + ".tmp").is_empty():
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(path + ".tmp", path)

func records() -> Array:
	var result := []
	for filename in DirAccess.get_files_at(root.path_join("characters")):
		if filename.ends_with(".json"):
			var data := read(root.path_join("characters").path_join(filename))
			if data.get("schema") != 1 or not data.get("choices") is Dictionary:
				result.append({"name":"Unreadable or unsupported file · " + filename})
			else:
				result.append(data)
	return result
