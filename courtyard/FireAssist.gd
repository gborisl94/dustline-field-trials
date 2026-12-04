# FireAssist.gd — Autoload : tire quand FIRE est maintenu (contourne la capture souris).
extends Node

const Weapons = preload("res://scripts/weapons.gd")


func _physics_process(_dt: float) -> void:
	var g = get_tree().current_scene
	if g == null or g.get("paused") == null:
		return
	if bool(g.get("paused")) or bool(g.get("buy_open")) or str(g.get("phase")) != "LIVE":
		return
	var p = g.get("player")
	if p == null or float(p.health) <= 0.0:
		return
	var held := Input.is_action_pressed("fire")
	var edge := Input.is_action_just_pressed("fire")
	if Weapons.wants_fire(int(p.slot), held, edge):
		p.fire()