extends RefCounted
# Maps made in the map editor. A map uses the same 20x8 grid as the built-in
# ones: the portal stands in column 1 and the base (Tree or reactor) in column
# 18, each on any row from 1 to 6. The road is painted cell by cell between
# them, decor fills free cells, and the author sets the waves. Enemy stats are
# never changed by a map: difficulty comes from the number and kind of enemies.
# One JSON file per map in `folder`; the editor lists them all.
static var folder="user://maps"
const FIRST_COL=2
const LAST_COL=17
const TOP_ROW=1
const BOTTOM_ROW=6
const DIRS=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
# Decor per faction (false: Fantasy, true: Sci-Fi). Flowers only dress a cell:
# a tower can still stand there. Everything else takes the cell.
const DECOR={false:["stone","bush","flowers"],true:["crate","substation","pylon"]}
const OPEN_DECOR=["flowers"]
const MAX_WAVES=8
# Per enemy kind: step of the wave editor and the largest count in one wave.
# Fantasy maps send soldiers, spiders and mechs; Sci-Fi maps archers, knights,
# golems and monks.
const STEP={false:[3,1,1],true:[3,1,1,1]}
const CAP={false:[60,45,6],true:[60,30,8,8]}
const DEFAULT_WAVES={
	false:[[6,3,0],[9,9,0],[12,12,0],[12,15,1],[15,18,2]],
	true:[[6,0,0,0],[9,2,0,0],[12,4,0,1],[15,8,2,2],[24,12,4,4]]}

static func blank(sci):
	return {"id":"","name":"НОВАЯ КАРТА","sci":sci,"portal":4,"base":4,"road":{},"decor":{},
		"waves":DEFAULT_WAVES[sci].duplicate(true),"best":0,"saved":0.0}

static func paintable(cell):
	return cell.x>=FIRST_COL and cell.x<=LAST_COL and cell.y>=TOP_ROW and cell.y<=BOTTOM_ROW

static func portal_cell(map):
	return Vector2(1,map.portal)

static func base_cell(map):
	return Vector2(18,map.base)

static func base_name(map):
	return "РЕАКТОРА" if map.sci else "ДРЕВА"

# Cells that hold a decor piece a tower cannot share.
static func blocks(map):
	var cells=[]
	for cell in map.decor:
		if map.decor[cell] not in OPEN_DECOR:cells.append(cell)
	return cells

# The road as one chain from the portal to the base. Returns the corner points
# for the battle, the cells in walking order, or an error with the cells to show.
static func route(map):
	var start=portal_cell(map)
	var goal=base_cell(map)
	var cells=map.road.duplicate()
	cells[start]=true
	cells[goal]=true
	var result={"ok":false,"error":"","bad":[],"points":[],"walk":[]}
	var forks=[]
	var ends=[]
	for cell in cells:
		var n=0
		for d in DIRS:
			if cells.has(cell+d):n+=1
		if n>2:forks.append(cell)
		elif n<2 and cell!=start and cell!=goal:ends.append(cell)
	if forks:
		result.error="ТРОПА ВЕТВИТСЯ ИЛИ СЛИПАЕТСЯ"
		result.bad=forks
		return result
	if map.road.is_empty():
		result.error="НАРИСУЙ ТРОПУ ОТ ПОРТАЛА"
		result.bad=[start]
		return result
	var walk=[start]
	var previous=null
	var current=start
	while current!=goal and walk.size()<=cells.size():
		var next=null
		for d in DIRS:
			if cells.has(current+d) and current+d!=previous:
				next=current+d
				break
		if next==null:break
		previous=current
		current=next
		walk.append(current)
	if current!=goal:
		result.error="ТРОПА НЕ ВЫХОДИТ ИЗ ПОРТАЛА" if walk.size()==1 else "ТРОПА НЕ ДОХОДИТ ДО "+base_name(map)
		result.bad=ends if ends else [walk.back()]
		return result
	if walk.size()<cells.size():
		result.error="ЛИШНИЕ КЛЕТКИ ТРОПЫ"
		result.bad=cells.keys().filter(func(c):return c not in walk)
		return result
	var points=[walk[0]]
	for i in range(1,walk.size()-1):
		if walk[i]-walk[i-1]!=walk[i+1]-walk[i]:points.append(walk[i])
	points.append(walk.back())
	result.ok=true
	result.points=points
	result.walk=walk
	return result

# The first problem that keeps the map from being played, or "".
static func problem(map):
	var r=route(map)
	if not r.ok:return r.error
	for i in map.waves.size():
		if map.waves[i].reduce(func(a,n):return a+n,0)==0:return "ВОЛНА %d ПУСТАЯ"%(i+1)
	return ""

static func to_data(map):
	var road=[]
	for cell in map.road:road.append([int(cell.x),int(cell.y)])
	var decor=[]
	for cell in map.decor:decor.append([int(cell.x),int(cell.y),map.decor[cell]])
	return {"version":1,"id":map.id,"name":map.name,"sci":map.sci,"portal":map.portal,"base":map.base,
		"road":road,"decor":decor,"waves":map.waves,"best":map.best,"saved":map.saved}

static func from_data(data):
	if typeof(data)!=TYPE_DICTIONARY or not data.has("road") or not data.has("waves"):return null
	var sci=bool(data.get("sci",false))
	var map=blank(sci)
	map.id=str(data.get("id",""))
	map.name=str(data.get("name","КАРТА"))
	map.portal=clampi(int(data.get("portal",4)),TOP_ROW,BOTTOM_ROW)
	map.base=clampi(int(data.get("base",4)),TOP_ROW,BOTTOM_ROW)
	map.best=clampi(int(data.get("best",0)),0,3)
	map.saved=float(data.get("saved",0.0))
	for xy in data.road:
		var cell=Vector2(int(xy[0]),int(xy[1]))
		if paintable(cell):map.road[cell]=true
	for item in data.get("decor",[]):
		var cell=Vector2(int(item[0]),int(item[1]))
		if paintable(cell) and not map.road.has(cell) and str(item[2]) in DECOR[sci]:map.decor[cell]=str(item[2])
	var waves=[]
	for wave in data.waves:
		var counts=[]
		for k in STEP[sci].size():
			counts.append(clampi(int(wave[k]) if k<wave.size() else 0,0,CAP[sci][k]))
		waves.append(counts)
	if waves.is_empty() or waves.size()>MAX_WAVES:return null
	map.waves=waves
	return map

static func path_of(id):
	return folder.path_join(id+".json")

static func save(map,touch=true):
	DirAccess.make_dir_recursive_absolute(folder)
	if map.id=="":
		var stamp=int(Time.get_unix_time_from_system()*1000)
		while FileAccess.file_exists(path_of("map_%d"%stamp)):stamp+=1
		map.id="map_%d"%stamp
	if touch:map.saved=Time.get_unix_time_from_system()
	var file=FileAccess.open(path_of(map.id),FileAccess.WRITE)
	if file==null:
		push_warning("Could not save map "+map.id)
		return false
	file.store_string(JSON.stringify(to_data(map),"\t"))
	return true

static func load_map(id):
	if not FileAccess.file_exists(path_of(id)):return null
	var text=FileAccess.get_file_as_string(path_of(id))
	return from_data(JSON.parse_string(text))

# Every readable map, the most recently saved first.
static func list():
	var maps=[]
	if not DirAccess.dir_exists_absolute(folder):return maps
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".json"):continue
		var map=load_map(file.get_basename())
		if map!=null:maps.append(map)
	maps.sort_custom(func(a,z):return a.saved>z.saved)
	return maps

static func remove(id):
	if FileAccess.file_exists(path_of(id)):DirAccess.remove_absolute(path_of(id))

# Keep the best rating the player reached on this map.
static func record(map,rating):
	var stored=load_map(map.id)
	if stored==null or rating<=stored.best:return
	stored.best=rating
	save(stored,false)
	map.best=rating
