extends Node
## Native Godot port of Kapıdakiler v5's simulation, independent of the view.
## The original HTML is preserved in reference/. Short state keys match its data.
signal changed
const DAY = 62.0
const NIGHT = 42.0
const XL = 60.0
const XR = 340.0
const LAD = 200.0
# Keep the nine original room IDs stable for saved jobs, construction and guards.
const ROOM_ORDER = [0,1,9,2, 3,4,10,5, 6,7,11,8]
const COLUMNS = 4
const CW = (XR - XL) / COLUMNS
const FY = [188.0, 288.0, 388.0]
const SAVE_PATH = "user://kapidakiler_v6.save"

var data: Dictionary
var s: Dictionary = {}
var meta: Dictionary = {"far": 0, "runs": 0, "car": 0}
var speed: float = 1.0
var save_path: String = SAVE_PATH

func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/kapidakiler.json"))
	new_selection()

func notify(message: String, important: bool = false) -> void:
	s.msg = {"t": message, "bad": important, "n": int(s.get("msg", {}).get("n", 0)) + 1}

func note(message: String, bad: bool = false) -> void:
	s.hist.append([s.no, message, bad])

func character(id: String) -> Dictionary:
	for c in data.C:
		if c.id == id:
			return c
	return s.get("ex", {}).get(id, {})

func archetype(id: String) -> String:
	return str(character(id).get("tr", id))

func person_name(id: String) -> String:
	return str(character(id).get("n", id))

func person(id: String) -> Dictionary:
	for x in s.team:
		if x.id == id:
			return x
	return {}

func home() -> Array:
	return s.team.filter(func(x): return x.st != "out")

func has_trait(id: String) -> bool:
	return s.team.any(func(x): return archetype(x.id) == id)

func relationship_key(a: String, b: String) -> String:
	var pair = [a, b]
	pair.sort()
	return "|".join(pair)

func relationship_data(a: String, b: String) -> Array:
	var k = relationship_key(a, b)
	if s.r.has(k):
		return s.r[k]
	for r in data.R0:
		if relationship_key(r[0], r[1]) == k:
			return [r[2], r[3]]
	return [0, ""]

func rel(a: String, b: String) -> int:
	return int(relationship_data(a, b)[0])

func why(a: String, b: String) -> String:
	return relationship_data(a, b)[1]

func set_rel(a: String, b: String, v: int, reason: String = "") -> void:
	s.r[relationship_key(a, b)] = [clampi(v, -3, 3), reason if not reason.is_empty() else why(a, b)]

func pl() -> Dictionary:
	return data.PLACE[s.pl]

func ev() -> String:
	var events = s.get("evs", ["sakin"])
	return events[clampi(int(s.get("day", 1)) - 1, 0, events.size() - 1)]

func room_index(kind: String) -> int:
	for i in range(s.rooms.size()):
		if s.rooms[i].t == kind:
			return i
	return -1

func room_x(i: int) -> float:
	return XL + CW * (ROOM_ORDER.find(i) % COLUMNS + 0.5)

func floor_y(i: int) -> float:
	return FY[clampi(floori(ROOM_ORDER.find(i) / float(COLUMNS)), 0, 2)]

func empty_rooms() -> Array:
	return ["yatak","ates","","kapiL","mutfak","kapiR","","","","","",""].map(func(t): return {"t": t, "p": 0.0, "b": ""})

func new_selection() -> void:
	s = {"v": 6, "p": "sec", "sel": [], "look": "", "team": [], "z": [], "fx": [], "ex": {}, "r": {},
		"night": false, "pl": "orman", "day": 1, "no": 1, "door": {"L": 100.0, "R": 100.0},
		"rooms": empty_rooms(), "msg": {}, "fc": {"L": 0, "R": 0}, "guest": {}, "gang": {}}
	for i in [2, 6, 7, 8]:
		s.rooms[i].t = {2:"kule",6:"su",7:"bahce",8:"revir"}[i]
	speed = 1.0

func toggle_selection(id: String) -> void:
	if s.p != "sec" or character(id).is_empty():
		return
	s.look = id
	if id in s.sel:
		s.sel.erase(id)
	elif s.sel.size() < 5:
		s.sel.append(id)

func make_person(id: String, xpos: float, job: int) -> Dictionary:
	return {"id": id, "x": xpos, "y": 288.0, "hp": 100.0, "tok": 80.0, "en": 75.0 + randi_range(0,22),
		"mor": 70.0, "job": job, "st": "", "tm": 0.0, "sec": "temiz", "at": s.get("tot", 0), "arm": "",
		"kz": 0.0, "hold": false, "crisis": 0.0, "dj": -1, "ad": -1, "act": "", "dir": 1, "cd": 0.0,
		"known": "", "arr": false, "going": false, "say": "", "sayT": 0.0, "warn": 0.0, "fresh": false,
		"boost": 0.0, "why": "", "wv": 0.0, "wt": 0.0, "stood": -1, "back": 4, "what": "y", "side": "L", "run": ""}

func start(ids: Array) -> bool:
	if ids.size() != 5:
		return false
	var seen = []
	for id in ids:
		if id in seen or character(id).is_empty():
			return false
		seen.append(id)
	s = {"v": 6, "p": "oyun", "no": 1, "pl": "orman", "car": mini(int(meta.car), 1), "tot": 0, "run": 0.0,
		"y": 8.0, "s": 8.0, "m": 14.0, "mol": 1, "team": [], "ex": {}, "r": {}, "zid": 0, "hist": [], "dmg": {},
		"dead": [], "gone": [], "left": [], "kills": 0, "grudge": "", "td": [0,0,0,0], "noise": 0.0, "trip": 0,
		"pool": [], "kept": [], "gg": 0, "g": {}}
	for i in range(ids.size()):
		s.team.append(make_person(ids[i], 130.0 + i * 32.0, 4))
	s.team[0].arm="balta"
	for c in data.C:
		if c.id not in ids:
			s.pool.append(c.id)
	s.pool.shuffle()
	meta.runs += 1
	speed = 1.0
	settle()
	changed.emit()
	return true

const GARAGE=8
const PARTS=["Akü","Kablo","Kayış","Radyatör","Lastik","Jant","Yakıt pompası","Benzin"]
const REPAIR_COST=3
const SYSTEMS=["Elektrik","Motor","Tekerlek","Yakıt"]

func garage_active() -> bool:
	return s.p=="oyun" and s.no==1 and s.has("repair")

func road_ready() -> bool:
	return garage_active() and s.repair.step>=PARTS.size()/2

func next_part() -> String:
	if not garage_active() or road_ready() or s.repair.found>=2:
		return ""
	return PARTS[s.repair.step*2+s.repair.found]

func part_scout() -> bool:
	return s.team.any(func(x): return x.st in ["git","out"] and x.what=="part")

func garage_status() -> String:
	if road_ready():
		return "Kamyonet hazır"
	var info=SYSTEMS[s.repair.step]
	if next_part()!="":
		return info+"   ·   "+next_part()+(" aranıyor" if part_scout() else " eksik")
	if s.repair.progress==0 and s.m<REPAIR_COST:
		return info+"   ·   3 malzeme gerekli"
	if not busy(GARAGE):
		return info+"   ·   Tamirci bekleniyor"
	return info+"   ·   Onarım %%%d" % floori(s.repair.progress*100)

func build_options(i:int) -> Array:
	if not garage_active():
		return data.BUILD
	if i in [3,5]:
		return ["kapiL" if i==3 else "kapiR"]
	return ["yatak","mutfak"]+data.BUILD

func work_on_truck(x:Dictionary,dt:float) -> void:
	if road_ready() or s.repair.found<2:
		return
	if s.repair.progress==0:
		if s.m<REPAIR_COST:
			return
		s.m-=REPAIR_COST
	x.act="cal"
	s.repair.progress+=dt*power(x)/24.0
	if s.repair.progress>=1:
		s.repair.step+=1
		s.repair.progress=0.0
		s.repair.found=0
		notify(garage_status())

func settle() -> void:
	var weather = data.EVT.keys().filter(func(k): return k != "sakin")
	weather.shuffle()
	weather.push_front("sakin")
	s.merge({"day": 1, "night": false, "t": 0.0, "z": [], "q": [], "fx": [], "rooms": empty_rooms(),
		"door": {"L": 70.0, "R": 70.0}, "guest": {}, "gang": {}, "raid": {}, "mn": 0, "brk": {},
		"focus": 0, "gd": 0, "msg": {}, "evs": weather}, true)
	if s.no==1:
		for room in s.rooms:
			room.t=""
		s.rooms[4].t="ates"
		s.rooms[GARAGE].t="garaj"
		s.repair={"step":0,"found":0,"progress":0.0}
		s.car=0
	else:
		s.erase("repair")
	var p = pl()
	if p.has("pre"):
		s.rooms[8].t = p.pre
	for kind in s.kept:
		if room_index(kind) < 0:
			for r in s.rooms:
				if r.t == "":
					r.t = kind
					break
	s.kept = []
	s.m += p.get("mat", 0)
	for i in range(s.team.size()):
		var x = s.team[i]
		x.merge({"x":130.0+i%5*32.0,"y":288.0,"job":4,"st":"","crisis":0.0,"hold":false,
			"dj":-1,"ad":-1,"arr":false,"going":false,"run":"","act":""}, true)
	for i in range(int(p.get("in", 0))):
		spawn("R" if i else "L", {"x": 300.0 if i else 100.0, "y":388.0, "lurk":true})
	forecast()
	meta.far = maxi(int(meta.far), int(s.no))

func forecast() -> void:
	var n = roundi((5.0+(minf(s.day-1,5)*1.15 if garage_active() else (s.day-1)*2.4)+(s.no-1)*3.5)*pl().get("more",1.0)*minf(1.0,0.4+s.team.size()*0.15))
	var l = roundi(n * randf_range(0.25,0.75))
	if pl().get("one",0) or ev() == "suru":
		l = n if randf() < 0.5 else 0
	s.fc = {"L": l, "R": n-l}

func door_max() -> float:
	return 150.0 if room_index("atolye") >= 0 else 100.0

func free_person(x: Dictionary) -> bool:
	return not x.is_empty() and x.st != "out" and x.crisis <= 0 and x.st != "kavga"

func mates(x: Dictionary) -> Array:
	return s.team.filter(func(y): return y.id != x.id and y.st == "" and x.st == "" and y.job == x.job and absf(y.x-x.x)<66 and absf(y.y-x.y)<9)

func power(x: Dictionary) -> float:
	var friends = mates(x).filter(func(m): return rel(x.id,m.id)>0).size()
	return (0.45+x.hp/180.0)*(0.65 if x.mor<30 else 1.0)*(0.6 if x.en<8 else 1.0)*(1.0+0.2*friends)

func move_speed(x: Dictionary) -> float:
	return (30+character(x.id).h*9)*(0.7 if x.hp<35 else 1.0)*(1.4 if x.st=="kos" else 1.0)

func assign(id: String, i: int, automatic: bool = false) -> bool:
	var x = person(id)
	if s.p != "oyun" or not free_person(x) or i < 0 or i >= s.rooms.size():
		return false
	var r = s.rooms[i]
	if (r.t == "" and r.b == "") or r.t == "atolye":
		return false
	if not automatic and not s.night and s.t < DAY-16:
		x.dj = i
	x.ad = i if automatic else -1
	x.job = i
	x.st = ""
	x.tm = 0.0
	x.hold = true
	x.fresh = true
	s.td[0] = 1
	return true

func idle() -> Array:
	return home().filter(func(x): return free_person(x) and x.st=="" and x.job==4 and not x.hold)

func busy(i: int) -> bool:
	return s.team.any(func(x): return x.job==i and (x.hold or i!=4))

func auto_day() -> void:
	var jobs = []
	for i in range(s.rooms.size()):
		if s.rooms[i].b != "" and not busy(i):
			jobs.append(i)
			break
	for t in ["su","bahce"]:
		var i = room_index(t)
		if i>=0 and not busy(i):
			jobs.append(i)
	var fire=room_index("ates")
	if s.team.any(func(x): return x.mor<40) and not busy(fire):
		jobs.append(fire)
	if garage_active() and s.repair.found==2 and not busy(GARAGE):
		jobs.append(GARAGE)
	var doors = [3,5] if s.door.L<s.door.R else [5,3]
	doors=doors.filter(func(i):return s.rooms[i].t!="")
	for i in doors:
		if not busy(i):
			jobs.append(i)
	jobs.append_array(doors+doors)
	for x in idle():
		if x.hp<45:
			var infirmary=room_index("revir")
			var bed=room_index("yatak")
			assign(x.id,infirmary if infirmary>=0 else bed if bed>=0 else fire)
		else:
			assign(x.id, jobs.pop_front() if jobs.size()>0 else doors[0] if doors else fire)
	s.td[0] = 1

func side_count(side: String) -> int:
	if s.night:
		return s.z.filter(func(z): return z.side==side and not z.lurk).size()+s.q.filter(func(q): return q[1]==side).size()
	return 1 if ev()=="sis" else int(s.fc[side]+(s.raid.get("n",0)*2 if s.raid.get("side","")==side else 0))

func defense_score(x: Dictionary) -> float:
	return (character(x.id).g+1+data.ARM.get(x.arm,{}).get("p",0)*0.7)*x.hp/100.0

func auto_defense() -> void:
	var l = side_count("L")
	var r = side_count("R")
	var team = home().filter(func(x): return free_person(x) and x.st!="git" and (x.hp>=45 or s.team.size()<3))
	var tower = room_index("kule")
	if tower>=0 and team.size()>2:
		team.sort_custom(func(a,b): return character(a.id).h>character(b.id).h)
		for guard in team:
			if data.ARM.get(guard.arm,{}).get("gun",0):
				assign(guard.id,tower,true)
				team.erase(guard)
				break
	team.sort_custom(func(a,b): return defense_score(a)>defense_score(b))
	var a = 0.0
	var b = 0.0
	for x in team:
		var left = a<=b if not r and not l else not r or (l>0 and (a+0.1)/(l+0.4)<=(b+0.1)/(r+0.4))
		if left:
			a+=defense_score(x)
		else:
			b+=defense_score(x)
		var j = 3 if left else 5
		var other=5 if left else 3
		if s.rooms[j].t=="" and s.rooms[j].b=="":
			j=other if s.rooms[other].t!="" else room_index("ates")
		if x.job!=j or x.st!="":
			assign(x.id,j,true)
	s.td[0]=1
	s.td[3]=1
	notify("Herkes çitlere!")

func send_out(id: String, what: String) -> bool:
	var x = person(id)
	if what=="part" and (next_part()=="" or part_scout()):
		return false
	if not free_person(x) or what not in ["y","m","part"]:
		return false
	x.back=x.job
	x.st="git"
	x.what=what
	s.td[0]=1
	s.td[2]=1
	return true

func can_build(i: int, kind: String) -> bool:
	if i<0 or i>=s.rooms.size() or kind not in build_options(i):
		return false
	var r = s.rooms[i]
	return r.t=="" and r.b=="" and s.m>=data.ROOM[kind].c and not s.rooms.any(func(q): return q.t==kind or q.b==kind)

func build(i: int, kind: String, worker: String = "") -> bool:
	if not can_build(i,kind):
		return false
	s.m -= data.ROOM[kind].c
	s.rooms[i].b=kind
	s.rooms[i].p=0.0
	s.td[0]=1
	s.td[1]=1
	if worker.is_empty():
		var candidates = home().filter(func(x): return free_person(x) and x.st=="" and x.job not in [3,5])
		candidates.sort_custom(func(a,b): return character(a.id).g>character(b.id).g)
		if candidates.size()>0:
			worker=candidates[0].id
	if not worker.is_empty():
		assign(worker,i)
	return true

func throw_molotov(side: String) -> bool:
	if side not in ["L","R"] or s.mol<=0 or s.mn>=2 or not s.night:
		return false
	s.mn+=1
	s.mol-=1
	for z in s.z:
		if (side=="L" and z.x<XL) or (side=="R" and z.x>XR):
			z.hp-=32
	s.fx.append({"k":"fire","side":side,"t":1.1})
	return true

func give_weapon(a: String, b: String) -> bool:
	var x=person(a)
	var y=person(b)
	if x.is_empty() or y.is_empty() or a==b or x.arm=="" or x.st=="out" or y.st=="out":
		return false
	var old=x.arm
	x.arm=y.arm
	y.arm=old
	for actor in [x,y]:
		if actor.act=="vur" and actor.get("aim",[]).size()==2:
			actor.act=""
			actor.aim=[]
			actor.shot=false
	return true

func find_weapon(x: Dictionary) -> String:
	var pool = ["balta","balta","tabanca"] if s.no<2 else ["balta","tabanca","tabanca","tufek"]
	var a = pool.pick_random()
	var receiver = x if x.arm=="" else {}
	if receiver.is_empty():
		for y in home():
			if y.arm=="":
				receiver=y
				break
	if receiver.is_empty():
		return ""
	receiver.arm=a
	return ", %s buldu%s" % [data.ARM[a].n, " (%s aldı)" % person_name(receiver.id) if receiver.id!=x.id else ""]

func go_to(e: Dictionary, tx: float, ty: float, v: float, dt: float) -> bool:
	var step = v*dt
	if absf(e.y-ty)<1:
		e.y=ty
		var k=tx-e.x
		if absf(k)<=step:
			e.x=tx
			return true
		e.x+=signf(k)*step
		e.dir=signf(k)
		return false
	var on_floor = FY.any(func(f): return absf(e.y-f)<1)
	if on_floor and absf(e.x-LAD)>1.5:
		var k=LAD-e.x
		e.x+=signf(k)*minf(step,absf(k))
		e.dir=signf(k)
		return false
	e.x=LAD
	var k=ty-e.y
	e.y+=signf(k)*minf(step,absf(k))
	return false

func slot(x: Dictionary) -> float:
	var same=s.team.filter(func(y): return y.job==x.job and y.st!="out")
	var i=same.find(x)%5
	var r=s.rooms[x.job].t
	if r=="kapiL":
		return XL+15+i*11
	if r=="kapiR":
		return XR-15-i*11
	return room_x(x.job)-24+(i%4)*17

func quiet_routine_speech() -> void:
	var danger=s.z.any(func(enemy):return not enemy.lurk and enemy.hp>0)
	if not danger and not s.team.any(func(actor):return actor.act=="vur" or actor.st in ["kos","kavga"]):
		return
	for actor in s.team:
		if actor.sayT>0 and actor.say in ["Acıktım","Uykum var","Yemek yok!","Su yok!"]:
			actor.sayT=0.0
			actor.say=""

func talk(x: Dictionary, message: String) -> void:
	x.say=message
	x.sayT=2.8

func mood(x: Dictionary, amount: float, reason: String = "") -> void:
	x.mor=clampf(x.mor+amount,0,100)
	if amount<0 and not reason.is_empty() and (x.wv==0 or -amount>=x.wv or s.run-x.wt>40):
		x.why=reason
		x.wv=-amount
		x.wt=s.run

func group_mood(amount: float, reason: String) -> void:
	for x in s.team:
		mood(x,amount,reason)

func drop_weapon(x: Dictionary) -> void:
	if x.arm!="":
		for y in home():
			if y.id!=x.id and y.arm=="":
				y.arm=x.arm
				return

func hurt(x: Dictionary, damage: float, source: String) -> void:
	x.hp-=damage
	s.dmg[source]=s.dmg.get(source,0.0)+damage
	if x.hp<=0 and x in s.team:
		s.team.erase(x)
		s.dead.append(x.id)
		drop_weapon(x)
		var name=person_name(x.id)
		notify("%s öldü" % name,true)
		note("%s öldü" % name,true)
		for y in s.team:
			var q=rel(x.id,y.id)
			mood(y,-34 if q>0 else -5 if q<0 else -12,"%s öldü" % name)
		s.fx.append({"k":"die","x":x.x,"y":x.y,"t":2.0})

func spawn(side: String, options: Dictionary = {}) -> void:
	var hp=28.0+s.tot*2.0
	s.zid+=1
	var z={"id":s.zid,"x":-10.0-randi_range(0,30) if side=="L" else 410.0+randi_range(0,30),
		"y":288.0,"side":side,"hp":hp,"max":hp,"v":15.0+randf()*7.0,"lurk":false,"k":0,"infected":false,"act":false,"dir":1 if side=="L" else -1,"by":"","ac":0.0,"an":0.0,"lh":hp}
	z.merge(options,true)
	z.lh=z.hp
	s.z.append(z)

func can_engage(x: Dictionary, enemy: Dictionary) -> bool:
	# Raiders retain the original hand-to-hand rules.
	return enemy.k or data.ARM.has(x.arm)

func threat(x: Dictionary, defender: Dictionary = {}) -> Dictionary:
	for z in s.z:
		if z.hp>0 and (defender.is_empty() or can_engage(defender,z)) and not z.lurk and absf(z.y-x.y)<6 and absf(z.x-x.x)<24:
			return z
	return {}

func update_person(x: Dictionary, dt: float) -> void:
	var c=character(x.id)
	var k=archetype(x.id)
	x.sayT=maxf(0,x.sayT-dt)
	x.tok=clampf(x.tok-0.44*dt*(2 if k=="ferit" else 1),0,100)
	if x.st!="uyku" or not x.arr:
		x.en=clampf(x.en-0.62*dt,0,100)
	var fire=room_index("ates")
	var freezing=ev()=="soguk" and not s.team.any(func(y): return y.job==fire and y.act=="otur")
	x.mor=clampf(x.mor-0.09*dt*(5 if freezing else 1),0,100)
	if x.tok<=0:
		hurt(x,1.1*dt,"açlık")
		mood(x,-1.1*dt,"aç kaldı")
		x.why="aç kaldı"
		if x.hp<=0:
			return
	if x.st=="out":
		x.tm-=dt
		if s.night and randf()<0.1*dt:
			hurt(x,randi_range(12,24),"dışarısı")
			if x.hp>0:
				notify("%s dışarıda, karanlıkta yaralandı" % c.n,true)
		if x.tm<=0 and x.hp>0:
			var q=3+roundi(c.h*0.6)+randi_range(0,2)+(3 if k=="riza" else 0)+(3 if ev()=="pazar" else 0)+pl().get("loot",0)
			var result=""
			if x.what=="part":
				result=next_part()
				s.repair.found+=1
			elif x.what=="m":
				s.m+=q
				result="+%d malzeme" % q
			else:
				var a=ceili(q*0.6)
				s.y+=a
				s.s+=q-a+1
				result="+%d yemek, +%d su" % [a,q-a+1]
			s.trip+=1
			var lucky=s.trip==2 or randf()<0.2
			if randf()<(0.1 if k=="zeynep" else 0.22):
				hurt(x,randi_range(10,22),"dışarısı")
			x.st=""
			x.job=x.back
			x.x=20.0 if x.side=="L" else 380.0
			x.y=288.0
			if x.hp>0:
				notify("%s döndü: %s%s" % [c.n,result,find_weapon(x) if lucky else ""])
		return
	var near_list=s.z.filter(func(z): return absf(z.y-x.y)<6 and absf(z.x-x.x)<24 and z.hp>0)
	near_list.sort_custom(func(a,b): return absf(a.x-x.x)<absf(b.x-x.x))
	var near={}
	for candidate in near_list:
		candidate.lurk=false
		if can_engage(x,candidate):
			near=candidate
			break
	var r=s.rooms[x.job]
	var side="L" if r.t=="kapiL" else "R" if r.t=="kapiR" else ""
	var at_door=side!="" and absf(x.y-288)<2 and absf(x.x-(XL if side=="L" else XR))<92
	if at_door and x.fresh:
		x.fresh=false
		x.boost=4.0
	x.boost=maxf(0,x.boost-dt)
	var arm=data.ARM.get(x.arm,{})
	var reach=75 if arm.get("gun",0) else 30
	var line=[]
	if at_door and x.st=="":
		line=s.z.filter(func(z): return can_engage(x,z) and z.side==side and z.y==288 and absf(z.x-(XL if side=="L" else XR))<reach and z.hp>0)
	var foe=near
	if foe.is_empty():
		for z in line:
			if z.id==s.focus:
				foe=z
				break
		if foe.is_empty() and line.size()>0:
			foe=line[0]
	x.act=""
	x.aim=[]
	x.shot=false
	if not foe.is_empty():
		foe.hp-=(1.6+c.g*1.25+arm.get("p",0))*power(x)*(2 if x.boost>0 else 1)*(1.35 if foe.id==s.focus else 1)*dt
		foe.by=x.id
		x.act="vur"
		x.aim=[foe.x,foe.y-30]
		x.shot=bool(arm.get("gun",0))
		x.dir=signf(foe.x-x.x) if foe.x!=x.x else 1
		if side!="" and s.night:
			x.stood=s.tot
		if x.shot:
			s.noise+=arm.get("z",0)*pl().get("noise",1)*dt
			if s.noise>=1 and s.night and s.t<NIGHT-8:
				s.noise=0.0
				spawn(("R" if s.fc.R else "L") if pl().get("one",0) else ["L","R"].pick_random())
				notify("Silah sesi yeni bir zombi çekti",true)
		if not near.is_empty():
			return
	x.cd-=dt
	if x.st=="" and foe.is_empty() and x.cd<=0 and x.hp>30:
		for f in home():
			if f.id!=x.id and rel(x.id,f.id)>0 and f.hp<75 and not threat(f,x).is_empty() and absf(f.x-x.x)+absf(f.y-x.y)>26:
				x.st="kos"
				x.run=f.id
				x.tm=9.0
				talk(x,"Dayan %s!" % person_name(f.id))
				break
	if x.st=="kos":
		x.tm-=dt
		var f=person(x.run)
		if f.is_empty() or x.tm<=0 or threat(f,x).is_empty():
			x.st=""
			x.cd=8.0
		else:
			go_to(x,f.x+(-12 if x.x<f.x else 12),f.y,move_speed(x),dt)
			return
	if x.st=="kavga":
		x.tm-=dt
		x.act="vur"
		if x.tm<=0:
			x.st=""
			x.cd=4.0
		return
	if x.st=="git":
		if not x.going:
			x.side="L" if s.door.L<=0 or (pl().get("one",0) and s.fc.R>0) or x.x<LAD else "R"
			x.going=true
		if go_to(x,0.0 if x.side=="L" else 400.0,288.0,move_speed(x),dt):
			x.st="out"
			x.going=false
			x.tm=(30-c.h*2.4)/(2 if k=="zeynep" else 1)+4
			if x.what=="part":
				x.tm+=19
		return
	if x.crisis<=0 and x.mor<9 and x.st!="kriz":
		x.crisis=16.0
		x.st="kriz"
		talk(x,"Yeter artık!")
		notify("%s krizde: %s" % [c.n,x.why if x.why!="" else "çok yoruldu"],true)
		note("%s krize girdi" % c.n,true)
	if x.st=="kriz":
		x.crisis-=dt
		if go_to(x,room_x(fire)+10,floor_y(fire),move_speed(x),dt):
			x.mor=minf(100,x.mor+2.8*dt)
		if x.crisis<=0:
			x.crisis=0.0
			x.st=""
			x.mor=maxf(x.mor,42)
			x.wv=0.0
		return
	var under_attack=at_door and s.z.any(func(z):return z.side==side and not z.lurk and z.hp>0)
	if x.st=="" and not under_attack:
		if x.tok<38 and s.y>=1 and s.s>=1:
			x.st="ye"
			x.tm=2.2
			talk(x,"Acıktım")
		elif x.en<(6 if s.night and side!="" else 16):
			x.st="uyku"
			talk(x,"Uykum var")
		elif x.tok<20 and x.warn<=0:
			x.warn=9.0
			talk(x,"Yemek yok!" if s.y<1 else "Su yok!")
	x.warn-=dt
	if x.st=="ye":
		var kitchen=room_index("mutfak")
		if kitchen<0:
			kitchen=fire
		if go_to(x,room_x(kitchen)+(s.team.find(x)%4)*11-16,floor_y(kitchen),move_speed(x),dt):
			x.tm-=dt
			x.act="ye"
			if x.tm<=0:
				if s.y>=1 and s.s>=1:
					s.y-=1
					s.s-=1
					x.tok=minf(100,x.tok+(72 if has_trait("nilgun") else 55))
					x.mor=minf(100,x.mor+4)
				x.st=""
		return
	if x.st=="uyku":
		var bed=room_index("yatak")
		var rest=bed if bed>=0 else fire
		x.arr=go_to(x,room_x(rest)-24+(s.team.find(x)%5)*13,floor_y(rest),move_speed(x),dt)
		if x.arr:
			x.en=minf(100,x.en+(4.6 if bed>=0 else 2.4)*dt)
			if bed>=0:
				x.hp=minf(100,x.hp+0.5*dt)
			x.act="uyu" if bed>=0 else "otur"
			if x.en>=88:
				x.st=""
				x.arr=false
		return
	if not go_to(x,slot(x),floor_y(x.job),move_speed(x),dt):
		return
	var foe_mate={}
	for m in mates(x):
		var q=rel(x.id,m.id)
		var mt=archetype(m.id)
		if q>0:
			x.mor=minf(100,x.mor+0.35*dt)
		if q<0:
			foe_mate=m
		if mt=="can":
			x.mor=minf(100,x.mor+0.6*dt)
		if mt=="riza" and q<=0:
			x.mor=maxf(0,x.mor-0.15*dt)
		if mt=="defne":
			x.hp=minf(100,x.hp+1.1*dt)
	if not foe_mate.is_empty() and not under_attack:
		x.kz+=dt*-rel(x.id,foe_mate.id)*(0.4 if has_trait("hatice") else 1)
		if x.kz>16 and foe_mate.st=="":
			x.kz=0.0
			foe_mate.kz=0.0
			for pair in [[x,foe_mate],[foe_mate,x]]:
				var a=pair[0]
				var b=pair[1]
				a.st="kavga"
				a.tm=3.0
				a.dir=signf(b.x-a.x) if b.x!=a.x else 1
				mood(a,-10,"%s ile kavga etti" % person_name(b.id))
				hurt(a,5,"kavga")
			talk(x,"Sen sus!")
			notify("%s ile %s kavga etti: %s" % [c.n,person_name(foe_mate.id),why(x.id,foe_mate.id)],true)
			note("%s ile %s kavga etti" % [c.n,person_name(foe_mate.id)],true)
			return
	if x.act=="vur":
		return
	var w=power(x)*dt
	var yu=2 if k=="yusuf" else 1
	if r.b!="":
		r.p+=w*yu*(0.7+c.g*0.12)/9.0
		x.act="cal"
		if r.p>=1:
			r.t=r.b
			r.b=""
			r.p=0.0
			notify("%s hazır" % data.ROOM[r.t].n)
		return
	if side!="":
		if s.door[side]<door_max() and s.m>0:
			var q=minf(w*(2.2+c.g*0.7)*yu*(2 if room_index("atolye")>=0 else 1),s.m*16)
			s.door[side]=minf(door_max(),s.door[side]+q)
			s.m=maxf(0,s.m-q/16.0)
			x.act="cal"
	elif r.t=="garaj":
		work_on_truck(x,dt)
	elif r.t=="yatak":
		x.en=minf(100,x.en+4.6*dt)
		x.hp=minf(100,x.hp+0.6*dt)
		x.act="uyu"
	elif r.t=="ates":
		x.mor=minf(100,x.mor+2*dt)
		for y in home():
			if y.id!=x.id:
				y.mor=minf(100,y.mor+c.i*0.04*dt)
		x.act="otur"
	elif r.t=="mutfak":
		if x.hold and (s.m>=5 or r.p>0):
			if r.p==0:
				s.m-=5
			r.p+=w/17.0
			x.act="cal"
			if r.p>=1:
				r.p=0.0
				s.mol+=1
				notify("Molotof hazır")
	elif r.t=="su":
		r.p+=w/5.2*(2 if ev()=="yagmur" else 1)
		x.act="cal"
		if r.p>=1:
			r.p=0.0
			s.s+=1
	elif r.t=="bahce":
		if r.p>0 or s.s>=1:
			if r.p==0:
				s.s-=0.5
			r.p+=w/7.0
			x.act="cal"
			if r.p>=1:
				r.p=0.0
				s.y+=1
		elif x.warn<=0:
			x.warn=8.0
			talk(x,"Su yok!")
	elif r.t=="revir":
		x.hp=minf(100,x.hp+2.8*dt)
		x.act="uyu"
	elif r.t=="kule" and arm.get("gun",0):
		var guards=s.team.filter(func(y): return y.job==x.job and y.st=="" and data.ARM.get(y.arm,{}).get("gun",0))
		if guards.size()>0 and guards[0].id==x.id:
			var targets=s.z.filter(func(z): return not z.lurk and z.x>4 and z.x<396 and z.hp>0)
			targets.sort_custom(func(a,b):
				if (a.id==s.focus)!=(b.id==s.focus):
					return a.id==s.focus
				return absf(a.x-200)<absf(b.x-200))
			if targets.size()>0:
				var z=targets[0]
				z.hp-=(1.2+c.h*0.75+arm.p*0.5)*power(x)*(2 if k=="elif" else 1)*dt
				z.by=x.id
				x.act="vur"
				x.shot=true
				x.aim=[z.x,z.y-30]

func update_zombie(z: Dictionary, dt: float) -> void:
	if z.hp<=0:
		return
	if z.lurk:
		if home().any(func(x): return absf(x.y-z.y)<6 and absf(x.x-z.x)<60) or (s.night and s.t>6):
			z.lurk=false
		else:
			return
	var edge=XL-8 if z.side=="L" else XR+8
	var outside=z.y==288 and (z.x<=edge+0.5 if z.side=="L" else z.x>=edge-0.5)
	var candidates=home()
	candidates.sort_custom(func(a,b):return absf(a.y-z.y)*2+absf(a.x-z.x)<absf(b.y-z.y)*2+absf(b.x-z.x))
	var prey=candidates[0] if candidates.size()>0 else {}
	if not prey.is_empty() and absf(prey.y-z.y)*2+absf(prey.x-z.x)<20:
		z.act=true
		z.dir=signf(prey.x-z.x) if prey.x!=z.x else 1
		hurt(prey,(6 if z.k else 4.5)*dt,"çete baskını" if z.k else "ısırılan yabancı" if z.infected else "zombiler")
		return
	if outside and s.door[z.side]>0:
		var i=s.z.filter(func(q):
			return q.side==z.side and (q.x>z.x and q.x<=edge+0.5 if z.side=="L" else q.x<z.x and q.x>=edge-0.5)).size()
		var tx=edge-mini(i,3)*6 if z.side=="L" else edge+mini(i,3)*6
		if go_to(z,tx,288.0,z.v,dt):
			z.act=true
			z.dir=1 if z.side=="L" else -1
			s.door[z.side]=maxf(0,s.door[z.side]-(3.6 if z.k else 2.2)*dt)
			if s.door[z.side]<=0 and not s.brk.get(z.side,false):
				s.brk[z.side]=true
				notify("%s çit yıkıldı! İçeri giriyorlar" % ("Sol" if z.side=="L" else "Sağ"),true)
		else:
			z.act=false
		return
	z.act=false
	if not prey.is_empty():
		pursue(z,prey,dt)

func pursue(z: Dictionary, prey: Dictionary, dt: float) -> void:
	# A moving target may change floors or reverse mid-climb. Leave the shaft
	# only at a landing, and never snap sideways to start a climb.
	var step=z.v*dt
	var on_floor=z.y in FY
	if z.y!=prey.y or not on_floor:
		if z.x==LAD:
			z.y=move_toward(z.y,prey.y,step)
			return
		if not on_floor:
			# Recover an off-shaft position from an older save.
			z.x=move_toward(z.x,LAD,step)
			return
		go_to(z,LAD,z.y,z.v,dt)
		return
	go_to(z,prey.x,z.y,z.v,dt)

func generate_stranger() -> String:
	var t=data.JOBS.keys().pick_random()
	var base=character(t)
	var used=s.ex.values().map(func(e): return e.n)
	var names=data.NAMES.filter(func(n): return n not in used)
	if names.is_empty():
		names=data.NAMES.filter(func(n):return not s.team.any(func(x):return person_name(x.id)==n))
	if names.is_empty():
		return ""
	var id="n%d" % s.ex.size()
	var outfit=data.C.pick_random()
	var c={"id":id,"tr":t,"n":names.pick_random(),"j":data.JOBS[t],"i":clampi(int(base.i)+randi_range(-1,1),1,5),
		"h":clampi(int(base.h)+randi_range(-1,1),1,5),"g":clampi(int(base.g)+randi_range(-1,1),1,5),
		"s":data.C.pick_random().s,"k":data.C.pick_random().k,"hr":outfit.hr,"hc":outfit.hc}
	s.ex[id]=c
	return id

func guest_come() -> void:
	var id=s.pool.pop_back() if s.pool.size()>0 else generate_stranger()
	if id=="":
		return
	if s.ex.has(id):
		var shuffled=s.team.duplicate()
		shuffled.shuffle()
		for y in shuffled.slice(0,2):
			var q=randf()
			if q<0.3:
				set_rel(id,y.id,randi_range(1,2),data.GOOD.pick_random())
			elif q<0.6:
				set_rel(id,y.id,-randi_range(1,2),data.BAD.pick_random())
	var q=randf()
	var secret="isirik" if q<0.22 else "hirsiz" if q<0.4 else "muhbir" if q<0.55 else "temiz"
	s.guest={"id":id,"sec":secret,"hurt":secret=="temiz" and randf()<0.5,
		"clue":data.CLUE[secret if randf()<0.65 else data.CLUE.keys().pick_random()],"ask":0}

func voice() -> int:
	var best=1
	for x in home():
		best=maxi(best,int(character(x.id).i))
	return best

func ask_odds() -> float:
	return minf(0.95,0.2+voice()*0.1+(0.25 if has_trait("kemal") else 0.0))

func ask_guest() -> bool:
	if s.guest.is_empty() or s.guest.ask!=0:
		return false
	s.guest.ask=2 if randf()<ask_odds() else 1
	var a=["L","R"].pick_random() if s.fc.L and s.fc.R else "L" if s.fc.L else "R"
	s.fc[a]+=1
	return true

func answer_guest(yes: bool) -> bool:
	if s.guest.is_empty():
		return false
	var g=s.guest
	var n=person_name(g.id)
	s.guest={}
	if yes:
		var x=make_person(g.id,24.0,4)
		x.hp=65.0 if g.sec=="isirik" else 28.0 if g.hurt else 80.0
		x.sec=g.sec
		x.at=s.tot
		x.tok=15.0 if g.hurt else 45.0
		x.known=g.sec if g.ask==2 and g.sec!="temiz" else ""
		s.team.append(x)
		for y in s.team:
			var q=rel(g.id,y.id)
			if y.id!=x.id and q:
				mood(y,14 if q>0 else -14,"%s içeri alındı" % n)
		notify("%s içeri alındı" % n)
		note("Kapıyı %s için açtın" % n)
	else:
		for y in s.team:
			mood(y,-26 if rel(g.id,y.id)>0 else -11 if g.hurt else -6,"%s dışarıda bırakıldı" % n)
		if g.sec!="isirik" and randf()<0.45:
			s.grudge=g.id
		notify("%s dışarıda bırakıldı" % n,true)
		note("%s dışarıda kaldı%s" % [n,", yaralıydı" if g.hurt else ""],true)
	return true

func gang_come() -> void:
	s.gang={"y":3+int(s.no)+int(floor(s.team.size()/2.0)), "n":2+ceili(s.no*0.8),
		"side":["L","R"].pick_random(),"old":s.grudge}

func talk_odds() -> float:
	return minf(0.9,0.1+voice()*0.13)

func gang_decision(action: String) -> bool:
	if s.gang.is_empty() or action not in ["ode","ikna","red"]:
		return false
	var g=s.gang
	if action=="ode" and s.y<g.y:
		return false
	s.gang={}
	if action=="ode":
		s.y-=g.y
		group_mood(-5,"çeteye haraç verildi")
		notify("%d yemek verdin, çete gitti" % g.y)
		note("Çeteye %d yemek verdin" % g.y)
	elif action=="ikna" and randf()<talk_odds():
		var h=minf(s.y,floorf(g.y/3.0))
		s.y-=h
		notify("Pazarlık tuttu, %d yemekle gittiler" % h)
		note("Çeteyi ikna ettin")
	else:
		s.raid={"n":g.n+(1 if g.old!="" else 0)+(1 if action=="ikna" else 0),"side":g.side,"old":g.old}
		s.grudge=""
		notify("Pazarlık bozuldu." if action=="ikna" else "Çete geri çekildi.",true)
		note("Çete ikna olmadı" if action=="ikna" else "Çeteye karşı koydun",true)
	return true

func secrets() -> void:
	if not s.night:
		return
	for x in s.team.duplicate():
		if x.st=="out":
			continue
		var age=s.tot-x.at
		if x.sec=="muhbir" and s.t>9:
			x.sec="temiz"
			x.known=""
			var d=s.raid.get("side","L" if s.fc.L>s.fc.R else "R")
			s.door[d]=0.0
			notify("%s ihanet etti: %s çit açık!" % [person_name(x.id),"sol" if d=="L" else "sağ"],true)
			note("%s çiti içeriden açtı" % person_name(x.id),true)
			for y in s.team:
				if y.id!=x.id:
					set_rel(x.id,y.id,-2,"bizi sattı")
		if x.sec=="hirsiz" and age>=1 and s.t>12:
			x.sec="temiz"
			x.known=""
			if x.mor>58:
				talk(x,"Kaçacaktım...")
				notify("%s itiraf etti: kaçacaktı, kaldı" % person_name(x.id))
				note("%s kaçmaktan vazgeçti" % person_name(x.id))
				continue
			var amount=floorf(s.y*0.6)
			s.y-=amount
			s.team.erase(x)
			s.gone.append(x.id)
			notify("%s kaçtı. %d yemek de onunla gitti" % [person_name(x.id),amount],true)
			note("%s erzakla kaçtı" % person_name(x.id),true)
		if x.sec=="isirik" and age>=1 and s.t>7:
			s.team.erase(x)
			s.dead.append(x.id)
			drop_weapon(x)
			spawn("L" if x.x<200 else "R",{"x":x.x,"y":x.y,"hp":55.0,"max":55.0,"infected":true})
			notify("%s içeride dönüştü!" % person_name(x.id),true)
			note("%s ısırığını saklamıştı, dönüştü" % person_name(x.id),true)
			for y in s.team:
				mood(y,-25 if rel(x.id,y.id)>0 else -10,"%s dönüştü" % person_name(x.id))

func bond() -> void:
	var friends=s.team.filter(func(x): return x.stood==s.tot-1)
	for i in range(friends.size()):
		for j in range(i+1,friends.size()):
			var a=friends[i]
			var b=friends[j]
			if a.job==b.job and randf()<0.4:
				var v=rel(a.id,b.id)
				if v<2:
					set_rel(a.id,b.id,v+1,"aynı çitte dövüştüler" if v+1>0 else "")
					if v==0:
						var msg="%s ile %s artık dost" % [person_name(a.id),person_name(b.id)]
						notify(msg)
						note(msg)

func tick(dt: float) -> void:
	if s.p!="oyun" or not s.guest.is_empty() or not s.gang.is_empty():
		return
	s.t+=dt
	s.run+=dt
	for x in s.team.duplicate():
		if x in s.team:
			update_person(x,dt)
	for z in s.z.duplicate():
		update_zombie(z,dt)
	quiet_routine_speech()
	for z in s.z.duplicate():
		z.ac+=z.lh-z.hp
		z.lh=z.hp
		z.an+=dt
		if z.an>0.7 and z.ac>=1:
			s.fx.append({"k":"num","x":z.x,"y":z.y-66,"v":roundi(z.ac),"t":0.8})
			z.ac=0.0
			z.an=0.0
		if z.hp<=0:
			s.z.erase(z)
			s.kills+=1
			if z.k and z.by!="":
				var x=person(z.by)
				if not x.is_empty():
					mood(x,-7,"bir insanı öldürdü")
					talk(x,"O bir insandı.")
			s.fx.append({"k":"zdie","x":z.x,"y":z.y,"t":1.4})
	for f in s.fx.duplicate():
		f.t-=dt
		if f.t<=0:
			s.fx.erase(f)
	secrets()
	if s.team.is_empty():
		s.p="son"
		changed.emit()
		return
	if s.night:
		while s.q.size()>0 and s.q[0][0]<=s.t:
			var q=s.q.pop_front()
			spawn(q[1],{"k":1,"hp":62.0,"max":62.0,"v":27.0} if q[2] else {})
	else:
		if s.gd!=s.day and (s.day>1 or s.no>1) and s.t>20 and s.team.size()<9 and home().size()>0:
			s.gd=s.day
			guest_come()
			return
		if s.day==int(pl().days) and s.gg!=s.no and s.t>38 and home().size()>0:
			s.gg=s.no
			gang_come()
			return
	if not s.night and s.t>=DAY:
		s.night=true
		s.t=0.0
		s.mn=0
		s.brk={}
		s.noise=0.0
		s.q=[]
		s.td[3]=1
		for side in ["L","R"]:
			for i in range(roundi(s.fc[side]*(0.7 if not s.raid.is_empty() else 1))):
				s.q.append([2.0+randf()*20,side,0])
		if not s.raid.is_empty():
			for i in range(int(s.raid.n)):
				s.q.append([5.0+i*1.6,s.raid.side,1])
		s.q.sort_custom(func(a,b):return a[0]<b[0])
		if s.raid.get("old","")!="":
			notify("%s çeteyle geri döndü." % person_name(s.raid.old),true)
		elif not s.raid.is_empty():
			notify("Çete geri döndü.",true)
	elif s.night and s.t>=NIGHT:
		s.night=false
		s.t=0.0
		s.tot+=1
		s.raid={}
		s.z=s.z.filter(func(z): return not z.k and z.x>XL-6 and z.x<XR+6)
		bond()
		if not garage_active() and s.day>=int(pl().days):
			arrive()
			return
		for x in s.team:
			if x.dj>=0 and (x.job in [3,5] or x.ad==x.job) and x.job!=x.dj and x.st!="out":
				x.job=x.dj
				x.hold=true
		s.day+=1
		if garage_active() and s.day>s.evs.size():
			s.evs.append(data.EVT.keys().pick_random())
		forecast()
		var q=data.EVT[ev()]
		notify("%d. gün · %s" % [s.day,q[0]])

func transportable_rooms() -> Array:
	return s.rooms.filter(func(r):return r.t in data.BUILD).map(func(r):return r.t)

func arrive() -> void:
	if garage_active():
		if not road_ready():
			return
		s.car=1
		meta.car=maxi(meta.car,1)
	s.z=[]
	s.fx=[]
	s.p="goc"
	notify("Kamyonet çalıştı." if s.has("repair") else "Sabah oldu, yola çıkma vakti")
	s.kept=transportable_rooms().slice(0,int(s.car))
	s.m+=transportable_rooms().size()*2
	for x in s.team:
		if x.st=="out":
			x.st=""
			var q=3+roundi(character(x.id).h*0.6)
			if x.what=="m":
				s.m+=q
			else:
				var a=ceili(q*0.6)
				s.y+=a
				s.s+=q-a
	if pl().get("prize",0):
		for x in s.team:
			if x.arm=="" or x.arm=="balta":
				x.arm="tufek"
				notify("Meydanda av tüfeği buldunuz, %s aldı" % person_name(x.id))
				break
	note("%s geride kaldı" % pl().n)
	s.s=floorf(s.s)
	s.m=floorf(s.m)
	var ks=data.PLACE.keys().filter(func(k):return k not in ["orman","kasaba",s.pl])
	ks.shuffle()
	var n=int(s.no)+1
	s.g={"come":[],"way":["okul"] if n==2 else ["kasaba"] if n%4==0 else ks.slice(0,2),"warn":"","l":{}}
	var healthy=s.team.duplicate()
	healthy.sort_custom(func(a,b):return a.hp>b.hp)
	s.g.come=healthy.slice(0,int(data.CAR[s.car].seat)).map(func(x):return x.id)
	load_up()

func load_up() -> void:
	var capacity=int(data.CAR[s.car].load)
	var y=int(s.y)
	var water=int(s.s)
	var m=int(s.m)
	while y+water+m>capacity:
		if m>=y and m>=water and m>6:
			m-=1
		elif water>=y and water>0:
			water-=1
		elif y>0:
			y-=1
		else:
			m-=1
	s.g.l={"y":y,"s":water,"m":m}

func upgrade_car() -> bool:
	if s.p!="goc" or s.car+1>=data.CAR.size():
		return false
	var n=data.CAR[s.car+1]
	if s.m<n.c:
		return false
	s.m-=n.c
	s.car+=1
	meta.car=maxi(int(meta.car),int(s.car))
	s.kept=transportable_rooms().slice(0,int(s.car))
	for x in s.team:
		if s.g.come.size()>=int(data.CAR[s.car].seat):
			break
		if x.id not in s.g.come:
			s.g.come.append(x.id)
	load_up()
	return true

func toggle_passenger(id: String) -> bool:
	if s.p!="goc" or person(id).is_empty():
		return false
	s.g.warn=""
	if id in s.g.come:
		s.g.come.erase(id)
	elif s.g.come.size()<int(data.CAR[s.car].seat):
		s.g.come.append(id)
	else:
		s.g.warn="Yer kalmadı. Önce birini geride bırakmalısın."
		return false
	return true

func change_load(k: String, delta: int) -> bool:
	if s.p!="goc" or k not in ["y","s","m"] or delta not in [-1,1]:
		return false
	var l=s.g.l
	if delta>0 and (l[k]>=floorf(s[k]) or l.y+l.s+l.m>=data.CAR[s.car].load) or delta<0 and l[k]<=0:
		return false
	l[k]+=delta
	return true

func migrate(way: String) -> bool:
	if s.p!="goc" or way not in s.g.way or s.g.come.is_empty():
		if s.p=="goc":
			s.g.warn="En az bir kişi gelmeli."
		return false
	var left=s.team.filter(func(x):return x.id not in s.g.come)
	s.team=s.team.filter(func(x):return x.id in s.g.come)
	for l in left:
		s.left.append(l.id)
		note("%s geride bırakıldı" % person_name(l.id),true)
		for y in s.team:
			mood(y,-30 if rel(l.id,y.id)>0 else 0 if rel(l.id,y.id)<0 else -8,"%s geride bırakıldı" % person_name(l.id))
		if l.arm!="":
			drop_weapon(l)
	s.merge(s.g.l,true)
	for x in s.team:
		x.hp=minf(x.hp+25,100)
		x.en=maxf(x.en,70+randi_range(0,25))
		x.mor=maxf(x.mor,24)
	s.no+=1
	s.pl=way
	s.g={}
	s.p="oyun"
	settle()
	notify("%d. durak: %s" % [s.no,pl().n])
	return true

func job_text(x: Dictionary) -> String:
	var states={"out":"dışarıda","git":"çıkıyor","ye":"yiyor","uyku":"uyuyor","kriz":"krizde","kavga":"kavgada","kos":"yardıma koşuyor"}
	if states.has(x.st):
		return states[x.st]
	var r=s.rooms[x.job]
	if r.b!="":
		return "kuruyor"
	if r.t=="" or r.t in ["mutfak","ates"] and not x.hold:
		return "boşta"
	return data.ROOM[r.t].n

func save_game() -> bool:
	var file=FileAccess.open(save_path,FileAccess.WRITE)
	if file==null:
		return false
	file.store_var({"state":s,"meta":meta})
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var file=FileAccess.open(save_path,FileAccess.READ)
	if file==null:
		return false
	var doc=file.get_var()
	if not doc is Dictionary or not doc.has("state") or not doc.state is Dictionary or doc.state.get("v")!=6:
		return false
	s=doc.state
	if s.rooms.size()==9:
		s.rooms.append_array(empty_rooms().slice(9))
	meta=doc.get("meta",meta)
	if s.p=="oyun":
		quiet_routine_speech()
	speed=0.0 if s.p=="oyun" else 1.0
	return true
