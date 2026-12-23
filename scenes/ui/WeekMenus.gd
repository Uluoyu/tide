extends "res://scenes/ui/SampleCanvas.gd"

const Town = preload("res://src/simulation/Town.gd")
const Combat = preload("res://src/simulation/Battle.gd")
const State = Combat.State
const P = State.Places
var host: Node
var s: Dictionary
var sim: RefCounted

func _page(title: String, info: String, keys: String) -> void:
	timber(Rect2(11,10,458,250))
	waves(26,28)
	text_at(51,36,title,RUST,16)
	centered(357,34,info,PINE,11)
	_cut_rect(Rect2(18,231,444,22),HONEY,3)
	for y: int in [45,230]:
		draw_line(Vector2(23,y),Vector2(457,y),RIM)
	centered(240,247,keys,INK,11)

func _item_icon(id: String, x: int, y: int) -> void:
	var p: Vector2 = Vector2(x,y)
	match id:
		"bean","seed":
			draw_circle(p+Vector2(-2,1),5,Color("87513f"))
			draw_circle(p+Vector2(1,-1),6,RIM)
			draw_circle(p+Vector2(1,-1),5,GOLD if id == "seed" else Color("83ce71"))
			draw_rect(Rect2(x,y-4,3,2),CREAM)
			if id == "bean":
				draw_rect(Rect2(x-6,y-6,5,3),AQUA)
		"copper","tide_crystal":
			var tint: Color = CORAL if id == "copper" else AQUA
			diamond(p,8,tint.darkened(0.55))
			diamond(p-Vector2(1,1),6,tint)
			diamond(p-Vector2(2,3),2,CREAM)
		"shell","shell_capsule":
			draw_circle(p,8,RIM)
			draw_circle(p,7,CREAM)
			for dx: int in [-4,0,4]:
				draw_line(p+Vector2(0,5),p+Vector2(dx,-4),CORAL,2)
			if id == "shell_capsule":
				diamond(p,4,PINE)
				diamond(p,3,AQUA)
		"pack":
			_cut_rect(Rect2(x-4,y-8,8,5),GOLD,1)
			_cut_rect(Rect2(x-7,y-6,14,13),Color("bf6b43"),2)
			draw_rect(Rect2(x-6,y-5,12,5),GOLD)
			draw_rect(Rect2(x-2,y-1,4,3),CREAM)

func _draw_count(x: int, y: int, value: String) -> void:
	var width: int = roundi(THEME.default_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x)
	var area: Rect2 = Rect2(x-2,y-9,width+4,11)
	_cut_rect(area,Color("382416"),2)
	text_at(x,y,value,CREAM,9)

func _create() -> void:
	var rules: Dictionary = sim.day.rules
	_page("初到潮汐镇","春 01    ·    海风农场","N 改名    ↑ ↓ 外观    ← → 伙伴    Enter 出发    Esc 返回")
	text_at(32,70,"名字",PINE)
	for i: int in 4:
		var x: int = 274+49*i
		if host.look == i:
			wood_slot(Rect2(x-19,51,38,34),true)
		draw_player(Vector2(x,81),i)
	centered(240,99,"选择旧潮灵贝中的伙伴",RUST)
	for i: int in 3:
		var profile: Dictionary = rules.species[rules.starters[i]]
		var x: int = 100+i*140
		var chosen: bool = i == host.starter
		wood_slot(Rect2(x-64,106,128,96),chosen,true)
		draw_spirit(profile.frame,Vector2(x,178+(roundi(2*sin(3*seconds)) if chosen else 0)))
		centered(x,194,profile.name+"  ·  "+Combat.TYPES[profile.type]+"系",RUST if chosen else INK)
	centered(240,221,host.notice if host.timeout > 0 else rules.species[rules.starters[host.starter]].entry,PINE,11)

func _bag() -> void:
	var names: Array = ["物品","工具","潮灵贝","重要物品"]
	_page(s.player+"的背包","%d / %d 格     %d 金" % [State.slots(s.bag),24+s.pack*12,s.money],"← → 翻页      Tab 队伍      B 收起")
	for i: int in 4:
		var x: int = 80+i*107
		if i == host.page:
			wood_slot(Rect2(x-47,51,94,23),true)
		centered(x,67,names[i],RUST if i == host.page else UMBER)
	match host.page:
		0:
			_inventory()
		1:
			centered(240,133,"锄头     ·     水壶     ·     铜镐",RUST,15)
			centered(240,173,"走近豆田或矿石按 E，自动选用工具。",INK)
		2:
			centered(240,131,"潮灵贝     %d / 99" % s.bag.shell_capsule,RUST,16)
			centered(240,173,"海边制贝台    3 枚贝壳 + 1 枚结晶 → 2 枚潮灵贝",INK)
		3:
			centered(240,130,"旧潮灵贝     ·     制贝配方" if s.recipe else "去家门口找芸姨。",RUST)
			centered(240,170,"五层电梯已开通" if s.repair == 2 and s.deepest == 5 else "按 J 查看电梯维修进度。",INK)

func _inventory() -> void:
	var capacity: int = State.SLOTS+12*s.pack
	var stacks: Array[String] = []
	var counts: Array[int] = []
	var summary: PackedStringArray = []
	for id: String in ["seed","bean","shell","tide_crystal","copper"]:
		var count: int = s.bag[id]
		if count > 0:
			summary.append("%s ×%d" % [sim.day.rules.items[id],count])
		while count > 0:
			stacks.append(id)
			counts.append(mini(count,State.STACK))
			count -= State.STACK
	var height: int = 30 if s.pack == 2 else 34
	var top: int = [93,84,78][s.pack]
	for slot: int in capacity:
		var x: int = 25+36*(slot%12)
		var y: int = top+height*floori(slot/12.0)
		wood_slot(Rect2(x,y,34,height-1),false,slot < stacks.size())
		if slot < stacks.size():
			_item_icon(stacks[slot],x+14,y+12)
			_draw_count(x+19,y+height-5,str(counts[slot]))
	centered(240,211,"背包空空的" if summary.is_empty() else "    ".join(summary),INK,11)
	centered(240,225,"每格可叠 99 件   ·   潮灵贝单独存放   ×%d" % s.bag.shell_capsule,PINE,10)

func _calendar() -> void:
	_page("潮汐日历",sim.date_text(s.day)+"    ·    未来七天","每日两次低潮均可拾贝      ·      Esc 返回")
	for i: int in 7:
		var day: int = s.day+i
		var w: Array = sim.tides.schedule(s.seed,day)
		var y: int = 80+21*i
		if i == 0:
			wood_slot(Rect2(31,y-15,418,20),true)
		text_at(46,y,sim.date_text(day),RUST if i == 0 else INK)
		for j: int in 2:
			text_at(141+162*j,y,"%s  –  %s" % [sim.clock_text(w[j].x),sim.clock_text(w[j].y)],PINE)
	text_at(46,60,"日期",UMBER,11)
	for j: int in 2:
		waves(143+162*j,54)
		text_at(167+162*j,60,"首次低潮" if j == 0 else "第二次低潮",UMBER,11)
	centered(240,224,"金色标记今天    ·    研究站每日 06:00–20:00 免费治疗",UMBER,11)

func _log() -> void:
	var cost: int = int(sim.day.rules.market.repair)
	_page("镇民与委托","第 %d 天   ·   %d 金" % [s.day,s.money],"农场西侧前往灯塔街      G 送礼      Esc 返回")
	for i: int in 3:
		var id: String = Town.IDS[i]
		var y: int = 69+i*24
		text_at(32,y,Town.NAMES[id],RUST)
		text_at(91,y,Town.bond(s,id),PINE)
		text_at(160,y,"农场门口" if id == "yun" and P.yun_home(s) else "灯塔街",INK)
		text_at(266,y,"喜爱  "+sim.day.rules.items[Town.GIFTS[id]],UMBER,11)
		text_at(384,y,"已送礼" if s.today.gifts & (1<<i) else "可送礼",PINE,11)
	wood_slot(Rect2(25,128,430,70),false,true)
	text_at(36,148,"林叔的委托   ·   修好矿洞电梯",RUST)
	var task: String = ["到灯塔街找林叔接下委托。","交给林叔 %d 块铜矿，背包现有 %d 块。" % [cost,s.bag.copper],"已维修，报酬已领取。"][s.repair]
	text_at(36,168,task,INK)
	text_at(36,187,"最深 %d / 5 层   ·   " % s.deepest+("一层和五层已通车" if s.repair == 2 and s.deepest == 5 else "敲开铜矿找下层梯，抵达五层后可通车"),PINE,11)
	centered(240,217,"制贝 %d 次    ·    已售潮汐豆 %d 颗    ·    待结算 %d 颗" % [s.crafts,s.sales,s.today.shipped],INK,11)

func _shop() -> void:
	var p: Dictionary = sim.day.rules.market
	_page("阿满杂货店","持有  %d 金" % s.money,"↑ ↓ 选择     E 交易一件     Esc 离开")
	var goods: Array = ["豆种","潮灵贝","扩容背包","出售铜矿"]
	var costs: Array = [p.seed,p.shell_capsule,p.pack[s.pack] if s.pack < 2 else 0,-p.copper]
	var counts: Array = [s.bag.seed,s.bag.shell_capsule,24+s.pack*12,s.bag.copper]
	for i: int in 4:
		var y: int = 79+35*i
		wood_slot(Rect2(34,y-20,412,29),host.cursor == i,true)
		_item_icon(["seed","shell_capsule","pack","copper"][i],52,y-5)
		text_at(73,y,goods[i],RUST if host.cursor == i else INK)
		text_at(191,y,("当前 %d 格" if i == 2 else "持有 %d") % counts[i],UMBER)
		text_at(346,y,"已满级" if costs[i] == 0 else "%+d 金" % -costs[i],PINE if i == 3 else RUST)
	centered(240,217,host.notice if host.timeout > 0 else "潮汐豆放进农场收购箱，睡醒就能收到货款。",PINE,11)

func _storage() -> void:
	var r: Dictionary = sim.day.rules
	var page: int = floori(host.storage/30.0)
	_page("潮灵箱  %d / 120" % s.box.size(),"第 %d / 4 页     PgUp / PgDn" % (page+1),"Tab 切换    方向键选择    E 存取    R 交换    Esc 离开")
	if s.party.is_empty():
		centered(240,130,"找芸姨领回伙伴后即可使用潮灵箱。",INK)
		return
	for i: int in s.party.size():
		var y: int = 69+i*25
		if host.partner == i:
			wood_slot(Rect2(20,y-16,115,23),not host.in_box,true)
		text_at(29,y,r.species[s.party[i].species].name,INK,11)
		text_at(92,y,"Lv.%d" % s.party[i].level,PINE,10)
	for i: int in 30:
		var x: int = 168+(i%6)*51
		var y: int = 51+30*floori(i/6.0)
		var k: int = i+30*page
		var selected: bool = k == host.storage and k < s.box.size()
		wood_slot(Rect2(x-23,y,46,29),selected,k < s.box.size())
		if k < s.box.size():
			draw_spirit(r.species[s.box[k].species].frame,Vector2(x,y+26),false,Color.WHITE,28)
	var info: String = "选择左侧伙伴按 E 寄存，队伍至少留一只。"
	if not s.box.is_empty():
		var pet: Dictionary = s.box[host.storage]
		info = "箱中  %s   Lv.%d    HP %d/%d   ·   %s" % [r.species[pet.species].name,pet.level,pet.hp,pet.max_hp,pet.uid]
	centered(240,220,host.notice if host.timeout > 0 else info,PINE,11)

func _dex() -> void:
	var r: Dictionary = sim.day.rules
	var kind: String = r.species.keys()[host.cursor]
	var form: Dictionary = r.species[kind]
	var chain: Array = State.lineage(kind)
	_page("潮灵图鉴  %02d / %02d" % [host.cursor+1,s.dex.size()],"收录  %d / %d" % [s.dex.values().count(2),s.dex.size()],"← → 翻页     X 返回")
	wood_slot(Rect2(42,60,122,134),false,true)
	draw_rect(Rect2(59,165,88,1),RIM)
	draw_spirit(form.frame,Vector2(103,157),false,Color.WHITE if s.dex[kind] else Color(0.26,0.35,0.43))
	centered(103,183,["未发现","见过","已收录"][s.dex[kind]],PINE)
	text_at(176,80,form.name+"  ·  "+Combat.TYPES[form.type]+"系",RUST,16)
	var floors: PackedStringArray = []
	for i: int in r.wild.size():
		if chain[0] in r.wild[i]:
			floors.append(str(i+1))
	var origin: String = "矿洞第 "+"、".join(floors)+" 层" if kind == chain[0] else "由"+r.species[chain[chain.find(kind)-1]].name+"进化"
	text_at(176,109,origin,INK)
	var moves: PackedStringArray = []
	for id: String in form.moves:
		moves.append(r.moves[id].name)
	text_at(176,136,"  /  ".join(moves),PINE,11)
	var day: int = 0
	for pet: Dictionary in s.party+s.box:
		if pet.species in chain and (day == 0 or pet.caught_day < day):
			day = pet.caught_day
	if day:
		text_at(176,164,"本系初遇伙伴    第 %d 天" % day,UMBER,11)
	centered(240,213,form.entry if s.dex[kind] else "遇见它后，就能读到它的故事。",INK)
