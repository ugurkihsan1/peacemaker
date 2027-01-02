extends Node
## Presentation-only mixer. Timing follows the same simulation clock as the poses.
const Pose=preload("res://scripts/game/survivor_pose.gd")
const CLIPS={
	"fence": preload("res://assets/audio/effects/fence.wav"),
	"balta": preload("res://assets/audio/effects/axe.wav"),
	"tabanca": preload("res://assets/audio/effects/pistol.wav"),
	"tufek": preload("res://assets/audio/effects/rifle.wav")
}
var settings_path="user://audio.cfg"
var levels={"master":100,"music":75,"effects":75}
var voices={}
var next_hit={}
var music: AudioStreamPlayer
var fade:=0.0
var variation=RandomNumberGenerator.new()

func setup(player:AudioStreamPlayer) -> void:
	music=player
	var config=ConfigFile.new()
	if config.load(settings_path)==OK:
		for key in levels:
			levels[key]=clampi(config.get_value("audio",key,levels[key]),0,100)
	for key in CLIPS:
		var voice=AudioStreamPlayer.new()
		voice.stream=CLIPS[key]
		voice.max_polyphony=2
		add_child(voice)
		voices[key]=voice
	apply_levels()
	create_tween().tween_method(fade_in,0.0,1.0,2.5).set_trans(Tween.TRANS_SINE)

func fade_in(value:float) -> void:
	fade=value
	apply_levels()

func apply_levels() -> void:
	var master=levels.master/100.0
	music.volume_linear=master*levels.music/100.0*0.53*fade
	for key in voices:
		voices[key].volume_linear=master*levels.effects/100.0*(0.22 if key=="fence" else 0.32)

func save_levels() -> void:
	var config=ConfigFile.new()
	for key in levels:
		config.set_value("audio",key,levels[key])
	config.save(settings_path)

func hit(key:String) -> void:
	var now=Time.get_ticks_msec()
	if now<next_hit.get(key,0) or levels.master==0 or levels.effects==0:
		return
	next_hit[key]=now+(165 if key=="fence" else 85)
	var voice=voices[key]
	voice.pitch_scale=variation.randf_range(0.93,1.04)
	voice.play()

func combat(state,previous:float) -> void:
	var s=state.s
	if s.p!="oyun" or s.run<=previous:
		return
	for actor in s.team:
		if actor.act!="vur" or actor.arm not in CLIPS or actor.get("aim",[]).size()!=2:
			continue
		var contact=0.42 if actor.arm=="balta" else 0.34
		if fposmod(Pose.attack_phase(actor,s.run)-contact,1.0)<fposmod(Pose.attack_phase(actor,previous)-contact,1.0):
			hit(actor.arm)
	for enemy in s.z:
		if not enemy.act or enemy.y!=288 or enemy.hp<=0:
			continue
		var edge=state.XL-8 if enemy.side=="L" else state.XR+8
		if absf(enemy.x-edge)>19 or s.door[enemy.side]<=0:
			continue
		# The barricade impact lands at the peak of the forward lunge.
		var offset=enemy.id*2.7-PI/2
		if floori((s.run*6.3+offset)/TAU)>floori((previous*6.3+offset)/TAU):
			hit("fence")
