extends Node2D

signal request_scene(number: int)

const THEME: Theme = preload("res://assets/ui/theme.tres")
const CREAM: Color = Color("fff1ca")
const GOLD: Color = Color("ffcf72")
const AQUA: Color = Color("88edcf")
const DARK: Color = Color("162c42")
const MUTED: Color = Color("bfd5d7")
const INK = Color("482619")
const PAPER = Color("ffe6af")
const HONEY = Color("f6bd68")
const WOOD = Color("c26b32")
const RIM = Color("ae6137")
const RUST = Color("8b341b")
const PINE = Color("245846")
const UMBER = Color("755036")
const LEAF = Color("77ba52")
const CORAL = Color("ef6947")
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

# Carved outer rail, sunlit top edge and recessed paper lining.
func timber(area: Rect2, fill: Color = PAPER) -> void:
	var large: bool = area.size.y >= 64 and area.size.x >= 180
	var inset: int = 6 if large else 3
	var shadow: Rect2 = area.grow(1)
	shadow.position.y += 3 if large else 2
	_cut_rect(shadow,Color("32182080"),4)
	_cut_rect(area.grow(1),INK,4)
	_cut_rect(area,Color("884220"),3)
	_cut_rect(area.grow_individual(0,0,0,-2),WOOD,3)
	draw_rect(Rect2(area.position+Vector2(3,0),Vector2(area.size.x-6,1)),GOLD)
	if large:
		for x: int in range(int(area.position.x)+16,int(area.end.x)-25,28):
			var w: int = 6+x%13
			draw_rect(Rect2(x,area.position.y+2,w,1),HONEY)
			draw_rect(Rect2(x+3,area.end.y-4,w-2,1),RIM)
		for x: float in [area.position.x+3,area.end.x-4]:
			for y: float in [area.position.y+3,area.end.y-4]:
				draw_rect(Rect2(x-1,y-1,3,3),INK)
				draw_rect(Rect2(x-1,y-1,2,2),GOLD)
	_cut_rect(area.grow(1-inset),Color("843c22"),2)
	_cut_rect(area.grow(-inset),fill,1)
	draw_rect(Rect2(area.position+Vector2(inset+1,inset),Vector2(area.size.x-2*inset-2,1)),fill.lightened(0.48))

func _cut_rect(area: Rect2, tint: Color, corner: int) -> void:
	draw_rect(area.grow_individual(0,-corner,0,-corner),tint)
	for i: int in corner:
		var x: float = area.position.x+corner-i
		var w: float = area.size.x-2*(corner-i)
		draw_rect(Rect2(x,area.position.y+i,w,1),tint)
		draw_rect(Rect2(x,area.end.y-1-i,w,1),tint)

func wood_slot(area: Rect2, selected: bool = false, filled: bool = false) -> void:
	var fill: Color = Color("ffdb83") if selected else (CREAM if filled else Color("efbd7d"))
	_cut_rect(area,RUST if selected else RIM,3)
	_cut_rect(area.grow(-1),WOOD if selected else Color("cd8b51"),2)
	_cut_rect(area.grow(-2),fill,1)
	draw_rect(Rect2(area.position+Vector2(3,area.size.y-2),Vector2(area.size.x-6,1)),GOLD if selected else CREAM)
	if selected:
		for x: float in [area.position.x+2,area.end.x-5]:
			draw_rect(Rect2(x,area.position.y+2,3,3),RUST)

func keycap(x: int, y: int, key: String, tint: Color = CREAM) -> void:
	var w: int = maxi(16,roundi(THEME.default_font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)+8)
	_cut_rect(Rect2(x-floori(w/2.0),y-7,w,15),INK,2)
	_cut_rect(Rect2(x-floori(w/2.0),y-7,w,13),tint,2)
	centered(x,y+3,key,INK,10)

func meter(area: Rect2, amount: int, maximum: int, tint: Color) -> void:
	draw_rect(area.grow(1),INK)
	draw_rect(area,Color("a36545"))
	var w: int = roundi(area.size.x*amount/maximum)
	if amount > 0:
		w = maxi(1,w)
		draw_rect(Rect2(area.position,Vector2(w,area.size.y)),tint)
		draw_rect(Rect2(area.position,Vector2(w,1)),tint.lightened(0.45))
	for i: int in range(1,5):
		draw_rect(Rect2(area.position.x+roundi(area.size.x*i/5),area.position.y,1,area.size.y),Color("152c4055"))

func waves(x: int, y: int, tint: Color = PINE) -> void:
	for i: int in 8:
		var dy: int = [0,-1,-1,0,1,1,0,-1][i]
		draw_rect(Rect2(x+i*2,y+dy,2,2),tint)
		draw_rect(Rect2(x+i*2,y+dy+4,2,1),tint)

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
