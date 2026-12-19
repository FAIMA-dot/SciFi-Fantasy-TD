extends Node
const Placement=preload("res://placement_audio.gd")
# Levels: master, attacks, voices, environment, interface, music.
var groups=[1,1,4,4,2,1,2,1,1,1,3,3,3,3,3,4,1,1,1,1,4,4,4,4,4,3,3,3,3,4,4,2,2]
var gains=[0.65,0.73,0.55,0.39,0.52,0.45,0.74,0.78,0.88,0.27,0.11,0.07,0.25,0.16,0.39,0.26,0.58,0.44,0.51,0.57,
	0.26,0.34,0.17,0.105,0.22,0.22,0.25,0.56,0.27,0.29,0.16,0.52,0.70]
var limits=[5,4,2,2,3,4,2,3,3,6,4,4,2,1,3,2,3,9,3,3,2,2,2,2,2,2,2,2,3,1,2,3,2]
const Saves=preload("res://saves.gd")
const PREFS_FILE="first_rift03.cfg"
const MUSIC_MENU=preload("res://sounds/menu.wav")
const MUSIC_FIELD=preload("res://sounds/field.wav")
const MUSIC_CITY=preload("res://sounds/neon.wav")
# Battle beds: the forest (bank 13) for Fantasy maps, the neon city for Sci-Fi:
# street rumble, traffic, the power grid, neon signs, maglevs and hover cars.
const CITY_BED=preload("res://sounds/city_bed.wav")
# A quiet drone while a monk's aura is on the road. It pans to the monks and
# fades in and out with them.
const MONK_HUM=preload("res://sounds/monk_hum.wav")
const HUM_GAIN=0.24
var hum=null
var hum_level=0.0
var hum_goal=0.0
var banks=[]
var previous={}
var active=[]
var waiting=[]
var level=[8,9,8,6,7,6]
var muted=false
var driver_enabled=AudioServer.get_driver_name()!="Dummy"
var layers=[]
var fade=0.0
var in_battle=false
var fighting=false

func _ready():
	var settings=Saves.read_config(Saves.path(PREFS_FILE))
	if settings.has_section("mix"):
		for i in level.size():
			level[i]=clampi(settings.get_value("mix",str(i),level[i]),0,10)
	for k in groups.size():
		var bank=[]
		for j in (4 if k in [0,1,4,5,6,7,8,16,17,18,19,31,32] else 1):
			bank.append(load("res://sounds/fx%d_%d.wav"%[k,j]))
		banks.append(bank)
	assert(banks.size()==Placement.FIRST)
	for key in Placement.FOREST+Placement.CITY:
		banks.append([load("res://sounds/place_%s.wav"%key)])
		groups.append(4)
		gains.append(0.43)
		limits.append(3)
	assert(banks.size()==Placement.resist())
	banks.append([preload("res://sounds/resist.wav")])
	groups.append(4)
	gains.append(0.29)
	limits.append(1)
	assert(banks.size()==Placement.MONK_BELL)
	banks.append([preload("res://sounds/monk_bell.wav")])
	groups.append(3)
	gains.append(0.60)
	limits.append(2)
	# The exo-soldier: arrival and footfall on the environment slider like the
	# other units, the frame's fall among the voices with the soldier's cry.
	assert(banks.size()==Placement.EXO_ARRIVE)
	banks.append([preload("res://sounds/exo_arrive.wav")])
	groups.append(3)
	gains.append(0.42)
	limits.append(2)
	banks.append([preload("res://sounds/exo_step.wav")])
	groups.append(3)
	gains.append(0.16)
	limits.append(2)
	var falls=[]
	for j in 4:falls.append(load("res://sounds/exo_down_%d.wav"%j))
	banks.append(falls)
	groups.append(2)
	gains.append(0.46)
	limits.append(2)
	assert(banks.size()==Placement.EXO_DOWN+1)
	hum=AudioStreamPlayer2D.new()
	hum.stream=MONK_HUM
	hum.max_distance=6000
	add_child(hum)
	for track in [MUSIC_MENU,MUSIC_FIELD,banks[13][0]]:
		var player=AudioStreamPlayer.new()
		player.stream=track
		add_child(player)
		layers.append(player)

# Native sample loops never depend on a frame timer or on the one-shot voice limit.
func scene_audio(battle,sci=false):
	in_battle=battle
	fighting=false
	if not driver_enabled: return
	# Only a fresh session resets the music transport.
	layers[1].stop()
	layers[1].stream=MUSIC_CITY if battle and sci else MUSIC_FIELD
	layers[1].stream_paused=false
	if battle:
		var street=CITY_BED if sci else banks[13][0]
		if layers[2].stream!=street:
			layers[2].stop()
			layers[2].stream=street
	refresh()
	var bed=layers[2 if battle else 0]
	if not bed.playing:
		bed.play()

func fight_music(enabled):
	if not driver_enabled or fighting==enabled: return
	fighting=enabled
	var track=layers[1]
	if enabled:
		if track.stream_paused:
			track.stream_paused=false
		else:
			track.play()
	else:
		track.stream_paused=true

# Called every frame: are monks on the road, and where on average.
func monk_aura(present,x=320.0):
	hum_goal=1.0 if present else 0.0
	if hum!=null:hum.position=Vector2(640+(x-320)*1.3,360)

func hum_volume():
	return HUM_GAIN*level[0]*level[3]/100.0*hum_level

func volume(k):
	return gains[k]*level[0]*level[groups[k]]/100.0

func adjust(group,step):
	level[group]=clampi(level[group]+step,0,10)
	var settings=ConfigFile.new()
	for i in level.size():
		settings.set_value("mix",str(i),level[i])
	Saves.write_config(Saves.path(PREFS_FILE),settings)
	refresh()

func gain_db(value):
	return linear_to_db(maxf(0.00001,value if not muted else 0.0))

func refresh():
	for a in active:
		a.player.volume_db=gain_db(volume(a.k))
	var music=level[0]*level[5]/100.0
	layers[0].volume_db=gain_db(0.76*music*cos(PI*fade/2.0))
	layers[1].volume_db=gain_db(0.34*music)
	layers[2].volume_db=gain_db(volume(13)*fade)
	if hum!=null:hum.volume_db=gain_db(hum_volume())

func shutdown():
	driver_enabled=false
	waiting.clear()
	for player in layers+[hum]:
		player.stop()
		player.stream=null
	for a in active:
		a.player.stop()
		a.player.stream=null
		a.player.queue_free()
	active.clear()

func _process(delta):
	if not driver_enabled: return
	var goal=1.0 if in_battle else 0.0
	if fade!=goal:
		fade=move_toward(fade,goal,delta*2.65)
		refresh()
		if fade==goal:
			if in_battle:
				layers[0].stop()
			else:
				layers[1].stop()
				layers[2].stop()
	if hum_level!=hum_goal:
		hum_level=move_toward(hum_level,hum_goal,delta*1.5)
		hum.volume_db=gain_db(hum_volume())
		if hum_level>0 and not hum.playing:hum.play()
		if hum_level==0:hum.stop()
	for a in waiting.duplicate():
		a.remaining-=delta
		if a.remaining<=0:
			waiting.erase(a)
			trigger(a.k,a.x,0.0)
	for a in active.duplicate():
		if not a.player.playing:
			active.erase(a)
			a.player.queue_free()

func trigger(k,x,delay,rate=1.0):
	if not driver_enabled or k==13:
		return
	if delay>0:
		waiting.append({"k":k,"x":x,"remaining":delay})
		return
	if muted or volume(k)==0:
		return
	var count=0
	for a in active:
		if a.k==k: count+=1
	if count>=limits[k]: return
	var stream=AudioStreamPlayer2D.new()
	add_child(stream)
	var idx=0
	if banks[k].size()>1:
		idx=(previous.get(k,0)+randi_range(1,3))%4
		previous[k]=idx
	stream.stream=banks[k][idx]
	stream.position=Vector2(640+(x-320)*1.3,360)
	stream.max_distance=6000
	stream.pitch_scale=rate if k in [25,26] else randf_range(0.965,1.035)
	stream.volume_db=gain_db(volume(k))
	active.append({"k":k,"player":stream})
	stream.play()
