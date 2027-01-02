extends SceneTree
## Exhaustion on guard, mixed expeditions and shared items.
var failures=0
var crew=["defne","kemal","zeynep","ferit","nilgun"]
func _initialize() -> void:
	call_deferred("_run")

func check(condition:bool,message:String) -> void:
	if not condition:
		failures+=1
		push_error("FAIL: "+message)
	else:
		print("PASS: "+message)

func step(g,x:Dictionary,seconds:float) -> void:
	for i in range(ceili(seconds/0.05)):
		g.s.run+=0.05
		g.update_person(x,0.05)

## One guard already standing at the left fence after dark.
func post(g,id:String="defne") -> Dictionary:
	g.start(crew)
	g.s.rooms[3].t="kapiL"
	g.s.rooms[5].t="kapiR"
	g.s.night=true
	g.s.t=5.0
	var x=g.person(id)
	g.assign(id,3)
	x.x=g.slot(x)
	return x

func check_guard(g) -> void:
	var x=post(g)
	x.tok=0.0
	x.en=10.0
	var hp=x.hp
	step(g,x,3)
	check(x.st=="" and x.job==3 and x.hp==hp,"hungry and tired guard stays at the fence unharmed")
	x.en=0.0
	step(g,x,1)
	check(x.st=="doze" and absf(x.x-g.slot(x))<6 and not g.assign("defne",1),"quiet exhausted guard falls asleep in place")
	check(g.wake_guard("defne") and x.st=="" and x.en>=8,"player wakes the guard")
	x.en=0.0
	step(g,x,1)
	check(x.st=="doze" and not g.wake_guard("defne"),"only one wake-up a night")
	step(g,x,g.DOZE_TIME)
	check(x.st=="" and x.en>20,"guard wakes up alone with some energy")
	x.en=0.0
	step(g,x,1)
	g.wake_side("L")
	check(x.st=="","collapsing fence wakes the guard")
	x.en=0.0
	step(g,x,1)
	g.spawn("L",{"x":x.x+5})
	g.update_zombie(g.s.z[0],0.05)
	check(x.st=="","bite wakes the guard")
	x=post(g)
	g.s.night=false
	x.tok=20.0
	step(g,x,0.1)
	check(x.st=="ye","guards still eat during the day")

func check_collapse(g) -> void:
	var x=post(g)
	g.assign("kemal",3)
	g.spawn("L",{"x":g.XL-8,"hp":900.0,"max":900.0})
	var energy=x.en
	step(g,x,2)
	check(energy-x.en>2.2,"fighting costs more energy")
	x.en=0.0
	step(g,x,0.1)
	check(x.st=="down" and x.arm=="" and g.person("kemal").arm=="balta","fighter collapses and a guard takes the axe")
	step(g,x,0.1)
	var friend=g.s.team.filter(func(y):return y.st=="tasi")
	check(friend.size()==1,"one teammate comes to help")
	var before=x.x
	friend[0].x=x.x
	friend[0].y=x.y
	step(g,friend[0],g.RESCUE_TIME+0.2)
	check(x.safe and x.x>before+40 and friend[0].st=="","teammate pulls them inside")
	step(g,x,g.DOWN_TIME)
	check(x.st=="" and not x.safe and x.en>10,"collapsed survivor recovers")
	x.en=0.0
	x.hit=g.s.run
	check(not g.exhausted(x),"only one collapse a night")
	x=post(g)
	g.s.team=[x]
	g.collapse(x)
	g.spawn("L",{"x":x.x})
	for i in range(900):
		if x.hp>0:
			x.st="down"
			x.tm=5.0
			g.s.run+=0.05
			g.update_person(x,0.05)
			g.update_zombie(g.s.z[0],0.05)
	check(x.id in g.s.dead,"an unreached survivor can die")

func expedition(g,id:String,what:String) -> void:
	var x=g.person(id)
	x.hp=100.0
	x.en=90.0
	x.tok=90.0
	g.s.y=0.0
	g.s.s=0.0
	g.s.m=0.0
	g.send_out(id,what)
	while x.st in ["git","out"]:
		step(g,x,0.05)

func check_expeditions(g) -> void:
	g.start(crew)
	check(g.s.med.sargi==1 and not g.s.book,"journey starts with one bandage and no book")
	check(g.place_open("orman_evi") and not g.place_open("kereste") and not g.send_out("kemal","kereste"),"only calm places are open on the first day")
	var before=g.s.places.orman_evi.duplicate()
	expedition(g,"kemal","orman_evi")
	var left=g.s.places.orman_evi
	check(g.s.y==before.y-left.y and g.s.s==before.s-left.s and g.s.m==before.m-left.m,"load is taken out of the place")
	check(g.s.y+g.s.s+g.s.m==7 and g.s.y>g.s.s+g.s.m,"most of the load is what the place is known for")
	check(g.s.book and g.person("kemal").en<60,"first trip finds the book and is tiring")
	var armed=g.s.team.filter(func(x):return x.arm!="").size()
	expedition(g,"kemal","dere")
	check(g.s.s>g.s.y and g.s.broken==1 and g.s.team.filter(func(x):return x.arm!="").size()==armed,"second trip finds a broken pistol, not a weapon")
	g.s.day=3
	check(g.place_open("kereste") and g.place_open("polis"),"dangerous places open later")
	var medicine=g.s.med.sargi+g.s.med.agri
	expedition(g,"kemal","saglik")
	check(g.s.med.sargi+g.s.med.agri==medicine+1,"clinic always yields one medicine")
	for y in g.s.team:
		y.arm=""
	armed=0
	expedition(g,"kemal","polis")
	check(g.s.team.filter(func(x):return x.arm!="").size()==armed+1 and g.s.places.polis.gun=="","police station holds one real gun")
	var spot=g.s.places.dere
	for key in ["y","s","m","med"]:
		spot[key]=0
	check(not g.can_scout("dere") and g.scout_places()[-1]=="dere" and g.can_scout("sweep"),"empty place closes, the sweep stays")
	expedition(g,"kemal","sweep")
	check(g.s.y==2 and g.s.s==2 and g.s.m==1,"sweep brings a little")
	var x=g.person("kemal")
	x.arm=""
	check(g.injury_chance(x,"koy")>g.injury_chance(x,"kereste") and g.injury_chance(x,"kereste")>g.injury_chance(x,"orman_evi"),"danger levels differ")
	var risk=g.injury_chance(x,"koy")
	x.arm="balta"
	check(g.injury_chance(x,"koy")<risk and g.injury_chance(g.person("zeynep"),"koy")==risk/2,"weapons and Zeynep lower the risk")
	x.hp=20.0
	check(g.may_die(x,"koy") and not g.may_die(x,"orman_evi"),"deadly trips are flagged")
	x.hp=100.0
	check(g.capacity(x)>0 and g.send_out("kemal","koy") and not g.send_out("defne","koy"),"one person per place")
	g.s.night=false
	g.s.t=0.0
	check(not g.returns_late(g.person("ferit")),"morning trip is safe")
	var stroll=(30-g.character("ferit").h*2.4+4)*g.DAY/62.0
	check(absf(g.trip_time(g.person("ferit"))-stroll)<0.5,"trips lengthen in step with the day")
	g.s.t=g.DAY-20
	check(g.returns_late(g.person("ferit")),"late trip is flagged")
	for where in ["okul","benzin","kopru","kasaba"]:
		g.s.pl=where
		g.stock_places()
		check(g.s.places.size()>=3,"places to scout at "+where)
	var parts=[]
	for id in g.scouting.PLACES:
		parts.append_array(g.scouting.PLACES[id].get("parts",[]))
	parts.sort()
	var needed=g.PARTS.duplicate()
	needed.sort()
	check(parts==needed,"every truck part is somewhere")

func check_night_plan(g) -> void:
	g.start(crew)
	g.s.rooms[0].t="yatak"
	g.s.t=g.DAY-g.DUSK
	g.tick(0.01)
	check(g.s.planning and g.s.plan.is_empty(),"plan opens empty at dusk")
	var clock=g.s.t
	g.tick(1.0)
	check(g.s.t==clock and not g.confirm_plan(),"time waits until everyone has a place")
	check(g.choose_night("defne","yatak") and g.choose_night("kemal","yatak") and g.beds_planned()==2,"two beds can be given")
	check(not g.choose_night("zeynep","yatak") and g.choose_night("defne","yatak"),"no third bed")
	check(g.choose_night("defne","yer") and g.choose_night("zeynep","yatak"),"a freed bed can be given again")
	g.choose_night("ferit","nobet")
	var first=g.s.plan.ferit.job
	g.choose_night("ferit","nobet")
	check(first in [3,5] and g.s.plan.ferit.job in [3,5] and g.s.plan.ferit.job!=first,"picking guard duty again switches fences")
	g.choose_night("nilgun","nobet")
	check(g.s.plan.nilgun.job!=g.s.plan.ferit.job,"the next guard covers the other fence")
	g.person("nilgun").st="out"
	g.person("nilgun").tm=99.0
	check(g.confirm_plan() and not g.s.planning,"complete plan starts the evening")
	check(g.person("nilgun").st=="out" and g.person("nilgun").back==g.s.plan.nilgun.job,"someone outside takes the post on return")
	g.s.fc={"L":0,"R":0}
	for x in g.s.team:
		x.en=30.0
		x.tok=90.0
	g.person("ferit").en=12.0
	g.tick(0.05)
	check(g.person("ferit").st=="","planned guard does not go to bed before dark")
	g.s.t=g.DAY
	g.tick(0.05)
	check(g.s.night and not g.s.planning,"night starts once")
	g.person("ferit").en=90.0
	for i in range(500):
		g.tick(0.05)
	var bed=g.person("kemal")
	var ground=g.person("defne")
	check(bed.act=="uyu" and g.person("zeynep").act=="uyu" and ground.act=="yer" and not ground.bed,"two in beds, one on the floor")
	bed.en=20.0
	ground.en=20.0
	for i in range(100):
		g.tick(0.05)
	check(bed.en-20>1.7*(ground.en-20),"a bed rests better than the floor")
	check(not g.on_guard(ground) and g.on_guard(g.person("ferit")),"sleepers are not guards")
	bed.arm="balta"
	g.wake_side("L")
	check(bed.st=="" and bed.rest=="" and bed.job==3 and ground.st=="","a broken fence wakes sleepers and calls the armed")
	g.person("nilgun").st=""
	g.s.t=g.NIGHT
	g.tick(0.01)
	check(not g.s.night and g.s.team.all(func(x):return x.rest=="" and not x.bed),"morning clears the plan")
	g.s.t=g.DAY-g.DUSK
	g.s.gd=g.s.day
	g.tick(0.01)
	check(g.s.planning and g.s.plan.is_empty(),"the next evening starts empty again")

func check_items(g) -> void:
	g.start(crew)
	var x=g.person("kemal")
	check(not g.use_medicine("kemal","sargi"),"healthy person needs no bandage")
	x.hp=40.0
	check(g.use_medicine("kemal","sargi") and g.s.med.sargi==0 and not g.assign("kemal",3),"bandaging occupies the person")
	step(g,x,4.1)
	check(x.hp>59 and x.hp<61 and x.st=="","bandage restores 20 health")
	g.s.med.agri=1
	x.hp=5.0
	var weak=g.power(x)
	check(g.use_medicine("kemal","agri") and g.power(x)>weak and x.hp==5,"painkiller hides wounds without healing")
	g.s.night=true
	g.s.t=g.NIGHT
	g.tick(0.01)
	check(not x.pain and x.hp>0 and x.hp<=5,"painkiller costs health in the morning without killing")
	check(not g.repair_pistol("kemal"),"nothing to repair yet")
	g.s.broken=1
	g.s.m=float(g.PISTOL_COST)
	check(g.repair_pistol("kemal"),"pistol repair starts")
	x.tok=90.0
	x.en=90.0
	step(g,x,30)
	check(x.arm=="tabanca" and g.s.m==0 and g.s.broken==0,"campfire repair yields a pistol")
	g.s.book=true
	g.s.night=false
	x.mor=30.0
	x.job=4
	x.hold=false
	step(g,x,0.1)
	check(x.st=="oku","idle sad person goes to read")
	step(g,x,25)
	check(x.mor>50 and x.read==g.s.tot and not g.wants_book(x),"reading raises morale once a day")
	var friend=g.person("defne")
	var other=g.person("zeynep")
	g.hurt(g.person("nilgun"),500,"test")
	g.set_rel("defne","nilgun",2)
	g.set_rel("zeynep","nilgun",0)
	friend.mor=50.0
	other.mor=50.0
	check(g.carve_name("kemal"),"carving starts")
	for i in range(600):
		if x.st=="anma":
			step(g,x,0.05)
	check(friend.mor==60 and other.mor==54 and g.unmourned().is_empty(),"memorial comforts everyone, friends most")
	g.s.gang={"y":6,"n":2,"side":"L","old":""}
	g.s.y=3.0
	g.s.jewel=1
	check(g.gang_decision("mucevher") and g.s.jewel==0 and g.s.y==0,"one jewel replaces three food in tribute")
	g.s.gang={"y":6,"n":2,"side":"L","old":""}
	check(not g.gang_decision("mucevher"),"no jewels, no jewel tribute")

## Rules from the garage stop and the exhaustion package working together.
func check_garage(g) -> void:
	g.start(crew)
	var x=g.person("zeynep")
	var total=g.s.y+g.s.s+g.s.m
	check(g.part_place()=="kamp" and g.trip_time(x,"kamp")>g.trip_time(x,"dere"),"part search takes longer")
	check(g.send_out("zeynep","part") and not g.send_out("kemal","part"),"one part search at a time")
	x.hp=100.0
	x.en=90.0
	while x.st in ["git","out"]:
		step(g,x,0.05)
	check(g.s.repair.found==1 and g.s.y+g.s.s+g.s.m==total+3-g.s.med.sargi-g.s.med.agri+1 and g.s.book and x.en<60,"part search is tiring, brings the part and the first find")
	g.s.night=true
	x=g.person("kemal")
	x.en=0.0
	step(g,x,0.1)
	check(x.st=="uyku","people who are not on guard rest by the fire")
	g.s.night=false
	x.st=""
	x.en=90.0
	x.tok=90.0
	x.mor=40.0
	step(g,x,3)
	check(x.st=="oku" and x.y==g.floor_y(g.room_index("ates")) and x.act=="otur","book is read at the forest campfire")

func check_empty_rooms(g) -> void:
	g.start(crew)
	var x=g.person("defne")
	check(g.assign("defne",7) and x.job==7,"people can go to an empty room")
	step(g,x,10)
	check(x.y==g.floor_y(7) and absf(x.x-g.room_x(7))<30 and x in g.idle(),"they wait there and stay available for work")
	check(g.build(7,"su") and x.job==7 and not x in g.idle(),"whoever waits in the room builds it")
	x=g.person("kemal")
	check(g.assign("kemal",3) and g.is_post(x) and not x in g.idle(),"unbuilt fence is a guard post")
	x.x=g.slot(x)
	x.y=g.floor_y(3)
	x.tok=100.0
	x.en=100.0
	g.s.door.L=50.0
	g.s.m=10.0
	step(g,x,2)
	var bare=g.s.door.L-50
	g.s.rooms[3].t="kapiL"
	g.s.door.L=50.0
	step(g,x,2)
	check(bare>0 and absf((g.s.door.L-50)/bare-2)<0.05,"Kiler doubles repair speed")
	g.s.rooms[3].t=""
	g.s.night=true
	x.arm="balta"
	g.spawn("L",{"x":g.XL-8})
	step(g,x,0.5)
	check(g.s.z[0].hp<g.s.z[0].max and x.act=="vur","guard fights at an unbuilt fence")
	g.s.z=[]
	x.en=0.0
	g.s.run+=3
	step(g,x,0.1)
	check(x.st=="doze","unbuilt fence guards doze in place")
	g.wake_side("L")
	check(x.st=="","and wake when it falls")
	g.auto_defense()
	check(g.s.team.all(func(y):return y.job in [3,5]),"defence covers both unbuilt fences")

func check_old_save(g) -> void:
	g.start(crew)
	g.s.trip=3
	g.s.erase("places")
	g.s.team[0].merge({"what":"m"},true)
	for key in g.ITEM_DEFAULTS:
		g.s.erase(key)
	for x in g.s.team:
		for key in g.PERSON_DEFAULTS:
			x.erase(key)
	g.save_path="user://old_save_%d.save" % OS.get_process_id()
	g.save_game()
	check(g.load_game() and g.s.med.sargi==1 and g.s.book and g.s.places.size()==8 and g.s.team[0].what=="sweep" and g.s.team[0].has("fell"),"older save gains the new fields")
	g.tick(0.05)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))

func _run() -> void:
	seed(4107)
	var g=load("res://scripts/core/game_state.gd").new()
	check_guard(g)
	check_night_plan(g)
	check_collapse(g)
	check_expeditions(g)
	check_items(g)
	check_garage(g)
	check_empty_rooms(g)
	check_old_save(g)
	g.free()
	print("Completed exhaustion and item tests. Failures: ",failures)
	quit(1 if failures else 0)
