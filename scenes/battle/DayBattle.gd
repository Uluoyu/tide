extends "res://scenes/battle/BattleSample.gd"

const Combat = preload("res://src/simulation/Battle.gd")
var combat: Combat
var pet: Dictionary
var ended: bool = false
var clock: String
var foe: Dictionary
var party: Array
var choice: int = 0
var switching: bool = false

func sync(s: Dictionary) -> void:
	party = s.party
	if not s.battle.is_empty():
		foe = s.battle
		pet = s.party[s.battle.active]
		hp = s.battle.hp
		species = {"rock":1,"kelp":2}.get(combat.data.species[pet.species].type,0)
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
		message = combat.data.species[foe.species].name + ("已送入潮灵箱！" if "boxed" in events else "加入了队伍！")
	elif "won" in events:
		message = "获胜！伙伴升级了！" if "level_up" in events else "获胜！获得经验。"
	elif "fled" in events:
		message = "野生潮灵逃走了。"
	elif "switched" in events:
		message = "换上"+combat.data.species[pet.species].name+"！"
	elif "skip_para" in events or "skip_sleep" in events:
		message = "受异常影响，未能行动。"
	elif "escaped" in events:
		message = "脱离战斗，已安全撤离"
	elif "missed" in events:
		message = "挣脱了！  我方 −%d" % lost
	elif "blocked" in events:
		message = "没逃掉！  我方 −%d" % lost
	if "day_started" in events:
		message = "夜深了，返回家园。"
	if "relief" in events:
		message = "伙伴倒下，下一只接替！"
	if "wiped" in events:
		message = "队伍全员昏迷…"
	queue_redraw()

func _portrait(_who: int, at: Vector2, back: bool, blink: bool = false) -> void:
	var kind: String = pet.species if back else foe.species
	var p: Vector2 = at.round()
	draw_rect(Rect2(p.x-24,p.y-3,48,6),Color("63364d62"))
	draw_spirit(combat.data.species[kind].frame,p,back,Color(1.8,1.8,1.8) if blink else Color.WHITE)

func _health(x: int, y: int, member: Dictionary, value: int, ally: bool) -> void:
	var profile: Dictionary = combat.data.species[member.species]
	var top: int = member.max_hp
	timber(Rect2(x,y,152,49))
	diamond(Vector2(x+11,y+13),4,PINE if ally else RUST)
	text_at(x+20,y+17,("" if ally else "野生 ")+profile.name,INK)
	text_at(x+110,y+17,"Lv. %d" % member.level,RUST,11)
	meter(Rect2(x+10,y+23,132,5),value,top,LEAF if value*3 > top else CORAL)
	text_at(x+10,y+42,Combat.TYPES[profile.type]+"系  "+Combat.STATUS[member.status],RUST,10)
	text_at(x+76,y+42,"HP %02d / %02d" % [value,top],INK,10)
	if not ended:
		var mods: Dictionary = foe.ally if ally else foe.wild
		if mods != Combat.stages():
			var baseline: int = y-6 if ally else y+63
			timber(Rect2(x,baseline-13,152,17))
			centered(x+76,baseline,"攻 %+d    防 %+d    速 %+d" % [mods.atk,mods.def,mods.spd],PINE,10)

func _draw() -> void:
	_arena(1)
	_health(12,13,foe,hp,false)
	_health(316,141,pet,pet.hp,true)
	timber(Rect2(8,195,464,68))
	var chance: int = roundi(100*combat.chance(hp,foe.species,foe.level,foe.status))
	text_at(18,212,clock+"  ·  "+("战斗结束" if ended else "捕获率 %d%%" % chance),PINE,11)
	var feedback: String = "投贝中…" if animation == "throw" else message
	var long_message: bool = not ended and THEME.default_font.get_string_size(feedback,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x > 130
	if not long_message:
		text_at(18,229,feedback,INK,10)
	draw_rect(Rect2(17,236,446,1),RIM)
	if ended:
		keycap(324,216,"空格" if busy() else "E",GOLD)
		text_at(345,220,"跳过动画" if busy() else "继续",INK)
		centered(240,254,"随行伙伴 %d / 6     ·     剩余潮灵贝 ×%d" % [party.size(),capsules],UMBER,11)
	else:
		for j: int in 4:
			var x: int = 154+j*58
			wood_slot(Rect2(x,202,54,27),slot == j,true)
			var move: String = combat.data.species[pet.species].moves[j]
			centered(x+27,220,combat.data.moves[move].name,RUST if slot == j else INK,11)
		keycap(399,216,"Q",GOLD if capsules else MUTED)
		centered(436,220,"投贝 ×%d" % capsules,RUST if capsules else UMBER,11)
		if long_message:
			centered(240,254,feedback,RUST,11)
		elif busy():
			centered(240,254,"F  切速 ×%d      空格  跳过动画" % speed,UMBER,11)
		else:
			centered(240,254,"← → 选招      E 出招      Tab 换人      Esc 逃跑      F 切速 ×%d" % speed,INK,11)
	if switching:
		draw_rect(Rect2(0,0,480,270),Color("101f36ac"))
		timber(Rect2(115,28,250,197))
		centered(240,50,"替换出战伙伴",RUST,14)
		for i: int in party.size():
			var p: Dictionary = party[i]
			var y: int = 71+i*22
			if i == choice:
				wood_slot(Rect2(129,y-15,222,20),true)
			text_at(138,y,combat.data.species[p.species].name,INK)
			text_at(211,y,"Lv.%d    HP %d/%d" % [p.level,p.hp,p.max_hp],UMBER,11)
			text_at(316,y,"出战" if i == foe.active else Combat.STATUS[p.status],RUST,10)
		centered(240,210,"↑ ↓ 选择     E 换人     Esc 取消",PINE,11)
