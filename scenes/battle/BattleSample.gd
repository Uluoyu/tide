extends "res://scenes/ui/SampleCanvas.gd"

const SKY = preload("res://assets/art/studies/battle.png")
const PORTRAITS = preload("res://assets/art/studies/portraits.png")
const NAMES = ["潮泡", "礁团", "芽鳍"]
const ELEMENTS = ["潮", "岩", "藻"]
const MOVES = [["浪花", "泡沫弹"], ["碎岩", "落石"], ["叶刃", "藤鞭"]]
const TINTS = [Color("72dada"), GOLD, Color("b3df68")]
const ALLY = Vector2(121,178)
const TARGET = Vector2(350,112)
var species: int = 0
var slot: int = 0
var detailed: bool = true
var speed: int = 1
var hp: int = 40
var capsules: int = 2
var captured: bool = false
var animation: String = ""
var progress: float = 0.0
var message: String = "选一招试试吧！"

func _init() -> void:
	index = 5

func busy() -> bool:
	return not animation.is_empty()

func finish_animation() -> void:
	animation = ""
	progress = 0.0

func reset() -> void:
	finish_animation()
	hp = 40
	capsules = 2
	captured = false
	slot = 0
	message = "选一招试试吧！"

func _physics_process(delta: float) -> void:
	seconds += delta
	if busy():
		progress += delta * speed / (1.32 if animation == "throw" else 0.65)
		if progress >= 1.0:
			finish_animation()
	queue_redraw()

func handle(key: Key) -> void:
	match key:
		KEY_F:
			speed = 3 if speed == 1 else 1
		KEY_V:
			detailed = not detailed
		KEY_C:
			species = (species+1)%3
			reset()
		KEY_ESCAPE:
			request_scene.emit(4)
		KEY_SPACE:
			finish_animation()
		_:
			if busy() or hp == 0 or captured:
				return
			match key:
				KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D:
					slot = 1 - slot
				KEY_E, KEY_ENTER:
					var damage: int = mini(hp, [12,22][slot])
					hp -= damage
					animation = "hit"
					message = "%s  −%d HP" % [MOVES[species][slot], damage] if hp else "击倒了！ R 再来"
				KEY_Q:
					if capsules == 0:
						message = "潮灵贝用完了，按 R 重试"
						return
					capsules -= 1
					animation = "throw"
					# P1 intentionally uses a guaranteed outcome at half HP.
					captured = hp <= 20
					message = "捕获成功！ R 再来" if captured else "再削弱一点吧！"

func _portrait(who: int, at: Vector2, back: bool, blink: bool = false) -> void:
	var point: Vector2 = at.round()
	draw_rect(Rect2(point.x-24,point.y-3,48,6),Color("63364d62"))
	if detailed:
		var color: Color = Color(1.7,1.7,1.7) if blink else Color.WHITE
		draw_texture_rect_region(PORTRAITS,Rect2(point-Vector2(40,75),Vector2(80,80)),Rect2(80 if back else 0,who*80,80,80),color)
	else:
		draw_field_creature(who,point,back,2)

func _stats(x: int, y: int, who: int, health: int, ally: bool) -> void:
	panel(Rect2(x,y,148,49))
	diamond(Vector2(x+12,y+14),5,TINTS[who])
	text_at(x+22,y+18,("" if ally else "野生 ")+NAMES[who])
	text_at(x+110,y+18,"Lv. 5",GOLD,11)
	draw_rect(Rect2(x+10,y+25,128,5),Color("455062"))
	draw_rect(Rect2(x+10,y+25,floori(128*health/40.0),5),AQUA if health > 15 else GOLD)
	text_at(x+10,y+43,ELEMENTS[who]+"系",TINTS[who],10)
	text_at(x+80,y+43,"HP %02d / 40" % health,MUTED,10)

func _arena(foe: int) -> void:
	draw_texture(SKY,Vector2.ZERO)
	var bob: float = sin(seconds*3)*1.5
	var hit: bool = animation == "hit"
	var throwing: bool = animation == "throw"
	var lunge: float = sin(minf(1.0,progress*2.0)*PI)*14 if hit else 0.0
	var knock: float = sin(maxf(0.0,progress-0.5)*2*PI)*8 if hit else 0.0
	_portrait(species,ALLY+Vector2(lunge,bob),true)
	if (not captured and not throwing) or (throwing and progress<0.5) or (throwing and not captured and progress>0.91):
		_portrait(foe,TARGET+Vector2(knock,-bob),false,knock>3)
	if hit and progress < 0.6:
		var p: Vector2 = (ALLY-Vector2(0,36)).lerp(TARGET-Vector2(0,32),progress/0.6)
		for i: int in 4:
			diamond(p-Vector2(i*7,-i*2),7-i,TINTS[species])
		diamond(p,4,CREAM)
	if throwing or captured:
		var t: float = minf(1,progress*2) if throwing else 1.0
		var q: Vector2 = (ALLY-Vector2(0,24)).lerp(TARGET-Vector2(0,10),t)
		q.y -= sin(PI*t)*65
		q.x += sin(maxf(progress-0.5,0)*12*PI)*4
		draw_circle(q,11,DARK)
		draw_circle(q,9,CREAM)
		for j: int in [-1,0,1]:
			draw_line(q+Vector2(0,7),q+Vector2(j*6,-5),Color("ed8659"),2)
		diamond(q,4,AQUA)

func _draw() -> void:
	var foe: int = (species + 1)%3
	var throwing: bool = animation == "throw"
	_arena(foe)
	_stats(12,13,foe,hp,false)
	_stats(320,141,species,40,true)
	panel(Rect2(8,196,464,39))
	text_at(17,212,NAMES[species]+"   ·   "+("B  战斗图" if detailed else "A  行走帧"),AQUA,11)
	text_at(17,227,"投贝中…" if throwing else message)
	for j: int in 2:
		var x: int = 187 + j*82
		if slot == j:
			panel(Rect2(x,202,76,27),CREAM,GOLD)
		centered(x+38,220,MOVES[species][j],DARK if slot==j else CREAM)
	centered(408,220,"Q  投贝 ×%d" % capsules,GOLD)
	nav_strip()
	centered(274,255,"← → 选招   E 出招   C 换宠   V 换图   F ×%d   R 重来" % speed,CREAM,11)
