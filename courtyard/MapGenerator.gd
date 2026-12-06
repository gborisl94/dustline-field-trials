# MapGenerator.gd — Autoload. Génération procédurale des cartes tactiques (murs, caisses, obstacles) selon l'étage.
extends Node

var rng := RandomNumberGenerator.new()
var dynamic_covers: Array = []

func randomize_floor_layout(floor_num: int) -> void:
	rng.seed = floor_num * 1337 + 42
	dynamic_covers.clear()
	
	# Génère des caisses/obstacles procéduraux aléatoires pour l'étage
	var count := 14 + (floor_num % 5) * 2
	for i in range(count):
		var rx := rng.randi_range(-25, 25)
		var rz := rng.randi_range(-25, 25)
		# Évite de bloquer directement les spawns principaux
		if abs(rx) < 4 and abs(rz) < 20:
			continue
		var rw := rng.randi_range(2, 4)
		var rh := rng.randi_range(2, 4)
		dynamic_covers.append(Rect2(rx, rz, rw, rh))

func get_covers() -> Array:
	return dynamic_covers
