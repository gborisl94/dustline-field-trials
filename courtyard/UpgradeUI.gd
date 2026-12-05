# UpgradeUI.gd — Autoload (CanvasLayer), Godot 4.x
# Interface de sélection d'améliorations roguelite entre les étages.
extends CanvasLayer

var _canvas: Control
var _active := false

func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ui)
	add_child(_canvas)
	get_viewport().size_changed.connect(_canvas.queue_redraw)

func show_upgrades() -> void:
	_active = true
	UpgradeManager.generate_choices()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_canvas.queue_redraw()

func hide_upgrades() -> void:
	_active = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_canvas.queue_redraw()

func _draw_ui() -> void:
	if not _active:
		return
	var size := get_viewport().get_visible_rect().size
	var font := ThemeDB.fallback_font
	
	# Fond semi-transparent assombri
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.09, 0.85))
	
	# Titre
	_canvas.draw_string(font, Vector2(0, size.y * 0.22), "CHOISISSEZ UNE AMÉLIORATION", HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(1, 0.85, 0.3, 1))
	_canvas.draw_string(font, Vector2(0, size.y * 0.27), FloorManager.summary(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.8, 0.85, 0.9, 0.9))
	
	# 3 cartes de choix
	var choices = UpgradeManager.active_choices
	var card_w := 280.0
	var card_h := 180.0
	var start_x := (size.x - (card_w * 3.0 + 40.0)) * 0.5
	var card_y := size.y * 0.35
	
	for i in choices.size():
		var ch = choices[i]
		var cx := start_x + i * (card_w + 20.0)
		var rect := Rect2(cx, card_y, card_w, card_h)
		
		# Boîte de la carte
		_canvas.draw_rect(rect, Color(0.10, 0.14, 0.18, 0.95))
		_canvas.draw_rect(rect, Color(1, 0.85, 0.3, 0.8), false, 2.0)
		
		# Numéro de touche / choix
		_canvas.draw_string(font, Vector2(cx + 20, card_y + 40), "[ %d ]" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.75, 0.2, 1))
		
		# Nom de l'amélioration
		_canvas.draw_string(font, Vector2(cx + 20, card_y + 80), ch["name"], HORIZONTAL_ALIGNMENT_LEFT, card_w - 40, 22, Color(1, 1, 1, 1))
		
		# Description
		_canvas.draw_string(font, Vector2(cx + 20, card_y + 120), ch["desc"], HORIZONTAL_ALIGNMENT_LEFT, card_w - 40, 15, Color(0.75, 0.82, 0.88, 0.9))

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed:
		var idx := -1
		if event.physical_keycode == KEY_1 or event.physical_keycode == KEY_KP_1:
			idx = 0
		elif event.physical_keycode == KEY_2 or event.physical_keycode == KEY_KP_2:
			idx = 1
		elif event.physical_keycode == KEY_3 or event.physical_keycode == KEY_KP_3:
			idx = 2
		if idx != -1:
			UpgradeManager.apply_upgrade(idx)
			hide_upgrades()
			var g = get_tree().current_scene
			if g != null and g.has_method("new_round"):
				g.new_round()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var size := get_viewport().get_visible_rect().size
		var card_w := 280.0
		var card_h := 180.0
		var start_x := (size.x - (card_w * 3.0 + 40.0)) * 0.5
		var card_y := size.y * 0.35
		
		for i in 3:
			var cx := start_x + i * (card_w + 20.0)
			var rect := Rect2(cx, card_y, card_w, card_h)
			if rect.has_point(event.position):
				UpgradeManager.apply_upgrade(i)
				hide_upgrades()
				var g = get_tree().current_scene
				if g != null and g.has_method("new_round"):
					g.new_round()
				break
