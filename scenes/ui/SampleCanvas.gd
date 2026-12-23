extends Node2D

signal request_scene(number: int)

const THEME: Theme = preload("res://assets/ui/theme.tres")
const CREAM: Color = Color("fff1ca")
const GOLD: Color = Color("ffcf72")
const AQUA: Color = Color("88edcf")
const DARK: Color = Color("162c42")
const MUTED: Color = Color("bfd5d7")
const FIELD: Texture2D = preload("res://assets/art/studies/field.png")
const PLAYERS = preload("res://assets/art/day/players.png")
const SPIRITS = preload("res://assets/art/day/spirits.png")
var index: int
var seconds: float = 0.0

func panel(area: Rect2, edge: Color = Color("e8bd78"), fill: Color = DARK) -> void:
	draw_rect(area.grow(1), Color("1d2638b0"))
	draw_rect(area, edge)
	draw_rect(area.grow(-1), fill)
	for x: float in [area.position.x, area.end.x-1]:
		for y: float in [area.position.y, area.end.y-1]:
			draw_rect(Rect2(x,y,1,1), DARK)

func text_at(x: int, baseline: int, value: String, color: Color = CREAM, size: int = 12) -> void:
	draw_string(THEME.default_font, Vector2(x, baseline), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func centered(x: int, y: int, value: String, tint: Color = CREAM, size: int = 12) -> void:
	var width: float = THEME.default_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	text_at(x - roundi(width / 2), y, value, tint, size)

func diamond(point: Vector2, radius: int, tint: Color) -> void:
	var dx: Vector2 = Vector2.RIGHT * radius
	var dy: Vector2 = Vector2.DOWN * radius
	draw_colored_polygon([point-dx, point-dy, point+dx, point+dy], tint)

func draw_field_creature(species: int, point: Vector2, back: bool, scale_up: int = 1) -> void:
	var src: Rect2 = Rect2(32 if back else 0, species*32, 32, 32)
	var target: Rect2 = Rect2(point - Vector2(16,28)*scale_up, Vector2(32,32)*scale_up)
	draw_texture_rect_region(FIELD, target, src)

func draw_player(feet: Vector2, look: int, col: int = 0, direction: int = 0, zoom: int = 1) -> void:
	draw_texture_rect_region(PLAYERS,Rect2(feet-Vector2(16,28)*zoom,Vector2(32,32)*zoom),Rect2(96*look+32*col,32*direction,32,32))

func draw_spirit(frame: int, feet: Vector2, back: bool = false, tint: Color = Color.WHITE, size: int = 80) -> void:
	var src: Rect2 = Rect2(80 if back else 0,frame*80,80,80)
	var area: Rect2 = Rect2((feet-Vector2(40,75)*size/80.0).round(),Vector2(size,size))
	draw_texture_rect_region(SPIRITS,area,src,tint)

func nav_strip() -> void:
	panel(Rect2(8,239,464,24))
	text_at(16,255,"1–5  切换",GOLD,11)
	draw_line(Vector2(75,244),Vector2(75,258),Color("4c6373"))
