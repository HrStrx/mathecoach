extends Node2D
class_name NumeriaWorld

signal interaction_requested(kind: String, index: int)

const BASE_W := 1100.0
const BASE_H := 690.0
const DX := 32.0
const DY := 18.0
const CENTER := Vector2(550.0, 74.0)

var player := Vector2(7.0, 8.5)
var walking := false
var move_vector := Vector2.ZERO
var blocked := false
var timer := 0.0
var rune_completed := [false, false, false]

var textures := {
	"ground": preload("res://assets/village_ground.png"),
	"hero": preload("res://assets/hero.png"),
	"npc": preload("res://assets/npc.png"),
	"rune": preload("res://assets/rune.png"),
	"portal": preload("res://assets/portal.png"),
	"house": preload("res://assets/house.png"),
	"tree": preload("res://assets/tree.png"),
	"chest": preload("res://assets/chest.png"),
	"slime": preload("res://assets/slime.png")
}

var objects := [
	{"kind":"house", "p":Vector2(3.0,3.0)},
	{"kind":"house", "p":Vector2(11.0,3.0)},
	{"kind":"tree", "p":Vector2(1.6,4.7)},
	{"kind":"tree", "p":Vector2(3.2,10.6)},
	{"kind":"tree", "p":Vector2(11.8,12.4)},
	{"kind":"tree", "p":Vector2(13.2,6.1)},
	{"kind":"tree", "p":Vector2(5.0,12.5)},
	{"kind":"npc", "p":Vector2(7.0,7.0), "label":"Meisterin Lyra", "index":0},
	{"kind":"rune", "p":Vector2(4.0,7.0), "label":"Koordinatenrune", "index":0},
	{"kind":"rune", "p":Vector2(9.0,7.0), "label":"Steigungsrune", "index":1},
	{"kind":"rune", "p":Vector2(7.0,3.2), "label":"Funktionsrune", "index":2},
	{"kind":"portal", "p":Vector2(11.0,10.0), "label":"Sternenportal", "index":0},
	{"kind":"chest", "p":Vector2(10.0,4.0), "label":"Vorratstruhe", "index":0},
	{"kind":"slime", "p":Vector2(4.0,10.0), "label":"Waldgeist", "index":0}
]

func screen_pos(p: Vector2) -> Vector2:
	return CENTER + Vector2((p.x - p.y) * DX, (p.x + p.y) * DY)

func _process(delta: float) -> void:
	timer += delta
	if not blocked and move_vector.length() > 0.05:
		var input := move_vector.normalized()
		var change := Vector2(input.x + input.y, input.y - input.x) * delta * 2.45
		var next := player + change
		if next.x >= 0.5 and next.x <= 14.2 and next.y >= 0.5 and next.y <= 14.2:
			player = next
		walking = true
	else:
		walking = false
	queue_redraw()

func _draw() -> void:
	draw_texture(textures["ground"], Vector2.ZERO)
	var render_objects := objects.duplicate()
	render_objects.append({"kind":"hero","p":player})
	render_objects.sort_custom(func(a, b): return screen_pos(a["p"]).y < screen_pos(b["p"]).y)
	for ob in render_objects:
		var p: Vector2 = screen_pos(ob["p"])
		var kind: String = ob["kind"]
		var tex: Texture2D = textures[kind]
		var tint := Color.WHITE
		if kind == "rune" and rune_completed[ob["index"]]:
			tint = Color(0.75, 1.0, 0.82)
		if kind == "portal":
			var glow_size := 51.0 + sin(timer * 2.2) * 4.0
			draw_circle(p + Vector2(0,-76), glow_size, Color(0.20,0.89,0.90,0.14))
		if kind == "rune":
			draw_circle(p + Vector2(0,-54), 25.0 + sin(timer * 3.0 + ob["index"]) * 3.0, Color(0.26,0.96,1.0,0.14))
		var pos := p - Vector2(tex.get_width() / 2.0,tex.get_height())
		if kind == "hero" and walking:
			pos.y += sin(timer * 15.0) * 3.0
		draw_texture(tex, pos, tint)
		if ob.has("label") and player.distance_to(ob["p"]) < 2.0:
			var label_text: String = ob["label"]
			var font := ThemeDB.fallback_font
			var label_width := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_rect(Rect2(p.x - label_width / 2.0 - 8, pos.y - 27, label_width + 16, 25),Color(0.04,0.13,0.19,0.9),true)
			draw_string(font, Vector2(p.x-label_width/2,pos.y-9),label_text,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(1.0,0.94,0.77))
	# Player marker, important for small iPad screens
	var pp := screen_pos(player)
	draw_arc(pp + Vector2(0,-5), 27,0,TAU,32,Color(1.0,0.92,0.53,0.75),2.5)
	for i in range(18):
		var px := 95 + fmod(float(i*137),900.0)
		var py := 92 + fmod(float(i*71),475.0)
		var alpha := 0.18 + 0.14 * sin(timer * 1.8 + i)
		draw_circle(Vector2(px,py+sin(timer+i)*4),1.6,Color(0.95,0.88,0.48,alpha))

func nearest_interactive() -> Dictionary:
	var closest: Dictionary = {}
	var closest_dist := 1.75
	for ob in objects:
		if not ob.has("label"):
			continue
		var dist := player.distance_to(ob["p"])
		if dist < closest_dist:
			closest_dist = dist
			closest = ob
	return closest

func interact() -> void:
	if blocked: return
	var obj := nearest_interactive()
	if obj.is_empty(): return
	interaction_requested.emit(obj["kind"],obj["index"])
