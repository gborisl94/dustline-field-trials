# FloorManager.gd — Autoload. Gestion des étages (Roguelite tactique).
extends Node

var floor_number := 1
var enemies_multiplier := 1.0

func reset_run() -> void:
	floor_number = 1
	enemies_multiplier = 1.0

func next_floor() -> void:
	floor_number += 1
	enemies_multiplier += 0.25

func summary() -> String:
	return "ÉTAGE %d   |   Difficulté : ×%.2f" % [floor_number, enemies_multiplier]
