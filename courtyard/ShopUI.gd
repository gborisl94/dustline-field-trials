# ShopUI.gd — Autoload (CanvasLayer), Godot 4.x
# Magasin entre les étages (achats d'armes, munitions et soins avec l'argent persistant).
extends CanvasLayer

var _canvas: Control
var _active := false

const ITEMS := [
	{"id": "slot1", "name": "M4 / CARBINE", "cost": 0, "type": "weapon", "slot": 0},
	{"id": "slot2", "name": "AK / RIFLE", "cost": 2700, "type": "weapon", "slot": 1},
	{"id": "slot3", "name": "AWP / PRECISION", "cost": 4750, "type": "weapon", "slot": 2},
	{"id": "slot4", "name": "DEAGLE / SIDEARM", "cost": 700, "type": "weapon", "slot": 3},
	{"id": "heal", "name": "+50 PV (Soin)", "cost": 1000, "type": "heal", "val": 50},
	{"id": "ammo", "name": "Recharge Munitions", "cost": 600, "type": "ammo"}
]

func _ready() -> void:
	layer = 112
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ui)
	add_child(_canvas)
	get_viewport().size_changed.connect(_canvas.queue_redraw)

func show_shop() -> void:
	_active = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_canvas.queue_redraw()

func hide_shop() -> void:
	_active = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_canvas.queue_redraw()

func _draw_ui() -> void:
	if not _active:
		return
	var size := get_viewport().get_visible_rect().size
	var font := ThemeDB.fallback_font
	
	# Fond semi-transparent
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.09, 0.90))
	
	# Titre & Argent persistant
	_canvas.draw_string(font, Vector2(0, size.y * 0.15), "MAGASIN DE LA RUN", HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(1, 0.85, 0.3, 1))
	_canvas.draw_string(font, Vector2(0, size.y * 0.20), "ARGENT DISPONIBLE : $%d" % FloorManager.persistent_money, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(0.3, 1, 0.5, 1))
	
	var col_w := 340.0
	var col_h := 90.0
	var start_x := (size.x - (col_w * 2.0 + 30.0)) * 0.5
	var start_y := size.y * 0.28
	
	for i in ITEMS.size():
		var item = ITEMS[i]
		var row := i / 2
		var col := i % 2
		var cx := start_x + col * (col_w + 30.0)
		var cy := start_y + row * (col_h + 20.0)
		var rect := Rect2(cx, cy, col_w, col_h)
		
		var affordable := FloorManager.persistent_money >= item["cost"]
		var bg_col := Color(0.12, 0.16, 0.22, 0.95) if affordable else Color(0.15, 0.08, 0.08, 0.8)
		
		_canvas.draw_rect(rect, bg_col)
		_canvas.draw_rect(rect, Color(1, 0.85, 0.3, 0.6) if affordable else Color(0.6, 0.2, 0.2, 0.5), false, 2.0)
		
		_canvas.draw_string(font, Vector2(cx + 20, cy + 35), item["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 1))
		_canvas.draw_string(font, Vector2(cx + 20, cy + 70), "Prix : $%d" % item["cost"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.85, 0.3, 1) if affordable else Color(1, 0.4, 0.4, 1))
		_canvas.draw_string(font, Vector2(cx + col_w - 60, cy + 50), "[ %d ]" % (i + 1), HORIZONTAL_ALIGNMENT_RIGHT, -1, 18, Color(0.8, 0.8, 0.8, 0.9))
	
	# Bouton continuer
	var btn_rect := Rect2(size.x * 0.5 - 120, size.y * 0.85, 240, 50)
	_canvas.draw_rect(btn_rect, Color(0.2, 0.7, 0.3, 0.9))
	_canvas.draw_string(font, Vector2(0, size.y * 0.85 + 32), "CONTINUER L'AVENTURE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1, 1, 1, 1))

func _buy_item(index: int) -> void:
	if index < 0 or index >= ITEMS.size():
		return
	var item = ITEMS[index]
	if FloorManager.persistent_money < item["cost"]:
		return
	
	FloorManager.persistent_money -= item["cost"]
	var g = get_tree().current_scene
	if g != null:
		var p = g.get("player")
		if p != null:
			if item["type"] == "weapon":
				p.slot = item["slot"]
				p.ammo = Weapons.SPECS[p.slot].mag
				p.reserve = p.ammo * 3
			elif item["type"] == "heal":
				p.health = minf(100.0 + UpgradeManager.health_bonus, p.health + item["val"])
			elif item["type"] == "ammo":
				p.ammo = Weapons.SPECS[p.slot].mag
				p.reserve = p.ammo * 3
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed:
		var kc := event.physical_keycode
		if kc >= KEY_1 and kc <= KEY_6:
			_buy_item(kc - KEY_1)
		elif kc == KEY_ENTER or kc == KEY_SPACE or kc == KEY_ESCAPE:
			hide_shop()
			UpgradeUI.show_upgrades()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var size := get_viewport().get_visible_rect().size
		var col_w := 340.0
		var col_h := 90.0
		var start_x := (size.x - (col_w * 2.0 + 30.0)) * 0.5
		var start_y := size.y * 0.28
		
		for i in ITEMS.size():
			var row := i / 2
			var col := i % 2
			var cx := start_x + col * (col_w + 30.0)
			var cy := start_y + row * (col_h + 20.0)
			var rect := Rect2(cx, cy, col_w, col_h)
			if rect.has_point(event.position):
				_buy_item(i)
				return
		
		var btn_rect := Rect2(size.x * 0.5 - 120, size.y * 0.85, 240, 50)
		if btn_rect.has_point(event.position):
			hide_shop()
			UpgradeUI.show_upgrades()
