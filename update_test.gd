extends SceneTree
const B=preload("res://battle.gd")
var g
var sfx=[]

func _initialize(): call_deferred("run")

func click(x,y):
	g.click(Vector2(x,y))
	g._process(0.14)

func snap(tag):
	var path=OS.get_environment("RIFT_CAPTURE")
	if path!="":
		g.frame.save_png(path.path_join(tag+".png"))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g._process(1.6)
	assert(g.menu and g.buttons.size()==6 and g.front.KEYS[3]=="editor" and g.front.KEYS[5]=="exit")
	snap("menu")
	var frame0=g.frame.get_data()
	g._process(0.25)
	assert(g.frame.get_data()!=frame0)
	click(320,294)
	assert(g.settings_open and g.paused and g.buttons.size()==14)
	g._process(0.3)
	snap("options")
	var v=g.mixer.level[5]
	var j=2 if v!=2 else 6
	g.click(Vector2(298+(j-1)*10+5,298))
	assert(g.mixer.level[5]==j)
	g.mixer.adjust(5,v-j)
	click(400,327)
	assert(not g.settings_open and g.menu)
	click(320,159)
	assert(g.menu and g.choosing)
	click(380,234)
	assert(g.b.tutorial and not g.menu and not g.paused)
	snap("lesson")
	click(600,11)
	assert(g.paused)
	click(320,265)
	assert(g.menu)
	g._process(0.8)
	click(320,195)
	assert(g.menu and g.choosing and not g.pick_lesson)
	click(380,234)
	assert(not g.menu and not g.city and not g.b.tutorial)
	var b=g.b
	b.gold=B.PRICES[B.GOLEM]
	g.render()
	click(416,302)
	assert(g.choice==B.GOLEM)
	var eligible={}
	for p in b.cells:
		if b.allowed(p,B.GOLEM):
			eligible[p]=true
			eligible[p+Vector2(32,0)]=true
	var fallback=[]
	for x in 20:
		for y in 8:
			var p=B.center(Vector2(x,y))
			var a=g.placement_anchor(p,B.GOLEM)
			assert((a!=null)==eligible.has(p))
			if a!=null:
				assert(b.allowed(a,B.GOLEM))
				if a!=p:
					fallback.append(p)
					assert(a+Vector2(32,0)==p)
	snap("cells")
	assert(fallback.size()>0)
	for p in fallback:
		if g.choice==-1: g.action("g")
		g.click(p)
		assert(b.at(p)!=null and b.at(p)==b.at(p-Vector2(32,0)))
		assert(g.placement_anchor(p,B.GOLEM)==null)
		b.sell(b.at(p))
		assert(b.gold==B.PRICES[B.GOLEM])
	print("PASS menu, sound controls, lesson, pause, free play, ",eligible.size()," lit cells, ",fallback.size()," right edges, occupied cells")
	g.action("go")
	b.sound.connect(func(k,x,dt): sfx.append(k))
	g._process(0.18)
	assert(g.gate_index() in range(40,52) and b.units.is_empty())
	g._process(0.17)
	assert(14 in sfx and g.gate_index() in range(52,68))
	snap("arrival")
	g._process(0.19)
	g._process(0.14)
	g._process(0.2)
	g._process(0.2)
	g._process(0.2)
	assert(g.gate_index()<40)
	snap("field")
	for k in [1,2]:
		b.pending=[[k,1.0]]
		g.portal_notice=-1
		b.spawn_time=0.23 if k==1 else 0.38
		g._process(0.1)
		assert(g.gate_index() in (range(40,52) if k==1 else range(68,80)))
		assert(g.portal_notice==1)
		if k==2: g._process(0.15)
		g._process(0.19)
		assert(g.gate_index() in (range(52,68) if k==1 else range(80,96)))
		assert((28 if k==1 else 27) in sfx)
		g._process(0.125)
		snap("spider" if k==1 else "mech")
	print("PASS portal anticipation, soldier, spider and mech arrivals")
	g.action("pause")
	g.action("home")
	g._process(0.8)
	click(320,331)
	assert(g.closing)
	print("PASS menu exit")
