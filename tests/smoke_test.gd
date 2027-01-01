extends SceneTree
var failures=0
func _initialize() -> void:
	call_deferred("_run")

func check(condition:bool,message:String) -> void:
	if not condition:
		failures+=1
		push_error("FAIL: "+message)
	else:
		print("PASS: "+message)

func advance(state,seconds:float) -> void:
	for i in range(ceili(seconds/0.05)):
		state.tick(0.05)

func check_combat(state,crew:Array) -> void:
	state.start(crew)
	var x=state.person("defne")
	check(x.arm=="balta" and state.s.team.filter(func(a):return a.arm!="").size()==1,"one axe for first survivor")
	x.arm=""
	state.spawn("L",{"x":x.x+10})
	var z=state.s.z[0]
	state.update_person(x,0.05)
	check(z.hp==z.max and x.act!="vur","unarmed survivor cannot hit an indoor zombie")
	x.arm="balta"
	state.update_person(x,0.05)
	check(z.hp<z.max and x.act=="vur" and not x.shot,"axe strikes nearby zombie")
	state.give_weapon("defne","kemal")
	check(x.act!="vur" and x.aim.is_empty(),"handing off weapon stops attack")
	state.assign(x.id,3)
	x.x=state.slot(x)
	z.x=state.XL-8
	z.hp=z.max
	state.s.door.L=50
	state.update_person(x,0.05)
	check(z.hp==z.max and state.s.door.L>50,"unarmed guard repairs fence without attacking")
	x.arm="tabanca"
	state.update_person(x,0.05)
	check(z.hp<z.max and x.shot,"pistol fires at fence")
	state.s.rooms[2].t="kule"
	state.assign(x.id,2)
	x.x=state.slot(x)
	x.y=state.floor_y(2)
	z.hp=z.max
	for weapon in ["","balta"]:
		x.arm=weapon
		state.update_person(x,0.05)
		check(z.hp==z.max and not x.shot,"no ranged tower attack without gun: "+weapon)
	x.arm="tufek"
	state.update_person(x,0.05)
	check(z.hp<z.max and x.shot,"rifle can defend from tower")
	state.auto_defense()
	check(x.job==2,"automatic defense chooses a shooter for tower")

func check_ladder(state,crew:Array) -> void:
	state.start(crew)
	state.s.team.resize(1)
	var target=state.s.team[0]
	target.x=280.0
	state.spawn("L",{"x":95.0,"y":388.0,"v":31.0})
	var z=state.s.z[0]
	for floor_y in [188.0,388.0]:
		target.y=floor_y
		var valid=true
		for frame in range(300):
			var before=Vector2(z.x,z.y)
			state.update_zombie(z,0.05)
			if z.y!=before.y and (before.x!=state.LAD or z.x!=state.LAD):
				valid=false
			if Vector2(z.x,z.y).distance_to(before)>1.56:
				valid=false
			if z.act:
				break
		check(valid and z.y==floor_y and z.act,"ladder-only pursuit to "+str(floor_y))

func _run() -> void:
	seed(9021)
	var state=load("res://scripts/core/game_state.gd").new()
	state.save_path="user://kapidakiler_test_%d.save" % OS.get_process_id()
	var crew=["defne","kemal","zeynep","ferit","nilgun"]
	check(state.data.C.size()==10 and state.data.PLACE.size()==5,"original character and location data")
	check(not state.start(["defne"]),"reject invalid team size")
	check(state.start(crew),"select five original characters")
	check(state.s.y==8 and state.s.s==8 and state.s.m==14 and state.s.rooms[2].t=="","original start values and camp slots")
	check(state.rel("defne","kemal")==1 and state.rel("defne","riza")==-2,"original relationships")
	check(state.build(2,"su","ferit") and state.s.m==9,"build pump and charge 5 materials")
	check(not state.build(6,"su"),"reject duplicate pump")
	advance(state,18)
	check(state.s.rooms[2].t=="su","construction finishes with assigned worker")
	var water_before=state.s.s
	advance(state,10)
	check(state.s.s>water_before,"pump produces water")
	var mats=state.s.m
	check(state.send_out("zeynep","m"),"scavenging starts")
	advance(state,25)
	check(state.s.m>mats,"scavenger returns with materials")
	check(state.person("zeynep").st!="out","scavenger returns to camp")
	state.s.y=100.0
	state.s.s=100.0
	state.s.m=100.0
	state.auto_defense()
	state.s.t=state.DAY-0.01
	state.tick(0.05)
	check(state.s.night and state.s.q.size()>0,"day turns to night and attack queue created")
	advance(state,25)
	check(state.s.zid>0,"night enemies spawn")
	check(state.s.kills>0 or state.s.door.L<70 or state.s.door.R<70,"combat or fence damage occurs")
	var mol=state.s.mol
	check(state.throw_molotov("L") and state.s.mol==mol-1,"molotov consumes stock")
	state.s.night=false
	state.s.day=2
	state.s.t=21.0
	state.s.gd=0
	state.tick(0.05)
	check(not state.s.guest.is_empty(),"stranger arrives during day")
	var guest_id=state.s.guest.id
	check(state.ask_guest() and state.s.guest.ask>0,"interrogation resolves")
	check(state.answer_guest(true) and not state.person(guest_id).is_empty(),"accepted guest joins team")
	state.gang_come()
	check(not state.s.gang.is_empty() and state.gang_decision("red") and not state.s.raid.is_empty(),"gang refusal queues a raid")
	state.s.y=30.0
	state.s.s=30.0
	state.s.m=40.0
	state.arrive()
	check(state.s.p=="goc" and state.s.g.come.size()<=5,"migration seat selection")
	check(state.s.g.l.y+state.s.g.l.s+state.s.g.l.m<=20,"walking load capacity")
	check(state.upgrade_car() and state.s.car==1 and state.s.g.come.size()<=6,"vehicle upgrade changes capacity")
	check(state.migrate("okul") and state.s.no==2 and state.s.pl=="okul" and state.s.rooms[8].t=="revir","migration to school with prebuilt infirmary")
	check(state.save_game(),"save game")
	var restored=load("res://scripts/core/game_state.gd").new()
	restored.save_path=state.save_path
	check(restored.load_game() and restored.s.no==state.s.no and restored.s.team.size()==state.s.team.size() and restored.speed==0,"restore game with paused simulation")
	restored.s.rooms.resize(9)
	restored.s.rooms[6].b="bahce"
	restored.s.rooms[6].p=0.4
	restored.s.team[0].job=6
	check(restored.save_game() and restored.load_game(),"read legacy nine-room save")
	check(restored.s.rooms.size()==12 and restored.s.rooms[6].p==0.4 and restored.s.team[0].job==6 and restored.s.rooms[8].t=="revir","expand without changing jobs or construction")
	restored.start(crew)
	restored.s.m=100.0
	for i in range(3):
		var id=9+i
		check(restored.floor_y(id)==restored.FY[i] and restored.build(id,["su","bahce","revir"][i],crew[i]) and restored.person(crew[i]).job==id,"build and assign on expanded floor %d" % i)
	check(restored.save_game() and restored.load_game() and restored.s.rooms.size()==12 and restored.s.rooms[11].b=="revir","save expanded shelter")
	restored.free()
	check_combat(state,crew)
	check_ladder(state,crew)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path))
	state.free()
	print("Completed simulation smoke tests. Failures: ",failures)
	quit(1 if failures else 0)
