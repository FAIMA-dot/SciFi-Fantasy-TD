extends SceneTree
# The monk's aura and the tower aim order (battle rules and the controls).
const C=preload("res://city_battle.gd")
const B=preload("res://battle.gd")
# Monks march only in campaign chapters, so the battle rules run on one.
const V=preload("res://viaduct.gd")
const STEP=1.0/60

var g

func _initialize():
	aura()
	focus()
	fantasy_focus()
	print("PASS monk aura and aim orders in battle")
	call_deferred("controls")

func put(b,k,p,s):
	b.arrive(k,0)
	var u=b.units[-1]
	u.p=p
	u.draw_at=p
	u.s=s
	return u

func alive(b,u):
	return b.units.any(func(x):return is_same(x,u))

# Units near a monk take half the damage; the monk himself and units outside
# the aura take full damage. The aura ends with the monk.
func aura():
	var b=V.new()
	var monk=put(b,C.MONK,Vector2(300,150),100.0)
	var near=put(b,1,Vector2(300+C.AURA-2,150),140.0)
	var far=put(b,1,Vector2(300+C.AURA+20,150),180.0)
	b.auras()
	assert(near.guard and not far.guard and not monk.guard)
	var hp=[near.hp,far.hp,monk.hp]
	for u in [near,far,monk]:b.hit(u,20,0)
	assert(hp[0]-near.hp==10 and hp[1]-far.hp==20 and hp[2]-monk.hp==20)
	b.hit(monk,9999,0)
	assert(not alive(b,monk))
	b.auras()
	assert(not near.guard)
	# Base stats only: the same monk in every wave, and Tesla can slow him.
	assert(monk.max_hp==C.HEALTH[C.MONK] and not monk.immune)
	assert(C.MARCH[C.MONK]==C.MARCH[2])

# An aimed tower fires at its target while it is in range, falls back to its
# priority otherwise, and forgets the order when the target dies.
func focus():
	var b=V.new()
	var t=b.dict_tower(Vector2(304,136),0)
	t.p=b.path.sample_baked(230)+Vector2(0,20)
	b.towers.append(t)
	var front=put(b,1,b.path.sample_baked(260),260.0)
	var monk=put(b,C.MONK,b.path.sample_baked(200),200.0)
	assert(is_same(b.target(t),front))
	t.focus=monk
	assert(is_same(b.target(t),monk))
	var real=monk.p
	monk.p=t.p+Vector2(400,0)
	assert(is_same(b.target(t),front) and t.has("focus"))
	monk.p=real
	# In a running fight the turret's shots go to the monk only.
	b.phase="fight"
	var hp=[front.hp,monk.hp]
	for i in 30:b.tick(STEP)
	assert(monk.hp<hp[1] and front.hp==hp[0])
	b.hit(monk,9999,0)
	assert(is_same(b.target(t),front) and not t.has("focus"))
	# Tesla strikes everyone in its radius and takes no aim order.
	assert(not C.can_focus(1) and C.can_focus(0) and C.can_focus(2))

func fantasy_focus():
	var b=B.new(false)
	var t=b.dict_tower(Vector2(304,136),0)
	var front={"p":t.p+Vector2(20,0),"s":300.0,"hp":50,"k":0}
	var rear={"p":t.p+Vector2(-20,0),"s":200.0,"hp":50,"k":0}
	b.units.append_array([front,rear])
	assert(is_same(b.target(t),front))
	t.focus=rear
	assert(is_same(b.target(t),rear))
	b.units.erase(rear)
	assert(is_same(b.target(t),front) and not t.has("focus"))
	for k in 3:assert(B.can_focus(k))

func key(k):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=k
	g._input(event)
	g._process(0.05)

# Select a tower, press the crosshair, click an enemy.
func controls():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	g._process(1.6)
	g.enter_mode("free")
	g.action("sci")
	assert(g.city and not g.b.tutorial)
	var turret=build(0)
	var tesla=build(1)
	g.selected=turret
	g._process(0.05)
	assert(g.buttons.any(func(btn):return btn[1]=="aim"))
	g.action("aim")
	assert(g.aiming)
	g._process(0.05)
	var heard=[]
	g.b.sound.connect(func(k,_x,_d):heard.append(k))
	var monk=put(g.b,C.MONK,Vector2(250,180),50.0)
	# The bell rings when a monk leaves the portal; the aura hums while he walks.
	assert(heard==[C.Placement.MONK_BELL])
	g.click(monk.draw_at-Vector2(0,monk.sprite_h*0.5))
	assert(is_same(turret.get("focus"),monk) and not g.aiming and g.selected==turret)
	g._process(0.05)
	assert(g.mixer.hum_goal==1.0)
	# A click on empty ground ends aiming without changing the order.
	g.action("aim")
	g.click(Vector2(600,60))
	assert(not g.aiming and is_same(turret.get("focus"),monk))
	# Escape cancels aiming first, then the selection.
	g.action("aim")
	key(KEY_ESCAPE)
	assert(not g.aiming and g.selected==turret)
	key(KEY_T)
	assert(g.aiming)
	key(KEY_ESCAPE)
	# A new priority mode replaces the order.
	g.action("mode")
	assert(not turret.has("focus"))
	g.b.units.clear()
	g._process(0.05)
	assert(g.mixer.hum_goal==0.0)
	g.selected=tesla
	assert(not g.can_aim())
	g.action("aim")
	assert(not g.aiming)
	key(KEY_ESCAPE)
	# Fantasy towers take the same orders.
	g.enter_mode("home")
	g.enter_mode("free")
	g.action("fantasy")
	assert(not g.city and not g.b.tutorial)
	g.selected=build(0)
	g._process(0.05)
	assert(g.buttons.any(func(btn):return btn[1]=="aim"))
	g.action("aim")
	assert(g.aiming)
	# The tutorials keep the old panel without the crosshair.
	g.enter_mode("home")
	g.enter_mode("lesson")
	g.action("sci")
	assert(g.b.tutorial)
	g.selected=g.b.dict_tower(Vector2(304,136),0)
	assert(not g.can_aim())
	print("PASS aim controls: crosshair, click on enemy, cancel, Tesla, tutorial")
	quit()

func build(k):
	g.b.gold=maxi(g.b.gold,999)
	for p in g.b.cells.keys():
		if g.b.allowed(p,k):
			g.b.build(p,k)
			return g.b.towers[-1]
	assert(false,"No cell for tower %d"%k)
