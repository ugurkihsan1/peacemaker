extends SceneTree
## Runs every simulated frame for two complete stops; replenishment is a test fixture, not balance tuning.
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	seed(888)
	var g=load("res://scripts/core/game_state.gd").new()
	g.start(["defne","kemal","zeynep","ferit","nilgun"])
	g.s.y=1000.0
	g.s.s=1000.0
	g.s.m=1000.0
	g.build(2,"su","ferit")
	g.build(6,"bahce","defne")
	g.build(1,"kule","zeynep")
	g.build(9,"atolye","kemal")
	g.build(3,"kapiL","nilgun")
	g.build(5,"kapiR","kemal")
	var last_phase=""
	var visits=0
	for i in range(28000):
		var s=g.s
		if s.p=="son":
			push_error("Unexpected end in protected journey fixture")
			g.free()
			quit(1)
			return
		if s.p=="goc":
			visits+=1
			if visits>=2:
				break
			g.upgrade_car()
			g.migrate(s.g.way[0])
			g.build(2,"su",s.team[0].id)
			last_phase=""
			continue
		if not s.guest.is_empty():
			g.ask_guest()
			g.answer_guest(true)
		if not s.gang.is_empty():
			g.gang_decision("ode")
		if s.planning:
			for x in s.team:
				g.choose_night(x.id,"nobet")
			g.confirm_plan()
		if g.garage_active():
			if g.road_ready():
				print("Truck restored on day ",s.day)
				g.arrive()
				continue
			var mechanic=s.team[0]
			if not g.part_scout() and g.next_part()!="" and mechanic.st=="":
				g.send_out(mechanic.id,"part")
			if s.repair.found==2 and mechanic.job!=g.GARAGE and mechanic.st=="":
				g.assign(mechanic.id,g.GARAGE)
		var phase=str([s.no,s.day,s.night])
		if phase!=last_phase:
			if s.night:
				g.auto_defense()
			else:
				g.auto_day()
			last_phase=phase
		# Test fixture keeps unrelated starvation/death from ending coverage early.
		if i%20==0:
			s.y=1000.0
			s.s=1000.0
			s.m=1000.0
			for x in s.team:
				x.hp=maxf(x.hp,80)
				x.mor=maxf(x.mor,50)
		g.tick(0.05)
	var passed=visits==2
	print("Full journey integration: ",visits," completed stops; result ", "PASS" if passed else "FAIL")
	g.free()
	quit(0 if passed else 1)
