# MobileControls.gd — Autoload (CanvasLayer), Godot 4.x
# Appelle directement game.gd / player.gd. Écran de démarrage : choix de la difficulté.
extends CanvasLayer

@export var force_enable := true
@export var stick_radius := 110.0
@export var dead_zone := 0.15
@export var look_sensitivity := 1.6
@export var show_debug := true

const PLAY := [
	{"label": "FIRE", "id": "fire", "pos": Vector2(0.88, 0.55), "r": 56.0},
	{"label": "FIRE", "id": "fire", "pos": Vector2(0.15, 0.32), "r": 42.0},
	{"label": "AIM", "id": "aim", "pos": Vector2(0.77, 0.68), "r": 42.0},
	{"label": "JUMP", "id": "jump", "pos": Vector2(0.92, 0.78), "r": 42.0},
	{"label": "RELOAD", "id": "reload", "pos": Vector2(0.77, 0.42), "r": 36.0},
	{"label": "USE", "id": "use", "pos": Vector2(0.65, 0.76), "r": 36.0},
	{"label": "DUCK", "id": "duck", "pos": Vector2(0.93, 0.33), "r": 34.0},
	{"label": "BUY", "id": "buy", "pos": Vector2(0.87, 0.08), "r": 30.0},
	{"label": "II", "id": "pause", "pos": Vector2(0.95, 0.08), "r": 28.0},
	{"label": "▲", "id": "dpad_up", "pos": Vector2(0.15, 0.48), "r": 26.0},
	{"label": "▼", "id": "dpad_down", "pos": Vector2(0.15, 0.74), "r": 26.0},
	{"label": "◀", "id": "dpad_left", "pos": Vector2(0.05, 0.61), "r": 26.0},
	{"label": "▶", "id": "dpad_right", "pos": Vector2(0.25, 0.61), "r": 26.0},
]
const SPECTATOR := [
	{"label": "PREV", "id": "prev", "pos": Vector2(0.31, 0.90), "r": 38.0},
	{"label": "NEXT", "id": "next", "pos": Vector2(0.69, 0.90), "r": 38.0},
	{"label": "II", "id": "pause", "pos": Vector2(0.95, 0.08), "r": 28.0},
]
const BUY := [
	{"label": "1", "id": "b1", "pos": Vector2(0.38, 0.86), "r": 40.0},
	{"label": "2", "id": "b2", "pos": Vector2(0.46, 0.86), "r": 40.0},
	{"label": "3", "id": "b3", "pos": Vector2(0.54, 0.86), "r": 40.0},
	{"label": "4", "id": "b4", "pos": Vector2(0.62, 0.86), "r": 40.0},
	{"label": "CLOSE", "id": "close", "pos": Vector2(0.92, 0.12), "r": 40.0},
]
const MENU := [
	{"label": "START", "id": "start", "pos": Vector2(0.5, 0.86), "r": 64.0},
]
const MENU_PICK := [
	{"label": "1", "id": "lvl0", "pos": Vector2(0.22, 0.74), "r": 46.0},
	{"label": "2", "id": "lvl1", "pos": Vector2(0.36, 0.74), "r": 46.0},
	{"label": "3", "id": "lvl2", "pos": Vector2(0.50, 0.74), "r": 46.0},
	{"label": "4", "id": "lvl3", "pos": Vector2(0.64, 0.74), "r": 46.0},
	{"label": "5", "id": "lvl4", "pos": Vector2(0.78, 0.74), "r": 46.0},
	{"label": "START", "id": "start", "pos": Vector2(0.5, 0.91), "r": 52.0},
]

var _mode := ""
var _pick := false
var _phase := ""
var _round := 0
var _crouch_toggled := false
var _play_live: Array = []
var _canvas: Control
var _debug_timer := 0.0

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _stick_vec := Vector2.ZERO
var _stick_actions := {}

const DPAD_ACTIONS := {"dpad_up": "forward", "dpad_down": "back", "dpad_left": "left", "dpad_right": "right"}

var _look_id := -1
var _look_pos := Vector2.ZERO

var _btn_touch := {}
var _btn_down := {}
var _aim_toggled := false


func _ready() -> void:
	if not force_enable and not DisplayServer.is_touchscreen_available():
		set_process(false)
		set_process_input(false)
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in PLAY:
		if b["id"] != "buy":
			_play_live.append(b)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ui)
	add_child(_canvas)
	get_viewport().size_changed.connect(_canvas.queue_redraw)


func _buttons() -> Array:
	match _mode:
		"play":
			return PLAY if _phase == "BUY" else _play_live
		"spectator":
			return SPECTATOR
		"buy":
			return BUY
	return MENU_PICK if _pick else MENU


# ---------- Mode (lit l'état du jeu) ----------

func _can_pick(g) -> bool:
	# Choix de difficulté : avant la 1re manche de la session, ou après la fin d'un match.
	return float(g.get("elapsed")) < 0.01 or str(g.get("phase")) == "MATCH OVER"


func _update_mode() -> void:
	var m := "menu"
	var p := false
	var ph := ""
	var rd := _round
	var g = get_tree().current_scene
	if g != null and g.get("paused") != null:
		ph = str(g.get("phase"))
		rd = int(g.get("round_number"))
		if not bool(g.get("paused")):
			if bool(g.get("buy_open")):
				m = "buy"
			else:
				var pl = g.get("player")
				var alive: bool = pl != null and float(pl.health) > 0.0
				m = "play" if alive else "spectator"
		else:
			p = _can_pick(g)
	if m == _mode and p == _pick and ph == _phase and rd == _round:
		return
	if m != _mode or p != _pick or rd != _round:
		_release_all()
	else:
		var list := _buttons()
		for touch_idx in _btn_touch.keys():
			var btn_idx: int = _btn_touch[touch_idx]
			if btn_idx >= 0 and btn_idx < list.size():
				_do(list[btn_idx]["id"], false)
		_btn_down.clear()
		_btn_touch.clear()
		# L'AIM est un toggle : l'action reste active, le visuel est géré par _aim_toggled.
	_mode = m
	_pick = p
	_phase = ph
	_round = rd
	Input.emulate_mouse_from_touch = not (m in ["play", "spectator"])
	_canvas.queue_redraw()


func _release_all() -> void:
	var list := _buttons()
	for i in _btn_down:
		if _btn_down[i] and i >= 0 and i < list.size():
			_do(list[i]["id"], false)
	_btn_down.clear()
	_btn_touch.clear()
	_stick_id = -1
	_look_id = -1
	_stick_vec = Vector2.ZERO
	_stick_actions.clear()
	_crouch_toggled = false
	_aim_toggled = false
	for a in ["forward", "back", "left", "right", "fire", "aim", "jump", "interact", "crouch"]:
		_hold(a, 0.0)


# ---------- Actions directes ----------

func _hold(action: String, strength: float) -> void:
	if not InputMap.has_action(action):
		return
	if strength > 0.0:
		Input.action_press(action, strength)
	elif Input.is_action_pressed(action):
		Input.action_release(action)

func _button_holds(action: String) -> bool:
	# The D-pad and the stick share the same actions; releasing one must not cut
	# the movement still requested by the other.
	var list := _buttons()
	for i in _btn_down:
		if not bool(_btn_down[i]) or i < 0 or i >= list.size():
			continue
		if DPAD_ACTIONS.get(str(list[i]["id"]), "") == action:
			return true
	return false

func _drive_stick(v: Vector2) -> void:
	# Only release the actions this stick pressed. A zero component used to skip
	# _hold entirely, leaving the player running after the thumb was lifted.
	var wanted := {
		"left": maxf(-v.x, 0.0),
		"right": maxf(v.x, 0.0),
		"forward": maxf(-v.y, 0.0),
		"back": maxf(v.y, 0.0),
	}
	for action in wanted:
		var strength: float = wanted[action]
		if strength > 0.0:
			_hold(action, strength)
			_stick_actions[action] = true
		elif _stick_actions.has(action):
			_stick_actions.erase(action)
			_hold(action, 1.0 if _button_holds(action) else 0.0)


func _rebuild(g) -> void:
	# Redémarre la manche 1 (sans quitter la pause) avec le nouveau niveau.
	g.ct_score = 0
	g.t_score = 0
	g.round_number = 0
	g.money = 3400
	g.kills = 0
	g.deaths = 0
	g.new_round()


func _do(id: String, pressed: bool) -> void:
	var g = get_tree().current_scene
	if g == null or g.get("paused") == null:
		return
	var p = g.get("player")
	var alive: bool = p != null and float(p.health) > 0.0
	match id:
		"fire":
			_hold("fire", 1.0 if pressed else 0.0)
			if pressed:
				if alive:
					p.pending_fire = true
				else:
					g.spectator.cycle(1)
		"aim":
			# Toggle : un appui active/désactive la visée, relâcher ne change rien.
			if not pressed:
				return
			if alive:
				_aim_toggled = not _aim_toggled
				_hold("aim", 1.0 if _aim_toggled else 0.0)
			else:
				g.spectator.cycle(-1)
		"jump":
			_hold("jump", 1.0 if pressed else 0.0)
			if pressed and not alive:
				g.spectator.cycle(1)
		"use":
			_hold("interact", 1.0 if pressed else 0.0)
		"dpad_up":
			_hold("forward", 1.0 if pressed else 0.0)
		"dpad_down":
			_hold("back", 1.0 if pressed else 0.0)
		"dpad_left":
			_hold("left", 1.0 if pressed else 0.0)
		"dpad_right":
			_hold("right", 1.0 if pressed else 0.0)
		"duck":
			if pressed:
				_crouch_toggled = not _crouch_toggled
				_hold("crouch", 1.0 if _crouch_toggled else 0.0)
		"prev":
			if pressed and not alive:
				g.spectator.cycle(-1)
		"next":
			if pressed and not alive:
				g.spectator.cycle(1)
		"reload":
			if pressed and alive:
				p.reload_weapon()
		"buy":
			if pressed and not bool(g.get("paused")):
				g.toggle_buy()
		"close":
			if pressed and bool(g.get("buy_open")):
				g.toggle_buy()
		"pause":
			if pressed:
				g.set_paused(true)
		"start":
			if pressed:
				if str(g.get("phase")) == "MATCH OVER":
					g.restart_match()
				else:
					g.set_paused(false)
		"lvl0", "lvl1", "lvl2", "lvl3", "lvl4":
			if pressed:
				Difficulty.level = int(id.substr(3))
				if float(g.get("elapsed")) < 0.01:
					_rebuild(g)
		"b1", "b2", "b3", "b4":
			if pressed:
				g.buy(int(id.substr(1)) - 1)


func _look(rel: Vector2) -> void:
	var g = get_tree().current_scene
	if g == null:
		return
	var p = g.get("player")
	if p == null or float(p.health) <= 0.0:
		return
	var s: float = float(p.sensitivity) * look_sensitivity
	p.rotate_y(-rel.x * s)
	p.pitch = clampf(float(p.pitch) - rel.y * s, -1.48, 1.48)


func _set_button(i: int, pressed: bool) -> void:
	var list := _buttons()
	if i < 0 or i >= list.size():
		return
	_do(list[i]["id"], pressed)
	_btn_down[i] = pressed
	_canvas.queue_redraw()


func _button_at(p: Vector2, size: Vector2) -> int:
	var list := _buttons()
	for i in list.size():
		var b: Dictionary = list[i]
		if p.distance_to(b["pos"] * size) <= float(b["r"]) * 1.2:
			return i
	return -1


# ---------- Boucle ----------

func _process(delta: float) -> void:
	_update_mode()
	if _mode == "spectator":
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if show_debug:
			_debug_timer -= delta
			if _debug_timer <= 0.0:
				_debug_timer = 0.3
				_canvas.queue_redraw()
		return
	if _mode != "play":
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var v := _stick_vec
	var l := v.length()
	if l < dead_zone:
		v = Vector2.ZERO
	else:
		v = v.normalized() * ((l - dead_zone) / (1.0 - dead_zone))
	_drive_stick(v)
	if show_debug:
		_debug_timer -= delta
		if _debug_timer <= 0.0:
			_debug_timer = 0.3
			_canvas.queue_redraw()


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
				_drive_stick(Vector2.ZERO)
			elif event.index == _look_id:
				_look_id = -1
		_canvas.queue_redraw()
	elif event is InputEventScreenDrag and _mode == "play":
		if event.index == _stick_id:
			_stick_vec = ((event.position - _stick_origin) / stick_radius).limit_length(1.0)
			_stick_pos = _stick_origin + _stick_vec * stick_radius
		elif event.index == _look_id:
			_look_pos = event.position
			_look(event.relative)
		_canvas.queue_redraw()


# ---------- Affichage ----------

func _debug_text() -> String:
	var g = get_tree().current_scene
	if g == null or g.get("paused") == null:
		return "no game"
	var p = g.get("player")
	var hp := int(p.health) if p != null else -1
	return "%s | %s | hp %d | cap %s" % [_mode, str(g.get("phase")), hp, str(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)]


func _draw_ui() -> void:
	var size := get_viewport().get_visible_rect().size
	var font := ThemeDB.fallback_font
	if show_debug:
		_canvas.draw_string(font, Vector2(size.x * 0.02, size.y * 0.30), _debug_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 0.4, 0.9))
	if _mode == "menu" and _pick:
		_canvas.draw_string(font, Vector2(0, size.y * 0.60), "DIFFICULTÉ : " + Difficulty.NAMES[Difficulty.level], HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(1, 0.85, 0.3, 1))
		_canvas.draw_string(font, Vector2(0, size.y * 0.645), Difficulty.summary(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(1, 1, 1, 0.85))
	if _mode == "play":
		if _stick_id != -1:
			_canvas.draw_circle(_stick_origin, stick_radius, Color(0.03, 0.05, 0.07, 0.38))
			_canvas.draw_arc(_stick_origin, stick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 3.0)
			_canvas.draw_circle(_stick_pos, stick_radius * 0.4, Color(1, 1, 1, 0.55))
		else:
			var hint := Vector2(stick_radius + 50.0, size.y - stick_radius - 80.0)
			_canvas.draw_circle(hint, stick_radius, Color(0.03, 0.05, 0.07, 0.35))
			_canvas.draw_arc(hint, stick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
			_canvas.draw_string(font, hint + Vector2(-stick_radius, 6), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, stick_radius * 2.0, 18, Color(1, 1, 1, 0.75))
		if _look_id != -1:
			_canvas.draw_circle(_look_pos, 40.0, Color(1, 1, 1, 0.2))
	var list := _buttons()
	for i in list.size():
		var b: Dictionary = list[i]
		var c: Vector2 = b["pos"] * size
		var r: float = b["r"]
		var down: bool = _btn_down.get(i, false)
		var selected: bool = str(b["id"]).begins_with("lvl") and int(str(b["id"]).substr(3)) == Difficulty.level
		var active_toggle: bool = (str(b["id"]) == "duck" and _crouch_toggled) or (str(b["id"]) == "aim" and _aim_toggled)
		var fs := 26 if r > 50.0 else 17
		if selected or active_toggle:
			_canvas.draw_circle(c, r, Color(0.03, 0.05, 0.07, 0.65))
			_canvas.draw_circle(c, r, Color(1, 0.78, 0.2, 0.50 if down else 0.38))
			_canvas.draw_arc(c, r, 0.0, TAU, 40, Color(1, 0.85, 0.3, 1), 4.0)
		else:
			_canvas.draw_circle(c, r, Color(0.03, 0.05, 0.07, 0.72 if down else 0.55))
			if down:
				_canvas.draw_circle(c, r, Color(1, 1, 1, 0.22))
			_canvas.draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.75), 2.0)
		_canvas.draw_string(font, c + Vector2(-r, fs * 0.38), b["label"], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color(1, 0.92, 0.55, 1.0) if active_toggle else Color(1, 1, 1, 0.95))