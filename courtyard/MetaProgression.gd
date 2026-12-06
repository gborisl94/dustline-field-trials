# MetaProgression.gd — Autoload. Système de méta-progression (sauvegarde permanente, crédits, armurerie, arbre de compétences).
extends Node

const SAVE_PATH := "user://dustline_meta.save"

var credits := 0
var unlocked_weapons := {"m4": true, "ak": false, "awp": false, "deagle": false}

# Niveaux de compétences permanentes
var skills := {
	"max_hp": 0,    # +20 PV par niveau
	"speed": 0,     # +10% vitesse par niveau
	"reload": 0     # -10% temps de rechargement par niveau
}

func _ready() -> void:
	load_data()

func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		var data := {
			"credits": credits,
			"unlocked_weapons": unlocked_weapons,
			"skills": skills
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
				var sk = data.get("skills", {})
				for k in skills.keys():
					if sk.has(k):
						skills[k] = int(sk[k])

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

func upgrade_skill(skill_id: String, cost: int) -> bool:
	if credits >= cost and skills.has(skill_id) and skills[skill_id] < 5:
		credits -= cost
		skills[skill_id] += 1
		save_data()
		return true
	return false

# Bonus appliqués au joueur au début de chaque run
func get_bonus_hp() -> float:
	return float(skills.get("max_hp", 0)) * 20.0

func get_bonus_speed() -> float:
	return 1.0 + float(skills.get("speed", 0)) * 0.10

func get_reload_mult() -> float:
	return maxf(0.5, 1.0 - float(skills.get("reload", 0)) * 0.10)
