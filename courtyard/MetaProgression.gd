# MetaProgression.gd — Autoload. Système de méta-progression (sauvegarde permanente, crédits, armurerie).
extends Node

const SAVE_PATH := "user://dustline_meta.save"

var credits := 0
var unlocked_weapons := {"m4": true, "ak": false, "awp": false, "deagle": false}

func _ready() -> void:
	load_data()

func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		var data := {
			"credits": credits,
			"unlocked_weapons": unlocked_weapons
		}
		file.store_string(JSON.stringify(data))

func load_data() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file != null:
			var json = JSON.new()
			if json.parse(file.get_as_text()) == OK:
				var data: Dictionary = json.get_data()
				credits = int(data.get("credits", 0))
				var uw = data.get("unlocked_weapons", {})
				for k in unlocked_weapons.keys():
					if uw.has(k):
						unlocked_weapons[k] = bool(uw[k])

func add_run_rewards(floor_reached: int, kills: int) -> void:
	var earned := floor_reached * 150 + kills * 50
	credits += earned
	save_data()

func unlock_weapon(weapon_id: String, cost: int) -> bool:
	if credits >= cost and not unlocked_weapons.get(weapon_id, false):
		credits -= cost
		unlocked_weapons[weapon_id] = true
		save_data()
		return true
	return false
