extends SceneTree
const B=preload("res://battle.gd")
const K=B.GOLEM
var game
var cues=[]
func _initialize():
	call_deferred("verify")

func finish_wave(sim):
	for i in 60*110:
		if sim.phase!="fight": return
		sim.tick(B.STEP)
	assert(false,"Wave timed out")

func verify():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.reset(true)
	game.muted=true
	var left=B.center(Vector2(5,3))
	var right=left+Vector2(32,0)
	var sim=game.b
	# No extra golem before the last wave, even with surplus gold.
	sim.wave=2
	sim.gold=1000
	sim.towers=[sim.dict_tower(B.center(Vector2(5,2)),0),sim.dict_tower(B.center(Vector2(6,2)),1)]
	game.action("g")
	assert(game.choice==-1 and not sim.allowed(left,K) and not sim.can_buy(K))
	sim.build(left,K)
	assert(sim.towers.size()==2)
	game.reset(false)
	sim=game.b
	sim.gold=B.PRICES[K]
	var possible=0
	var full=0
	for p in sim.cells:
		if not sim.allowed(p,K): continue
		possible+=1
		sim.build(p,K)
		var t=sim.at(p)
		assert(t.p==p+Vector2(16,0) and t.occupied.size()==2)
		assert(sim.at(p+Vector2(32,0))==t)
		assert(not sim.allowed(p+Vector2(32,0),0))
		assert(not sim.allowed(p-Vector2(32,0),K))
		sim.start()
		finish_wave(sim)
		if sim.lives==10: full+=1
		assert(sim.phase=="prep" and sim.volleys.is_empty())
		sim.towers.clear()
		sim.effects.clear()
		sim.gold=B.PRICES[K]
		sim.wave=0
		sim.lives=10
	print("Two-cell sites ",possible,", perfect solo first waves ",full)
	assert(possible==36 and full==0)
	assert(not sim.allowed(B.center(Vector2(3,3)),K)) # Second cell is a road.
	assert(not sim.allowed(B.center(Vector2(9,1)),K)) # Second cell is a rock.
	game.reset(false)
	sim=game.b
	sim.gold=B.PRICES[K]
	game.render()
	game.click(Vector2(421,316))
	assert(game.choice==K)
	game.render()
	game.click(left)
	assert(sim.towers.size()==1 and sim.gold==0)
	game.render()
	game.click(right)
	game.render()
	assert(game.selected==sim.towers[0])
	sim.gold=B.UPGRADE[K]-1
	game.action("up")
	assert(game.selected.lv==0 and sim.gold==179)
	sim.gold=500
	game.render()
	game.click(Vector2(272,302))
	assert(game.selected==null and sim.towers[0].lv==1 and sim.gold==320)
	game.click(right)
	game.render()
	game.action("up")
	assert(game.selected.lv==1 and sim.gold==320)
	game.action("mode")
	assert(game.selected.mode==1)
	game.click(Vector2(400,300))
	assert(not sim.towers and sim.gold==600)
	assert(sim.allowed(left,K))
	var key=InputEventKey.new()
	key.keycode=KEY_3
	key.pressed=true
	game._input(key)
	assert(game.choice==K)
	game.click(left)
	game.action("go")
	sim.tick(B.STEP)
	while sim.volleys.is_empty() and sim.phase=="fight": sim.tick(B.STEP)
	assert(sim.volleys.size()==1)
	game.action("pause")
	var frozen=sim.volleys[0].time
	game._process(0.18)
	assert(sim.volleys[0].time==frozen)
	game.action("pause")
	sim.sell(sim.towers[0])
	assert(sim.gold==590 and sim.towers.is_empty())
	for i in 65:
		sim.tick(B.STEP)
		if i%6==0: game.render()
	assert(sim.volleys.is_empty() and sim.units[0].hp==41)
	game.reset(false)
	assert(not game.b.volleys and game.b.gold==B.START_GOLD)
	verify_area()
	verify_lock_and_rubble()
	verify_graphics(left)
	verify_free(left)
	print("PASS golem input, pause, targeting, sale, delay, area, drops, poses and free play")
	quit()

func verify_area():
	var sim=B.new(false)
	sim.start()
	for i in 4:
		sim.pending=[[0,2.1]]
		sim.spawn_time=0
		sim.tick(B.STEP)
		sim.units[-1].s=5.0+i
	sim.sound.connect(func(k,_x,_delay): cues.append(k))
	var target=sim.units[0]
	sim.fire(sim.dict_tower(B.center(Vector2(5,3)),K),target)
	var pos=sim.volleys[0].point
	for i in 4: sim.units[i].p=pos+Vector2([0,43,44,25][i],0)
	var outside=sim.units[2]
	var last=sim.units[3]
	last.hp=6
	sim.tick_volleys(B.IMPACT-0.01)
	assert(target.hp==50)
	sim.tick_volleys(0.01)
	assert(target.hp==47 and sim.units[1].hp==47 and outside.hp==50 and last.hp==3)
	sim.tick_volleys(0.10)
	assert(sim.kills==1 and sim.gold==225 and last not in sim.units)
	sim.tick_volleys(0.10)
	assert(target.hp==41 and outside.hp==50 and sim.gold==225 and not sim.volleys)
	assert(cues.count(16)==1 and cues.count(18)==1 and cues.count(17)==3 and not sim.rubble)
	assert(sim.effects.filter(func(f):return f.k==2).size()==1)
	for i in 5: sim.fire(sim.dict_tower(B.center(Vector2(5,3)),K),target)
	sim.tick_volleys(1.1)
	assert(sim.kills==3 and sim.units.size()==1 and sim.gold==255)

func verify_lock_and_rubble():
	var sim=B.new(false)
	sim.start()
	sim.pending=[[1,0.25],[0,1.5],[1,0.28]]
	sim.tick(B.STEP)
	var t=sim.dict_tower(B.center(Vector2(5,3)),K)
	t.lv=1
	var spider=sim.units[0]
	cues.clear()
	sim.sound.connect(func(k,_x,_delay):
		if k in [16,17,18,19]: cues.append(k))
	sim.fire(t,spider)
	var v=sim.volleys[0]
	for i in 14:
		sim.tick(B.STEP)
		assert(v.aim==spider and v.point==spider.p)
	sim.tick(B.STEP)
	var locked=spider.p
	assert(v.aim==null and v.point==locked and is_equal_approx(v.time,0.25))
	assert(cues==[16])
	for i in 12:
		sim.tick(B.STEP)
		assert(v.point==locked and v.hits==0)
	assert(spider.p.x>locked.x and is_equal_approx(v.time,0.45) and is_equal_approx(v.time,B.RELEASE))
	assert(cues==[16,18])
	for i in 23: sim.tick(B.STEP)
	assert(v.hits==0)
	sim.tick(B.STEP)
	assert(v.hits==1 and spider.hp==41 and v.point==locked and cues==[16,18,17])
	for i in 12: sim.tick(B.STEP)
	var soldier=sim.units[1]
	assert(spider.hp==34 and soldier.hp==41 and sim.rubble.size()==1)
	assert(sim.rubble[0].point==locked and sim.rubble[0].age==0.0)
	var late=spider.duplicate()
	late.hp=5
	late.p=locked+Vector2(44,0)
	sim.units.append(late)
	for i in 59:
		sim.tick_rubble(B.STEP)
		assert(soldier.hp==41 and late.hp==5)
	assert(sim.rubble.size()==1 and cues==[16,18,17,17,17])
	late.p=locked+Vector2(43,0)
	spider.p=locked+Vector2(44,0)
	sim.tick_rubble(B.STEP)
	assert(not sim.rubble and soldier.hp==31 and spider.hp==34 and sim.kills==1)
	assert(late not in sim.units and sim.effects.filter(func(f):return f.k==8).size()==1)
	sim.tick_rubble(1)
	assert(soldier.hp==31 and sim.gold==220 and cues==[16,18,17,17,17,19])
	sim.fire(t,soldier)
	sim.damage(soldier,100,0)
	sim.tick_volleys(1.05)
	assert(sim.rubble[0].point==soldier.p)
	sim.phase="prep"
	sim.start()
	assert(not sim.rubble)
	print("PASS lock frame 15, release 27, hits 51/57/63, single explosion 123, late arrivals")

func verify_graphics(p):
	var b=game.b
	var t=b.dict_tower(p,K)
	var allowed=Rect2i(Vector2i(t.p*2)-Vector2i(62,30),Vector2i(124,60))
	b.towers=[t]
	b.phase="fight"
	t.last_shot=0.0
	assert(game.guardian.size()==7 and game.elder.size()==7)
	for i in 7: assert(game.elder[i].get_data()!=game.guardian[i].get_data())
	for sec in [0.01,0.13,0.22,0.32,0.52,0.62,0.88]:
		b.elapsed=sec
		game.frame.fill(Color.TRANSPARENT)
		game.draw_structure(t,false)
		game.charge(t)
		assert(allowed.encloses(game.frame.get_used_rect()))
		var data=game.frame.get_region(allowed).get_data()
		for v in [Vector2(-32,0),Vector2(64,0),Vector2(0,32),Vector2(32,-32)]:
			var u=b.dict_tower(p+v,0)
			game.draw_structure(u,false)
			game.charge(u)
		assert(game.frame.get_region(allowed).get_data()==data)
	for image in game.guardian+game.elder:
		for y in range(0,56,2):
			for x in range(0,124,2):
				var pixel=image.get_pixel(x,y)
				for d in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
					assert(pixel==image.get_pixelv(Vector2i(x,y)+d))

func verify_free(_p):
	var sim=B.new(false)
	sim.build(B.center(Vector2(10,2)),0)
	sim.build(B.center(Vector2(5,4)),K)
	sim.start()
	finish_wave(sim)
	assert(sim.gold==260 and sim.lives==10)
	sim.build(B.center(Vector2(10,4)),1)
	sim.start()
	for i in 2400:
		sim.tick(B.STEP)
		if sim.can_buy(0):break
	assert(sim.can_buy(0) and not sim.tutorial)
	sim.build(B.center(Vector2(14,3)),0)
	finish_wave(sim)
	assert(sim.gold==325 and sim.lives==10)
	sim.upgrade(sim.towers[0])
	sim.upgrade(sim.towers[2])
	sim.start()
	finish_wave(sim)
	print("Free campaign ",sim.phase," kills ",sim.kills," lives ",sim.lives," gold ",sim.gold)
	assert(sim.phase=="won" and sim.lives==10 and sim.kills==56 and sim.gold==455)
