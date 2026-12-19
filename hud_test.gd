extends SceneTree
# Fixes from the 0.12.0 bug report: the lesson tower panel is the same in both
# factions, Tesla 2 slows every archer in its radius and each slowed enemy
# shows it, and the wave marks of a long wave plan stay inside their tile.
const C=preload("res://city_battle.gd")
const Console=preload("res://console.gd")
#   godot --headless -s hud_test.gd [-- <folder for screenshots>]
var g
var shots=""

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args:shots=args[0]
	tesla()
	pips()
	print("PASS Tesla 2 slows every archer, wave marks fit their tile")
	call_deferred("panels")

func tesla():
	var b=C.new(false)
	var t=b.dict_tower(Vector2(304,136),1)
	t.lv=1
	for i in 3:
		b.arrive(0,i)
		var u=b.units[-1]
		u.p=t.p+Vector2(20+i*4,10)
		u.s=100.0+i
	b.fire(t,b.units[0])
	for u in b.units:assert(u.slow[1]>0 and u.cloud>0 and u.hp<u.max_hp)

func pips():
	for total in range(1,9):
		var p=Console.wave_pips(total)
		assert(p[0].size()==total and p[1]>=2)
		# After the label "ВОЛНА 8/8" (up to x 392) and before the tile edge (431).
		assert(p[0][0]-p[1]/2.0>=394 and p[0][-1]+p[1]/2.0<=429)
		for j in total-1:assert(p[0][j+1]-p[0][j]>p[1])
	assert(Console.wave_pips(3)==[[401,411,421],6])
	assert(Console.wave_pips(5)[1]==4)

func ids():
	return g.buttons.map(func(btn):return btn[1])

# A tower picked in either lesson shows upgrade and close, nothing else.
func panels():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	g._process(1.6)
	for sci in [false,true]:
		g.enter_mode("home")
		g.enter_mode("lesson")
		g.action("sci" if sci else "fantasy")
		assert(g.b.tutorial and g.city==sci)
		g.selected=g.b.dict_tower(Vector2(304,136),0)
		g.b.towers.append(g.selected)
		g._process(0.05)
		g.render()
		var list=ids()
		# Upgrade waits for the lesson's third wave, so here it is grey and inert.
		assert("close" in list and not g.b.can_upgrade(g.selected),str(list))
		for extra in ["mode","sell","aim"]:assert(not extra in list,str(list))
		if shots!="":g.frame.save_png(shots.path_join("lesson_%s.png"%("city" if sci else "forest")))
	assert(g.level_two(0)==["БАЛЛИСТА: УРОН 64 КАЖДЫЕ 0,87 С.","ДАЛЬНОСТЬ 104. СИЛЬНА ПРОТИВ МЕХА."])
	assert(g.level_two(1)==["СТАТУЯ ГРОЗЫ: УРОН 12 ПО 4 ЦЕЛЯМ.","ЗАМЕДЛЕНИЕ 60% НА 1 С. РАДИУС 90."])
	assert(g.level_two(2)==["ГОЛЕМ 2: ОБЛОМКИ ЛЕЖАТ 1 С,","ПОТОМ ВЗРЫВ +10 ВСЕМ В РАДИУСЕ 43."])
	for k in 3:for line in g.level_two(k):assert(line.length()*6<=236,line)
	# Free play keeps priority, sale and aim.
	g.enter_mode("home")
	g.enter_mode("free")
	g.action("fantasy")
	g.selected=g.b.dict_tower(Vector2(304,136),0)
	g.b.towers.append(g.selected)
	g._process(0.05)
	for id in ["up","mode","sell","aim"]:assert(id in ids(),str(ids()))
	print("PASS lesson panels match in both factions, free play keeps its controls")
	quit()
