# FloorManager.gd — Autoload. Gestion des étages, de l'argent persistant et des boss roguelite.
extends Node

var floor_number := 1
var enemies_multiplier := 1.0
var persistent_money := 3400

func reset_run() -> void:
	floor_number = 1
	enemies_multiplier = 1.0
	persistent_money = 3400

func next_floor() -> void:
	floor_number += 1
	enemies_multiplier += 0.25

func is_boss_floor() -> bool:
	return floor_number % 5 == 0

func summary() -> String:
	var prefix := "⚡ BOSS FLOOR ⚡" if is_boss_floor() else "ÉTAGE %d"
	if is_boss_floor():
		return "⚡ BOSS FLOOR (NIVEAU %d)   |   Difficulté : ×%.2f" % [floor_number, enemies_multiplier]
	return "ÉTAGE %d   |   Difficulté : ×%.2f" % [floor_number, enemies_multiplier]
