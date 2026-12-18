extends "res://battle.gd"
# The two campaigns share map geometry, the clock, placement geometry and loot UI.
# Their pacing, combat and economies are independent.
const PRICING=[90,100,130]
const CITY_GOLD=175
const CITY_SUPPORT=135
const CITY_DAMAGE=[1,2,3,1]
const COST=[120,120,120]
const LABELS=[["ТУРЕЛЬ","ЩИТОВАЯ ТУРЕЛЬ"],["ТЕСЛА","ТЕСЛА 2"],["БУНКЕР","ДВОЙНОЙ БУНКЕР"]]
const REACH=[[96,110],[74,90],[112,126]]
const HIT=[5,[4,10],58]
const ARCHER_SALVO=42
const RATE=[[0.15,0.10],[1.35,1.35],[3.75,3.75]]
const BURST=[14,18]
const COOL=[1.9,1.2]
const RADIUS=39
const FLIGHT=IMPACT
const SNARE=1.0
const MARCH=[46,32,19,19]
const HEALTH=[48,135,1080,160]
# Enemy kinds: archer, knight, golem, monk. A monk walks at the golem's pace
# and shields every other unit within AURA of himself: such units take half
# the damage. He does not shield himself, so an aimed tower breaks the aura.
const MONK=3
const AURA=52
const AURA_GUARD=0.5
const PAY=[15,30,80]
const ROSTER=[[6,0,0],[12,3,0],[12,3,1]]
# Both modes use the same combat tables. Only the lesson prescribes cells.
const SITES=[[Vector2(10,4)],[Vector2(14,3)],[Vector2(13,4),Vector2(14,4),Vector2(14,5)]]
const IDLE_DELAY=1.0
const PASSIVE_RATE=0.20
var reach=REACH
var power=HIT
var costs=COST
var rewards=PAY
var roster=ROSTER
var grenades=[]

func wave_plan():
	return roster

func health_for(_index):
	return HEALTH

func _init(lesson=true,route=CLEARING,blocked_cells=ROCKS,more_routes=[],columns=Vector2i(2,17)):
	super(lesson,route,blocked_cells,more_routes,columns)
	spans=[Vector2i.ONE,Vector2i.ONE,Vector2i.ONE]
	gold=CITY_GOLD
	reinforcement=CITY_SUPPORT

func awaiting_tesla():
	return tutorial and phase=="fight" and wave==0 and towers.size()==1 and gold>=PRICING[1]

func awaiting_upgrade():
	if not tutorial or phase!="fight" or wave!=2:return false
	return towers.any(func(t):return can_upgrade(t))

func lesson_kind():
	if not tutorial:return -1
	if awaiting_tesla():return 1
	if phase=="prep":
		if wave==0 and towers.is_empty():return 0
		if wave==1 and towers.size()==2:return 2
	return -1

func allowed(p,k):
	if k<0 or k>=3 or not fits(p,Vector2i.ONE):return false
	if not tutorial:return covered(p,reach[k][0])>=5
	return k==lesson_kind() and (p-center(Vector2.ZERO))/32 in SITES[k]

func can_buy(k):
	return k>=0 and k<3 and phase in ["prep","fight"] and (not tutorial or k==lesson_kind()) and gold>=PRICING[k]

func refund(t):
	var paid=PRICING[t.k]+costs[t.k]*t.lv
	return paid if phase=="prep" and wave==0 else int(paid*RESALE)

func dict_tower(p,k):
	var t=super.dict_tower(p,k)
	t.shots=0.0
	t.cooling=false
	t.facing=Vector2.LEFT
	t.last_shot=-10.0
	return t

func build(p,k):
	if not can_buy(k) or not allowed(p,k):return
	var tower=dict_tower(p,k)
	tower.ready_at=visual_time+BUILD_LOCK
	towers.append(tower)
	gold-=PRICING[k]
	record_purchase(towers.back(),PRICING[k])
	sound.emit(Placement.bank(true,k),p.x,0.0)
	if tutorial and phase=="prep" and wave==0:start()

func can_upgrade(t):
	if t not in towers or t.lv!=0 or gold<costs[t.k]:return false
	if not tutorial:return phase in ["prep","fight"]
	if wave!=2 or towers.size()!=3:return false
	# Upgrade the turret, then one support tower. The last one needs combat income.
	if towers[0].lv==0:return phase=="prep" and t.k==0
	return phase in ["prep","fight"] and t.k!=0

func upgrade(t):
	if not can_upgrade(t):return
	t.lv=1
	gold-=costs[t.k]
	record_purchase(t,costs[t.k])
	sound.emit(3,t.p.x,0.0)

func ready_wave():
	if phase!="prep":return false
	if not tutorial:return true
	if wave<2:return towers.size()==[1,3][wave]
	return towers.size()==3 and towers[0].lv==1 and (towers[1].lv==1 or towers[2].lv==1)

# Arrival time, kind and squad slot for every unit of the current wave.
# Campaign chapters override this with their own pacing.
func wave_schedule():
	var schedule=[]
	for i in roster[wave][0]:
		schedule.append([floori(i/3.0)*4.8+0.46*(i%3),0,i%3])
	for i in roster[wave][1]:
		schedule.append([2.8+4.8*i,1,0])
	if roster[wave][2]:schedule.append([1.8,2,0])
	return schedule

func start():
	if not ready_wave():return
	if not tutorial and wave>0:gold+=ceili(remaining)
	phase="fight"
	spawn_time=STEP
	pending.clear()
	var schedule=wave_schedule()
	schedule.sort()
	for i in schedule.size():
		var delay=schedule[i+1][0]-schedule[i][0] if i+1<schedule.size() else 0.0
		pending.append([schedule[i][1],delay,schedule[i][2]])
	wave_started.emit()

func arrive(k,slot):
	var spawn=path.sample_baked(0)
	effects.append({"k":5,"a":spawn,"ttl":0.60,"heavy":k==2})
	sound.emit([14,28,27,Placement.MONK_BELL][k],48,0.0)
	units.append({"r":pick_route(k,slot),"born":elapsed,"k":k,"p":spawn,"dir":Vector2.RIGHT,"s":0.0,"hp":health_for(wave)[k],"max_hp":health_for(wave)[k],
		"member":slot,"sprite_w":[11,12,23,11][k],"sprite_h":[22,25,39,26][k],"flash":0.0,"hit":0,"cloud":0.0,"slow":[0.0,0.0],"immune":k in [1,2],"guard":false})

func hit(u,amount,weapon,row=null):
	if u.get("guard",false):amount=maxi(1,roundi(amount*(1.0-AURA_GUARD)))
	record_hit(row,u.hp,amount)
	u.hp-=amount
	u.flash=0.085
	u.hit=1 if weapon==1 else 0
	if u.hp>0:return
	gold+=rewards[u.k]
	kills+=1
	sound.emit([31,5,32,5][u.k],u.p.x,0.06)
	units.erase(u)
	effects.append({"k":3,"u":u,"ttl":4.0})
	effects.append({"k":2,"a":u.get("draw_at",u.p)-Vector2(0,10),"ttl":1.1,"value":rewards[u.k]})

# Tesla strikes everyone in its radius, so it has no single target to point.
static func can_focus(k):
	return k!=1

func target(t):
	if can_focus(t.k):
		var focused=focus_target(t,reach[t.k][t.lv])
		if focused!=null:return focused
	var best=null
	var high=-INF
	for u in units:
		var d=t.p.distance_to(u.p)
		if d>reach[t.k][t.lv]:continue
		var score=[progress(u),-progress(u),u.hp,-d][t.mode]
		if score>high:
			best=u
			high=score
	return best

func fire(t,u):
	t.last_shot=elapsed
	t.facing=t.p.direction_to(u.p)
	t.cd=RATE[t.k][t.lv]
	match t.k:
		0:
			var src=t.p+Vector2((5 if t.facing.y< -0.35 else 2)*(1 if t.facing.x>=0 else -1),-1)+t.facing*13
			effects.append({"k":10,"a":src,"b":u.get("draw_at",u.p)-Vector2(0,10),"ttl":0.075})
			sound.emit(0,t.p.x,0.0)
			imprint(u.p,0)
			hit(u,power[0],0,t.get("entry"))
			t.shots=minf(t.shots+1.0,BURST[t.lv])
			if t.shots>=BURST[t.lv]-0.000001:
				t.cooling=true
				t.cd=COOL[t.lv]
		1:
			sound.emit(1 if t.lv==0 else 8,t.p.x,0.0)
			var r=reach[1][t.lv]
			var jitter=0.0
			for other in units.duplicate():
				if other.p.distance_to(t.p)>r:continue
				imprint(other.p,1)
				if t.lv==1 and other.immune:blocked(other,false)
				if t.lv==1 and not other.immune:
					other.slow[1]=SNARE
					other.cloud=SNARE
				effects.append({"k":1,"a":t.p-Vector2(0,11),"b":other.get("draw_at",other.p)-Vector2(0,other.sprite_h*0.5),"ttl":0.16,"jitter":jitter})
				jitter+=2.4
				hit(other,power[1][t.lv],1,t.get("entry"))
		2:
			sound.emit(18,t.p.x,0.0)
			var second=null
			if t.lv==1:
				for other in units:
					if other==u or other.p.distance_to(t.p)>reach[2][t.lv]:continue
					if t.facing.dot(other.p-t.p)<0 and (second==null or progress(other)>progress(second)):
						second=other
			var salvo=[]
			launch(t,u,-1 if t.lv else 0,salvo)
			if t.lv:launch(t,second if second!=null else u,1,salvo)

func launch(t,u,side,salvo):
	# Pin the ground point at the instant of launch, even if the target dies.
	var pt=u.p
	var from=t.p+Vector2(6*side,-3)
	grenades.append({"a":from,"b":pt,"age":0.0,"side":side,"salvo":salvo,"entry":t.get("entry")})

func projectiles(dt):
	for shot in grenades.duplicate():
		shot.age+=dt
		if shot.age+0.000001<FLIGHT:continue
		grenades.erase(shot)
		effects.append({"k":13,"a":shot.b,"ttl":0.36})
		sound.emit(17,shot.b.x,0.0)
		for u in units.duplicate():
			if u.p.distance_to(shot.b)>RADIUS:continue
			# A single volley can only catch a light archer once, even in overlapping blasts.
			if u.k==0:
				if shot.salvo.any(func(other):return is_same(other,u)):continue
				shot.salvo.append(u)
			hit(u,ARCHER_SALVO if u.k==0 else power[2],2,shot.get("entry"))

func move_unit(u,dt):
	var slowed=not u.immune and u.slow[1]>0
	u.slow[1]=maxf(u.slow[1]-dt,0.0) if not u.immune else 0.0
	u.cloud=u.slow[1]
	u.flash=maxf(u.flash-dt,0.0)
	var stride=[13,15,17,15][u.k]
	var old=int(u.s/stride)
	u.s+=MARCH[u.k]*dt*(0.45 if slowed else 1.0)
	var line=route_of(u)
	u.p=line.sample_baked(u.s)
	u.dir=(line.sample_baked(u.s+3)-u.p).normalized()
	if int(u.s/stride)>old:sound.emit(10+u.k,u.p.x,0.0)
	var axis=(line.sample_baked(u.s+12)-line.sample_baked(maxf(0,u.s-12))).orthogonal()/24.0
	u.lateral=axis.normalized()
	u.draw_at=u.p+axis*[5.0,-7.0,0.0,1.0][u.k]
	if u.s>=line.get_baked_length():
		units.erase(u)
		breaches+=1
		lives=maxi(0,lives-CITY_DAMAGE[u.k])
		burst(u.p,6)
		sound.emit(2,u.p.x,0.0)

func pass_siege():
	# Keep the movement simulation on the road centre. Give overtaking units
	# room on each side of the golem, including on ninety-degree bends.
	var boss=null
	for u in units:
		if u.k==2:
			boss=u
			break
	if boss==null:return
	var left=0.0
	var right=0.0
	for u in units:
		if u==boss:continue
		var strength=1.0-smoothstep(15.0,54.0,apart(boss,u))
		if u.k==0:
			left=maxf(left,strength)
			u.draw_at+=u.lateral*strength*7
		else:
			right=maxf(right,strength)
			u.draw_at-=u.lateral*strength*6
	boss.draw_at+=boss.lateral*(right-left)*7

# Recomputed every tick, before any damage of the tick is dealt.
func auras():
	var monks=units.filter(func(u):return u.k==MONK)
	for u in units:
		u.guard=monks.any(func(m):return not is_same(m,u) and m.p.distance_to(u.p)<=AURA)

func count(w,k):
	return roster[w][k] if k<roster[w].size() else 0

static func heat_ratio(t):
	if t.cooling:return clampf(t.cd/COOL[t.lv],0.0,1.0)
	return clampf(t.shots/BURST[t.lv],0.0,1.0)

func tick(dt):
	if awaiting_tesla() or awaiting_upgrade():return
	advance_visual(dt)
	for f in effects.duplicate():
		f.ttl-=dt
		if f.ttl<=0:effects.erase(f)
	if phase=="prep" and not tutorial and wave>0:
		remaining=maxf(0,remaining-dt)
		if remaining<=0:start()
		return
	if phase!="fight":return
	elapsed+=dt
	spawn_time-=dt
	if pending and spawn_time<=0.00000001:
		var item=pending.pop_front()
		spawn_time+=item[1]
		arrive(item[0],item[2])
	for u in units.duplicate():move_unit(u,dt)
	if lives<=0:
		phase="lost"
		grenades.clear()
		return
	if units.size()>1:
		pass_scouts()
		pass_siege()
	auras()
	projectiles(dt)
	for t in towers:
		t.cd-=dt
		if t.cd>0.00000001 or visual_time<t.get("ready_at",-INF):continue
		if t.cooling:
			t.cooling=false
			t.shots=0.0
		var u=target(t)
		if u!=null:
			fire(t,u)
		elif t.k==0 and t.shots>0.0:
			# Partial heat dissipates at the normal cooling rate without locking the gun.
			var idle=clampf(elapsed-t.last_shot-IDLE_DELAY,0.0,dt)
			t.shots=maxf(0.0,t.shots-idle*BURST[t.lv]*PASSIVE_RATE)
	if not pending and not units and not grenades:
		phase="won" if wave==roster.size()-1 else "prep"
		if phase=="prep":
			if wave==0:gold+=reinforcement
			wave+=1
			remaining=10.0
			for t in towers:
				t.cd=0.0
				t.shots=0.0
				t.cooling=false
				t.last_shot=-10.0
