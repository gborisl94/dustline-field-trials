# GameFeel.gd — Autoload. Effets visuels de Game Feel (Shake, étincelles, sang, douilles, flash).
extends Node

var shake_intensity := 0.0
var rng := RandomNumberGenerator.new()

func add_shake(amount: float) -> void:
	shake_intensity = minf(shake_intensity + amount, 0.4)

func _process(dt: float) -> void:
	if shake_intensity > 0.0:
		shake_intensity = maxf(0.0, shake_intensity - dt * 2.5)
		var g = get_tree().current_scene
		if g != null:
			var cam = g.get_viewport().get_camera_3d()
			if cam != null:
				cam.h_offset = rng.randf_range(-shake_intensity, shake_intensity)
				cam.v_offset = rng.randf_range(-shake_intensity, shake_intensity)
			else:
				cam.h_offset = 0.0
				cam.v_offset = 0.0

func spawn_spark(world_node: Node3D, pos: Vector3) -> void:
	if world_node == null: return
	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.04
	sphere.height = 0.08
	mesh_inst.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffcc44")
	mat.emission_enabled = true
	mat.emission = Color("ffaa22")
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	world_node.add_child(mesh_inst)
	
	var tw := world_node.create_tween()
	tw.tween_property(mesh_inst, "scale", Vector3.ZERO, 0.15)
	tw.tween_callback(mesh_inst.queue_free)

func spawn_blood(world_node: Node3D, pos: Vector3) -> void:
	if world_node == null: return
	for i in range(3):
		var mesh_inst := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.06
		sphere.height = 0.06
		mesh_inst.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("cc1111")
		mat.emission_enabled = true
		mat.emission = Color("ff2222")
		mesh_inst.material_override = mat
		mesh_inst.position = pos + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, 0.5), rng.randf_range(-0.2, 0.2))
		world_node.add_child(mesh_inst)
		
		var tw := world_node.create_tween()
		tw.tween_property(mesh_inst, "position", mesh_inst.position + Vector3(rng.randf_range(-0.4, 0.4), -0.3, rng.randf_range(-0.4, 0.4)), 0.25)
		tw.parallel().tween_property(mesh_inst, "scale", Vector3.ZERO, 0.25)
		tw.tween_callback(mesh_inst.queue_free)

func spawn_shell(camera: Camera3D) -> void:
	if camera == null: return
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.02, 0.02, 0.05)
	mesh_inst.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("d4af37") # Doré douille
	mesh_inst.material_override = mat
	mesh_inst.position = Vector3(0.3, -0.3, -0.4)
	camera.add_child(mesh_inst)
	
	var tw := camera.create_tween()
	tw.tween_property(mesh_inst, "position", mesh_inst.position + Vector3(0.4, -0.5, 0.2), 0.3)
	tw.parallel().tween_property(mesh_inst, "rotation", Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), rng.randf_range(-3, 3)), 0.3)
	tw.tween_callback(mesh_inst.queue_free)
