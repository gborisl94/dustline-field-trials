# MainMenuUI.gd — Autoload (CanvasLayer), Godot 4.x
# Menu principal avec Armurerie pour la méta-progression.
extends CanvasLayer

var _canvas: Control
var _active := true
var _in_armory := false

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ui)
	add_child(_canvas)
	get_viewport().size_changed.connect(_canvas.queue_redraw)
	
	# Pause le jeu au démarrage pour laisser place au menu principal
	call_deferred("_pause_game")

func _pause_game() -> void:
	var g = get_tree().current_scene
	if g != null and g.has_method("set_paused"):
		g.set_paused(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_menu() -> void:
	_active = true
	_in_armory = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g = get_tree().current_scene
	if g != null and g.has_method("set_paused"):
		g.set_paused(true)
	_canvas.queue_redraw()

func hide_menu() -> void:
	_active = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var g = get_tree().current_scene
	if g != null and g.has_method("set_paused"):
		g.set_paused(false)
	_canvas.queue_redraw()

func _draw_ui() -> void:
	if not _active:
		return
	var size := get_viewport().get_visible_rect().size
	var font := ThemeDB.fallback_font
	
	# Fond assombri du menu
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.09, 0.96))
	
	if not _in_armory:
		# Titre Principal
		_canvas.draw_string(font, Vector2(0, size.y * 0.28), "DUSTLINE : ROGUELITE TACTIQUE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 42, Color(1, 0.85, 0.3, 1))
		_canvas.draw_string(font, Vector2(0, size.y * 0.35), "Crédits persistants : %d" % MetaProgression.credits, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(0.3, 1, 0.5, 1))
		
		# Bouton Jouer
		var play_rect := Rect2(size.x * 0.5 - 150, size.y * 0.48, 300, 60)
		_canvas.draw_rect(play_rect, Color(0.2, 0.7, 0.3, 0.9))
		_canvas.draw_string(font, Vector2(0, size.y * 0.48 + 38), "JOUER (LANCER LA RUN)", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1, 1, 1, 1))
		
		# Bouton Armurerie
		var armory_rect := Rect2(size.x * 0.5 - 150, size.y * 0.60, 300, 60)
		_canvas.draw_rect(armory_rect, Color(0.15, 0.4, 0.7, 0.9))
		_canvas.draw_string(font, Vector2(0, size.y * 0.60 + 38), "ARMURERIE (DÉBLOQUER DES ARMES)", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1, 1, 1, 1))
	else:
		# Armurerie
		_canvas.draw_string(font, Vector2(0, size.y * 0.15), "ARMURERIE PERMANENTE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(1, 0.85, 0.3, 1))
		_canvas.draw_string(font, Vector2(0, size.y * 0.21), "Crédits : %d" % MetaProgression.credits, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(0.3, 1, 0.5, 1))
		
		var weapons = [
			{"id": "ak", "name": "AK-47 / RIFLE", "cost": 1000},
			{"id": "awp", "name": "AWP / PRECISION", "cost": 2500},
			{"id": "deagle", "name": "DESERT EAGLE", "cost": 500}
		]
		
		var start_y := size.y * 0.32
		for i in weapons.size():
			var w = weapons[i]
			var unlocked = MetaProgression.unlocked_weapons.get(w["id"], false)
			var rect := Rect2(size.x * 0.5 - 220, start_y + i * 90, 440, 75)
			
			var bg := Color(0.12, 0.18, 0.12, 0.9) if unlocked else Color(0.18, 0.14, 0.14, 0.9)
			_canvas.draw_rect(rect, bg)
			_canvas.draw_rect(rect, Color(0.3, 1, 0.3, 0.8) if unlocked else Color(1, 0.5, 0.3, 0.8), false, 2.0)
			
			_canvas.draw_string(font, Vector2(rect.position.x + 20, rect.position.y + 45), w["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 1))
			var status_text = "DÉBLOQUÉ" if unlocked else "Prix : %d Crédits" % w["cost"]
			_canvas.draw_string(font, Vector2(rect.position.x + 240, rect.position.y + 45), status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.3, 1, 0.5, 1) if unlocked else Color(1, 0.85, 0.3, 1))
		
		# Bouton Retour
		var back_rect := Rect2(size.x * 0.5 - 120, size.y * 0.82, 240, 50)
		_canvas.draw_rect(back_rect, Color(0.4, 0.4, 0.4, 0.9))
		_canvas.draw_string(font, Vector2(0, size.y * 0.82 + 32), "RETOOUR AU MENU", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1, 1, 1, 1))

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var size := get_viewport().get_visible_rect().size
		if not _in_armory:
			var play_rect := Rect2(size.x * 0.5 - 150, size.y * 0.48, 300, 60)
			var armory_rect := Rect2(size.x * 0.5 - 150, size.y * 0.60, 300, 60)
			if play_rect.has_point(event.position):
				FloorManager.reset_run()
				UpgradeManager.reset_run()
				hide_menu()
				var g = get_tree().current_scene
				if g != null and g.has_method("new_round"):
					g.new_round()
			elif armory_rect.has_point(event.position):
				_in_armory = true
				_canvas.queue_redraw()
		else:
			var weapons = [{"id": "ak", "cost": 1000}, {"id": "awp", "cost": 2500}, {"id": "deagle", "cost": 500}]
			var start_y := size.y * 0.32
			for i in weapons.size():
				var rect := Rect2(size.x * 0.5 - 220, start_y + i * 90, 440, 75)
				if rect.has_point(event.position):
					MetaProgression.unlock_weapon(weapons[i]["id"], weapons[i]["cost"])
					_canvas.queue_redraw()
			
			var back_rect := Rect2(size.x * 0.5 - 120, size.y * 0.82, 240, 50)
			if back_rect.has_point(event.position):
				_in_armory = false
				_canvas.queue_redraw()
