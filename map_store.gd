extends RefCounted
# Maps made in the map editor, on the 20x8 grid of the built-in maps. The author
# places the portal on any cell of the field, draws the road from it and puts the
# base (Tree or reactor) at its end. The road is kept as links between
# neighbouring cells, so two lanes may run side by side, and a road may split and
# join again: every way from the portal to the base is a route, and the enemies
# take the routes in turn. Decor grows along the road by a fixed rhythm from the
# map's seed. Enemy stats are never changed by a map: difficulty comes from the
# number and kind of enemies. One JSON file per map in `folder` (maps/ in the
# save folder of saves.gd unless set).
const Saves=preload("res://saves.gd")
static var folder=""
# Records that could not be written yet; flush() retries them.
static var pending=[]

static func dir():
	return folder if folder!="" else Saves.path("maps")
const FIRST_COL=1
const LAST_COL=18
const TOP_ROW=1
const BOTTOM_ROW=6
# Link bits in this order, the same as the road tiles in river.gd.
const DIRS=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const MAX_ROUTES=8
const SEARCH_BUDGET=40000
# Decor per faction (false: Fantasy, true: Sci-Fi). Flowers only dress a cell:
# a tower can still stand there. Everything else takes the cell.
const DECOR={false:["stone","bush","flowers"],true:["crate","substation","pylon"]}
const OPEN_DECOR=["flowers"]
# One piece of decor beside the road every 3 or 4 road cells.
const DECOR_GAP=Vector2i(3,4)
const MAX_WAVES=8
# Per enemy kind: step of the wave editor and the largest count in one wave.
# Fantasy maps send soldiers, spiders, mechs and exo-soldiers; Sci-Fi maps
# archers, knights, golems and monks. A map saved before the exo-soldier gets
# none in its waves.
const STEP={false:[3,1,1,1],true:[3,1,1,1]}
const CAP={false:[60,45,6,30],true:[60,30,8,8]}
const DEFAULT_WAVES={
	false:[[6,3,0,0],[9,9,0,0],[12,12,0,0],[12,15,1,3],[15,18,2,6]],
	true:[[6,0,0,0],[9,2,0,0],[12,4,0,1],[15,8,2,2],[24,12,4,4]]}
# The base in the nominative, genitive, dative and instrumental case.
const BASE_WORDS={false:["ДРЕВО","ДРЕВА","ДРЕВУ","ДРЕВОМ"],true:["РЕАКТОР","РЕАКТОРА","РЕАКТОРУ","РЕАКТОРОМ"]}

static func blank(sci):
	return {"id":"","name":"НОВАЯ КАРТА","sci":sci,"portal":null,"base":null,"road":{},"decor":{},
		"seed":randi()%100000,"waves":DEFAULT_WAVES[sci].duplicate(true),"best":0,"saved":0.0}

static func word(map,case):
	return BASE_WORDS[map.sci][case]

static func inside(cell):
	return cell.x>=FIRST_COL and cell.x<=LAST_COL and cell.y>=TOP_ROW and cell.y<=BOTTOM_ROW

static func bit(step):
	return 1<<DIRS.find(step)

# The cells a road cell is linked to.
static func links(map,cell):
	var out=[]
	var mask=map.road.get(cell,0)
	for k in 4:
		if mask&(1<<k):out.append(cell+DIRS[k])
	return out

static func link(map,a,z):
	map.road[a]=map.road.get(a,0)|bit(z-a)
	map.road[z]=map.road.get(z,0)|bit(a-z)

# ---------- The portal and the base ----------
# The portal stands on its cell and rises into the cell above. The base is wider:
# its crown (or the reactor's body) covers the three cells above it, its roots the
# cells to each side, where the road may pass but towers and decor may not.
static func crown(base):
	return [base+Vector2(-1,-1),base+Vector2(0,-1),base+Vector2(1,-1)]

static func zone(base):
	return crown(base)+[base+Vector2.LEFT,base,base+Vector2.RIGHT]

# Cells the road may not enter.
static func solid(map):
	var cells=[]
	if map.portal!=null:cells.append(map.portal+Vector2.UP)
	if map.base!=null:cells+=crown(map.base)
	return cells

# Cells where neither a tower nor decor may stand, apart from the road.
static func taken(map):
	var cells=solid(map)
	if map.portal!=null:cells.append(map.portal)
	if map.base!=null:cells+=[map.base,map.base+Vector2.LEFT,map.base+Vector2.RIGHT]
	return cells

static func road_cell(map,cell):
	return inside(cell) and cell not in solid(map)

# "" when the portal can stand on the cell, else why not.
static func portal_issue(map,cell):
	if not inside(cell):return "ПОРТАЛ СТАВИТСЯ НА ПОЛЕ"
	if map.base!=null:
		var near=zone(map.base)
		if cell in near or cell+Vector2.UP in near:return "ПОРТАЛУ ТЕСНО РЯДОМ С "+word(map,3)
	if map.road.has(cell+Vector2.UP):return "НАД ПОРТАЛОМ НЕ ДОЛЖНО БЫТЬ ТРОПЫ"
	return ""

static func base_issue(map,cell):
	if not inside(cell):return word(map,0)+" СТАВИТСЯ НА ПОЛЕ"
	var near=zone(cell)
	if map.portal!=null and (map.portal in near or map.portal+Vector2.UP in near):return word(map,2)+" ТЕСНО РЯДОМ С ПОРТАЛОМ"
	for c in crown(cell):
		if map.road.has(c):return "НАД "+word(map,3)+" НЕ ДОЛЖНО БЫТЬ ТРОПЫ"
	return ""

# Move the portal. The road under the old place stays, the road under the new one
# starts from it.
static func place_portal(map,cell):
	if map.portal!=null and map.road.get(map.portal,1)==0:map.road.erase(map.portal)
	map.portal=cell

# Move the base. Road ends next to it are joined to it.
static func place_base(map,cell):
	if map.base!=null and map.road.get(map.base,1)==0:map.road.erase(map.base)
	map.base=cell
	for d in DIRS:
		var n=cell+d
		if n!=map.portal and map.road.has(n) and links(map,n).size()==1 and road_cell(map,cell):link(map,n,cell)

# ---------- Drawing the road ----------
# Where a stroke that starts on an empty cell grows from: the portal next to it,
# or a road end next to it. null when there is none.
static func anchor(map,cell):
	if not road_cell(map,cell) or map.road.has(cell):return null
	for d in DIRS:
		if cell+d==map.portal:return cell+d
	for d in DIRS:
		var n=cell+d
		if map.road.has(n) and n!=map.base and links(map,n).size()<=1:return n
	return null

# Link the road from cell a to its neighbour z. true: the map changed, false:
# they are linked already, null: the road cannot go there.
static func extend(map,a,z):
	if (z-a).length()!=1.0 or not road_cell(map,z) or z==map.portal:return null
	if map.road.get(a,0)&bit(z-a):return false
	link(map,a,z)
	return true

# Clear a cell: road, portal or base. true when something was there.
static func clear(map,cell):
	var changed=false
	if cell==map.portal:
		map.portal=null
		changed=true
	if cell==map.base:
		map.base=null
		changed=true
	if map.road.has(cell):
		for n in links(map,cell):map.road[n]&=~bit(cell-n)
		map.road.erase(cell)
		changed=true
	return changed

# ---------- Routes ----------
# Every way from the portal to the base, as the corner points for the battle and
# the cells in walking order, or an error with the cells to show.
static func route(map):
	var result={"ok":false,"error":"","bad":[],"paths":[],"walks":[]}
	var start=map.portal
	if start==null:
		result.error="ПОСТАВЬ ПОРТАЛ"
		return result
	if links(map,start).is_empty():
		result.error="ВЕДИ ТРОПУ ОТ ПОРТАЛА"
		result.bad=[start]
		return result
	var under=map.road.keys().filter(func(c):return c in solid(map))
	if under:
		result.error="ТРОПА ЗАХОДИТ ПОД ПОРТАЛ ИЛИ "+word(map,0)
		result.bad=under
		return result
	var reach={start:true}
	var queue=[start]
	while queue:
		for n in links(map,queue.pop_back()):
			if not reach.has(n):
				reach[n]=true
				queue.append(n)
	var stray=map.road.keys().filter(func(c):return not reach.has(c))
	if stray:
		result.error="ЛИШНИЕ КЛЕТКИ ТРОПЫ"
		result.bad=stray
		return result
	var ends=reach.keys().filter(func(c):return c!=start and c!=map.base and links(map,c).size()<2)
	if map.base==null:
		result.error="ПОСТАВЬ "+word(map,0)+" В КОНЦЕ ТРОПЫ"
		result.bad=ends
		return result
	if not reach.has(map.base):
		result.error="ТРОПА НЕ ДОХОДИТ ДО "+word(map,1)
		result.bad=ends if ends else [map.base]
		return result
	var walks=[]
	var budget=[SEARCH_BUDGET]
	search(map,[start],{start:true},walks,budget)
	if budget[0]<=0 or walks.size()>MAX_ROUTES:
		result.error="СЛИШКОМ МНОГО ПУТЕЙ: НЕ БОЛЬШЕ %d"%MAX_ROUTES
		result.bad=map.road.keys().filter(func(c):return links(map,c).size()>2)
		return result
	var used={}
	for walk in walks:
		for cell in walk:used[cell]=true
	var dead=map.road.keys().filter(func(c):return not used.has(c))
	if dead:
		result.error="ТРОПА ВЕДЁТ В ТУПИК"
		result.bad=dead
		return result
	for walk in walks:
		var points=[walk[0]]
		for i in range(1,walk.size()-1):
			if walk[i]-walk[i-1]!=walk[i+1]-walk[i]:points.append(walk[i])
		points.append(walk.back())
		result.paths.append(points)
	result.walks=walks
	result.ok=true
	return result

# Depth-first: simple paths only, the base ends a path, the budget bounds the work.
static func search(map,walk,used,walks,budget):
	budget[0]-=1
	if budget[0]<=0 or walks.size()>MAX_ROUTES:return
	var cell=walk.back()
	if cell==map.base:
		walks.append(walk.duplicate())
		return
	for n in links(map,cell):
		if used.has(n):continue
		used[n]=true
		walk.append(n)
		search(map,walk,used,walks,budget)
		walk.pop_back()
		used.erase(n)

# The first problem that keeps the map from being played, or "". A route
# already found for the map may be passed in.
static func problem(map,r=null):
	if r==null:r=route(map)
	if not r.ok:return r.error
	for i in map.waves.size():
		if map.waves[i].reduce(func(a,n):return a+n,0)==0:return "ВОЛНА %d ПУСТАЯ"%(i+1)
	return ""

# ---------- Decor ----------
# Road cells from the portal outwards, branch after branch.
static func road_order(map):
	var order=[]
	var seen={}
	var keys=map.road.keys()
	keys.sort()
	if map.portal!=null and map.road.has(map.portal):keys.push_front(map.portal)
	for first in keys:
		var stack=[first]
		while stack:
			var cell=stack.pop_back()
			if seen.has(cell):continue
			seen[cell]=true
			order.append(cell)
			var next=links(map,cell)
			next.reverse()
			for n in next:
				if not seen.has(n):stack.append(n)
	return order

# Walk the road and, every 3 or 4 cells, put a piece beside it on a free cell
# with no other piece around. The same seed and road give the same decor.
static func dress(map):
	map.decor={}
	var rng=RandomNumberGenerator.new()
	rng.seed=map.seed
	var kinds=DECOR[map.sci]
	var busy=taken(map)
	var gap=rng.randi_range(DECOR_GAP.x,DECOR_GAP.y)
	var count=0
	for cell in road_order(map):
		count+=1
		if count<gap:continue
		var spots=[]
		for d in DIRS:
			var n=cell+d
			if inside(n) and not map.road.has(n) and n not in busy and not crowded(map,n):spots.append(n)
		if spots.is_empty():continue
		map.decor[spots[rng.randi_range(0,spots.size()-1)]]=kinds[rng.randi_range(0,kinds.size()-1)]
		count=0
		gap=rng.randi_range(DECOR_GAP.x,DECOR_GAP.y)

static func crowded(map,cell):
	for dx in [-1,0,1]:
		for dy in [-1,0,1]:
			if map.decor.has(cell+Vector2(dx,dy)):return true
	return false

# Cells where no tower can stand besides the road: the art of the portal and the
# base, and decor that takes its cell.
static func blocks(map):
	var cells=taken(map)
	for cell in map.decor:
		if map.decor[cell] not in OPEN_DECOR:cells.append(cell)
	return cells

# ---------- Files ----------
static func xy(cell):
	return null if cell==null else [int(cell.x),int(cell.y)]

static func cell_of(value):
	if typeof(value)!=TYPE_ARRAY or value.size()<2:return null
	var cell=Vector2(int(value[0]),int(value[1]))
	return cell if inside(cell) else null

static func to_data(map):
	var road=[]
	for cell in map.road:road.append([int(cell.x),int(cell.y),map.road[cell]])
	return {"version":2,"id":map.id,"name":map.name,"sci":map.sci,"portal":xy(map.portal),"base":xy(map.base),
		"road":road,"seed":map.seed,"waves":map.waves,"best":map.best,"saved":map.saved}

static func from_data(data):
	if typeof(data)!=TYPE_DICTIONARY or not data.has("road") or not data.has("waves"):return null
	var sci=bool(data.get("sci",false))
	var map=blank(sci)
	map.id=str(data.get("id",""))
	map.name=str(data.get("name","КАРТА"))
	map.best=clampi(int(data.get("best",0)),0,3)
	map.saved=float(data.get("saved",0.0))
	map.seed=int(data.get("seed",absi(hash(map.id))%100000))
	if int(data.get("version",1))<2:
		# Version 0.10.0: the portal and the base stood in columns 1 and 18 on
		# the chosen rows, and neighbouring road cells were always joined.
		map.portal=Vector2(1,clampi(int(data.get("portal",4)),TOP_ROW,BOTTOM_ROW))
		map.base=Vector2(18,clampi(int(data.get("base",4)),TOP_ROW,BOTTOM_ROW))
		var cells={map.portal:true,map.base:true}
		for item in data.road:
			var cell=Vector2(int(item[0]),int(item[1]))
			if inside(cell):cells[cell]=true
		for cell in cells:
			for d in [Vector2.RIGHT,Vector2.DOWN]:
				if cells.has(cell+d):link(map,cell,cell+d)
	else:
		map.portal=cell_of(data.get("portal"))
		map.base=cell_of(data.get("base"))
		for item in data.road:
			var cell=Vector2(int(item[0]),int(item[1]))
			if inside(cell) and item.size()>2:map.road[cell]=int(item[2])&15
		# A link counts only when both of its cells hold it.
		var masks={}
		for cell in map.road:
			var mask=0
			for k in 4:
				if map.road[cell]&(1<<k) and map.road.get(cell+DIRS[k],0)&(1<<((k+2)%4)):mask|=1<<k
			masks[cell]=mask
		map.road=masks
	var waves=[]
	for wave in data.waves:
		var counts=[]
		for k in STEP[sci].size():
			counts.append(clampi(int(wave[k]) if k<wave.size() else 0,0,CAP[sci][k]))
		waves.append(counts)
	if waves.is_empty() or waves.size()>MAX_WAVES:return null
	map.waves=waves
	dress(map)
	return map

static func path_of(id):
	return dir().path_join(id+".json")

static func save(map,touch=true):
	DirAccess.make_dir_recursive_absolute(dir())
	if map.id=="":
		var stamp=int(Time.get_unix_time_from_system()*1000)
		while FileAccess.file_exists(path_of("map_%d"%stamp)):stamp+=1
		map.id="map_%d"%stamp
	if touch:map.saved=Time.get_unix_time_from_system()
	if not Saves.write(path_of(map.id),JSON.stringify(to_data(map),"\t")):
		push_warning("Could not save map "+map.id)
		return false
	return true

static func load_map(id):
	var text=Saves.read(path_of(id),func(t):return JSON.parse_string(t) is Dictionary)
	if text=="":return null
	return from_data(JSON.parse_string(text))

# Every readable map, the most recently saved first.
static func list():
	var maps=[]
	if not DirAccess.dir_exists_absolute(dir()):return maps
	var ids={}
	for file in DirAccess.get_files_at(dir()):
		# A map whose .json was lost in a failed write is read from its .bak.
		if file.ends_with(".json") or file.ends_with(".json.bak"):ids[file.get_slice(".json",0)]=true
	for id in ids:
		var map=load_map(id)
		if map!=null:maps.append(map)
	maps.sort_custom(func(a,z):return a.saved>z.saved)
	return maps

static func remove(id):
	Saves.remove(path_of(id))

# Keep the best rating the player reached on this map.
static func record(map,rating):
	var stored=load_map(map.id)
	if stored==null or rating<=stored.best:return
	stored.best=rating
	map.best=rating
	if not save(stored,false):pending.append(stored)

static func flush():
	for stored in pending.duplicate():
		if save(stored,false):pending.erase(stored)
