extends RefCounted
# Simulation in viewport units, independent of rendering and wall time.
const Placement=preload("res://placement_audio.gd")
const STEP = 1.0/60
# A new tower cannot fire while its construction animation plays.
# Every tower of both factions uses this lock. The drawing uses the same time.
const BUILD_LOCK = 0.76
const GOLEM = 2
const PRICES = [90,110,100]
const UPGRADE = [150,150,180]
const NAMES = [["Лучница","Баллиста"],["Статуя мага","Статуя грозы"],["Голем","Голем 2"]]
const TARGETS = ["Первый","Последний","Сильный","Ближний"]
# Enemy kinds: soldier, spider, mech and the exo-soldier, a soldier in a
# powered frame. The exo keeps the soldier's armour against stones, and its
# servos fight a slow: it loses only half of the speed a slow would take.
const HP = [50,48,1050,120]
const SPEED = [38,60,26,46]
const BOUNTY = [15,10,80,30]
const RANGES = [[94,104],[80,90],[115,115]]
const POWER = [[25,64],[9,12],[7,7]]
const DELAY = [[1.25,0.87],[2.6,2.0],[3.2,3.2]]
const LIFT = 0.25
const HOLD = 0.20
const FALL = 0.40
const RELEASE = LIFT + HOLD
const IMPACT = RELEASE + FALL
const SHARD_TIME = 1.0
const SHARD_DAMAGE = 10
const STONE_VS_INFANTRY = 3
const SQUAD_SIZE = 3
const SQUAD_PERIOD = 3.0
const SOLDIER_PERIOD = 0.2
const FLASH_TIME = 0.34
const RAIN_INTERVAL = 0.10
const RAIN_HITS = 3
const BLAST = 43
const MECH_ARRIVAL = 12.0
const SUPPORT = 150
const BASE_DAMAGE = [1,1,2,2]
const EXO = 3
const EXO_GRIP = 0.5
# Arrival, footfall and death cues per kind. The exo falls with a soldier's
# cry under the sound of its frame powering down.
const ARRIVAL = [14,28,27,Placement.EXO_ARRIVE]
const FOOTFALL = [10,11,12,Placement.EXO_STEP]
const STRIDE = [14,20,13,16]
const RESALE = 0.9
const WAVES = [[6,0,0],[9,12,0],[12,16,1]]
# Suggested placement anchors in map coordinates, one step per construction.
const LESSON_CELLS=[
	[Vector2(10,2)],
	[Vector2(5,4)],
	[Vector2(10,4)],
	[Vector2(13,4),Vector2(14,3),Vector2(14,4)]
]
var road={}
# Every route from the portal to the base. Built-in maps have one; a map from the
# editor may split and join, and its enemies take the routes in turn.
var paths=[]
var lengths=[]
var path = Curve2D.new()
var turns={}
var towers = []
var units = []
var effects = []
var volleys = []
var rubble = []
var cells = {}
var pending = []
var tutorial = true
var wave = 0
# The initial 210 buys a pair. Wave one pays a fixed reinforcement grant.
const START_GOLD = 210
var gold = START_GOLD
var lives = 10
var phase = "prep"
var remaining = 10.0
var spawn_time = 0.0
var kills = 0
var elapsed = 0.0
signal sound(kind,x,offset)
signal wave_started
var spans=[Vector2i.ONE,Vector2i.ONE,Vector2i(2,1)]
var coverage_cache = {}

# Presentation time also runs in preparation. Combat clocks are independent.
var visual_time=0.0
var marks=[]
var last_chime=-10.0
var ledger=[]
var gold_spent=0
var breaches=0
var total_damage=0

func rating():
	if phase!="won" or lives<=0:return 0
	return 3 if lives==10 else (2 if lives>=5 else 1)

# An attack carries the original ledger row, even through a sale or upgrade.
func record_purchase(t,price):
	if t.lv==0:
		t.entry={"id":ledger.size()+1,"kind":t.k,"level":0,"damage":0,"kills":0,
			"spent":0,"sold":false,"cell":t.occupied[0]}
		ledger.append(t.entry)
	t.entry.level=t.lv
	t.entry.spent+=price
	gold_spent+=price
	t.placed_at=visual_time

func record_hit(row,hp,amount):
	if row==null:return
	var actual=clampi(amount,0,hp)
	row.damage+=actual
	total_damage+=actual
	if hp>0 and amount>=hp:row.kills+=1

func blocked(u,armor):
	u.block_until=visual_time+0.83
	u.armor_block=armor
	if visual_time-last_chime>=0.55:
		last_chime=visual_time
		sound.emit(Placement.resist(),u.p.x,0.0)

func imprint(p,kind):
	# Zero is a bullet, one a discharge and two a rock impact.
	var pos=p.round()
	for i in range(marks.size()-1,maxi(-1,marks.size()-10),-1):
		var old=marks[i]
		if old.kind==kind and old.p.distance_squared_to(pos)<[6,36,64][kind]:
			marks.remove_at(i)
			break
	marks.append({"p":pos,"kind":kind,"born":visual_time,"seed":int(visual_time*117+p.x*7+p.y*3)})
	if marks.size()>72:marks.pop_front()

func advance_visual(dt):
	visual_time+=dt
	while marks and visual_time-marks.front().born>=8.0:marks.pop_front()

const CLEARING=[Vector2(1,4),Vector2(4,4),Vector2(4,1),Vector2(8,1),Vector2(8,6),Vector2(12,6),Vector2(12,2),Vector2(16,2),Vector2(16,4),Vector2(18,4)]
const ROCKS=[Vector2(2,1),Vector2(2,2),Vector2(17,3),Vector2(17,5),Vector2(17,1),Vector2(10,1),Vector2(6,6),Vector2(14,6),Vector2(2,6)]
var campaign=false
var reinforcement=SUPPORT
var loot=BOUNTY

func wave_plan():
	return WAVES

func health_for(_index):
	return HP

func _init(lesson=true,route=CLEARING,blocked_cells=ROCKS,more_routes=[],columns=Vector2i(2,17),rows=Vector2i(1,6)):
	tutorial = lesson
	# Integer routes drive pathfinding, terrain and placement.
	for points in [route]+more_routes:
		var curve=Curve2D.new()
		var last=points[0]
		for point in points:
			var step=(point-last).sign()
			while last!=point:
				road[last]=true
				last+=step
			curve.add_point(center(point))
		road[last]=true
		paths.append(curve)
		lengths.append(curve.get_baked_length())
	path=paths[0]
	for x in range(columns.x,columns.y+1):
		for y in range(rows.x,rows.y+1):
			var key=Vector2(x,y)
			var p=center(key)
			if key in road or key in blocked_cells:
				continue
			var coverage = []
			for k in spans.size():
				coverage.append(covered(pivot(p,spans[k]),RANGES[k][0]))
			cells[p] = coverage

static func pivot(p,span):
	return p+(Vector2(span)-Vector2.ONE)*16

func covered(p,radius):
	var key=Vector3i(int(p.x),int(p.y),radius)
	if not coverage_cache.has(key):
		var best = 0
		for curve in paths:
			var run = 0
			for s in range(0,int(curve.get_baked_length()),5):
				run = run+5 if p.distance_to(curve.sample_baked(s)) <= radius else 0
				best = maxi(best,run)
		coverage_cache[key]=best
	return coverage_cache[key]

func route_of(u):
	return paths[u.get("r",0)]

# How far along its route a unit is, comparable between routes: the distance
# still to walk, negated. With one route it is the walked distance itself.
func progress(u):
	return u.s if paths.size()==1 else u.s-lengths[u.get("r",0)]

# Squads keep together: the first member of a group picks the next route of
# its kind, the others follow it.
func pick_route(k,member):
	if paths.size()<2:return 0
	if member==0 or not turns.has(k):turns[k]=turns.get(k,-1)+1
	return turns[k]%paths.size()

# Distance between two units along the road, or straight when their routes differ.
func apart(a,z):
	if a.get("r",0)==z.get("r",0):return absf(a.s-z.s)
	return a.p.distance_to(z.p)

static func center(key):
	return key*32+Vector2(16,40)

# p is the upper-left cell centre. The targeting pivot is the footprint centre.
func footprint(p,span):
	var points=[]
	if span.x<1 or span.y<1 or span.x>3 or span.y>3:
		return points
	for y in span.y:
		for x in span.x:
			points.append(p+Vector2(x,y)*32)
	return points

func fits(p,span):
	var points=footprint(p,span)
	for a in points:
		if not cells.has(a) or at(a)!=null:
			return false
	return points.size()>0

func lesson_kind():
	if phase=="prep":
		if wave==0 and towers.size()<2:
			return 0 if towers.is_empty() else GOLEM
		if wave==1 and towers.size() in [2,3]:
			return 1 if towers.size()==2 else 0
	return -1

func allowed(p,k):
	if k<0 or k>=spans.size() or not fits(p,spans[k]):
		return false
	if not tutorial:
		return covered(pivot(p,spans[k]),RANGES[k][0])>=5
	return k==lesson_kind() and (p-center(Vector2.ZERO))/32 in LESSON_CELLS[towers.size()]

func at(p):
	for t in towers:
		if p in t.occupied:
			return t
	return null

func can_buy(k):
	return k>=0 and k<PRICES.size() and phase in ["prep","fight"] and gold>=PRICES[k] and (not tutorial or k==lesson_kind())

func build(p,k):
	if not can_buy(k) or not allowed(p,k):
		return
	var tower=dict_tower(p,k)
	tower.ready_at=visual_time+BUILD_LOCK
	towers.append(tower)
	record_purchase(tower,PRICES[k])
	gold-=PRICES[k]
	sound.emit(Placement.bank(false,k),tower.p.x,0.0)
	if tutorial and phase=="prep" and wave==0:
		start()

func dict_tower(p,k):
	var span=spans[k]
	return {"occupied":footprint(p,span),"span":Vector2(span),"p":pivot(p,span),"k":k,"lv":0,"cd":0.0,"mode":0}

func can_upgrade(t):
	if t not in towers or t.lv!=0 or gold<UPGRADE[t.k]:return false
	if not tutorial:return phase in ["prep","fight"]
	# The lesson funds two 150-gold upgrades. The golem upgrade would lock out the second.
	return wave==2 and phase=="prep" and towers.size()==4 and t.k!=GOLEM

func upgrade(t):
	if can_upgrade(t):
		t.lv=1
		record_purchase(t,UPGRADE[t.k])
		gold-=UPGRADE[t.k]
		sound.emit(3,t.p.x,0.0)

func refund(t):
	var paid=PRICES[t.k]+t.lv*UPGRADE[t.k]
	return paid if phase=="prep" and wave==0 else int(paid*RESALE)

func sell(t):
	if not tutorial and t in towers and phase in ["prep","fight"]:
		if t.has("entry"):t.entry.sold=true
		gold+=refund(t)
		towers.erase(t)

func ready_wave():
	if phase!="prep":
		return false
	if not tutorial:
		return true
	if wave<2:
		return towers.size()==[2,4][wave]
	return towers.size()==4 and towers.filter(func(t):return t.lv==1).size()==2

func start():
	if not ready_wave():
		return
	if wave>0 and not tutorial:
		gold+=ceili(remaining)
	phase="fight"
	rubble.clear()
	spawn_time=STEP
	pending.clear()
	var queue=wave_queue()
	queue.sort()
	# An entry may name its route as a fourth value; otherwise squads take turns.
	for i in queue.size():
		pending.append([queue[i][1],queue[i+1][0]-queue[i][0] if i+1<queue.size() else 0.0,queue[i][2]]+queue[i].slice(3))
	wave_started.emit()

func wave_queue():
	var counts=WAVES[wave]
	var queue=[]
	for first in range(0,counts[0],SQUAD_SIZE):
		var group_start=first/SQUAD_SIZE*SQUAD_PERIOD
		for member in mini(SQUAD_SIZE,counts[0]-first):
			queue.append([group_start+member*SOLDIER_PERIOD,0,member])
	# Stagger the second wave. The last wave keeps the denser launch pattern.
	var stamp=0.85 if wave==1 else 0.0
	var groups=[3,4,8][wave]
	for i in groups:
		stamp+=3.5 if wave==1 else 0.85
		for j in int(counts[1]/groups):
			queue.append([stamp,1,j])
			stamp+=0.28 if j+1<int(counts[1]/groups) else 1.45
	if counts[2]:queue.append([MECH_ARRIVAL,2,0])
	return queue

# The player can point a tower at one enemy. It fires at that enemy while it is
# in range and falls back to its priority mode otherwise. The order ends when
# the enemy dies or leaves the map.
static func can_focus(_k):
	return true

func focus_target(t,reach_now):
	var f=t.get("focus")
	if f==null:return null
	if not units.any(func(u):return is_same(u,f)):
		t.erase("focus")
		return null
	return f if t.p.distance_to(f.p)<=reach_now else null

func target(t):
	var focused=focus_target(t,RANGES[t.k][t.lv])
	if focused!=null:return focused
	var best=null
	var high=-INF
	for u in units:
		var d=t.p.distance_to(u.p)
		if d>RANGES[t.k][t.lv]:
			continue
		var score=[progress(u),-progress(u),u.hp,-d][t.mode]
		if score>high:
			best=u
			high=score
	return best

func fire(t,u):
	var hits=[]
	# Presentation metadata only. Targeting, cooldowns and damage are unchanged.
	t.last_shot=elapsed
	t.facing=(u.p-t.p).normalized()
	var origin=t.p+Vector2(0,-5)+t.facing*8 if t.k==0 else t.p+Vector2(9,-11+t.lv)
	t.cd=DELAY[t.k][t.lv]
	if t.k==GOLEM:
		# Only the lifting phase follows the target. A volley keeps its own
		# level if the player upgrades or sells during the attack.
		volleys.append({"origin":t.p,"entry":t.get("entry"),"aim":u,"point":u.p,"s":u.s,"r":u.get("r",0),
			"lv":t.lv,"time":0.0,"hits":0,"released":false})
		sound.emit(16,t.p.x,0.0)
		return
	sound.emit(t.k+7*t.lv,t.p.x,0.0)
	while u!=null:
		if t.k==1 and hits:
			sound.emit(9,u.p.x,0.038*hits.size())
		hits.append(u)
		var dest=u.get("draw_at",u.p)-Vector2(0,10)
		effects.append({"a":origin,"b":dest,"k":t.k,"ttl":0.16})
		origin=dest
		if t.k==1:
			imprint(u.p,1)
			u.cloud=1.0
			u.slow[t.lv]=1.0
			# The exo's servos fight the slow: a blue shield shows it.
			if u.k==EXO:blocked(u,false)
		damage(u,POWER[t.k][t.lv],t.k,t.get("entry"))
		if t.k==0 or hits.size()>=3+t.lv:
			break
		var radius=54.0
		var prev=u.p
		u=null
		for other in units:
			var distance=prev.distance_to(other.p)
			if other not in hits and distance<=radius:
				u=other
				radius=distance

func damage(u,amount,kind,row=null):
	record_hit(row,u.hp,amount)
	u.flash=0.12
	u.hit=1 if kind==1 else 0
	u.hp-=amount
	if u.hp<=0:
		gold+=loot[u.k]
		kills+=1
		sound.emit(4 if u.k==EXO else 4+u.k,u.p.x,0.06)
		if u.k==EXO:sound.emit(Placement.EXO_DOWN,u.p.x,0.1)
		effects.append({"k":3,"u":u,"ttl":4.0})
		units.erase(u)
		var dest=u.get("draw_at",u.p)-Vector2(0,10)
		effects.append({"a":dest,"b":dest,"k":2,"ttl":1.1,"value":loot[u.k]})

func strike_area(point,amount,kind,stones=false,row=null):
	for u in units.duplicate():
		if u.p.distance_squared_to(point)<=BLAST*BLAST:
			# Soldier armour dampens physical stones, never the delayed energy blast.
			var armored=stones and u.k in [0,EXO]
			if armored:blocked(u,true)
			damage(u,STONE_VS_INFANTRY if armored else amount,kind,row)

func tick_rubble(dt):
	for zone in rubble.duplicate():
		zone.age+=dt
		if zone.age+0.000001<SHARD_TIME:
			continue
		rubble.erase(zone)
		effects.append({"k":8,"a":zone.point,"s":zone.s,"r":zone.get("r",0),"ttl":FLASH_TIME})
		sound.emit(19,zone.point.x,0.0)
		if phase=="fight":
			strike_area(zone.point,SHARD_DAMAGE,GOLEM,false,zone.get("entry"))

func tick_volleys(dt):
	for v in volleys.duplicate():
		v.time+=dt
		if v.aim!=null:
			v.point=v.aim.p
			v.s=v.aim.s
			v.r=v.aim.get("r",0)
			if v.time+0.000001>=LIFT:
				# On a kill the original unit dictionary retains its last position.
				v.aim=null
		if not v.released and v.time+0.000001>=RELEASE:
			v.released=true
			sound.emit(18,v.origin.x,0.0)
		while v.hits<RAIN_HITS and v.time+0.000001>=IMPACT+v.hits*RAIN_INTERVAL:
			sound.emit(17,v.point.x,0.0)
			if v.hits==0:imprint(v.point,2)
			strike_area(v.point,POWER[GOLEM][v.lv],GOLEM,true,v.get("entry"))
			v.hits+=1
		if v.hits==RAIN_HITS:
			volleys.erase(v)
			effects.append({"k":7,"a":v.point,"ttl":0.25})
			if v.lv==1:
				rubble.append({"point":v.point,"s":v.s,"r":v.get("r",0),"age":0.0,"entry":v.get("entry")})

func burst(p,k):
	effects.append({"k":k,"a":p,"ttl":0.6})

# A presentation offset only. The simulation always aims and measures from u.p.
func march_position(u):
	if u.k==2:
		return u.p
	var line=route_of(u)
	var length=line.get_baked_length()
	var fade=clampf(minf(u.s,length-u.s)/24.0,0.0,1.0)
	var slot=u.get("member",0)
	var ahead=(1-slot)*(13.0 if u.k==0 else 2.0)
	var distance=clampf(u.s+fade*ahead,0.0,length)
	# Smooth the lateral shift at right-angle bends and at the portal.
	var tangent=(line.sample_baked(minf(length,distance+16))-line.sample_baked(maxf(0,distance-16)))/32.0
	u.draw_dir=(line.sample_baked(minf(length,distance+3))-line.sample_baked(distance)).normalized()
	# Soldiers keep to one side, spiders to the other, an exo near the middle.
	var lane=[7,3,7][slot%3] if u.k==0 else (-2 if u.k==EXO else -9)
	u.lateral=tangent.orthogonal().normalized()
	return line.sample_baked(distance)+tangent.orthogonal()*lane*fade

# A slowed scout may be overtaken by the next one. Step around it on screen.
func pass_scouts():
	for i in units.size():
		var front=units[i]
		if front.k==2:continue
		for j in range(i+1,units.size()):
			var back=units[j]
			if back.k!=front.k or apart(front,back)>44.0:continue
			var d=front.draw_at.distance_to(back.draw_at)
			if d>=19.0:continue
			var strength=1.0-smoothstep(3.0,19.0,d)
			var lane=front.lateral*(1.0 if front.k==0 else -1.0)
			front.draw_at+=lane*strength*4.0
			back.draw_at-=lane*strength*10.0

# The mech now enters with scouts still behind it. Split the two lanes
# during a pass. Distances, hit tests and targeting keep using the centre line.
func pass_mech():
	for u in units:
		if u.k==2:separate_mech(u)

func separate_mech(mech):
	var closest=0.0
	for u in units:
		if u.k in [0,EXO] and campaign:
			var side_step=1.0-smoothstep(23.0,55.0,apart(mech,u))
			u.draw_at+=u.lateral*side_step*12.0
			continue
		if u.k!=1:continue
		var strength=1.0-smoothstep(12.0,46.0,apart(mech,u))
		u.draw_at-=u.lateral*strength*5.0
		closest=maxf(closest,strength)
	if closest>0.0:
		mech.draw_at+=mech.dir.orthogonal()*closest*7.0

func tick(dt):
	advance_visual(dt)
	for fx in effects.duplicate():
		fx.ttl-=dt
		if fx.ttl<=0:
			effects.erase(fx)
	if phase=="prep":
		if rubble: tick_rubble(dt)
		if not tutorial and wave>0:
			remaining=maxf(0,remaining-dt)
			if remaining<=0:
				start()
		return
	if phase!="fight":
		if rubble: tick_rubble(dt)
		return
	elapsed+=dt
	spawn_time-=dt
	if pending and spawn_time<=0.00000001:
		var item=pending.pop_front()
		spawn_time+=item[1]
		effects.append({"k":5,"a":path.sample_baked(0),"ttl":0.60,"heavy":item[0]==2})
		sound.emit(ARRIVAL[item[0]],48,0.0)
		var hp=health_for(wave)[item[0]]
		var member=item[2] if item.size()>2 else 0
		units.append({"r":item[3] if item.size()>3 else pick_route(item[0],member),"member":member,"born":elapsed,"flash":0.0,"hit":0,"cloud":0.0,"dir":Vector2.RIGHT,"p":path.sample_baked(0),"s":0.0,"k":item[0],"hp":hp,"max_hp":hp,"slow":[0.0,0.0]})
	for u in units.duplicate():
		var factor=0.4 if u.slow[1]>0 else (0.6 if u.slow[0]>0 else 1.0)
		if u.k==EXO:factor=1.0-(1.0-factor)*EXO_GRIP
		for i in 2:
			u.slow[i]=maxf(0,u.slow[i]-dt)
		u.flash=maxf(0,u.flash-dt)
		u.cloud=maxf(0,u.cloud-dt)
		var stride=STRIDE[u.k]
		var last_step=int(u.s/stride)
		u.s+=dt*SPEED[u.k]*factor
		if int(u.s/stride)>last_step:
			sound.emit(FOOTFALL[u.k],u.p.x,0.0)
		var line=route_of(u)
		u.p=line.sample_baked(u.s)
		u.draw_at=march_position(u)
		u.dir=(line.sample_baked(u.s+3)-u.p).normalized()
		if u.s>=line.get_baked_length():
			units.erase(u)
			breaches+=1
			lives=maxi(0,lives-BASE_DAMAGE[u.k])
			burst(u.p,6)
			sound.emit(2,u.p.x,0.0)
			if lives==0:
				phase="lost"
				volleys.clear()
				return
	if units.size()>1:
		pass_scouts()
		if wave_plan()[wave][2]:pass_mech()
	if rubble:
		tick_rubble(dt)
	if volleys:
		tick_volleys(dt)
	for t in towers:
		t.cd-=dt
		if t.cd<=0.00000001 and visual_time>=t.get("ready_at",-INF):
			var u=target(t)
			if u!=null:
				fire(t,u)
	if not units and not pending:
		volleys.clear()
		phase="won" if wave+1==wave_plan().size() else "prep"
		if phase=="prep":
			if wave==0:gold+=reinforcement
			wave+=1
			remaining=10.0
			for t in towers:
				t.cd=0.0
