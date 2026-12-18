extends SceneTree
# Sci-Fi chapter 1, "Neon Viaduct": map layout, wave plan and balance.
const V=preload("res://viaduct.gd")
const C=preload("res://city_battle.gd")
# A three-star game found by the balance probe with aim orders: every free
# tower in range is pointed at a monk. Build k at cell, or upgrade tower by
# index. Each step waits until it is affordable. Waves start as soon as the
# next step is unaffordable. Without the aim orders the same plan loses lives.
const PLAN=[["b", 0, Vector2(336.0,168.0)],["b", 0, Vector2(336.0,136.0)],["b", 1, Vector2(400.0,168.0)],["b", 0, Vector2(304.0,168.0)],
	["u", 2],["b", 0, Vector2(304.0,136.0)],["u", 3],["u", 4],
	["u", 0],["u", 1],["b", 0, Vector2(208.0,104.0)],["b", 0, Vector2(240.0,136.0)],
	["b", 1, Vector2(400.0,136.0)],["u", 6],["u", 7],["u", 5],
	["b", 2, Vector2(176.0,104.0)]]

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
	assert(V.FORCES.size()==5 and V.DEPLOY.size()==5 and V.NOTES.size()==5)
	for w in 5:
		b.wave=w
		var counts=[0,0,0,0]
		for item in b.wave_schedule():counts[item[1]]+=1
		assert(counts==V.FORCES[w])
		# Golems in waves 4 and 5, as on the Moon Crossing; monks from wave 3.
		assert((counts[2]>0)==(w>=3) and (counts[3]>0)==(w>=2))
		for line in V.NOTES[w]:assert(line.length()<=27)
	# The chapter never changes enemy stats: every unit of the last wave
	# spawns with the free-play health.
	b=V.new()
	b.wave=4
	b.phase="prep"
	b.start()
	var seen={}
	for i in 6000:
		b.tick(V.STEP)
		for u in b.units:
			assert(u.max_hp==C.HEALTH[u.k])
			seen[u.k]=true
		if b.pending.is_empty():break
	assert(seen.size()==4)

func balance():
	var idle=V.new()
	run(idle,[],false)
	assert(idle.phase=="lost")
	print("Undefended: lost in wave ",idle.wave+1)
	var b=V.new()
	run(b,PLAN,true)
	print("Plan with aim orders: ",b.phase," lives ",b.lives," kills ",b.kills," energon ",b.gold)
	assert(b.phase=="won" and b.lives==10 and b.rating()==3)
	var raw=V.new()
	run(raw,PLAN,false)
	print("Same plan without aim orders: ",raw.phase," lives ",raw.lives)
	assert(raw.lives<10)

# What an attentive player does: aim every free tower at a monk in its range.
func aim_at_monks(b):
	var monks=b.units.filter(func(u):return u.k==C.MONK)
	if monks.is_empty():return
	for t in b.towers:
		if t.has("focus") or not b.can_focus(t.k):continue
		for m in monks:
			if t.p.distance_to(m.p)<=b.reach[t.k][t.lv]:
				t.focus=m
				break

func run(b,plan,aim):
	var next=0
	for guard in 400000:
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
		if aim:aim_at_monks(b)
		b.tick(V.STEP)
	assert(false,"Timeout")
