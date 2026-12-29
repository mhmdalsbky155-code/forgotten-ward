extends Node

# Autoload: player settings that persist between runs.

var settings := {
	"sens": 1.0,
	"stick": 1.0,
	"btn": 1.0,
	"hud": 1.0,
	"vol": 0.9,
	"quality": 1,
	"invert": false,
	"lefty": false
}

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	if not FileAccess.file_exists("user://settings.json"):
		return
	var f := FileAccess.open("user://settings.json", FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) == TYPE_DICTIONARY:
		for k in d.keys():
			if settings.has(k):
				settings[k] = d[k]

func save_settings() -> void:
	var f := FileAccess.open("user://settings.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))
