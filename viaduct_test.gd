extends SceneTree
# Sci-Fi chapter 1, "Neon Viaduct": map layout, wave plan and balance.
const V=preload("res://viaduct.gd")
const C=preload("res://city_battle.gd")
# A three-star game found by the balance probe (random sensible plans).
# Build k at cell, or upgrade tower by index. Each step waits until it is
# affordable. Waves start as soon as the next step is unaffordable.
const PLAN=[["b",0,Vector2(336,136)],["b",2,Vector2(304,136)],["b",0,Vector2(208,104)],["u",2],
	["b",1,Vector2(336,168)],["b",0,Vector2(304,168)],["b",2,Vector2(176,104)],["b",0,Vector2(400,136)],
	["u",4],["b",2,Vector2(240,104)],["u",7]]

var g

func _initialize():
	layout()
	waves()
	balance()
	print("PASS viaduct layout, waves and three-star plan")
	call_deferred("menu")

func key(k):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=k
	g._input(event)
	g._process(0.05)

# Campaign, faction, chapter list, briefing, mission, and the way back.
func menu():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	g._process(1.6)
	g.front.choose(g,2)
	g._process(0.2)
	g._process(0.2)
	assert(g.menu and g.choosing and g.pick_story)
	g.action("sci")
	assert(g.chapters_open and g.story_sci and not g.choosing)
	g._process(0.05)
	assert(g.buttons.any(func(btn):return btn[1]=="chapter0"))
	key(KEY_ENTER)
	assert(g.briefing and not g.chapters_open)
	g._process(0.05)
	assert(g.viaduct_thumb!=null and g.viaduct_thumb.get_size()==Vector2i(800,320))
	key(KEY_ESCAPE)
	assert(g.chapters_open and not g.briefing)
	key(KEY_ESCAPE)
	assert(g.choosing and g.pick_story and not g.chapters_open)
	g.action("fantasy")
	assert(g.chapters_open and not g.story_sci)
	g.action("chapter0")
	assert(g.briefing)
	g._process(0.05)
	g.action("return")
	g.action("return")
	g.action("sci")
	g.action("chapter0")
	g.action("crossing")
	assert(not g.menu and g.city and g.b is V and g.b.campaign)
	g._process(0.05)
	assert(g.city_maps.has("viaduct"))
	# Pause menu returns to this faction's chapter list.
	g.action("pause")
	g._process(0.05)
	g.action("chapter")
	assert(g.menu and g.chapters_open and g.story_sci)
	# Free play still draws the original district.
	g.enter_mode("home")
	g.enter_mode("free")
	g.action("sci")
	assert(g.city and not g.b.campaign)
	g._process(0.05)
	assert(g.city_maps.has("district") and g.district==g.city_maps.district.image)
	print("PASS campaign menu: factions, chapter lists, briefings, return paths")
	quit()

func layout():
	var b=V.new()
	assert(b.campaign and not b.tutorial and b.roster==V.FORCES)
	assert(V.ROUTE[0]==Vector2(1,4) and V.ROUTE[-1]==Vector2(18,4))
	# The cutting is closed for building everywhere; the road crosses it once.
	for x in V.CUTTING:
		for y in 8:
			var key=Vector2(x,y)
			assert(not b.cells.has(V.center(key)))
			assert(b.road.has(key)==(y==V.BRIDGE_ROW))
	for key in V.CRATES:
		assert(not b.road.has(key) and not b.cells.has(V.center(key)))
	# Behind the cutting only columns 15-17 remain, as the briefing says.
	var behind=b.cells.keys().filter(func(p):return p.x>V.center(Vector2(14,0)).x)
	assert(behind.all(func(p):return p.x>=V.center(Vector2(15,0)).x))
	assert(b.gold==V.START and b.reinforcement==V.SUPPLY and b.rewards==V.PAYOUT)

func waves():
	var b=V.new()
	assert(V.FORCES.size()==5 and V.VITALS.size()==5 and V.DEPLOY.size()==5 and V.NOTES.size()==5)
	for w in 5:
		b.wave=w
		var counts=[0,0,0]
		for item in b.wave_schedule():counts[item[1]]+=1
		assert(counts==V.FORCES[w])
		# Golems only in waves 4 and 5, as on the Moon Crossing.
		assert((counts[2]>0)==(w>=3))
		for line in V.NOTES[w]:assert(line.length()<=27)
	# Health grows from wave to wave.
	for w in range(1,5):
		for k in 3:assert(V.VITALS[w][k]>=V.VITALS[w-1][k])
	# Units spawn with the chapter's health, not the free-play table.
	b=V.new()
	b.wave=4
	b.phase="prep"
	b.start()
	for i in 4000:
		b.tick(V.STEP)
		if b.units.any(func(u):return u.k==2):break
	var golem=b.units.filter(func(u):return u.k==2)[0]
	assert(golem.max_hp==V.VITALS[4][2] and golem.max_hp!=C.HEALTH[2])

func balance():
	var idle=V.new()
	run(idle,[])
	assert(idle.phase=="lost")
	print("Undefended: lost in wave ",idle.wave+1)
	var b=V.new()
	run(b,PLAN)
	print("Plan outcome ",b.phase," lives ",b.lives," kills ",b.kills," energon ",b.gold)
	assert(b.phase=="won" and b.lives==10 and b.rating()==3)

func run(b,plan):
	var next=0
	for guard in 200000:
		if b.phase in ["won","lost"]:return
		if next<plan.size():
			var step=plan[next]
			if step[0]=="b" and b.gold>=b.PRICING[step[1]]:
				assert(b.allowed(step[2],step[1]))
				b.build(step[2],step[1])
				next+=1
				continue
			if step[0]=="u" and b.gold>=b.costs[b.towers[step[1]].k]:
				b.upgrade(b.towers[step[1]])
				next+=1
				continue
		if b.phase=="prep":b.start()
		b.tick(V.STEP)
	assert(false,"Timeout")
