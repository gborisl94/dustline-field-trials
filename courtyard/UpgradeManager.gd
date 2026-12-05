# UpgradeManager.gd — Autoload. Système d'améliorations roguelite entre les étages.
extends Node

var damage_mult := 1.0
var speed_mult := 1.0
var health_bonus := 0.0

var active_choices: Array = []
var rng := RandomNumberGenerator.new()

const ALL_UPGRADES := [
	{"id": "dmg", "name": "+50% Dégâts", "desc": "Augmente la puissance de feu de vos armes."},
	{"id": "spd", "name": "+20% Vitesse", "desc": "Améliore votre mobilité sur le terrain."},
	{"id": "hp", "name": "+50 PV Max", "desc": "Renforce votre santé maximale et vous soigne."}
]

func reset_run() -> void:
	damage_mult = 1.0
	speed_mult = 1.0
	health_bonus = 0.0
	active_choices.clear()

func generate_choices() -> Array:
	rng.randomize()
	var pool := ALL_UPGRADES.duplicate()
	pool.shuffle()
	active_choices = [pool[0], pool[1], pool[2]]
	return active_choices

func apply_upgrade(index: int) -> void:
	if index < 0 or index >= active_choices.size():
		return
	var choice = active_choices[index]
	match choice["id"]:
		"dmg":
			damage_mult += 0.5
		"spd":
			speed_mult += 0.2
		"hp":
			health_bonus += 50.0
	active_choices.clear()
