extends "res://scenes/battle/BattleSample.gd"

const Combat = preload("res://src/simulation/Battle.gd")
var combat: Combat
var pet: Dictionary
var ended: bool = false
var clock: String

func sync(s: Dictionary) -> void:
	if not s.battle.is_empty():
		pet = s.party[s.battle.active]
		hp = s.battle.hp
		species = int(combat.data.species[pet.species].type == "rock")
	capsules = s.bag.shell_capsule

func present(before: Dictionary, s: Dictionary, action: String, events: Array) -> void:
	var old: Dictionary = before.party[before.battle.active]
	ended = s.battle.is_empty()
	sync(s)
	if ended:
		pet = s.party[before.battle.active]
	if "won" in events:
		hp = 0
	var lost: int = old.hp - s.party[before.battle.active].hp
	captured = "caught" in events
	animation = "throw" if action == "throw" else ("hit" if action != "escape" else "run")
	progress = 0
	message = "对方 −%d   我方 −%d" % [before.battle.hp-hp,lost]
	if captured:
		message = combat.data.species[Combat.FOE].name + "加入了队伍！"
	elif "won" in events:
		message = "击倒了" + combat.data.species[Combat.FOE].name + "！"
	elif "escaped" in events:
		message = "脱离战斗，已安全撤离"
	elif "missed" in events:
		message = "挣脱了！  我方 −%d" % lost
	elif "blocked" in events:
		message = "没逃掉！  我方 −%d" % lost
	if "relief" in events:
		message = "伙伴倒下，下一只接替！"
	if "wiped" in events:
		message = "队伍全员昏迷…"
	queue_redraw()

func _portrait(_who: int, at: Vector2, back: bool, blink: bool = false) -> void:
	var kind: String = pet.species if back else Combat.FOE
	var p: Vector2 = at.round()
	draw_rect(Rect2(p.x-24,p.y-3,48,6),Color("63364d62"))
	draw_spirit(combat.data.species[kind].frame,p,back,Color(1.8,1.8,1.8) if blink else Color.WHITE)

func _health(x: int, y: int, kind: String, value: int, ally: bool) -> void:
	var top: int = combat.stat(kind,"hp")
	panel(Rect2(x,y,148,49))
	var tide: bool = combat.data.species[kind].type == "tide"
	diamond(Vector2(x+12,y+14),5,AQUA if tide else GOLD)
	text_at(x+22,y+18,("" if ally else "野生 ")+combat.data.species[kind].name)
	text_at(x+109,y+18,"Lv. %d" % combat.data.battle.level,GOLD,11)
	draw_rect(Rect2(x+10,y+25,128,5),Color("455062"))
	draw_rect(Rect2(x+10,y+25,floori(128.0*value/top),5),AQUA if value*3 > top else GOLD)
	text_at(x+10,y+43,"潮系" if tide else "岩系",MUTED,10)
	text_at(x+76,y+43,"HP %02d / %02d" % [value,top],CREAM,10)

func _draw() -> void:
	_arena(1)
	_health(12,13,Combat.FOE,hp,false)
	_health(320,141,pet.species,pet.hp,true)
	panel(Rect2(8,196,464,39))
	text_at(17,212,clock+"   ·   "+("本回合结束" if ended else "捕获率 %d%%" % roundi(100*combat.chance(hp))),AQUA,11)
	text_at(17,227,"投贝中…" if animation == "throw" else message)
	if ended:
		centered(332,220,"空格  跳过动画" if busy() else "E   继续",GOLD)
	else:
		for j: int in 2:
			var x: int = 187 + j*82
			if slot == j:
				panel(Rect2(x,202,76,27),CREAM,GOLD)
			var move: String = combat.data.species[pet.species].moves[j]
			centered(x+38,220,combat.data.moves[move].name,DARK if slot==j else CREAM)
		centered(408,220,"Q 投贝 ×%d" % capsules,GOLD)
	panel(Rect2(8,239,464,24))
	centered(240,255,"← → 选招    E 出招    Esc 逃跑    F ×%d    空格 跳过动画" % speed,CREAM,11)
