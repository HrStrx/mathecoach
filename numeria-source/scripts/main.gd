extends Control

# Numeria Godot-Pilot – komplett ohne externe Plugins oder Netzwerkdienste.
# Bei Webexport werden user://-Dateien lokal im Browser abgelegt.

const SAVE_FILE := "user://numeria_pilot_save.json"
const CODE_PREFIX := "NUMERIA-G1:"
const BG := Color("0c2230")
const PANEL_BG := Color("142f3e")
const GOLD := Color("ffe2a3")
const LIGHT := Color("f6f7ed")
const CYAN := Color("7be4e0")

@onready var world: NumeriaWorld = $World
var hud: PanelContainer
var quest_hud: PanelContainer
var action_button: Button
var modal: ColorRect
var mobile_keys := {"left":false,"right":false,"up":false,"down":false}
var state: Dictionary = {}
var active_rune := -1
var active_difficulty := 0
var active_problem: Dictionary = {}
var attempts := 0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	load_local()
	world.interaction_requested.connect(_on_interaction)
	build_hud()
	resized.connect(_layout)
	_layout()
	world.blocked = true
	show_start()

func _new_state(name: String) -> Dictionary:
	return {"version":1,"name":name,"xp":0,"coins":0,"points":0,
		"player":[7.0,8.5],"completed":[false,false,false],
		"repeats":{},"chest_opened":false,"slime_defeated":false}

func load_local() -> void:
	if not FileAccess.file_exists(SAVE_FILE): return
	var file := FileAccess.open(SAVE_FILE,FileAccess.READ)
	if file == null: return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY and _valid_save(parsed):
		state = parsed

func _valid_save(d: Dictionary) -> bool:
	return d.has("name") and d.has("completed") and d.has("player") and d.has("repeats") and d.has("xp") and d.has("coins") and d.has("points") and d["completed"] is Array and d["completed"].size() == 3 and d["player"] is Array and d["player"].size() == 2 and d["repeats"] is Dictionary

func save_local() -> void:
	if state.is_empty(): return
	state["player"] = [world.player.x, world.player.y]
	var file := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(state))

func apply_state() -> void:
	world.player = Vector2(clampf(float(state["player"][0]),0.5,14.2),clampf(float(state["player"][1]),0.5,14.2))
	world.rune_completed = state["completed"].duplicate()
	refresh_hud()

func _process(_delta: float) -> void:
	if state.is_empty() or modal != null:
		world.move_vector = Vector2.ZERO
		return
	var d := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or mobile_keys["left"]: d.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or mobile_keys["right"]: d.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or mobile_keys["up"]: d.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or mobile_keys["down"]: d.y += 1
	world.move_vector = d.normalized()
	if Input.is_action_just_pressed("interact") and not world.blocked and not world.nearest_interactive().is_empty():
		world.interact()
	var nearest := world.nearest_interactive()
	if action_button != null:
		action_button.text = "INTERAGIEREN" if nearest.is_empty() else "✦ " + str(nearest["label"])

func _layout() -> void:
	if world == null: return
	var s: float = minf(size.x / 1100.0, size.y / 690.0)
	world.scale = Vector2(s,s)
	world.position = (size - Vector2(1100,690)*s)/2.0
	if quest_hud != null:
		quest_hud.position.x = size.x - 330

func _style(bg: Color, stroke: Color = Color("35576b")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = stroke
	s.set_border_width_all(2)
	s.set_corner_radius_all(13)
	s.content_margin_left = 13
	s.content_margin_right = 13
	s.content_margin_top = 9
	s.content_margin_bottom = 9
	return s

func _text(value: String, font_size: int=20, color: Color=LIGHT) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(value: String, callback: Callable, accent: bool=false) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(0,49)
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_color_override("font_color", Color("102b38") if accent else LIGHT)
	b.add_theme_color_override("font_hover_color", Color("102b38") if accent else LIGHT)
	b.add_theme_stylebox_override("normal", _style(Color("7ce2d2") if accent else Color("244659")))
	b.add_theme_stylebox_override("hover",_style(Color("aff5df") if accent else Color("385f72")))
	b.add_theme_stylebox_override("pressed",_style(Color("4eb8ae") if accent else Color("173443")))
	b.pressed.connect(callback)
	return b

func _panel_at(rect: Rect2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(PANEL_BG))
	p.position = rect.position
	p.size = rect.size
	add_child(p)
	return p

func build_hud() -> void:
	hud = _panel_at(Rect2(15,14,360,114))
	var column := VBoxContainer.new()
	column.name = "Stats"
	hud.add_child(column)
	quest_hud = _panel_at(Rect2(0,14,318,160))
	var q := VBoxContainer.new()
	q.name = "Quest"
	quest_hud.add_child(q)
	var top_menu := _button("☰  Menü",show_menu)
	top_menu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_menu.offset_left = -158
	top_menu.offset_right = -12
	top_menu.offset_top = 176
	top_menu.offset_bottom = 227
	add_child(top_menu)
	# Touch-D-Pad: Buttons halten, um die Figur zu bewegen.
	var dpad := Control.new()
	dpad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dpad.offset_left = 20
	dpad.offset_right = 220
	dpad.offset_top = -213
	dpad.offset_bottom = -13
	add_child(dpad)
	_add_direction(dpad,"▲",Vector2(70,0),"up")
	_add_direction(dpad,"◀",Vector2(0,70),"left")
	_add_direction(dpad,"▼",Vector2(70,70),"down")
	_add_direction(dpad,"▶",Vector2(140,70),"right")
	action_button = _button("INTERAGIEREN",func(): world.interact(),true)
	action_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action_button.offset_left = -218
	action_button.offset_right = -18
	action_button.offset_top = -94
	action_button.offset_bottom = -23
	add_child(action_button)
	refresh_hud()

func _add_direction(parent: Control, glyph: String, pos: Vector2, key: String) -> void:
	var b := _button(glyph,func(): pass)
	b.position = pos
	b.size = Vector2(62,62)
	b.custom_minimum_size = Vector2(62,62)
	b.button_down.connect(func(): mobile_keys[key] = true)
	b.button_up.connect(func(): mobile_keys[key] = false)
	parent.add_child(b)

func refresh_hud() -> void:
	if hud == null or quest_hud == null: return
	for c in hud.get_node("Stats").get_children(): c.queue_free()
	for c in quest_hud.get_node("Quest").get_children(): c.queue_free()
	if state.is_empty(): return
	var stats: VBoxContainer = hud.get_node("Stats")
	stats.add_child(_text("✦ " + str(state["name"]),23,GOLD))
	stats.add_child(_text("Stufe %d    •    %d XP    •    %d Taler" % [1 + int(int(state["xp"]) / 120), int(state["xp"]), int(state["coins"])],16,CYAN))
	stats.add_child(_text("Lernpunkte: %d" % int(state["points"]),17,LIGHT))
	var q: VBoxContainer = quest_hud.get_node("Quest")
	q.add_child(_text("KAPITEL 1  •  DIE DREI RUNEN",19,GOLD))
	var names := ["Koordinaten", "Steigung", "Funktionswerte"]
	for i in range(3):
		q.add_child(_text(("✓ " if state["completed"][i] else "◇ ")+names[i],16,CYAN if state["completed"][i] else LIGHT))
	quest_hud.position.x = size.x - 330

func _overlay(title: String) -> VBoxContainer:
	if modal != null:
		modal.queue_free()
	modal = ColorRect.new()
	modal.color = Color(0.015,0.055,0.075,0.89)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	world.blocked = true
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_style(BG, Color("7ab8b8")))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -min(355.0,size.x*0.46)
	panel.offset_right = min(355.0,size.x*0.46)
	panel.offset_top = -min(262.0,size.y*0.46)
	panel.offset_bottom = min(262.0,size.y*0.46)
	modal.add_child(panel)
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",13)
	scroll.add_child(v)
	v.add_child(_text(title,29,GOLD))
	return v

func _close_overlay() -> void:
	if modal != null:
		modal.queue_free()
		modal = null
	world.blocked = false
	for key in mobile_keys.keys(): mobile_keys[key] = false

func _show_alert(title: String, message: String) -> void:
	var v := _overlay(title)
	v.add_child(_text(message,21))
	v.add_child(_button("Zurück ins Spiel",_close_overlay,true))

func show_start() -> void:
	var v := _overlay("DIE CHRONIKEN VON NUMERIA")
	v.add_child(_text("Dorf der Koordinaten  •  Godot-Testregion",21,CYAN))
	v.add_child(_text("Erkunde das Dorf, lerne die Gesetze der Funktionsmagie und aktiviere drei Runen. Leicht, Mittel und Schwer sind jederzeit frei wählbar.",19))
	if not state.is_empty():
		v.add_child(_button("▶ Spielstand von " + str(state["name"]) + " fortsetzen",_continue,true))
	v.add_child(_text("Name deiner Spielfigur:",19,GOLD))
	var name_input := LineEdit.new()
	name_input.placeholder_text = "z. B. Nova"
	name_input.max_length = 20
	name_input.text = "Nova"
	name_input.custom_minimum_size.y = 49
	v.add_child(name_input)
	v.add_child(_button("✦ Neues Abenteuer",func():
		state = _new_state(name_input.text.strip_edges() if not name_input.text.strip_edges().is_empty() else "Nova")
		apply_state()
		save_local()
		_close_overlay()
	,true))
	v.add_child(_button("Spielstand-Code eingeben",show_import))
	v.add_child(_text("Steuerung: Pfeiltasten/WASD oder Bildschirmtasten · E/Interagieren",15,CYAN))

func _continue() -> void:
	apply_state()
	_close_overlay()

func show_menu() -> void:
	var v := _overlay("PAUSENMENÜ")
	v.add_child(_text("" + str(state.get("name","Abenteurer")),22,CYAN))
	v.add_child(_text("Bewege dich zu den leuchtenden Runen. Einfache Aufgaben reichen für den Fortschritt aus; höhere Stufen bringen mehr Lernpunkte.",18))
	v.add_child(_button("▶ Weiterspielen",_close_overlay,true))
	v.add_child(_button("Spielstand-Code erzeugen",show_export))
	v.add_child(_button("Spielstand-Code laden",show_import))
	v.add_child(_button("Zum Titelbildschirm",show_start))

func show_export() -> void:
	save_local()
	var payload := JSON.stringify(state)
	var code := CODE_PREFIX + Marshalls.raw_to_base64(payload.to_utf8_buffer())
	var v := _overlay("SPIELSTAND-CODE")
	v.add_child(_text("Diesen Code sicher aufbewahren. Er enthält deinen vollständigen Spielstand und funktioniert auch auf einem anderen iPad.",18))
	var field := TextEdit.new()
	field.text = code
	field.editable = false
	field.custom_minimum_size = Vector2(0,160)
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(field)
	v.add_child(_button("Code kopieren",func():
		DisplayServer.clipboard_set(code)
		field.select_all()
	,true))
	v.add_child(_button("Zurück",show_menu))

func show_import() -> void:
	var v := _overlay("SPIELSTAND LADEN")
	v.add_child(_text("Füge den gesicherten Code vollständig ein.",19))
	var input := TextEdit.new()
	input.custom_minimum_size = Vector2(0,160)
	input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(input)
	var feedback := _text("",17,CYAN)
	v.add_child(feedback)
	v.add_child(_button("Spielstand wiederherstellen",func():
		var code := input.text.strip_edges().replace("\n","").replace("\r","").replace(" ","")
		if not code.begins_with(CODE_PREFIX):
			feedback.text = "Der Code beginnt nicht mit NUMERIA-G1:."
			return
		var raw := Marshalls.base64_to_raw(code.substr(CODE_PREFIX.length()))
		var parsed = JSON.parse_string(raw.get_string_from_utf8())
		if typeof(parsed) != TYPE_DICTIONARY or not _valid_save(parsed):
			feedback.text = "Code beschädigt oder nicht für diese Spielversion geeignet."
			return
		state = parsed
		apply_state()
		save_local()
		_close_overlay()
	,true))
	v.add_child(_button("Zurück",show_start))

func _on_interaction(kind: String,index: int) -> void:
	match kind:
		"npc":
			_show_alert("MEISTERIN LYRA","Willkommen in Numeria! Drei Runen halten das Sternenportal verschlossen. Erforsche Koordinaten, die Steigung und die Funktionswerte. Bei jeder Rune darfst du den Schwierigkeitsgrad selbst wählen.")
		"rune":
			open_rune(index)
		"chest":
			if state["chest_opened"]:
				_show_alert("VORRATSTRUHE","Die Truhe ist bereits geöffnet. Erkunde weitere Orte im Dorf.")
			else:
				state["chest_opened"] = true
				state["coins"] += 25
				save_local()
				refresh_hud()
				_show_alert("SCHATZTRUHE","Du findest 25 Sternentaler! Sie bleiben in deinem Spielstand erhalten.")
		"slime":
			if state["slime_defeated"]:
				_show_alert("WALDGEIST","Der Waldgeist ist bereits beruhigt und wünscht dir viel Erfolg bei den Runen.")
			else:
				open_slime()
		"portal":
			if state["completed"].count(true) == 3:
				_show_alert("DIE DREI RUNEN ERWACHEN!","Glückwunsch! Das Sternenportal ist aktiv. Du hast das erste Testkapitel abgeschlossen. Die nächste Region ist noch in Entwicklung. Du kannst weiterhin zurückgehen und die Runen auf höheren Schwierigkeitsstufen lösen.")
			else:
				_show_alert("VERSIEGELTES PORTAL","Das Sternenportal benötigt drei aktivierte Runen. Es fehlen noch %d." % (3-state["completed"].count(true)))

func open_slime() -> void:
	var v := _overlay("DER WALDGEIST")
	v.add_child(_text("Ein kleiner Waldgeist versperrt den Weg. Du kannst ihn mit einer Koordinatenfrage beruhigen.",20))
	v.add_child(_text("Ein Punkt liegt 2 Schritte rechts und 3 Schritte oben vom Ursprung. Wie lautet seine x-Koordinate?",21,GOLD))
	var answer := LineEdit.new()
	answer.placeholder_text = "x = ?"
	answer.custom_minimum_size.y = 50
	v.add_child(answer)
	var feedback := _text("",18)
	v.add_child(feedback)
	v.add_child(_button("Antwort prüfen",func():
		if answer.text.strip_edges() == "2":
			state["slime_defeated"] = true
			state["coins"] += 12
			state["xp"] += 10
			save_local()
			refresh_hud()
			_show_alert("GESCHAFFT","Der Waldgeist ist besänftigt! +12 Sternentaler und +10 XP.")
		else:
			feedback.text = "Hinweis: Rechts bedeutet eine positive x-Richtung."
	,true))
	v.add_child(_button("Zurück ins Dorf",_close_overlay))

func open_rune(index: int) -> void:
	active_rune = index
	var names := ["DIE KOORDINATENRUNE","DIE STEIGUNGSRUNE","DIE FUNKTIONSRUNE"]
	var v := _overlay(names[index])
	var desc := ["Finde die richtige Lage auf der x- und y-Achse.","Vergleiche, wie stark eine Gerade steigt oder fällt.","Entdecke die Beziehung zwischen x und y."]
	v.add_child(_text(desc[index],19,CYAN))
	v.add_child(_text("Wähle deine Herausforderung:",19,GOLD))
	for diff in range(3):
		var did := diff
		var key := "r%d_d%d" % [index,diff]
		var done := int(state["repeats"].get(key,0))
		var label_text: String = ["LEICHT · 18 Punkte", "MITTEL · 32 Punkte", "SCHWER · 55 Punkte"][diff]
		v.add_child(_button(label_text + "   (" + str(min(done,3)) + "/3 belohnt)",func():start_problem(did),diff==0))
	v.add_child(_text("Jede Stufe bringt dreimal Punkte; danach kannst du beliebig weiter üben.",16))
	v.add_child(_button("Zurück",_close_overlay))

func start_problem(difficulty: int) -> void:
	active_difficulty = difficulty
	attempts = 0
	active_problem = generate_problem(active_rune,difficulty)
	show_problem()

func generate_problem(rune_id: int,difficulty: int) -> Dictionary:
	if rune_id == 0:
		var start_x := 0 if difficulty == 0 else rng.randi_range(-5,5)
		var step := rng.randi_range(1,4+difficulty)
		var direction := 1 if rng.randi_range(0,1)==1 else -1
		var end_x := start_x + direction * step
		var question := "Du startest bei x = %d und gehst %d Felder nach %s. Bei welchem x-Wert landest du?" % [start_x,step,"rechts" if direction>0 else "links"]
		return {"question":question,"answer":end_x,"hint":"Rechts vergrößert den x-Wert, links verkleinert ihn.","solution":"x = %d %s %d = %d" % [start_x,"+" if direction>0 else "−",step,end_x]}
	if rune_id == 1:
		var m := rng.randi_range(1,2+difficulty)
		if difficulty>0 and rng.randi_range(0,1)==0: m = -m
		var x1 := rng.randi_range(-2,2)
		var y1 := rng.randi_range(-3,3)
		var dx := rng.randi_range(1,1+difficulty)
		var x2 := x1+dx
		var y2 := y1+m*dx
		return {"question":"Eine Gerade geht durch A(%d|%d) und B(%d|%d). Welche Steigung m hat sie?" % [x1,y1,x2,y2],"answer":m,"hint":"Vergleiche die Änderung in y mit der Änderung in x.","solution":"m = (%d − (%d)) / (%d − (%d)) = %d" % [y2,y1,x2,x1,m]}
	var m := rng.randi_range(1,2+difficulty)
	if difficulty>0 and rng.randi_range(0,1)==0: m = -m
	var b := rng.randi_range(-3-difficulty,3+difficulty)
	var x := 0 if difficulty==0 else (1 if difficulty==1 else rng.randi_range(-3,3))
	var result := m*x+b
	return {"question":"Die magische Gerade hat die Gleichung y = %dx %s %d. Welchen y-Wert hat sie bei x = %d?" % [m,"+" if b>=0 else "−",abs(b),x],"answer":result,"hint":"Setze den x-Wert in die Gleichung ein. Berechne zuerst die Multiplikation.","solution":"y = %d · (%d) + (%d) = %d" % [m,x,b,result]}

func show_problem(message: String="") -> void:
	var titles := ["Koordinatenzauber","Steigungszauber","Funktionszauber"]
	var v := _overlay(titles[active_rune])
	v.add_child(_text(["LEICHT","MITTEL","SCHWER"][active_difficulty],17,CYAN))
	v.add_child(_text(active_problem["question"],23,GOLD))
	var input := LineEdit.new()
	input.placeholder_text = "Deine Zahl (auch negative Zahlen möglich)"
	input.custom_minimum_size.y = 52
	v.add_child(input)
	var feedback := _text(message,18,CYAN)
	v.add_child(feedback)
	v.add_child(_button("Antwort prüfen",func():
		var value := input.text.strip_edges().replace(",",".")
		if not value.is_valid_float():
			feedback.text = "Bitte gib eine Zahl ein."
			return
		attempts += 1
		if absf(float(value) - float(active_problem["answer"])) < 0.00001:
			problem_solved()
		else:
			feedback.text = "Noch nicht richtig. Versuche es erneut oder nutze den Hinweis."
	,true))
	v.add_child(_button("Tipp anzeigen",func():feedback.text = active_problem["hint"]))
	v.add_child(_button("Andere Schwierigkeit",func():open_rune(active_rune)))

func problem_solved() -> void:
	var key := "r%d_d%d" % [active_rune,active_difficulty]
	var tries := int(state["repeats"].get(key,0))
	var earned := 0
	if tries < 3:
		earned = [18,32,55][active_difficulty]
		if attempts == 1: earned += 10
		state["points"] += earned
		state["xp"] += earned
		state["coins"] += [8,13,22][active_difficulty]
		state["repeats"][key] = tries + 1
	state["completed"][active_rune] = true
	world.rune_completed = state["completed"].duplicate()
	save_local()
	refresh_hud()
	var v := _overlay("RUNE AKTIVIERT!")
	v.add_child(_text("Richtig! " + active_problem["solution"],22,CYAN))
	v.add_child(_text("+%d Lernpunkte. %s" % [earned,"Du kannst die Rune erneut üben." if tries<3 else "Für diese Stufe gibt es keine weiteren Punkte."],19))
	v.add_child(_button("Neue Aufgabe – gleiche Stufe",func():start_problem(active_difficulty),true))
	v.add_child(_button("Schwierigkeit wechseln",func():open_rune(active_rune)))
	v.add_child(_button("Zurück ins Dorf",_close_overlay))

func _exit_tree() -> void:
	save_local()
