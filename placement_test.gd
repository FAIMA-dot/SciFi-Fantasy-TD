extends SceneTree
const F=preload("res://battle.gd")
const S=preload("res://city_battle.gd")
const Place=preload("res://placement_audio.gd")
func _initialize():call_deferred("tests")

func tests():
	assert(Place.FOREST.size()==F.NAMES.size() and Place.CITY.size()==S.LABELS.size())
	var mix=preload("res://mixer.gd").new()
	root.add_child(mix)
	mix.driver_enabled=true
	mix.level=[8,9,8,6,7,6]
	var used=[]
	for sci in [false,true]:
		for k in 3:
			var events=[]
			var b=S.new(false) if sci else F.new(false)
			b.sound.connect(func(id,x,delay):events.append([id,x,delay]))
			var p=F.center(Vector2(5,3))
			b.build(F.center(Vector2(4,4)),k)
			assert(events.is_empty())
			b.gold=0
			b.build(p,k)
			assert(events.is_empty())
			b.gold=500
			b.build(p,k)
			var code=Place.bank(sci,k)
			assert(events==[[code,b.at(p).p.x,0.0]])
			b.build(p,k)
			assert(events.size()==1)
			b.upgrade(b.at(p))
			assert(events.size()==2 and events.back()[0]==3)
			var key=(Place.CITY if sci else Place.FOREST)[k]
			assert(mix.groups[code]==4 and mix.banks[code].size()==1)
			mix.muted=true
			var prior=mix.active.size()
			mix.trigger(code,p.x,0.0)
			assert(mix.active.size()==prior)
			mix.muted=false
			mix.trigger(code,p.x,0.0)
			var voice=mix.active.back().player
			assert(voice.playing and voice.stream==load("res://sounds/place_"+key+".wav"))
			assert(voice.stream.loop_mode==AudioStreamWAV.LOOP_DISABLED and voice.stream not in used)
			used.append(voice.stream)
			print(key," ",voice.stream.get_length(),"s")
	assert(used.size()==6)
	mix.shutdown()
	await create_timer(0.12).timeout
	for lesson in [false,true]:
		for lv in 2:
			check_heat(lesson,lv)
		check_stats(lesson)
	print("PASS six successful-only placements, upgrades, UI bus, heat and game modes")
	quit()

func check_heat(lesson,lv):
	var b=S.new(lesson)
	b.phase="fight"
	b.gold=0
	b.spawn_time=200
	b.pending=[[0,0,0]]
	var t=b.dict_tower(b.path.sample_baked(0),0)
	t.lv=lv
	b.towers.append(t)
	b.arrive(2,0)
	var u=b.units.front()
	var half=[7,9][lv]
	for i in 120:
		b.tick(F.STEP)
		if t.shots==half:break
	assert(t.shots==half and S.heat_ratio(t)==0.5 and not t.cooling)
	assert(u.hp==1080-half*5)
	b.units.clear()
	for i in 60:b.tick(F.STEP)
	assert(absf(S.heat_ratio(t)-0.5)<0.000001)
	b.tick(F.STEP)
	assert(S.heat_ratio(t)<0.5)
	for i in 29:b.tick(F.STEP)
	assert(absf(S.heat_ratio(t)-0.4)<0.000001)
	b.arrive(2,0)
	b.tick(F.STEP)
	var reheat=S.heat_ratio(t)
	assert(absf(reheat-0.4-1.0/S.BURST[lv])<0.000001)
	b.units.clear()
	for i in 40:b.tick(F.STEP)
	assert(absf(S.heat_ratio(t)-reheat)<0.000001)
	b.arrive(2,0)
	b.tick(F.STEP)
	assert(absf(S.heat_ratio(t)-reheat-1.0/S.BURST[lv])<0.000001)
	b.units.clear()
	for i in 320:b.tick(F.STEP)
	assert(t.shots==0 and not t.cooling)
	b.arrive(2,0)
	for i in 170:
		b.tick(F.STEP)
		if t.cooling:break
	assert(t.cooling and S.heat_ratio(t)==1.0)
	b.units.clear()
	for i in [113,71][lv]:b.tick(F.STEP)
	assert(t.cooling)
	b.tick(F.STEP)
	assert(not t.cooling and t.shots==0)
	print("heat lesson=",lesson," level=",lv+1," 50% after 1s, 40% after 1.5s, resumed, idle, full cycle OK")

func check_stats(lesson):
	var b=S.new(lesson)
	assert(b.gold==175 and b.reach[0]==[96,110] and b.power[0]==5)
	assert(b.rewards==[15,30,80] and b.costs==[120,120,120])
	assert(b.roster==[[6,0,0],[12,3,0],[12,3,1]])
	var t=b.dict_tower(Vector2(180,135),0)
	b.arrive(0,0)
	b.units[0].p=t.p+Vector2(97,0)
	assert(b.target(t)==null)
	t.lv=1
	assert(b.target(t)!=null)
	var before=b.gold
	b.hit(b.units[0],48,1)
	assert(b.gold==before+15)
	assert(b.effects.back().value==b.rewards[0])
