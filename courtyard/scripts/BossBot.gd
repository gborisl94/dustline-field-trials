# BossBot.gd — Classe du Boss tactique pour les étages multiples de 5 (500 PV, taille x1.4, dégâts x2, barrage de tir).
class_name BossBot
extends FieldBot

var is_boss := true

func _ready() -> void:
	super._ready()
	health = 500.0
	# Modifie la taille du modèle et du collider pour le rendre imposant
	scale = Vector3(1.35, 1.35, 1.35)
	slot = 2 # Équipé d'un AWP / Arme lourde

func _shoot_visible_target() -> bool:
	# Attaque spéciale : Barrage de tir rapide (tire deux coups de suite)
	var first_res = super._shoot_visible_target()
	if first_res and is_instance_valid(target):
		super._shoot_visible_target()
	return first_res

func take_hit(damage: float, attacker: Node3D, headshot: bool = false) -> void:
	# Dégâts x2 subis par le boss atténués ou appliqués normalement selon le souhait (ici dégâts infligés par le boss x2, ses PV sont de 500)
	super.take_hit(damage, attacker, headshot)
	if health <= 0:
		FloorManager.persistent_money += 5000
		game.notify("BOSS VAINCU  /  + $5,000 BONUS", 4.0)
