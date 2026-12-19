extends SceneTree
# Fantasy chapter 2, "Глубь леса": map layout, wave plan, the one-time hints
# of this chapter and of the Neon Viaduct, the campaign menu and balance.
const T=preload("res://thicket.gd")
const B=preload("res://battle.gd")
const V=preload("res://viaduct.gd")
# A three-star game found by the balance probe with focus orders: archers
# aim at exo-soldiers and statues at spiders. Build k at cell, or upgrade
# tower by index. Each step waits until it is affordable. Waves start as soon
# as the next step is unaffordable.
const PLAN=[["b", 0, Vector2(432.0,136.0)],["b", 0, Vector2(208.0,200.0)],["b", 1, Vector2(144.0,168.0)],["b", 0, Vector2(208.0,168.0)],
	["u", 0],["b", 1, Vector2(432.0,104.0)],["b", 1, Vector2(144.0,200.0)],["u", 1],
	["u", 3],["u", 5],["b", 0, Vector2(496.0,136.0)],["u", 2],
	["b", 2, Vector2(336.0,200.0)],["u", 6]]

var g

func _initialize():
	layout()
	waves()
	balance()
	print("PASS deep forest layout, waves and three-star plan")
	call_deferred("game")

func layout():
	var b=T.new()
	assert(b.campaign and not b.tutorial and b.wave_plan()==T.FORCES)
	assert(b.gold==210 and b.reinforcement==150 and b.loot==[9,6,30,18])
	# Two routes of equal length that share the road before and after the oak.
	assert(b.paths.size()==2 and b.lengths[0]==b.lengths[1])
	assert(T.route(T.UPPER_WAY).slice(0,T.BEFORE.size())==T.route(T.LOWER_WAY).slice(0,T.BEFORE.size()))
	assert(T.BEFORE[-1]==T.FORK and T.AFTER[0]==T.JOIN)
	assert(b.fork_at==448.0 and b.join_at==768.0)
	# The oak stands exactly in the middle of the field, between the two ways.
	var middle=Vector2(T.GIANT.position)*32+Vector2(0,24)+Vector2(T.GIANT.size)*16
	assert(middle==Vector2(320,152))
	for key in T.island_cells():
		assert(not b.road.has(key))
		assert(key.y>T.UPPER_WAY[0].y and key.y<T.LOWER_WAY[0].y)
		# Only the trunk takes cells: towers stand under the crown beside the
		# upper way and below the trunk beside the lower one.
		assert(b.cells.has(B.center(key))!=(key in T.giant_cells()))
		if key.y==T.ISLAND.position.y:assert(b.road.has(key+Vector2.UP))
		if key.y==T.ISLAND.end.y-1:assert(b.road.has(key+Vector2.DOWN))
	# Stones on the edges, and no cells below the lower way.
	for key in T.STONES:
		assert(key.y==1 or key.y==7)
		assert(not b.road.has(key) and not b.cells.has(B.center(key)))
	for x in range(T.LOWER_WAY[0].x,T.LOWER_WAY[1].x+1):
		assert(not b.cells.has(B.center(Vector2(x,7))))
	# The whole field is in play: towers from column 1 to 18 and row 1 to 7.
	for p in b.cells:
		var key=(p-Vector2(16,40))/32
		assert(key.x>=1 and key.x<=18 and key.y>=1 and key.y<=7)
	assert(b.cells.size()==52)
	assert(T.route(T.UPPER_WAY)[0]==T.PORTAL and T.route(T.UPPER_WAY)[-1]==T.BASE)

func waves():
	assert(T.FORCES.size()==5 and T.GROUPS.size()==5 and T.NOTES.size()==5)
	for line in T.HINT.lines:assert(line.length()<=70)
	for line in V.HINT.lines:assert(line.length()<=70)
	var b=T.new()
	# A swarm sent with exo-soldiers leaves as much later as it runs faster,
	# so both reach the fork together.
	var lag=b.fork_at/B.SPEED[B.EXO]-b.fork_at/B.SPEED[1]
	assert(absf(lag-2.2)<0.15)
	for w in 5:
		b.wave=w
		var counts=[0,0,0,0]
		for item in b.wave_queue():counts[item[1]]+=1
		assert(counts==T.FORCES[w])
		for line in T.NOTES[w]:assert(line.length()<=27)
		var exo_ways={}
		for group in T.GROUPS[w]:
			if group[1]!=B.EXO:continue
			exo_ways[group[2]]=true
			var partner=T.GROUPS[w].filter(func(o):return o[1]==1 and is_equal_approx(o[0],group[0]+2.2))
			assert(partner.size()==1 and partner[0][2]!=group[2])
		# From the second wave on the exo-soldiers take both ways in one wave.
		assert(exo_ways.size()==(0 if w==0 else 2))
	# Every enemy walks the way of its group and keeps its free-play health.
	b=T.new()
	b.wave=4
	b.phase="prep"
	b.start()
	var seen={}
	for i in 9000:
		b.tick(B.STEP)
		for u in b.units:
			assert(u.max_hp==B.HP[u.k])
			seen[[u.k,u.r]]=true
		if b.pending.is_empty():break
	for k in 4:assert(seen.has([k,0]) and seen.has([k,1]))

func balance():
	var idle=T.new()
	run(idle,[],false)
	assert(idle.phase=="lost")
	print("Undefended: lost in wave ",idle.wave+1)
	var b=T.new()
	run(b,PLAN,true)
	print("Plan with focus orders: ",b.phase," lives ",b.lives," kills ",b.kills," gold ",b.gold)
	assert(b.phase=="won" and b.rating()==3)
	var raw=T.new()
	run(raw,PLAN,false)
	print("Same plan without focus orders: ",raw.phase," lives ",raw.lives)

func focus(b):
	for t in b.towers:
		if t.has("focus") or t.k==B.GOLEM:continue
		var want=B.EXO if t.k==0 else 1
		var best=null
		for u in b.units:
			if u.k==want and t.p.distance_to(u.p)<=B.RANGES[t.k][t.lv] and (best==null or b.progress(u)>b.progress(best)):best=u
		if best!=null:t.focus=best

func run(b,plan,aim):
	var next=0
	for guard in 400000:
		if b.phase in ["won","lost"]:return
		if next<plan.size():
			var step=plan[next]
			if step[0]=="b" and b.gold>=B.PRICES[step[1]]:
				assert(b.allowed(step[2],step[1]))
				b.build(step[2],step[1])
				next+=1
				continue
			if step[0]=="u" and b.gold>=B.UPGRADE[b.towers[step[1]].k]:
				b.upgrade(b.towers[step[1]])
				next+=1
				continue
		if b.phase=="prep":b.start()
		if aim:focus(b)
		b.tick(B.STEP)
	assert(false,"Timeout")

func key(k):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=k
	g._input(event)
	g._process(0.05)

# Runs the game until its hint shows, for at most `seconds` of play.
func until_hint(seconds):
	for i in int(seconds*10):
		g._process(0.1)
		if g.hint!=null:return true
	return false

func game():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	g._process(1.6)
	# Campaign, Fantasy: the deep forest is the second chapter.
	g.front.choose(g,2)
	g._process(0.2)
	g.action("fantasy")
	g._process(0.05)
	assert(g.buttons.any(func(btn):return btn[1]=="chapter1"))
	g.action("chapter1")
	assert(g.briefing and g.chapter_focus==1)
	g._process(0.05)
	assert(g.grove.thumbnail!=null and g.grove.thumbnail.get_size()==Vector2i(800,320))
	g.action("crossing")
	assert(not g.menu and not g.city and g.b is T and g.b.campaign)
	assert(g.grove.floor_map!=null and g.grove.seasons.size()==4)
	g._process(0.05)
	# The hint waits for the first exo-soldier and spider on different ways.
	g.b.wave=1
	g.b.lives=100
	g.action("go")
	assert(until_hint(40.0))
	assert(g.hint==T.HINT and g.b.hint_units.size()==2)
	assert(g.b.hint_units[0].k==B.EXO and g.b.hint_units[1].k==1 and g.b.hint_units[0].r!=g.b.hint_units[1].r)
	assert(g.buttons.any(func(btn):return btn[1]=="hint_ok"))
	# Time stands still and the field takes no clicks while the hint is shown.
	var frozen=g.b.elapsed
	for i in 10:g._process(0.1)
	assert(g.b.elapsed==frozen)
	g.action("a")
	assert(g.choice<0)
	# The hint closes into the tactical pause, where aim orders work.
	key(KEY_SPACE)
	assert(g.hint==null and g.tactical)
	key(KEY_SPACE)
	assert(not g.tactical)
	for i in 300:
		g._process(0.1)
		assert(g.hint==null)
	# A restart shows it again in the new game.
	g.action("reset")
	assert(g.hint==null and not g.b.hint_shown)
	# Neon Viaduct: the game stops when the first monk steps out.
	g.enter_mode("home")
	g.front.choose(g,2)
	g._process(0.2)
	g.action("sci")
	g.action("chapter0")
	g.action("crossing")
	assert(g.city and g.b is V)
	g._process(0.05)
	g.b.wave=2
	g.b.lives=100
	g.action("go")
	assert(until_hint(20.0))
	assert(g.hint==V.HINT and g.b.hint_units[0].k==V.MONK)
	key(KEY_ENTER)
	assert(g.hint==null and g.tactical)
	# Free play has no such hint.
	g.enter_mode("home")
	g.enter_mode("free")
	g.action("fantasy")
	assert(not g.b.has_method("hint_due"))
	print("PASS deep forest in the campaign: briefing, hint pauses once, closes into the tactical pause; Viaduct monk hint")
	quit()
