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
	restored.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(state.save_path))
	state.free()
	print("Completed simulation smoke tests. Failures: ",failures)
	quit(1 if failures else 0)
