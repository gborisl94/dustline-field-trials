extends SceneTree

# Regression: releasing the touch stick must stop movement even though the
# D-pad shares the same actions. Runs without the full scene or rendering.

class FakePlayer:
	extends Node3D
	var health := 100.0

class FakeGame:
	extends Node
	var paused := false
	var buy_open := false
	var phase := "LIVE"
	var round_number := 1
	var elapsed := 10.0
	var player := FakePlayer.new()

const ACTIONS := ["forward", "back", "left", "right"]

var controls: CanvasLayer
var game: FakeGame
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if condition: print("PASS: ", message)
	else:
		failures += 1
		printerr("FAIL: ", message)

func touch(index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	controls._input(event)

func drag(index: int, at: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	event.relative = relative
	controls._input(event)

func strengths() -> Array[float]:
	var result: Array[float] = []
	for action in ACTIONS:
		result.append(Input.get_action_strength(action))
	return result

func all_zero() -> bool:
	for value in strengths():
		if value > 0.0: return false
	return true

func button_center(id: String) -> Vector2:
	var size: Vector2 = controls.get_viewport().get_visible_rect().size
	for b in controls._buttons():
		if str(b["id"]) == id: return b["pos"] * size
	return Vector2.ZERO

func run() -> void:
	for action in ACTIONS: Input.action_release(action)
	game = FakeGame.new()
	game.add_child(game.player)
	root.add_child(game)
	current_scene = game
	controls = load("res://MobileControls.gd").new()
	root.add_child(controls)
	controls.set_process(false)
	controls._mode = "play"
	controls._phase = "LIVE"
	var size: Vector2 = controls.get_viewport().get_visible_rect().size
	var origin := Vector2(size.x * 0.42, size.y * 0.9)

	touch(7, origin, true)
	drag(7, origin + Vector2(0, -90), Vector2(0, -90))
	controls._process(1.0 / 60.0)
	check(Input.get_action_strength("forward") > 0.0, "stick drag drives forward")
	touch(7, origin + Vector2(0, -90), false)
	check(Input.get_action_strength("forward") == 0.0 and all_zero(),
		"lifting the thumb releases movement immediately")
	controls._process(1.0 / 60.0)
	check(all_zero(), "movement stays released on the next frame")

	touch(8, origin, true)
	drag(8, origin + Vector2(3, -3), Vector2(3, -3))
	controls._process(1.0 / 60.0)
	check(all_zero(), "inside the dead zone no movement action is pressed")
	touch(8, origin + Vector2(3, -3), false)

	var dpad := button_center("dpad_up")
	touch(9, dpad, true)
	check(Input.get_action_strength("forward") == 1.0, "D-pad still presses forward")
	touch(10, origin, true)
	drag(10, origin + Vector2(0, -90), Vector2(0, -90))
	controls._process(1.0 / 60.0)
	check(Input.get_action_strength("forward") > 0.0, "stick and D-pad can hold the same action")
	touch(10, origin + Vector2(0, -90), false)
	check(Input.get_action_strength("forward") == 1.0,
		"lifting the stick keeps the D-pad's forward press")
	touch(9, dpad, false)
	check(all_zero(), "lifting the D-pad releases forward")

	print("MOBILE_CONTROLS: %d/%d passed" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
