extends SceneTree
# Map editor: routes over links (side-by-side lanes, a fork that joins again, a
# portal with two exits), decor along the road, saving and loading (also maps
# of 0.10.0), the editor driven by real mouse and keyboard events, and full
# battles on a Fantasy and a Sci-Fi map where the enemies take both routes.
#   godot --headless -s editor_test.gd [-- <folder for screenshots>]
const MapStore=preload("res://map_store.gd")
const CustomBattle=preload("res://custom_battle.gd")
const STEP=1.0/60
var shots=""

func _initialize():
	call_deferred("run")

func line(a,z):
	var out=[]
	var step=(z-a).sign()
	var p=a
	out.append(p)
	while p!=z:
		p+=step
		out.append(p)
	return out

# Link the cells through the corners, one step at a time, like a stroke.
func draw(map,corners):
	for i in range(1,corners.size()):
		var part=line(corners[i-1],corners[i])
		for j in range(1,part.size()):
			assert(MapStore.extend(map,part[j-1],part[j])!=null)

func v(x,y):
	return Vector2(x,y)

# A Fantasy map: the portal in the middle, a U-turn whose lanes run side by side,
# then a fork that joins again before the base in the lower right corner.
func fork_map():
	var map=MapStore.blank(false)
	map.seed=11
	MapStore.place_portal(map,v(10,3))
	draw(map,[v(10,3),v(4,3),v(4,4),v(12,4),v(12,5),v(16,5),v(16,6),v(17,6)])
	draw(map,[v(12,5),v(12,6),v(16,6)])
	MapStore.place_base(map,v(18,6))
	return map

func route_checks():
	var map=MapStore.blank(false)
	assert(MapStore.route(map).error=="ПОСТАВЬ ПОРТАЛ")
	MapStore.place_portal(map,v(10,3))
	var r=MapStore.route(map)
	assert(r.error=="ВЕДИ ТРОПУ ОТ ПОРТАЛА" and r.bad==[v(10,3)])
	draw(map,[v(10,3),v(4,3),v(4,4),v(12,4)])
	r=MapStore.route(map)
	assert(r.error=="ПОСТАВЬ ДРЕВО В КОНЦЕ ТРОПЫ" and r.bad==[v(12,4)])
	map=fork_map()
	r=MapStore.route(map)
	assert(r.ok and r.walks.size()==2 and r.paths.size()==2)
	# Lanes side by side are not joined: row 3 and row 4 touch along six cells.
	assert(MapStore.links(map,v(6,3))==[v(7,3),v(5,3)])
	assert(MapStore.links(map,v(10,4)).size()==2 and v(10,3) not in MapStore.links(map,v(10,4)))
	for walk in r.walks:
		assert(walk[0]==v(10,3) and walk.back()==v(18,6) and v(17,6) in walk)
	assert(r.paths[0][0]==v(10,3) and r.paths[0].back()==v(18,6))
	# A spur leads nowhere; a cut leaves cells behind; the base needs its road.
	assert(MapStore.extend(map,v(6,4),v(6,5)))
	r=MapStore.route(map)
	assert(r.error=="ТРОПА ВЕДЁТ В ТУПИК" and r.bad==[v(6,5)])
	assert(MapStore.clear(map,v(6,5)))
	assert(MapStore.clear(map,v(8,4)))
	r=MapStore.route(map)
	assert(r.error=="ЛИШНИЕ КЛЕТКИ ТРОПЫ" and v(9,4) in r.bad and v(7,4) not in r.bad)
	assert(MapStore.extend(map,v(7,4),v(8,4)) and MapStore.extend(map,v(8,4),v(9,4)))
	assert(MapStore.route(map).ok)
	# The portal rises into the cell above; the base takes three cells above it.
	assert(MapStore.portal_issue(map,v(5,5))=="НАД ПОРТАЛОМ НЕ ДОЛЖНО БЫТЬ ТРОПЫ")
	assert(MapStore.portal_issue(map,v(17,5))!="")
	assert(MapStore.portal_issue(map,v(2,6))=="")
	assert(MapStore.base_issue(map,v(13,6))=="НАД ДРЕВОМ НЕ ДОЛЖНО БЫТЬ ТРОПЫ")
	assert(MapStore.base_issue(map,v(11,4))=="ДРЕВУ ТЕСНО РЯДОМ С ПОРТАЛОМ")
	assert(MapStore.extend(map,v(16,6),v(16,5))==false)
	assert(MapStore.extend(map,v(16,5),v(17,5))==null)
	for cell in [v(10,2),v(17,5),v(18,5),v(19,5),v(17,6),v(19,6)]:assert(cell in MapStore.blocks(map))
	# Too many ways: a ladder of rungs between two lanes.
	var ladder=MapStore.blank(true)
	MapStore.place_portal(ladder,v(2,3))
	draw(ladder,[v(2,3),v(15,3)])
	draw(ladder,[v(3,3),v(3,2),v(15,2),v(15,3)])
	for x in [6,9,12]:draw(ladder,[v(x,2),v(x,3)])
	draw(ladder,[v(15,3),v(15,5),v(16,5)])
	MapStore.place_base(ladder,v(17,5))
	assert(MapStore.route(ladder).error=="СЛИШКОМ МНОГО ПУТЕЙ: НЕ БОЛЬШЕ 8")
	# The base joins road ends next to it; the portal moves along its road.
	var link=MapStore.blank(true)
	MapStore.place_portal(link,v(17,2))
	draw(link,[v(17,2),v(6,2),v(6,5),v(3,5)])
	MapStore.place_base(link,v(2,5))
	assert(MapStore.route(link).ok and MapStore.route(link).walks[0].size()==19)
	MapStore.place_portal(link,v(12,2))
	r=MapStore.route(link)
	assert(not r.ok and r.error=="ТРОПА ВЕДЁТ В ТУПИК" and v(17,2) in r.bad)
	# Waves.
	map.waves[1]=[0,0,0]
	assert(MapStore.problem(map)=="ВОЛНА 2 ПУСТАЯ")
	map.waves[1]=[3,0,0]
	assert(MapStore.problem(map)=="")
	print("PASS routes: links, side-by-side lanes, fork and join, dead ends, places, limits")

func decor_checks():
	var map=fork_map()
	MapStore.dress(map)
	var first=map.decor.duplicate()
	assert(first.size()>=5)
	var busy=MapStore.taken(map)
	for cell in first:
		assert(not map.road.has(cell) and cell not in busy and MapStore.inside(cell))
		assert(first[cell] in MapStore.DECOR[false])
		var near=false
		for d in MapStore.DIRS:near=near or map.road.has(cell+d)
		assert(near)
		for other in first:
			if other!=cell:assert(absf(other.x-cell.x)>1 or absf(other.y-cell.y)>1)
	MapStore.dress(map)
	assert(map.decor==first)
	map.seed=12
	MapStore.dress(map)
	assert(map.decor!=first)
	print("PASS decor: %d pieces beside the road, fixed by the seed"%first.size())

func file_checks():
	var map=fork_map()
	map.name="РАЗВИЛКА"
	MapStore.dress(map)
	assert(MapStore.save(map) and map.id!="")
	var back=MapStore.load_map(map.id)
	for key in ["name","sci","portal","base","road","seed","waves","best","decor"]:assert(back[key]==map[key])
	assert(MapStore.route(back).walks.size()==2)
	var second=MapStore.blank(true)
	second.name="ГОРОД"
	MapStore.save(second)
	var listed=MapStore.list()
	assert(listed.size()==2 and listed[0].id==second.id and listed[0].portal==null)
	MapStore.record(map,2)
	assert(MapStore.load_map(map.id).best==2 and MapStore.list()[0].id==second.id)
	MapStore.remove(second.id)
	MapStore.remove(map.id)
	assert(MapStore.list().is_empty())
	# A map of 0.10.0: portal and base rows, a road of cells, manual decor.
	var road=[]
	for corner in [[2,2,9,2],[9,3,9,5],[10,5,17,5]]:
		for x in range(corner[0],corner[2]+1):
			for y in range(corner[1],corner[3]+1):road.append([x,y])
	var old={"id":"map_old","name":"СТАРАЯ","sci":false,"portal":2,"base":5,"road":road,
		"decor":[[4,4,"stone"]],"waves":[[3,0,0]],"best":1,"saved":1.0}
	DirAccess.make_dir_recursive_absolute(MapStore.folder)
	var file=FileAccess.open(MapStore.path_of("map_old"),FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	var loaded=MapStore.load_map("map_old")
	assert(loaded.portal==v(1,2) and loaded.base==v(18,5) and loaded.best==1)
	# Its waves predate the exo-soldier: they get none.
	assert(loaded.waves==[[3,0,0,0]])
	var r=MapStore.route(loaded)
	assert(r.ok and r.walks.size()==1 and r.walks[0].size()==road.size()+2)
	MapStore.remove("map_old")
	print("PASS files: save, list, record, remove, maps of 0.10.0")

# Two routes in battle: units alternate by squads, both reach the base.
func battle_checks():
	var map=fork_map()
	MapStore.dress(map)
	var b=CustomBattle.new(map)
	assert(b.paths.size()==2 and b.path==b.paths[0])
	assert(b.cells.has(b.center(v(1,6))) and b.cells.has(b.center(v(18,1))))
	for cell in MapStore.blocks(map):assert(not b.cells.has(b.center(cell)))
	for cell in [v(12,6),v(14,5),v(10,3)]:assert(b.road.has(cell))
	map.waves=[[9,6,2,2]]
	b=CustomBattle.new(map)
	b.start()
	var seen={}
	for i in 60*80:
		for u in b.units:seen[[u.k,u.r]]=true
		b.tick(STEP)
		if b.phase!="fight":break
	assert(b.phase=="lost" or b.phase=="won")
	for k in 4:assert(seen.has([k,0]) and seen.has([k,1]))
	assert(b.breaches>0)
	print("PASS battle on two routes: every kind took both, %d reached the Tree"%b.breaches)

func screen(cell):
	return (Vector2(cell.x*32+16,24+cell.y*32+16))*2.0

func mouse(g,cell,button,pressed):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=pressed
	e.position=screen(cell)
	g._input(e)

func drag(g,path,button=MOUSE_BUTTON_LEFT):
	mouse(g,path[0],button,true)
	for cell in path.slice(1):
		var e=InputEventMouseMotion.new()
		e.position=screen(cell)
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
	var routes={}
	for guard in 200000:
		if b.phase in ["won","lost"]:break
		if b.phase=="prep":
			defend(b,g.city)
			b.start()
		# The last wave runs through the game loop: it records the map's stars.
		if b.wave==waves-1:g._process(0.2)
		else:b.tick(STEP)
		for u in b.units:routes[u.r]=true
		frames+=1
		if frames%900==0:
			g.render()
			if frames==1800:snap(g,name+"_fight")
	assert(b.phase in ["won","lost"])
	assert(routes.size()==2)
	g.finish_delay=2.0
	g.render()
	snap(g,name+"_result")
	assert(g.buttons.any(func(btn):return btn[1]=="to_editor"))
	return b

func editor_round(g,sci):
	# Library: a new map of the faction opens in the editor on the portal.
	g.enter_mode("editor")
	assert(g.library and g.menu)
	frame(g)
	assert(click_button(g,"new_sci" if sci else "new_fantasy"))
	assert(g.editing and g.draft.sci==sci and not g.library)
	assert(g.tools()[g.tool]=="portal" and g.draft.portal==null and g.draft.base==null)
	frame(g)
	assert(g.draft_route.error=="ПОСТАВЬ ПОРТАЛ")
	snap(g,("city" if sci else "forest")+"_empty")
	# The portal goes anywhere; then the road tool is up.
	var portal=v(16,2) if sci else v(10,3)
	drag(g,[portal])
	assert(g.draft.portal==portal and g.tools()[g.tool]=="road")
	frame(g)
	assert(g.draft_route.error=="ВЕДИ ТРОПУ ОТ ПОРТАЛА")
	# A road cannot start in the open.
	drag(g,[v(2,6)])
	assert(g.draft.road.is_empty() and g.notice[0]=="ТРОПА РАСТЁТ ОТ ПОРТАЛА ИЛИ ОТ ДРУГОЙ ТРОПЫ")
	# Long jumps of the mouse still lay every cell.
	var cells
	if sci:
		drag(g,[portal,v(6,2),v(6,5),v(2,5)])
		# A second exit from the portal: it runs beside the first lane and joins it.
		drag(g,[portal,v(16,3),v(7,3),v(7,5),v(6,5)])
		cells=30
	else:
		drag(g,[portal,v(4,3),v(4,4),v(12,4),v(12,5),v(16,5),v(16,6),v(17,6)])
		# The lower branch starts on the road and joins it again.
		drag(g,[v(12,5),v(12,6),v(16,6)])
		cells=27
	frame(g)
	assert(g.draft.road.size()==cells)
	assert(g.draft_route.error==("ПОСТАВЬ РЕАКТОР В КОНЦЕ ТРОПЫ" if sci else "ПОСТАВЬ ДРЕВО В КОНЦЕ ТРОПЫ"))
	# The base cannot crowd the road; at the road's end it joins it.
	pick_tool(g,"base")
	var base=v(1,5) if sci else v(18,6)
	drag(g,[v(13,3) if sci else v(13,6)])
	assert(g.draft.base==null)
	drag(g,[base])
	assert(g.draft.base==base)
	frame(g)
	assert(g.draft_route.ok and g.draft_route.walks.size()==2)
	assert(g.notice[0]=="ТРОПА ГОТОВА")
	# A stray cell, then the right mouse button erases it; Ctrl+Z restores and undoes.
	pick_tool(g,"road")
	var spur=v(10,4) if sci else v(8,5)
	var from=v(10,3) if sci else v(8,4)
	drag(g,[from,spur])
	frame(g)
	assert(not g.draft_route.ok and g.draft_route.bad==[spur])
	drag(g,[spur],MOUSE_BUTTON_RIGHT)
	frame(g)
	assert(g.draft_route.ok and g.draft.road.size()==cells+1)
	var before=g.history.size()
	key(g,KEY_Z,0,true)
	assert(g.history.size()==before-1 and g.draft.road.has(spur))
	key(g,KEY_Z,0,true)
	assert(not g.draft.road.has(spur))
	frame(g)
	assert(g.draft_route.ok)
	# Decor grows by itself; another layout on request; keys pick tools.
	var decor=g.draft.decor.duplicate()
	assert(decor.size()>=4)
	assert(click_button(g,"decor"))
	frame(g)
	assert(g.draft.decor!=decor and g.draft.decor.size()>=4)
	for cell in g.draft.decor:assert(not g.draft.road.has(cell))
	key(g,KEY_3)
	assert(g.tools()[g.tool]=="erase")
	key(g,KEY_2)
	assert(g.tools()[g.tool]=="road")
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
	# Play: the map is saved and the battle uses its routes and decor.
	var blocks=MapStore.blocks(g.draft)
	assert(click_button(g,"play"))
	var b=g.b
	assert(b.paths.size()==2)
	for curve in b.paths:
		assert(curve.get_point_position(0)==b.center(portal))
		assert(curve.get_point_position(curve.point_count-1)==b.center(base))
	for cell in blocks:assert(not b.cells.has(b.center(cell)))
	var c=b.center(portal)
	assert(g.portal_offset()==Vector2(c.x-(45 if sci else 40),c.y-168))
	c=b.center(base)
	assert(g.base_offset()==Vector2(c.x-(602 if sci else 600),c.y-168))
	for i in 3:frame(g)
	snap(g,("city" if sci else "forest")+"_battle")
	b=battle(g,"city" if sci else "forest")
	var rating=b.rating()
	assert(click_button(g,"to_editor"))
	assert(g.editing and g.draft.name==("ОК ГОРОД 7" if sci else "ЛЕС 2") and g.draft.best==rating)
	assert(g.tools()[g.tool]=="road")
	frame(g)
	assert(click_button(g,"leave"))
	assert(g.library and not g.editing and g.library_maps.size()>=1)
	return rating

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()>0:shots=args[0]
	# Runs of `godot -s` keep their files in user://tests (saves.gd).
	assert(MapStore.dir()=="user://tests/maps")
	MapStore.folder="user://tests/test_maps"
	for file in (DirAccess.get_files_at(MapStore.folder) if DirAccess.dir_exists_absolute(MapStore.folder) else []):
		DirAccess.remove_absolute(MapStore.folder.path_join(file))
	route_checks()
	decor_checks()
	file_checks()
	battle_checks()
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
	assert(g.portal_offset()==Vector2.ZERO and g.base_offset()==Vector2.ZERO and g.b.get("map")==null)
	assert(g.b.paths.size()==1)
	frame(g)
	MapStore.remove(g.library_maps[0].id)
	print("PASS editor: portal first, lanes, fork, base last, undo, decor, naming, waves, play and return; stars ",[forest,city])
	quit()
