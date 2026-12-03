# MobileControls.gd — Autoload (CanvasLayer), Godot 4.x
# Joystick flottant (moitié gauche) + swipe caméra (moitié droite), 100 % en code.
extends CanvasLayer

@export var force_enable := false        # true = tester sur PC (souris -> tactile)
@export var player_group := "player"
@export var stick_radius := 110.0
@export var dead_zone := 0.15
@export var look_sensitivity := 1.0      # swipe -> InputEventMouseMotion
@export var look_action_divisor := 25.0  # px/frame -> force 1.0 si actions look_*

# Noms d'actions testés dans l'ordre : le premier présent dans l'InputMap est utilisé.
const CANDIDATES := {
	"left": ["move_left", "left", "ui_left", "strafe_left"],
	"right": ["move_right", "right", "ui_right", "strafe_right"],
	"forward": ["move_forward", "move_up", "forward", "up", "ui_up"],
	"back": ["move_back", "move_backward", "move_down", "back", "down", "ui_down"],
	"look_left": ["look_left", "camera_left", "turn_left"],
	"look_right": ["look_right", "camera_right", "turn_right"],
	"look_up": ["look_up", "camera_up"],
	"look_down": ["look_down", "camera_down"],
}

var _a := {}
var _active := true
var _use_look_actions := false
var _canvas: Control
var _find_timer := 0.0

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _stick_vec := Vector2.ZERO

var _look_id := -1
var _look_pos := Vector2.ZERO
var _look_accum := Vector2.ZERO


func _ready() -> void:
	if not force_enable and not DisplayServer.is_touchscreen_available():
		set_process(false)
		set_process_input(false)
		return
	if force_enable:
		Input.emulate_touch_from_mouse = true
	layer = 100
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ui)
	add_child(_canvas)

	var missing: Array[String] = []
	for key in CANDIDATES:
		_a[key] = _pick(CANDIDATES[key])
		if _a[key] == "" and not key.begins_with("look"):
			missing.append(key)
	_use_look_actions = _a["look_left"] != "" and _a["look_right"] != ""
	if not missing.is_empty():
		push_warning("MobileControls: actions introuvables %s -> édite CANDIDATES. InputMap: %s" % [missing, InputMap.get_actions()])
	_set_active(false)


func _pick(names: Array) -> String:
	for n in names:
		if InputMap.has_action(n):
			return n
	return ""


func _find_player() -> Node:
	var n := get_tree().get_first_node_in_group(player_group)
	if n:
		return n
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var found := scene.find_children("*", "CharacterBody3D", true, false)
	return found[0] if found.size() > 0 else null


func _set_active(v: bool) -> void:
	if v == _active:
		return
	_active = v
	_canvas.visible = v
	Input.emulate_mouse_from_touch = not v   # évite le double événement souris/tactile en jeu
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if v else Input.MOUSE_MODE_VISIBLE
	if not v:
		_release_all()


func _process(delta: float) -> void:
	_find_timer -= delta
	if _find_timer <= 0.0:
		_find_timer = 0.5
		_set_active(_find_player() != null)
	if not _active:
		return
	_apply_move()
	_apply_look()


func _input(event: InputEvent) -> void:
	if not _active:
		return
	var half := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < half and _stick_id == -1:
				_stick_id = event.index
				_stick_origin = event.position
				_stick_pos = event.position
				_stick_vec = Vector2.ZERO
			elif event.position.x >= half and _look_id == -1:
				_look_id = event.index
				_look_pos = event.position
		else:
			if event.index == _stick_id:
				_stick_id = -1
				_stick_vec = Vector2.ZERO
			elif event.index == _look_id:
				_look_id = -1
		_canvas.queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_id:
			_stick_vec = ((event.position - _stick_origin) / stick_radius).limit_length(1.0)
			_stick_pos = _stick_origin + _stick_vec * stick_radius
		elif event.index == _look_id:
			_look_pos = event.position
			_look_accum += event.relative
			if not _use_look_actions:
				var m := InputEventMouseMotion.new()
				m.relative = event.relative * look_sensitivity
				m.screen_relative = m.relative
				m.position = event.position
				m.global_position = event.position
				Input.parse_input_event(m)
		_canvas.queue_redraw()


func _press(action: String, strength: float) -> void:
	if action == "":
		return
	if strength > 0.0:
		Input.action_press(action, strength)
	elif Input.is_action_pressed(action):
		Input.action_release(action)


func _apply_move() -> void:
	var v := _stick_vec
	var l := v.length()
	if l < dead_zone:
		v = Vector2.ZERO
	else:
		v = v.normalized() * ((l - dead_zone) / (1.0 - dead_zone))
	_press(_a["left"], maxf(-v.x, 0.0))
	_press(_a["right"], maxf(v.x, 0.0))
	_press(_a["forward"], maxf(-v.y, 0.0))
	_press(_a["back"], maxf(v.y, 0.0))


func _apply_look() -> void:
	if _use_look_actions:
		var d := _look_accum / look_action_divisor
		_press(_a["look_left"], clampf(-d.x, 0.0, 1.0))
		_press(_a["look_right"], clampf(d.x, 0.0, 1.0))
		_press(_a["look_up"], clampf(-d.y, 0.0, 1.0))
		_press(_a["look_down"], clampf(d.y, 0.0, 1.0))
	_look_accum = Vector2.ZERO


func _release_all() -> void:
	_stick_id = -1
	_look_id = -1
	_stick_vec = Vector2.ZERO
	_look_accum = Vector2.ZERO
	for k in _a:
		_press(_a[k], 0.0)


func _draw_ui() -> void:
	if _stick_id != -1:
		_canvas.draw_circle(_stick_origin, stick_radius, Color(1, 1, 1, 0.10))
		_canvas.draw_arc(_stick_origin, stick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.4), 3.0)
		_canvas.draw_circle(_stick_pos, stick_radius * 0.4, Color(1, 1, 1, 0.45))
	if _look_id != -1:
		_canvas.draw_circle(_look_pos, 40.0, Color(1, 1, 1, 0.2))
