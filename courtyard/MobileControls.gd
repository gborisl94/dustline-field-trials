# MobileControls.gd — Autoload (CanvasLayer), Godot 4.x
# Adapté à courtyard/scripts/game.gd : 3 modes (menu pause / achat / jeu).
extends CanvasLayer

@export var force_enable := true
@export var stick_radius := 110.0
@export var dead_zone := 0.15
@export var look_sensitivity := 1.0

# pos = centre en fraction de l'écran, r = rayon en px
const PLAY := [
	{"label": "FIRE", "pos": Vector2(0.88, 0.55), "r": 56.0, "mouse": MOUSE_BUTTON_LEFT},
	{"label": "AIM", "pos": Vector2(0.77, 0.68), "r": 42.0, "mouse": MOUSE_BUTTON_RIGHT},
	{"label": "JUMP", "pos": Vector2(0.92, 0.78), "r": 42.0, "key": KEY_SPACE},
	{"label": "RELOAD", "pos": Vector2(0.77, 0.42), "r": 36.0, "key": KEY_R},
	{"label": "USE", "pos": Vector2(0.65, 0.76), "r": 36.0, "key": KEY_E},
	{"label": "DUCK", "pos": Vector2(0.93, 0.33), "r": 34.0, "key": KEY_CTRL},
	{"label": "BUY", "pos": Vector2(0.87, 0.08), "r": 30.0, "key": KEY_B},
	{"label": "II", "pos": Vector2(0.95, 0.08), "r": 28.0, "key": KEY_ESCAPE},
]
const BUY := [
	{"label": "1", "pos": Vector2(0.38, 0.86), "r": 40.0, "key": KEY_1},
	{"label": "2", "pos": Vector2(0.46, 0.86), "r": 40.0, "key": KEY_2},
	{"label": "3", "pos": Vector2(0.54, 0.86), "r": 40.0, "key": KEY_3},
	{"label": "4", "pos": Vector2(0.62, 0.86), "r": 40.0, "key": KEY_4},
	{"label": "CLOSE", "pos": Vector2(0.92, 0.12), "r": 40.0, "key": KEY_B},
]
const MENU := [
	{"label": "START", "pos": Vector2(0.5, 0.86), "r": 64.0, "key": KEY_ENTER},
]

var _mode := ""
var _canvas: Control

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _stick_vec := Vector2.ZERO

var _look_id := -1
var _look_pos := Vector2.ZERO

var _btn_touch := {}   # index tactile -> index bouton
var _btn_down := {}    # index bouton -> bool


func _ready() -> void:
	if not force_enable and not DisplayServer.is_touchscreen_available():
		set_process(false)
		set_process_input(false)
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ui)
	add_child(_canvas)
	get_viewport().size_changed.connect(_canvas.queue_redraw)


func _buttons() -> Array:
	match _mode:
		"play":
			return PLAY
		"buy":
			return BUY
	return MENU


# ---------- Mode (lit l'état du jeu) ----------

func _update_mode() -> void:
	var m := "menu"
	var g := get_tree().current_scene
	if g != null and g.get("paused") != null:
		if not bool(g.get("paused")):
			m = "buy" if bool(g.get("buy_open")) else "play"
	if m == _mode:
		return
	_release_all()
	_mode = m
	# Hors partie : le tactile sert de souris pour les menus du jeu.
	Input.emulate_mouse_from_touch = (m != "play")
	_canvas.queue_redraw()


func _release_all() -> void:
	for i in _btn_down:
		if _btn_down[i]:
			_fire_button(i, false)
	_btn_down.clear()
	_btn_touch.clear()
	_stick_id = -1
	_look_id = -1
	_stick_vec = Vector2.ZERO
	for a in ["forward", "back", "left", "right"]:
		_axis(a, 0.0)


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


func _fire_button(i: int, pressed: bool) -> void:
	var b: Dictionary = _buttons()[i]
	if b.has("mouse"):
		_send_mouse(b["mouse"], pressed)
	else:
		_send_key(b["key"], pressed)


func _set_button(i: int, pressed: bool) -> void:
	_fire_button(i, pressed)
	_btn_down[i] = pressed
	_canvas.queue_redraw()


func _axis(action: String, strength: float) -> void:
	if not InputMap.has_action(action):
		return
	if strength > 0.0:
		Input.action_press(action, strength)
	elif Input.is_action_pressed(action):
		Input.action_release(action)


func _button_at(p: Vector2, size: Vector2) -> int:
	var list := _buttons()
	for i in list.size():
		var b: Dictionary = list[i]
		if p.distance_to(b["pos"] * size) <= float(b["r"]) * 1.2:
			return i
	return -1


# ---------- Boucle ----------

func _process(_delta: float) -> void:
	_update_mode()
	if _mode != "play":
		return
	var v := _stick_vec
	var l := v.length()
	if l < dead_zone:
		v = Vector2.ZERO
	else:
		v = v.normalized() * ((l - dead_zone) / (1.0 - dead_zone))
	_axis("left", maxf(-v.x, 0.0))
	_axis("right", maxf(v.x, 0.0))
	_axis("forward", maxf(-v.y, 0.0))
	_axis("back", maxf(v.y, 0.0))


func _input(event: InputEvent) -> void:
	var size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			var b := _button_at(event.position, size)
			if b != -1:
				_btn_touch[event.index] = b
				_set_button(b, true)
			elif _mode == "play":
				if event.position.x < size.x * 0.5 and _stick_id == -1:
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
	elif event is InputEventScreenDrag and _mode == "play":
		if event.index == _stick_id:
			_stick_vec = ((event.position - _stick_origin) / stick_radius).limit_length(1.0)
			_stick_pos = _stick_origin + _stick_vec * stick_radius
		elif event.index == _look_id:
			_look_pos = event.position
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
	if _mode == "play":
		if _stick_id != -1:
			_canvas.draw_circle(_stick_origin, stick_radius, Color(1, 1, 1, 0.10))
			_canvas.draw_arc(_stick_origin, stick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.4), 3.0)
			_canvas.draw_circle(_stick_pos, stick_radius * 0.4, Color(1, 1, 1, 0.45))
		else:
			var hint := Vector2(stick_radius + 50.0, size.y - stick_radius - 80.0)
			_canvas.draw_arc(hint, stick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.18), 2.0)
			_canvas.draw_string(font, hint + Vector2(-stick_radius, 6), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, stick_radius * 2.0, 18, Color(1, 1, 1, 0.3))
		if _look_id != -1:
			_canvas.draw_circle(_look_pos, 40.0, Color(1, 1, 1, 0.2))
	var list := _buttons()
	for i in list.size():
		var b: Dictionary = list[i]
		var c: Vector2 = b["pos"] * size
		var r: float = b["r"]
		var down: bool = _btn_down.get(i, false)
		var fs := 26 if r > 60.0 else 17
		_canvas.draw_circle(c, r, Color(1, 1, 1, 0.38 if down else 0.14))
		_canvas.draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
		_canvas.draw_string(font, c + Vector2(-r, fs * 0.38), b["label"], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color(1, 1, 1, 0.9))