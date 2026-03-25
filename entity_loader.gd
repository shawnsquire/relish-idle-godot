extends Node

var entities = {}

func _ready():
	load_all_entities()

func load_all_entities():
	var dir = DirAccess.open("res://entities/")
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if file_name.ends_with(".json"):
				var entity_name = file_name.get_basename()
				var file_path = "res://entities/" + file_name
				var data = load_entity_file(file_path)
				if data:
					entities[entity_name] = data
					print("Loaded entity: ", entity_name)
			file_name = dir.get_next()
		dir.list_dir_end()

func load_entity_file(path: String) -> Dictionary:
	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var parse_result = json.parse(file.get_as_text())
		if parse_result == OK:
			return json.data
		else:
			push_error("JSON parse error in " + path)
	return {}

func get_entity(name: String) -> Dictionary:
	if entities.has(name):
		return entities[name]
	push_error("Unknown entity: " + name)
	return {}
