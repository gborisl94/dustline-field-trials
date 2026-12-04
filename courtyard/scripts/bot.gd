class_name FieldBot
extends CharacterBody3D

const Layout = preload("res://scripts/layout.gd")
const Weapons = preload("res://scripts/weapons.gd")
const Models = preload("res://scripts/models.gd")
const Aim = preload("res://scripts/bot_aim.gd")
const OperatorRig = preload("res://scripts/operator_rig.gd")
var game: Node3D
var team := 1
var index := 0
var health := 100.0
var slot := 1
var ammo := 30
var cooldown := 0.0
var reload_left := 0.0
var think_left := 0.0
var reaction := 0.0
var burst_left := 3
var burst_pause := 0.0
var contact_age := 0.0
var burst_shots := 0
var higher_aim := false
var aim_sample := 0.0
var tracking_sample := 0.0
var target: Node3D
var last_seen := Vector3.ZERO
var memory := 0.0
var heard := 0.0
var path := PackedVector3Array()
var path_goal := Vector3(999, 0, 999)
var mission := Vector3.ZERO
var look_goal := Vector3.ZERO
var guard_look := Vector3.ZERO
var role := "ATTACK"
var route: Array[Vector3] = []
var stuck_time := 0.0
var progress_at := Vector3.ZERO
var progress_left := 0.4
var travel := 0.0
var shots := 0
var step