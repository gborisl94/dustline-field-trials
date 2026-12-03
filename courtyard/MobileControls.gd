# MobileControls.gd — Autoload (CanvasLayer), Godot 4.x
# Joystick flottant (gauche), swipe caméra (droite), boutons FIRE / RMB / SPACE / R.
extends CanvasLayer

@export var force_enable := true         # affiche les contrôles même sans détection tactile
@export var stick_radius := 110.0
@export var dead_zone := 0.15
@export var look_sensitivity := 1.0
@export var look_action_divisor := 25.0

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

# pos = centre en fraction de l'écran, r = rayon en px
const BUTTONS := [
	{"label": "FIRE", "pos": Vector2(0.88, 0.50), "r": 56.0, "mouse": MOUSE_BUTTON_LEFT},
	{"label": "RMB", "pos": Vector2(0.75, 0.66), "r": 44.0, "mouse": MOUSE_BUTTON_RIGHT},
	{"label": "SPACE", "pos": Vector2(0.90, 0.76), "r": 44.0, "key": KEY_SPACE},
	{"label": "R", "pos": Vector2(0.75, 0.40), "r": 34.0, "key": KEY_R},
]

var _a := {}
var _use_look_actions := false
var _canvas: Control

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _stick_vec := Vector2.ZERO

var _look_id := -1
var _look_pos := Vector2.ZERO
var _look_accum := Vector2.ZERO

var _btn_touch := {}   # index tactile -> index bouton
var _btn_down := {}    # index bouton -> bool
var _keys := {}        # keycode -> bool


func _ready() -> void:
	if not force_enable and not DisplayServer.is_touchscreen_available():
		set_process(false)
		set_process_input(false)
		return
	layer = 100
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ui)
	add_child(_canvas)
	get_viewport().size_changed.connect(_canvas.queue_redraw)

	for key in CANDIDATES:
		_a[key] = _pick(CANDIDATES[key])
	_use_look_actions = _a["look_left"] != "" and _a["look_right"] != ""
	print("MobileControls actions: ", _a)

	Input.emulate_mouse_from_touch = false   # évite le double événement souris/tactile
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _pick(names: Array) -> String:
	for n in names:
		if InputMap.has_action(n):
			return n
	return ""


# ---------- Entrées envoyées au jeu ----------

func _send_key(keycode: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = keycode
	e.physical_keycode = keycode
	e.pressed = pressed
	Input.parse_input_event(e)


func _send_mouse(button: MouseButton, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	var c := get_viewport().get_visible_rect().size * 0.5
	e.button_index = button
	e.pressed = pressed
	e.position = c
	e.global_position = c
	e.button_mask = (1 << (button - 1)) if pressed else 0
	Input.parse_input_event(e)


func _key(keycode: Key, pressed: bool) -> void:
	if _keys.get(keycode, false) == pressed:
		return
	_keys[keycode] = pressed
	_send_key(keycode, pressed)


func _press(action: String, strength: float) -> void:
	if action == "":
		return
	if strength > 0.0:
		Input.action_press(action, strength)
	elif Input.is_action_pressed(action):
		Input.action_release(action)


func _move(dir: String, keycode: Key, strength: float) -> void:
	if _a[dir] != "":
		_press(_a[dir], strength)
	else:
		_key(keycode, strength > 0.35)


func _set_button(i: int, pressed: bool) -> void:
	var b: Dictionary = BUTTONS[i]
	if b.has("mouse"):
		_send_mouse(b["mouse"], pressed)
	else:
		_send_key(b["key"], pressed)
	_btn_down[i] = pressed
	_canvas.queue_redraw()


func _button_at(p: Vector2, size: Vector2) -> int:
	for i in BUTTONS.size():
		var b: Dictionary = BUTTONS[i]
		if p.distance_to(b["pos"] * size) <= float(b["r"]) * 1.2:
			return i
	return -1


# ---------- Boucle ----------

func _process(_delta: float) -> void:
	var v := _stick_vec
	var l := v.length()
	if l < dead_zone:
		v = Vector2.ZERO
	else:
		v = v.normalized() * ((l - dead_zone) / (1.0 - dead_zone))
	_move("left", KEY_A, maxf(-v.x, 0.0))
	_move("right", KEY_D, maxf(v.x, 0.0))
	_move("forward", KEY_W, maxf(-v.y, 0.0))
	_move("back", KEY_S, maxf(v.y, 0.0))

	if _use_look_actions:
		var d := _look_accum / look_action_divisor
		_press(_a["look_left"], clampf(-d.x, 0.0, 1.0))
		_press(_a["look_right"], clampf(d.x, 0.0, 1.0))
		_press(_a["look_up"], clampf(-d.y, 0.0, 1.0))
		_press(_a["look_down"], clampf(d.y, 0.0, 1.0))
	_look_accum = Vector2.ZERO


func _input(event: InputEvent) -> void:
	var size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			var b := _button_at(event.position, size)
			if b != -1:
				_btn_touch[event.index] = b
				_set_button(b, true)
			elif event.position.x < size.x * 0.5 and _stick_id == -1:
				_stick_id = event.index
				_stick_origin = event.position
				_stick_pos = event.position
				_stick_vec = Vector2.ZERO
			elif event.position.x >= size.x * 0.5 and _look_id == -1:
				_look_id = event.index
				_look_pos = event.position
		else:
			if _btn_touch.has(event.index):
				_set_button(_btn_touch[event.index], false)
				_btn_touch.erase(event.index)
			elif event.index == _stick_id:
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


# ---------- Affichage ----------

func _draw_ui() -> void:
	var size := get_viewport().get_visible_rect().size
	var font := ThemeDB.fallback_font
	if _stick_id != -1:
		_canvas.draw_circle(_stick_origin, stick_radius, Color(1, 1, 1, 0.10))
		_canvas.draw_arc(_stick_origin, stick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.4), 3.0)
		_canvas.draw_circle(_stick_pos, stick_radius * 0.4, Color(1, 1, 1, 0.45))
	else:
		var hint := Vector2(stick_radius + 50.0, size.y - stick_radius - 50.0)
		_canvas.draw_arc(hint, stick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.18), 2.0)
		_canvas.draw_string(font, hint + Vector2(-stick_radius, 6), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, stick_radius * 2.0, 18, Color(1, 1, 1, 0.3))
	if _look_id != -1:
		_canvas.draw_circle(_look_pos, 40.0, Color(1, 1, 1, 0.2))
	for i in BUTTONS.size():
		var b: Dictionary = BUTTONS[i]
		var c: Vector2 = b["pos"] * size
		var r: float = b["r"]
		var down: bool = _btn_down.get(i, false)
		_canvas.draw_circle(c, r, Color(1, 1, 1, 0.38 if down else 0.14))
		_canvas.draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
		_canvas.draw_string(font, c + Vector2(-r, 7), b["label"], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 18, Color(1, 1, 1, 0.85))