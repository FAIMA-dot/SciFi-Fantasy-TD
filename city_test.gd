extends SceneTree
const C=preload("res://city_battle.gd")
const B=preload("res://battle.gd")

func _initialize():
	call_deferred("test_all")

func test_all():
	check_guns()
	check_tesla()
	check_bolts()
	check_grenades()
	check_salvo()
	check_launch()
	check_voices()
	campaign()
	interface()
	print("PASS city 0.7.0")
	quit()

func check_guns():
	for lv in 2:
		var b=C.new(false)
		b.phase="fight"
		var pos=b.path.sample_baked(0)
		var t=b.dict_tower(pos,0)
		t.lv=lv
		b.towers.append(t)
		b.arrive(2,0)
		var u=b.units.front()
		var steps=[]
		var hot=-1
		var bounce=-1
		for i in 300:
			var old=u.hp
			b.tick(C.STEP)
			if u.hp!=old:
				assert(old-u.hp==5)
				if hot!=-1:
					bounce=i
					break
				steps.append(i)
			if t.cooling and hot<0:hot=i
		assert(steps.size()==[14,18][lv])
		for i in steps.size():assert(steps[i]==i*[9,6][lv])
		assert(bounce-hot==[114,72][lv])
		print("Turret ",lv+1," shots ",steps.size()," interval ",steps[1]," cooling ticks ",bounce-hot)

func check_tesla():
	for lv in 2:
		var b=C.new()
		var t=b.dict_tower(Vector2(200,130),1)
		t.lv=lv
		for k in [0,1,2,0,0]:
			b.arrive(k,0)
			var u=b.units.back()
			u.p=t.p+Vector2([31,-50,74,90,91][b.units.size()-1],0)
		b.fire(t,b.units.front())
		for i in b.units.size():
			var u=b.units[i]
			var affected=i<3 or (lv and i==3)
			assert(u.hp==C.HEALTH[u.k]-([4,10][lv] if affected else 0))
			assert((u.slow[1]>0)==(affected and lv==1 and u.k==0))
			for j in 60:b.move_unit(u,C.STEP)
			var speed=C.MARCH[u.k]*(0.45 if affected and lv and u.k==0 else 1.0)
			assert(absf(u.s-speed)<0.001)
		assert(t.cd==1.35)
	assert(C.MARCH[2]<B.SPEED[2] and C.HEALTH[2]>B.HP[2] and C.HEALTH[1]>C.HEALTH[0])
	print("Tesla radius, simultaneous damage, 55% slow and immunity OK")

func check_bolts():
	for lv in 2:
		for nb in [1,2,5]:
			var b=C.new()
			var t=b.dict_tower(Vector2(240,190),1)
			t.lv=lv
			var endpoints=[]
			for i in nb+1:
				b.arrive(i%3,i)
				var u=b.units.back()
				u.p=t.p+Vector2.from_angle(i*1.07)*(C.REACH[1][lv]+(1 if i==nb else -5))
				u.draw_at=u.p+Vector2(1,3)
				if i!=nb:endpoints.append(u.draw_at-Vector2(0,u.sprite_h*0.5))
			b.units.front().hp=1
			b.effects.clear()
			b.fire(t,b.units.front())
			var arcs=b.effects.filter(func(f):return f.k==1)
			assert(arcs.size()==nb)
			for f in arcs:
				assert(f.a==t.p-Vector2(0,11) and f.b in endpoints)
				endpoints.erase(f.b)
			assert(endpoints.is_empty() and b.kills==1)
			assert(b.units.back().hp==b.units.back().max_hp)
	print("Tesla levels 1 and 2, 1/2/5 mage bolts including lethal hits and outside target OK")

func check_salvo():
	for lv in 2:
		for split in [false,true]:
			var b=C.new()
			var t=b.dict_tower(Vector2(208,72),2)
			t.lv=lv
			for s in [216,220,312 if split else 230]:
				b.arrive(0,0)
				b.units.back().s=s
				b.units.back().p=b.path.sample_baked(s)
			b.fire(t,b.units.front())
			assert(t.cd==3.75 and b.grenades.size()==lv+1)
			if lv:assert((b.grenades[0].b!=b.grenades[1].b)==split)
			for i in 51:b.projectiles(C.STEP)
			assert(b.units.size()==3)
			assert(b.units[0].hp==6 and b.units[1].hp==6)
			assert(b.units[2].hp==(48 if split and not lv else 6))
			b.fire(t,b.units.front())
			for i in 51:b.projectiles(C.STEP)
			assert(b.kills==(2 if split and not lv else 3))
	print("Bunker L1/L2 leaves 6/48 HP for each archer hit in a salvo. A later volley can kill.")

func check_voices():
	var b=C.new()
	var played=[]
	b.sound.connect(func(k,_x,_delay):played.append(k))
	for k in 3:
		b.arrive(k,0)
		b.hit(b.units.front(),C.HEALTH[k],0)
		assert(played.back()==[31,5,32][k])
	print("Archer, knight and siege golem death sounds OK")

func check_grenades():
	for lv in 2:
		for split in [true,false]:
			var b=C.new()
			var t=b.dict_tower(Vector2(208,72),2)
			t.lv=lv
			assert(t.occupied.size()==1)
			for s in [216,220,312 if split else 230]:
				b.arrive(1,0)
				b.units.back().s=s
				b.units.back().p=b.path.sample_baked(s)
			b.fire(t,b.units.front())
			assert(b.grenades.size()==lv+1 and t.cd==3.75)
			if lv:
				assert((b.grenades[0].b!=b.grenades[1].b)==split)
				assert(b.grenades[0].age==b.grenades[1].age)
			for step in 50:b.projectiles(C.STEP)
			assert(b.units[0].hp==135)
			b.projectiles(C.STEP)
			assert(b.units[0].hp==135-(58 if split else 58*(lv+1)))
			assert(b.units[1].hp==b.units[0].hp)
			assert(b.units[2].hp==135-(58*lv if split else 58*(lv+1)))
	print("Bunker footprint, double launch, AoE, damage and cooldown OK")

func check_launch():
	assert(C.REACH[2]==[112,126] and C.RADIUS==39 and C.FLIGHT==B.IMPACT)
	assert(C.REACH[1]==[74,90] and C.HIT[1]==[4,10])
	for lv in 2:
		# Exception since 0.7.1: the author made the Storm Statue mostly a support tower.
		# Its level-2 damage was cut to 12 so a lone statue cannot clear wave one,
		# so per-target damage per second may now be below Tesla 2.
		if lv==0:assert(C.HIT[1][lv]/C.RATE[1][lv]<B.POWER[1][lv]/B.DELAY[1][lv])
		for slowed in [false,true]:
			var b=C.new()
			var t=b.dict_tower(Vector2(80,136),2)
			t.lv=lv
			b.arrive(0,0)
			var u=b.units.front()
			var aim=u.p
			if slowed:u.slow[1]=1.0
			b.fire(t,u)
			for i in 50:
				b.move_unit(u,C.STEP)
				b.projectiles(C.STEP)
				assert(b.grenades.size()==lv+1 and u.hp==48)
				for shot in b.grenades:assert(shot.b==aim)
			b.move_unit(u,C.STEP)
			b.projectiles(C.STEP)
			assert(b.grenades.is_empty() and u.hp==(6 if slowed else 48))
	print("51 ticks, locked ground point, miss on straight, slow enables hit OK")

func campaign():
	var total=0
	for anchor in C.SITES[2]:
		for order in [[1,2],[2,1]]:
			var b=C.new()
			var mirror=C.new(false)
			assert(b.gold==175 and b.gold==mirror.gold)
			var home=C.center(C.SITES[0][0])
			b.build(home,0)
			mirror.build(home,0)
			mirror.start()
			var next_upgrade=0
			var prompts=[]
			var dual=[0,0]
			for w in 3:
				if w>0:
					if w==1:
						assert(b.gold==210 and not b.ready_wave())
						for sim in [b,mirror]:sim.build(C.center(anchor),2)
					if w==2:
						assert(b.gold==350 and not b.ready_wave())
						assert(not b.can_upgrade(b.towers[1]) and not b.can_upgrade(b.towers[2]))
						for sim in [b,mirror]:sim.upgrade(sim.towers[0])
						assert(b.gold==230 and not b.ready_wave())
						for sim in [b,mirror]:sim.upgrade(sim.towers[order[0]])
						next_upgrade=1
						assert(b.gold==110)
					# A free game started without an early-start bonus.
					mirror.remaining=0.0
					assert(b.ready_wave())
					for sim in [b,mirror]:sim.start()
				assert(b.phase=="fight" and b.pending==mirror.pending)
				var last=-1000
				var knights=0
				for j in 6000:
					if b.phase!="fight":break
					if b.awaiting_tesla() or b.awaiting_upgrade():
						var at=b.elapsed
						for n in 120:b.tick(C.STEP)
						assert(b.elapsed==at)
						prompts.append(w)
						if w<2:
							var k=w+1
							assert(w==0 and b.gold==100 and b.kills==1)
							var site=C.center(C.SITES[1][0] if w==0 else anchor)
							for sim in [b,mirror]:
								assert(sim.can_buy(k) and sim.allowed(site,k))
								sim.build(site,k)
						else:
							var k=order[next_upgrade]
							for sim in [b,mirror]:
								assert(sim.can_upgrade(sim.towers[k]))
								sim.upgrade(sim.towers[k])
							next_upgrade+=1
						assert(not b.awaiting_tesla() and not b.awaiting_upgrade())
					var count=b.pending.size()
					var kind=b.pending[0][0] if count else -1
					b.tick(C.STEP)
					mirror.tick(C.STEP)
					assert(b.kills==mirror.kills and b.gold==mirror.gold and b.lives==mirror.lives)
					assert(b.phase==mirror.phase and b.total_damage==mirror.total_damage and b.elapsed==mirror.elapsed)
					if kind==1 and b.pending.size()!=count:
						assert(j-last>250)
						knights+=1
						last=j
					if b.grenades.size()==2 and b.grenades[0].age==0:
						dual[int(b.grenades[0].b==b.grenades[1].b)]+=1
				assert(knights==[0,3,3][w])
				assert(b.gold==[210,350,340][w] and b.kills==[6,21,37][w] and b.lives==10)
			assert(prompts==[0,2] and b.phase=="won" and b.rating()==3 and b.total_damage==3330)
			print("site ",anchor," upgrades ",order," dual ",dual," outcome ",b.phase," ",b.lives,"/10 ",b.kills)
			total+=1
	assert(total==6)
	print("PASS 6/6 full Sci-Fi lessons match free play on every combat tick")

func key(g,k):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=k
	g._input(event)
	g._process(0.15)

func interface():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	g._process(1)
	key(g,KEY_ENTER)
	assert(g.choosing and g.menu)
	key(g,KEY_ESCAPE)
	assert(g.menu and not g.choosing)
	key(g,KEY_ENTER)
	key(g,KEY_RIGHT)
	key(g,KEY_ENTER)
	assert(g.b.tutorial and not g.city and g.b.gold==210)
	g.action("pause")
	g.action("home")
	g._process(1)
	key(g,KEY_ENTER)
	key(g,KEY_ENTER)
	assert(g.b.tutorial and g.city and g.b.gold==175)
	key(g,KEY_1)
	g.click(C.center(C.SITES[0][0]))
	g.action("pause")
	g.action("reset")
	assert(g.city and g.b.gold==175 and g.b.towers.is_empty())
	g.action("pause")
	g.action("switch")
	assert(not g.menu and g.city and not g.b.tutorial and g.b.gold==175)
	g.action("pause")
	g.action("switch")
	assert(g.choosing and g.menu)
	key(g,KEY_ESCAPE)
	g._process(0.9)
	g.click(Vector2(320,195))
	g._process(0.14)
	assert(g.choosing and g.menu and not g.pick_lesson)
	key(g,KEY_RIGHT)
	key(g,KEY_ENTER)
	assert(not g.b.tutorial and not g.city and not g.menu and g.b.gold==210)
	g.action("home")
	g._process(1.0)
	key(g,KEY_DOWN)
	key(g,KEY_ENTER)
	assert(g.choosing and not g.pick_lesson)
	key(g,KEY_ENTER)
	assert(not g.b.tutorial and g.city and not g.menu and g.b.gold==175)
	print("Chooser, back, restart, tutorial links and free mode OK")
