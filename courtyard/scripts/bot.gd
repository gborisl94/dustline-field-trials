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
var step_clock := 0.0
var blocked_fire := 0.0
var friendly_blocks := 0
var replans := 0
var model: Node3D
var rig := OperatorRig.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = game.match_seed + game.round_number * 800 + index * 917
	collision_layer = 4
	collision_mask = 1 # Agents separate in steering; they never physically jam doorways.
	floor_snap_length = 0.45
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	var packed: PackedScene = Models.ASSETS["ct_operator" if team == 0 else "t_operator"]
	model = packed.instantiate()
	add_child(model)
	Models.prepare(model)
	rig.setup(model)
	rig.clock = index * 0.73
	rig.grounding.next_foot = index % 2
	rotation.y = 0 if team == 1 else PI
	progress_at = position
	think_left = index * 0.018
	set_mission()

func set_mission() -> void:
	if team == 1:
		if index % 3 == 0:
			route = [Vector3(-27, 0, 28), Vector3(-32, 0, 18), Vector3(-32, 0, -10), Layout.SITE_B]
		elif index % 3 == 1:
			route = [Vector3(20, 0, 29), Vector3(28, 0, 18), Vector3(36, 0, 4), Vector3(37, 0, -18), Layout.SITE_A]
		else:
			route = [Vector3(0, 0, 22), Vector3(1, 0, 4), Vector3(14, 0, 0), Vector3(15, 0, -19), Layout.SITE_A]
		mission = Layout.on_floor(route[0])
	else:
		var anchors := [Vector3(-28, 0, -25), Vector3(28, 0, -26), Vector3(1, 0, -19), Vector3(15, 0, -15)]
		mission = Layout.on_floor(anchors[index % 4])
		var lanes := [Vector3(-33, 1.5, -9), Vector3(37, 3.5, -7), Vector3(1, 1.5, 14), Vector3(14, 2.0, 0)]
		look_goal = lanes[index % 4]
		guard_look = look_goal
		role = "ANCHOR"

func eye() -> Vector3:
	return global_position + Vector3.UP * 1.52

func _process(dt: float) -> void:
	rig.animate(dt, self)

func see(other: Node3D) -> bool:
	if other.health <= 0 or other.team == team: return false
	var height := 0.86 if other == game.player and game.player.crouched else 1.30
	var seen_at: Vector3 = other.global_position + Vector3.UP * height
	var delta: Vector3 = seen_at - eye()
	if delta.length() > 58: return false
	var facing := -global_basis.z
	if delta.length() > 7 and facing.dot(delta.normalized()) < 0.22: return false
	var query := PhysicsRayQueryParameters3D.create(eye(), seen_at, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func hear(at: Vector3) -> void:
	if memory <= 0:
		last_seen = at
		heard = 2.0

func path_look_goal() -> Vector3:
	if path.is_empty(): return look_goal
	# Anticipate the route only as far as this corridor actually opens. Blindly
	# looking at the fourth waypoint faces a wall before a tight corner, while
	# movement still follows the first leg. Bound checks to three per think().
	var ahead := mini(3, path.size() - 1)
	while ahead > 0:
		if game.layout.segment_clear(position, path[ahead]): break
		ahead -= 1
	return path[ahead] + Vector3.UP * 1.4

func think() -> void:
	var closest := INF
	var candidate: Node3D = null
	for other in game.actors():
		if see(other):
			var distance := global_position.distance_squared_to(other.global_position)
			if distance < closest:
				closest = distance
				candidate = other
	if candidate != null:
		if target != candidate:
			# Réaction plus lente de loin (closest = distance au carré) et selon la difficulté.
			reaction = rng.randf_range(0.28, 0.54) + sqrt(closest) * 0.012 + Difficulty.reaction_delay()
			contact_age = 0
			higher_aim = false
		target = candidate
		last_seen = candidate.global_position
		memory = 2.2
		look_goal = last_seen + Vector3.UP * 1.3
		game.objective.report_contact(self, last_seen)
	else:
		target = null
		contact_age = 0
		higher_aim = false
	if memory > 0 or heard > 0:
		look_goal = last_seen + Vector3.UP * 1.3
	if not game.bomb_active and team == 1 and not route.is_empty():
		if Vector2(position.x, position.z).distance_to(Vector2(mission.x, mission.z)) < 1.5:
			route.pop_front()
		if not route.is_empty(): mission = Layout.on_floor(route[0])
	var job: Dictionary = game.objective.assignment(self)
	role = str(job.role) if not job.is_empty() else ("CARRIER" if game.objective.carrier == self else ("ANCHOR" if team == 0 else "ATTACK"))
	var destination: Vector3 = job.goal if not job.is_empty() else mission
	if not job.is_empty(): guard_look = job.look
	var committed_defuse: bool = role == "DEFUSE" and (target == null or position.distance_to(last_seen) > 5.0 or game.bomb_left < 9.0)
	if (memory > 0 or heard > 0) and not committed_defuse:
		destination = last_seen
		if target != null and position.distance_to(last_seen) < 30:
			# Short, checked strafes from cover; never continue driving into a wall.
			var side := global_basis.x * (1.0 if (index + int(game.elapsed / 2.4)) % 2 == 0 else -1.0)
			var strafe := position + side * 1.1
			destination = strafe if game.layout.segment_clear(position, strafe) else position
			if health < 32:
				var retreat := position + (position - last_seen).normalized() * 4
				if game.layout.segment_clear(position, retreat): destination = retreat
	# A covering bot responds locally; it does not abandon the device to chase
	# an old contact across the map. Attack routes resume when memory expires.
	if role in ["COVER", "HOLD"] and target == null:
		destination = job.goal
	if destination.distance_to(path_goal) > 0.7 or stuck_time > 0.7:
		path = game.layout.path(position, destination)
		path_goal = destination
		stuck_time = 0.0
		replans += 1
	if target == null and memory <= 0 and heard <= 0 and not path.is_empty():
		look_goal = path_look_goal()
	elif target == null and memory <= 0 and heard <= 0 and (team == 0 or game.bomb_active):
		look_goal = guard_look

func _physics_process(dt: float) -> void:
	if game.paused or health <= 0 or game.phase != "LIVE": return
	cooldown = maxf(0, cooldown - dt)
	reaction = maxf(0, reaction - dt)
	burst_pause = maxf(0, burst_pause - dt)
	blocked_fire = maxf(0, blocked_fire - dt)
	memory = maxf(0, memory - dt)
	heard = maxf(0, heard - dt)