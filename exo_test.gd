extends SceneTree
# The exo-soldier of the Fantasy maps, the Moon Crossing waves that bring it,
# and enemies of both factions that face the way they walk.
const B=preload("res://battle.gd")
const X=preload("res://crossing.gd")
const C=preload("res://city_battle.gd")
const STEP=1.0/60

var g

func _initialize():
	rules()
	crossing()
	print("PASS exo-soldier rules and the Moon Crossing waves")
	call_deferred("looks")

func spawn(b,k):
	b.phase="fight"
	b.pending=[[k,0.0,0]]
	b.spawn_time=0.0
	b.tick(STEP)
	return b.units[-1]

func walked(b,u,frames):
	var start=u.s
	for i in frames:b.tick(STEP)
	return u.s-start

# Faster and tougher than a soldier, armoured like one, and a slow takes only
# half of the speed it takes from others. A breach costs two lives.
func rules():
	var b=B.new(false)
	var heard=[]
	b.sound.connect(func(k,_x,_d):heard.append(k))
	var exo=spawn(b,B.EXO)
	assert(exo.max_hp==120 and B.SPEED[B.EXO]==46 and B.BASE_DAMAGE[B.EXO]==2 and b.loot[B.EXO]==30)
	assert(heard==[B.Placement.EXO_ARRIVE])
	var free=walked(b,exo,60)
	assert(absf(free-46.0)<0.5)
	assert(B.Placement.EXO_STEP in heard and not 10 in heard)
	exo.slow[0]=10.0
	assert(absf(walked(b,exo,60)-46.0*0.8)<0.5)
	exo.slow[1]=10.0
	assert(absf(walked(b,exo,60)-46.0*0.7)<0.5)
	# A statue's slow shows the blue shield of slow protection over the exo.
	var statue=b.dict_tower(Vector2(304,136),1)
	statue.p=exo.p+Vector2(0,30)
	exo.erase("block_until")
	b.fire(statue,exo)
	assert(exo.slow[0]>0 and not exo.armor_block and exo.block_until>b.visual_time)
	# The same slow holds a soldier at 60% and 40% of its speed.
	var soldier=spawn(b,0)
	soldier.slow=[10.0,0.0]
	assert(absf(walked(b,soldier,60)-38.0*0.6)<0.5)
	soldier.slow=[10.0,10.0]
	assert(absf(walked(b,soldier,60)-38.0*0.4)<0.5)
	# Golem stones hit the armour for 3, the delayed blast hits in full.
	var hp=exo.hp
	b.strike_area(exo.p,B.POWER[B.GOLEM][0],B.GOLEM,true)
	assert(hp-exo.hp==B.STONE_VS_INFANTRY and exo.get("armor_block",false))
	hp=exo.hp
	b.strike_area(exo.p,B.SHARD_DAMAGE,B.GOLEM,false)
	assert(hp-exo.hp==B.SHARD_DAMAGE)
	# It falls with the soldier's cry and its own power-down.
	heard.clear()
	var gold=b.gold
	b.damage(exo,999,0)
	assert(heard==[4,B.Placement.EXO_DOWN] and b.gold==gold+30)
	# A breach takes two lives.
	b=B.new(false)
	exo=spawn(b,B.EXO)
	exo.s=b.lengths[0]-0.1
	b.tick(STEP)
	assert(b.lives==8 and b.breaches==1)

# Three exo-soldiers in wave 4, six in wave 5, none before. Every enemy keeps
# its base health in every wave.
func crossing():
	assert(X.FORCES.size()==5 and X.DEPLOY.size()==5 and X.NOTES.size()==5)
	for w in 5:
		var b=X.new()
		b.wave=w
		var counts=[0,0,0,0]
		for item in b.wave_queue():counts[item[1]]+=1
		assert(counts==X.FORCES[w])
		assert(counts[3]==[0,0,0,3,6][w])
		for line in X.NOTES[w]:assert(line.length()<=27)
		assert(b.health_for(w)==B.HP)
	var b=X.new()
	assert(b.loot==[9,6,30,18])
	b.wave=4
	b.phase="prep"
	b.start()
	var seen={}
	for i in 60*40:
		b.tick(STEP)
		for u in b.units:
			assert(u.max_hp==B.HP[u.k])
			seen[u.k]=true
		if b.pending.is_empty():break
	assert(seen.size()==4)

# The exo's own sprite row; sprites of both factions turn to the left.
func looks():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	g._process(1.6)
	var atlas=g.poses[0]
	assert(atlas.get_size()==Vector2i(864,288))
	for column in 12:
		var exo=atlas.get_region(Rect2i(column*72,216,72,72))
		var soldier=atlas.get_region(Rect2i(column*72,0,72,72))
		assert(exo.get_used_rect().has_area() and exo.get_data()!=soldier.get_data())
	# The mirrored atlas holds every cell flipped in place of column 11-c.
	var left=g.mirrored[0].get_region(Rect2i(11*72,216,72,72))
	var right=atlas.get_region(Rect2i(0,216,72,72))
	right.flip_x()
	assert(left.get_data()==right.get_data())
	assert(g.faces_left(Vector2.LEFT) and not g.faces_left(Vector2.RIGHT))
	assert(not g.faces_left(Vector2(-0.4,0.9)) and g.faces_left(Vector2(-0.4,0.9),true))
	# A soldier walking left draws the mirror image of one walking right.
	g.enter_mode("free")
	g.action("fantasy")
	assert(not g.city)
	var shots=[]
	for dir in [Vector2.RIGHT,Vector2.LEFT]:
		g.frame.fill(Color.BLACK)
		var u={"k":B.EXO,"p":Vector2(320,180),"draw_at":Vector2(320,180),"dir":dir,"draw_dir":dir,
			"s":30.0,"born":-10.0,"flash":0.0,"hit":0,"cloud":0.0,"slow":[0.0,0.0],"hp":120,"max_hp":120}
		g.b.elapsed=5.0
		g.enemy(u)
		# Above the ground shadow, which is one pixel off centre.
		shots.append(g.frame.get_region(Rect2i(560,280,160,76)))
	shots[0].flip_x()
	assert(shots[0].get_data()==shots[1].get_data())
	# Sci-Fi archers, knights and the golem are drawn as mirror images as well.
	g.enter_mode("home")
	g.enter_mode("free")
	g.action("sci")
	assert(g.city)
	for k in 3:
		var pair=[]
		for dir in [Vector2.RIGHT,Vector2.LEFT]:
			g.frame.fill(Color.BLACK)
			var u={"k":k,"p":Vector2(320,200),"draw_at":Vector2(320,200),"dir":dir,"s":30.0,"born":-10.0,
				"flash":0.0,"hit":0,"cloud":0.0,"slow":[0.0,0.0],"hp":10,"max_hp":10,"sprite_w":12,"sprite_h":24}
			g.enemy(u)
			pair.append(g.frame.get_region(Rect2i(540,280,200,140)))
		pair[0].flip_x()
		assert(pair[0].get_data()==pair[1].get_data(),"kind %d"%k)
	print("PASS exo sprite row and left-facing enemies of both factions")
	quit()
