extends SceneTree
# Map editor: route checks, saving and loading, the editor driven by real mouse
# and keyboard events, and full battles on a Fantasy and a Sci-Fi map whose
# portal and base stand off row 4.
#   godot --headless -s editor_test.gd [-- <folder for screenshots>]
const MapStore=preload("res://map_store.gd")
const STEP=1.0/60
var shots=""

func _initialize():
	call_deferred("run")

func cells(list):
	var road={}
	for xy in list:road[Vector2(xy[0],xy[1])]=true
	return road

func line(a,z):
	var out=[]
	var step=(z-a).sign()
	var p=a
	out.append(p)
	while p!=z:
		p+=step
		out.append(p)
	return out

func chain(corners):
	var out=[]
	for i in range(1,corners.size()):
		var part=line(corners[i-1],corners[i])
		if i>1:part.pop_front()
		out+=part
	return out

func route_checks():
	var map=MapStore.blank(false)
	assert(MapStore.route(map).error=="НАРИСУЙ ТРОПУ ОТ ПОРТАЛА")
	for x in range(2,18):map.road[Vector2(x,4)]=true
	var r=MapStore.route(map)
	assert(r.ok and r.points==[Vector2(1,4),Vector2(18,4)] and r.walk.size()==18)
	map.road[Vector2(9,5)]=true
	assert(MapStore.route(map).error=="ТРОПА ВЕТВИТСЯ ИЛИ СЛИПАЕТСЯ" and Vector2(9,4) in MapStore.route(map).bad)
	map.road.erase(Vector2(9,5))
	map.road.erase(Vector2(12,4))
	r=MapStore.route(map)
	assert(not r.ok and r.error=="ТРОПА НЕ ДОХОДИТ ДО ДРЕВА" and Vector2(11,4) in r.bad)
	map.road[Vector2(12,4)]=true
	map.road[Vector2(5,1)]=true
	assert(MapStore.route(map).error=="ЛИШНИЕ КЛЕТКИ ТРОПЫ")
	map.road.erase(Vector2(5,1))
	map.base=2
	assert(MapStore.route(map).error=="ТРОПА НЕ ДОХОДИТ ДО ДРЕВА")
	map.base=4
	map.waves[1]=[0,0,0]
	assert(MapStore.problem(map)=="ВОЛНА 2 ПУСТАЯ")
	map.waves[1]=[3,0,0]
	assert(MapStore.problem(map)=="")
	map.decor[Vector2(3,2)]="stone"
	map.decor[Vector2(4,2)]="flowers"
	assert(MapStore.blocks(map)==[Vector2(3,2)])
	# Save, list, load, remove.
	assert(MapStore.save(map) and map.id!="")
	var back=MapStore.load_map(map.id)
	for key in ["name","sci","portal","base","road","decor","waves","best"]:assert(back[key]==map[key])
	var second=MapStore.blank(true)
	second.name="ГОРОД"
	MapStore.save(second)
	var listed=MapStore.list()
	assert(listed.size()==2 and listed[0].id==second.id)
	MapStore.record(map,2)
	assert(MapStore.load_map(map.id).best==2 and MapStore.list()[0].id==second.id)
	MapStore.remove(second.id)
	MapStore.remove(map.id)
	assert(MapStore.list().is_empty())
	print("PASS routes, problems, save, list, record and remove")

func screen(g,cell):
	return (Vector2(cell.x*32+16,24+cell.y*32+16))*2.0

func mouse(g,cell,button,pressed):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=pressed
	e.position=screen(g,cell)
	g._input(e)

func drag(g,path,button=MOUSE_BUTTON_LEFT):
	mouse(g,path[0],button,true)
	for cell in path.slice(1):
		var e=InputEventMouseMotion.new()
		e.position=screen(g,cell)
		g._input(e)
	mouse(g,path.back(),button,false)

func click_button(g,id):
	for btn in g.buttons:
		if btn[1]==id:
			var e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
			e.pressed=true
			e.position=btn[0].get_center()*2.0
			g._input(e)
			e=e.duplicate()
			e.pressed=false
			g._input(e)
			return true
	return false

func key(g,code,unicode=0,ctrl=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.unicode=unicode
	e.pressed=true
	e.ctrl_pressed=ctrl
	g._input(e)

func frame(g,dt=0.05):
	g._process(dt)

func snap(g,name):
	if shots!="":g.frame.save_png(shots.path_join(name+".png"))

func pick_tool(g,t):
	var i=g.tools().find(t)
	assert(i>=0)
	assert(click_button(g,"tool%d"%i))
	assert(g.tools()[g.tool]==t)

# Build the cheapest tower on the best covered free cells, upgrade when rich.
func defend(b,sci):
	var prices=b.PRICING if sci else b.PRICES
	for k in [0,1,0,2]:
		if b.gold<prices[k]:continue
		var best=null
		var score=-1
		for p in b.cells:
			if not b.allowed(p,k):continue
			var c=b.covered(p,(b.reach[k][0] if sci else b.RANGES[k][0]))
			if c>score:
				score=c
				best=p
		if best!=null:b.build(best,k)
	for t in b.towers:
		if b.can_upgrade(t) and b.gold>300:b.upgrade(t)

func battle(g,name):
	var b=g.b
	assert(b.get("map")!=null and not g.menu and not g.editing)
	var waves=b.wave_plan().size()
	var frames=0
	for guard in 200000:
		if b.phase in ["won","lost"]:break
		if b.phase=="prep":
			defend(b,g.city)
			b.start()
		# The last wave runs through the game loop: it records the map's stars.
		if b.wave==waves-1:g._process(0.2)
		else:b.tick(STEP)
		frames+=1
		if frames%900==0:
			g.render()
			if frames==1800:snap(g,name+"_fight")
	assert(b.phase in ["won","lost"])
	g.finish_delay=2.0
	g.render()
	snap(g,name+"_result")
	assert(g.buttons.any(func(btn):return btn[1]=="to_editor"))
	return b

func editor_round(g,sci):
	# Library: a new map of the faction opens in the editor.
	g.enter_mode("editor")
	assert(g.library and g.menu)
	frame(g)
	assert(click_button(g,"new_sci" if sci else "new_fantasy"))
	assert(g.editing and g.draft.sci==sci and not g.library)
	frame(g)
	assert(g.draft_route.error=="НАРИСУЙ ТРОПУ ОТ ПОРТАЛА")
	assert(not g.buttons.any(func(btn):return btn[1]=="play"))
	# Move the portal and the base, then paint the road with drags.
	var portal=5 if sci else 2
	var base=1 if sci else 5
	pick_tool(g,"portal")
	mouse(g,Vector2(7,portal),MOUSE_BUTTON_LEFT,true)
	mouse(g,Vector2(7,portal),MOUSE_BUTTON_LEFT,false)
	pick_tool(g,"base")
	mouse(g,Vector2(12,base),MOUSE_BUTTON_LEFT,true)
	mouse(g,Vector2(12,base),MOUSE_BUTTON_LEFT,false)
	assert(g.draft.portal==portal and g.draft.base==base)
	pick_tool(g,"road")
	var corners
	if sci:corners=[Vector2(2,5),Vector2(5,5),Vector2(5,1),Vector2(9,1),Vector2(9,6),Vector2(13,6),Vector2(13,1),Vector2(17,1)]
	else:corners=[Vector2(2,2),Vector2(6,2),Vector2(6,6),Vector2(11,6),Vector2(11,3),Vector2(14,3),Vector2(14,5),Vector2(17,5)]
	var road=chain(corners)
	drag(g,road.slice(0,10))
	frame(g)
	assert(not g.draft_route.ok and g.draft_route.error.begins_with("ТРОПА НЕ ДОХОДИТ"))
	drag(g,road.slice(9))
	# A stray cell, then the right mouse button erases it; Ctrl+Z restores and undoes.
	drag(g,[Vector2(16,3)])
	frame(g)
	assert(not g.draft_route.ok)
	drag(g,[Vector2(16,3)],MOUSE_BUTTON_RIGHT)
	frame(g)
	assert(g.draft_route.ok and g.draft.road.size()==road.size())
	var before=g.history.size()
	key(g,KEY_Z,0,true)
	assert(g.history.size()==before-1 and g.draft.road.has(Vector2(16,3)))
	key(g,KEY_Z,0,true)
	assert(not g.draft.road.has(Vector2(16,3)))
	frame(g)
	assert(g.draft_route.ok)
	# Decor: keys pick tools; decor never lands on the road.
	var decor=MapStore.DECOR[sci]
	var spots=[Vector2(3,3),Vector2(7,4),Vector2(15,4)] if sci else [Vector2(3,4),Vector2(8,3),Vector2(12,5)]
	for i in 3:
		key(g,KEY_5+i)
		assert(g.tools()[g.tool]==decor[i])
		drag(g,[spots[i]])
		assert(g.draft.decor[spots[i]]==decor[i])
	drag(g,[road[3]])
	assert(not g.draft.decor.has(road[3]))
	# Name by keyboard: Cyrillic letters and digits only.
	assert(click_button(g,"rename") and g.naming)
	for i in 12:key(g,KEY_BACKSPACE)
	for ch in ("ок город 7q" if sci else "лес 2"):key(g,KEY_A,ch.unicode_at(0))
	key(g,KEY_ENTER)
	assert(g.draft.name==("ОК ГОРОД 7" if sci else "ЛЕС 2") and not g.naming)
	# Waves: add a wave, change counts, remove.
	frame(g)
	assert(click_button(g,"waves") and g.waves_open)
	frame(g)
	var rows=g.draft.waves.size()
	assert(click_button(g,"wave_add"))
	frame(g)
	assert(g.draft.waves.size()==rows+1)
	assert(click_button(g,"w0_1+"))
	assert(g.draft.waves[0][1]==MapStore.DEFAULT_WAVES[sci][0][1]+1)
	assert(click_button(g,"w0_0-"))
	assert(g.draft.waves[0][0]==MapStore.DEFAULT_WAVES[sci][0][0]-3)
	if sci:
		frame(g)
		assert(click_button(g,"w5_3+"))
	frame(g)
	snap(g,("city" if sci else "forest")+"_waves")
	assert(click_button(g,"wave_del"))
	assert(g.draft.waves.size()==rows)
	assert(click_button(g,"waves_done") and not g.waves_open)
	if sci:g.draft.waves[1][3]=1
	frame(g)
	frame(g)
	snap(g,("city" if sci else "forest")+"_editor")
	# Play: the map is saved and the battle uses its route and decor.
	assert(click_button(g,"play"))
	var b=g.b
	assert(b.path.get_point_position(0)==b.center(Vector2(1,portal)))
	assert(b.path.get_point_position(b.path.point_count-1)==b.center(Vector2(18,base)))
	for i in 3:
		var p=b.center(spots[i])
		assert(b.cells.has(p)==(decor[i] in MapStore.OPEN_DECOR))
	assert(g.portal_shift()==(portal-4)*32 and g.base_shift()==(base-4)*32)
	for i in 3:frame(g)
	snap(g,("city" if sci else "forest")+"_battle")
	b=battle(g,"city" if sci else "forest")
	var rating=b.rating()
	assert(click_button(g,"to_editor"))
	assert(g.editing and g.draft.name==("ОК ГОРОД 7" if sci else "ЛЕС 2") and g.draft.best==rating)
	frame(g)
	assert(click_button(g,"leave"))
	assert(g.library and not g.editing and g.library_maps.size()>=1)
	return rating

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()>0:shots=args[0]
	MapStore.folder="user://test_maps"
	for file in (DirAccess.get_files_at(MapStore.folder) if DirAccess.dir_exists_absolute(MapStore.folder) else []):
		DirAccess.remove_absolute(MapStore.folder.path_join(file))
	route_checks()
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	frame(g,1.6)
	var forest=editor_round(g,false)
	var city=editor_round(g,true)
	# The library lists both maps; delete needs a second click.
	frame(g)
	assert(g.library_maps.size()==2)
	snap(g,"library")
	assert(click_button(g,"ldel0") and g.library_confirm!="")
	frame(g)
	assert(click_button(g,"ldel0"))
	assert(g.library_maps.size()==1)
	frame(g)
	assert(click_button(g,"return") and not g.library)
	# Built-in maps are untouched by the offsets.
	g.enter_mode("free")
	g.action("fantasy")
	assert(g.portal_shift()==0 and g.base_shift()==0 and g.b.get("map")==null)
	frame(g)
	MapStore.remove(g.library_maps[0].id)
	print("PASS editor: library, tools, drag painting, undo, decor, naming, waves, play and return; stars ",[forest,city])
	quit()
