extends "res://forest.gd"
const STEEL=Color("727c9c")
const ARMOR=Color("ccd9df")
const RUST=Color("aa3644")
const ORANGE=Color("ff872b")
var poses=[]
# The same atlas mirrored, for units walking left. A flip of the whole sheet
# also reverses the column order: column c is found at 11-c.
var mirrored=[]
var postures=[]
var guardian=[]
var elder=[]
var grove_icon
var elder_icon
var rocks=[]
func init_poses():
	init_rocks()
	var chunks=preload("res://golem.png").get_image()
	for i in 7:
		guardian.append(chunks.get_region(Rect2i(0,i*56,124,56)))
		elder.append(chunks.get_region(Rect2i(124,i*56,124,56)))
	grove_icon=guardian[0].duplicate()
	grove_icon.resize(93,42,Image.INTERPOLATE_NEAREST)
	elder_icon=elder[0].duplicate()
	elder_icon.resize(93,42,Image.INTERPOLATE_NEAREST)
	var sheet=preload("res://towers.png").get_image()
	for row in 8:
		var strip=[]
		for col in 4:
			strip.append(sheet.get_region(Rect2i(col*60,row*56,60,56)))
		postures.append(strip)
	# Mirror upper bodies only. Foundations stay fixed for every angle.
	for row in [0,1,4,5,6,7]:
		var strip=[]
		for i in 4:
			var im=postures[row][i].duplicate()
			im.flip_x()
			var split=28
			var r=Rect2i(0,split,60,56-split)
			im.blit_rect(postures[row][0],r,r.position)
			strip.append(im)
		postures.append(strip)
	var atlas=preload("res://scouts.png").get_image()
	for variant in 3:
		var im=atlas.duplicate()
		if variant>0:
			for y in im.get_height():
				for x in im.get_width():
					var c=im.get_pixel(x,y)
					if c.a>0 and c.v>0.26:
						im.set_pixel(x,y,c.lerp(WHITE if variant==1 else ICE,0.78))
		poses.append(im)
		var left=im.duplicate()
		left.flip_x()
		mirrored.append(left)

# The storm cloud of a slowed enemy. A group that shares one cloud gets the
# same drawing scaled up (s=1 is the cloud over a single health bar).
func cloud(p,s=1.0):
	for i in [-1,0,1]:
		oval(p+Vector2(i*4,abs(i)*2)*s,roundi(4*s),roundi(3*s),INK)
	for i in [-1,0,1]:
		oval(p+Vector2(i*4,abs(i)*2-1)*s,roundi(3*s),roundi(2*s),ICE if i==0 else Color("86a1d4"))
	var x=int(clock*24)%3-1
	segment(p+Vector2(x,2)*s,p+Vector2(-2,5)*s,GOLD,roundi(2*s))
	segment(p+Vector2(1,5)*s,p+Vector2(-1,8)*s,GOLD,roundi(2*s))

# Distance on the path determines the exact stride in both views.
# Kinds: soldier, spider, mech and the exo-soldier (row 3 of scouts.png).
func march_frame(k,distance):
	return [0,1,2,1][int(distance/[4.6,4.4,4.9,5.0][k])%4]

# The sprites face right. A unit walking left, or falling while it walked
# left, is drawn from the mirrored atlas; the front and back views stay.
func faces_left(dir,dead=false):
	return dir.x< -0.3 and (dead or absf(dir.y)<=0.65)

func march_anchor(u,emergence):
	var behind=-1 if faces_left(u.get("draw_dir",u.dir)) else 1
	return u.get("draw_at",u.p)-Vector2(7*behind,-7 if u.k==1 else 4)*(1.0-emergence)

func enemy(u,age=-1.0):
	var dead=age>=0
	var since=b.elapsed-u.get("born",-1.0)
	var emergence=1.0 if dead else smoothstep(0,0.18,since)
	var p=march_anchor(u,emergence)
	var k=u.k
	var dir=u.get("draw_dir",u.dir)
	var flash=(age<0.1 if dead else u.flash>0)
	var column=march_frame(k,u.s)
	if dir.y>0.65:
		column+=6
	elif dir.y< -0.65:
		column+=9
	if dead:
		column=3+mini(2,int(age/[0.14,0.095,0.29,0.18][k]))
	if age>1.35:
		for i in 6:
			if age<2.5+0.29*i:
				bar(p+Vector2(sin(i*7)*10,cos(i*5)*3),3+i%3,2,STEEL if i%2 else INK)
		return
	oval(p+Vector2(0,1),[8,10,13,9][k],2,Color("986449"))
	if not dead:
		var dust=int(u.s)%7
		bar(p-dir*(4+dust)+Vector2(0,-dust*0.55),4-int(dust/2),2,Color("ffdc9b"))
		if u.slow.max()>0:
			bar(p,15,2,ICE)
	var left=faces_left(dir,dead)
	var sprite=(mirrored if left else poses)[1+u.hit if flash else 0]
	var anchor=Vector2i(p.round())*2-Vector2i(36,66)
	var region=Rect2i((11-column if left else column)*72,k*72,72,72)
	if emergence<1.0:
		var img=sprite.get_region(region)
		var w=roundi(18+18*emergence)*2
		img.resize(w,w,Image.INTERPOLATE_NEAREST)
		stamp(img,p-Vector2(0,15*w/72.0))
	else:
		frame.blit_rect_mask(sprite,sprite,region,anchor)
	if k==2 and not dead and since>=0.1 and since<0.5:
		var progress=(since-0.1)/0.4
		for i in 8:
			var spot=p+Vector2((-1 if i%2 else 1)*(6+progress*(11+i)),2-sin(progress*PI)*(3+i%4))
			dot(spot,SAND if i%3 else SUNLIT,ceili(3*(1-progress)))
	if k==2 and age>0.68:
		for i in 5:
			var a=p+Vector2(8*sin(i*4+age*2),-13-20*fposmod(age+i*0.31,0.6))
			oval(a,3,3,STEEL if i%2 else DIM)
	if dead:
		# The exo's power pack bursts in cyan sparks as its frame shuts down.
		var dt=age-[0.05,0.07,0.55,0.12][k]
		if dt>=0 and dt<0.5:
			for i in [7,7,14,10][k]:
				var t=dt*2
				var splinter=p+Vector2(sin(i*17)*t*22,-7-50*t*(1-t)+cos(i)*t*8+6*t)
				dot(splinter,([ICE,STEEL,GOLD] if k==3 else [GOLD,STEEL,ORANGE])[i%3],2+i%2)
			if k>0 and dt<0.16:
				oval(p-Vector2(0,7),int(dt*48)+2,int(dt*32)+2,ICE if k==3 else GOLD)

# Drawn body size. Units of the forest map have no size of their own.
# (A default in get() is evaluated even when the key exists.)
func sprite_w(u):
	return u.sprite_w if u.has("sprite_w") else [9,10,14,11][u.k]

func sprite_h(u):
	return u.sprite_h if u.has("sprite_h") else [20,13,27,22][u.k]

# Marks on the ground under every unit, such as a support aura.
func ground_marks():
	pass

# Paint in order of foot height, including units overtaking around bends.
var actor_rects=[]
var health_rects=[]
var crowded=[]
func draw_march():
	actor_rects.clear()
	health_rects.clear()
	crowded.clear()
	var sorted=b.units.duplicate()
	sorted.sort_custom(func(a,z):
		var pa=a.get("draw_at",a.p)
		var pz=z.get("draw_at",z.p)
		return pa.y<pz.y if pa.y!=pz.y else a.born<z.born)
	ground_marks()
	for u in sorted:
		enemy(u)
		var emergence=smoothstep(0,0.18,b.elapsed-u.get("born",-1.0))
		var p=Vector2i(march_anchor(u,emergence).round())
		var scale_factor=0.5+emergence*0.5
		var w=ceili(sprite_w(u)*scale_factor)
		var h=ceili(sprite_h(u)*scale_factor)
		actor_rects.append(Rect2i(p.x-w,p.y-h,w*2,h+3))
	canopy()
	for u in sorted:
		if b.elapsed-u.get("born",-1.0)>0.14:
			health_meter(u)
	crowd_clouds()

# Slowed enemies without room for their own cloud share one: neighbours
# closer than 36 px form a group, and a bigger cloud hangs over its top.
func crowd_clouds():
	var groups=[]
	for u in crowded:
		var p=u.get("draw_at",u.p)
		var joined=[]
		for g in groups:
			if g.any(func(o):return o.get("draw_at",o.p).distance_to(p)<36):joined.append(g)
		var group=[u]
		for g in joined:
			group.append_array(g)
			groups.erase(g)
		groups.append(group)
	for g in groups:
		var x=0.0
		var top=INF
		for u in g:
			var p=u.get("draw_at",u.p)
			x+=p.x
			top=minf(top,p.y-sprite_h(u))
		var at=Vector2(roundi(x/g.size()),roundi(maxf(top-(12 if g.size()==1 else 18),30)))
		cloud(at,1.0 if g.size()==1 else (1.5 if g.size()<4 else 2.0))

func free_meter(r):
	if r.position.y<25 or r.end.y>279: return false
	for other in actor_rects:
		if r.intersects(other): return false
	for other in health_rects:
		if r.intersects(other): return false
	return true

func health_meter(u):
	var p=Vector2i(u.get("draw_at",u.p).round())
	# Kind 3 is the exo on Fantasy maps and the monk on Sci-Fi maps.
	var w=19 if u.k==2 else (15 if u.k==3 and not city else 13)
	var h=sprite_h(u)+2
	var dir=u.get("draw_dir",u.dir)
	var side=(1 if dir.y>0 else -1)*(-1 if u.k==1 else 1)
	var above=Vector2i(0,-h-4)
	var below=Vector2i(0,4)
	var near=Vector2i(18*side,-h/2)
	var vertical=absf(dir.y)>0.65
	var positions=[near,above,below] if vertical else ([below,above,near] if u.k==1 else [above,below,near])
	positions.append(Vector2i(-near.x,near.y))
	if u.cloud>0:crowded.append(u)
	for shift in positions:
		var r=Rect2i(p+shift-Vector2i(w/2,0),Vector2i(w,3))
		if not free_meter(r):continue
		health_rects.append(r)
		var a=r.position
		box(a.x,a.y,w,3,INK)
		box(a.x+1,a.y+1,ceili((w-2)*float(u.hp)/(u.max_hp if u.has("max_hp") else Battle.HP[u.k])),1,RED)
		if u.cloud>0:
			var mark=Rect2i(a.x+w/2-8,a.y-14,17,13)
			if free_meter(mark):
				health_rects.append(mark)
				crowded.erase(u)
				cloud(Vector2(mark.position+Vector2i(8,4)))
			else:
				box(a.x+1,a.y+2,w-2,1,ICE)
		break

# The lower four pixels are reserved even when the tower is idle.
func draw_structure(t,focus):
	var p=t.p
	var size=t.span*32
	if focus:
		trim(p.x-size.x/2,p.y-size.y/2,size.x,size.y,GOLD)
	if t.k==Battle.GOLEM:
		var stage=0
		if b.phase=="fight" and t.has("last_shot"):
			var age=b.elapsed-t.last_shot+0.000001
			if age<0.12: stage=1
			elif age<0.20: stage=2
			elif age<Battle.LIFT: stage=3
			elif age<Battle.RELEASE: stage=4
			elif age<Battle.RELEASE+0.09: stage=3
			elif age<Battle.RELEASE+0.17: stage=5
			elif age<Battle.RELEASE+0.36: stage=6
		stamp(guardian[stage] if t.lv==0 else elder[stage],p+Vector2(0,-1))
		return
	var row=2+t.lv if t.k else t.lv
	var stage=0
	var dir=t.get("facing",Vector2.RIGHT)
	if b.phase=="fight" and t in b.towers:
		var since=b.elapsed-t.get("last_shot",-99.0)
		if since<0.105:
			stage=2
		elif since<0.22:
			stage=3
		elif t.cd<0.26:
			var u=b.target(t)
			if u==null:
				# Anticipate entry into range without advancing the simulation.
				var farthest=-1.0
				for candidate in b.units:
					var s=candidate.s+Battle.SPEED[candidate.k]*0.21
					if s>farthest and p.distance_to(b.route_of(candidate).sample_baked(s))<=Battle.RANGES[t.k][t.lv]:
						u=candidate
						farthest=s
			if u!=null:
				stage=1
				dir=(u.p-p).normalized()
	if t.k==0:
		var heading=posmod(roundi(dir.angle()/(PI/4)),8)
		row=[0,0,6,8,8,8,4,0][heading]+t.lv
	var center=p+Vector2(0,size.y/2-17)
	stamp(postures[row][stage],center)
func charge(t):
	var p=t.p
	var half=t.span*16
	var c=MINT if t.k==Battle.GOLEM else [GOLD,ICE,ORANGE,MINT][t.k+t.lv*2]
	var progress=clampf(1-t.cd/Battle.DELAY[t.k][t.lv],0,1)
	box(p.x-half.x+1,p.y+half.y-3,half.x*2-2,2,INK)
	box(p.x-half.x+1,p.y+half.y-3,roundi((half.x*4-4)*progress)/2.0,2,c)

func effect(f):
	if f.k==5: return
	if f.k==8:
		draw_blast_shards(f)
	elif f.k==7:
		stone_dust(f.a,1.0-f.ttl/0.25)
	elif f.k==3:
		enemy(f.u,4-f.ttl)
	elif f.k==0:
		var pos=f.a.lerp(f.b,clampf((0.16-f.ttl)/0.07,0,1))
		var end=pos+pos.direction_to(f.a)*11
		if f.ttl>0.09:
			segment(f.a,end,GOLD)
		segment(pos,end,INK,3)
		segment(pos,end,GOLD)
		dot(pos,WHITE,3)
		if f.ttl>0.11:
			return
		for i in 5:
			dot(f.b+Vector2.from_angle(TAU*i/5)*(0.16-f.ttl)*60,GOLD,2)
	elif f.k==1:
		glow(f.b,0)
		var jitter=f.get("jitter",0.0)
		var a=f.a
		for i in range(1,8):
			var z=f.a.lerp(f.b,i/7.0)
			if i<7:
				z+=Vector2(sin(clock*50+i*5+jitter),cos(i*9+jitter))*4
			segment(a,z,Color("1b96eb"),3)
			segment(a,z,WHITE)
			a=z
	else:
		var p=f.a-Vector2(0,12)
		var c=[GOLD,ICE,RED][f.k-4]
		glow(p,[1,0,2][f.k-4])
		for i in 12:
			var pt=p+Vector2.from_angle(i*TAU/12)*(0.6-f.ttl)*42
			dot(pt,c,1+int(f.ttl*4))

# The three groups of falling rocks reach the ground on the three damage ticks.
const SHALE=Color("764133")
const EARTH=Color("b8733d")
const SAND=Color("e7ab63")
const SUNLIT=Color("ffdc9b")

func init_rocks():
	var shapes=[
		["..##.",".#ws#","#sea#","#ea#.",".##.."],
		["..###..",".#wws#.","#sssee#","#seeaa#",".#eaab#","..#bb#.","...##.."],
		["...###...","..#wss#..",".#wwss#..","#ssseea#.","#eeeaaab#","#seeeabb#",".#eeabb#.","..#bbb#..","...###..."]]
	var palette={"#":INK,"b":Color("49293b"),"a":SHALE,"e":EARTH,"s":SAND,"w":SUNLIT}
	for rows in shapes:
		var size=rows.size()
		var gem=Image.create(size,size,false,Image.FORMAT_RGBA8)
		for y in size:
			for x in size:
				if rows[y][x]!=".":
					gem.set_pixel(x,y,palette[rows[y][x]])
		gem.resize(size*2,size*2,Image.INTERPOLATE_NEAREST)
		rocks.append(gem)
		var turned=gem.duplicate()
		turned.flip_x()
		rocks.append(turned)

func stone(p,r,i):
	stamp(rocks[2*(r-2)+i%2],p.round())

func stone_dust(point,progress):
	for i in 12:
		var edge=Vector2.from_angle(TAU*i/12.0)
		var p=point+edge*Vector2(34,13)*(0.5+progress*0.55)
		p.y-=22*progress*(1.0-progress)
		bar(p,1+int((1.0-progress)*6),1+int((1.0-progress)*4),[SAND,SUNLIT,EARTH][i%3])

const LAND_OFFSETS=[-27,0,27,-10,36,-36,18,-19,8]
const LAND_SIDES=[5,-4,3,-8,-5,-2,8,0,5]
const ROCK_SIZES=[4,3,3,4,2,3,3,4,2]

func landing(s,i,route=0):
	var line=b.paths[route]
	var distance=clampf(s+LAND_OFFSETS[i],0,line.get_baked_length())
	var center=line.sample_baked(distance)
	var tangent=line.sample_baked(distance+1)-line.sample_baked(maxf(0,distance-1))
	return (center+tangent.normalized().orthogonal()*LAND_SIDES[i]).round()

const COBALT=Color("1744d7")
const BLUE=Color("008dff")
const SKY=Color("44ddff")

func resting_stone(s,i,charge_level,route=0):
	var p=landing(s,i,route)
	var r=ROCK_SIZES[i]
	bar(p+Vector2(0,2),r*2+3,2,SHALE)
	stone(p,r,i)
	bar(p+Vector2(0,-1),r,1,SKY if charge_level<0.75 else WHITE)
	dot(p+Vector2(1,0),ICE)
	if charge_level>0.45:
		bar(p+Vector2(0,2),r+1,1,BLUE)
	if charge_level>0.78:
		bar(p,1,r+1,ICE)
		dot(p-Vector2(0,r+2+int((charge_level-0.78)*30)),WHITE,2)

func draw_rubble(zone):
	var progress=zone.age/Battle.SHARD_TIME
	if progress>0.62:
		glow(zone.point,0)
	for i in 9:
		resting_stone(zone.s,i,progress,zone.get("r",0))

func draw_blast_shards(f):
	var t=clampf(1.0-f.ttl/Battle.FLASH_TIME,0,1)
	for i in 9:
		var p=landing(f.s,i,f.get("r",0))
		var r=ROCK_SIZES[i]
		var d=t-0.026*(i%3)
		if d<0:
			resting_stone(f.s,i,0.9,f.get("r",0))
			continue
		if d<0.42:
			var w=roundi(r*(1.15-d*1.65))
			oval(p,w+1,w,Color("1069df"))
			oval(p,w,w-1,Color("35c8ff"))
			bar(p,2*w,1,Color("b6f5ff"))
			bar(p,1,2*w+1,Color("b6f5ff"))
		for j in 3:
			var a=Vector2(j-1,-1).normalized()
			var stop=0.67+0.08*((j+i)%4)
			var u=d/stop
			if u>=1:continue
			var move=a*(r+3+(i*2+j)%4)
			var q=p+move*(1.65*u-0.65*u*u)+Vector2(0,4*u*u)
			var c=Color("35c8ff") if u<0.70 else Color("1069df")
			if u<0.62: segment(q-a*2,q,Color("1069df"),2)
			dot(q,c,2 if u<0.72 else 1)
			if u<0.38:dot(q,Color("b6f5ff"))

func draw_landing(v):
	if v.aim!=null: return
	var falling=v.time>=Battle.RELEASE+0.6*Battle.FALL
	for i in 28:
		var q=Vector2.from_angle(TAU*i/28.0)*Battle.BLAST
		var point=(v.point+q).round()
		dot(point,SHALE,4 if falling else 3)
		dot(point,SUNLIT if i%2 else GOLD,2)
	if v.hits==0:
		for d in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
			segment(v.point+d*3,v.point+d*6,SHALE,3)
			segment(v.point+d*3,v.point+d*6,GOLD,1)
	elif v.lv==1:
		for i in v.hits*3:
			resting_stone(v.s,i,0.0,v.get("r",0))

func draw_volley(v):
	var age=v.time+0.000001
	if age<Battle.LIFT+0.06:
		var crack=v.origin+Vector2(0,8)
		for sign_x in [-1,1]:
			var a=crack
			for j in 4:
				var z=crack+Vector2(sign_x*5*(j+1),2 if j%2==0 else -2)
				segment(a,z,SHALE,3)
				segment(a,z,MINT)
				a=z
			for j in 4:
				var p=a+Vector2(sign_x*(j*3-4),-82*age+2*(j%2))
				dot(p,[SAND,SHALE,EARTH,GOLD][j],2)
	for i in 9:
		var batch=i/3
		var delay=Battle.RAIN_INTERVAL*batch
		var start=Battle.RELEASE+delay*0.5
		var end=Battle.IMPACT+delay
		var base=v.origin+Vector2((-1 if i%2==0 else 1)*(17+i%4*3),8)
		var from=v.origin+Vector2([-28,0,28,-19,37,-37,19,-9,9][i],[-19,-32,-19,-27,-16,-16,-27,-22,-22][i])
		var dx=LAND_OFFSETS[i]
		var land=landing(v.s,i,v.get("r",0))
		if age<start:
			var offset=0.025*(i%3)
			var lift=clampf((age-offset)/(Battle.LIFT-offset),0,1)
			var p=base.lerp(from,lift).round()
			bar(p+Vector2(0,ROCK_SIZES[i]+1),1,3,MINT)
			stone(p,2 if lift<0.55 else ROCK_SIZES[i],i)
		elif age<end:
			var dt=(age-start)/(end-start)
			var height=minf(36+5*(i%4),minf(from.y-30,land.y-30))
			var p=from.lerp(land,dt)
			p.x+=(dx*0.38+(-7 if i%2==0 else 7))*4*dt*(1-dt)
			p.y-=4*height*dt*(1-dt)
			if dt>0.60:
				var tip=p+Vector2(0,-9)
				segment(tip,p,SUNLIT,1)
				segment(tip+Vector2(2,4),p+Vector2(2,0),GOLD,1)
			stone(p,ROCK_SIZES[i],i)
		else:
			var f=(age-end)/0.2
			if f<0.4:
				bar(land,11,2,SUNLIT)
				bar(land,2,10,WHITE)
			for j in [-1,1]:
				dot(land+Vector2(j*(4+9*f),-32*f*(1-f)),EARTH,2)

# A reward is a visual receipt of an existing kill, never a second gold grant.
var loot_rects=[]
# Reserve space once for the entire rise of each coin, including simultaneous kills.
func loot_space(origin):
	var best_score=INF
	var best=Rect2i()
	var base=Vector2i(origin.round())-Vector2i(17,42)
	for dy in [0,-24,24,48,72,-48,96,-72,120,-96,144,-120,168,-144,192,-168,216,-192]:
		for dx in [0,-18,18,-36,36,-54,54,-72,72,-90,90]:
			var score=dx*dx+dy*dy
			if score>=best_score: continue
			var r=Rect2i(clampi(base.x+dx,2,604),clampi(base.y+dy,26,255),34,23)
			var padded=r.grow(1)
			if loot_rects.any(func(other):return other.intersects(padded)):continue
			var obscures=false
			for other in actor_rects:
				if padded.intersects(other):
					obscures=true
					break
			if not obscures:
				for other in health_rects:
					if padded.intersects(other):
						obscures=true
						break
			if obscures:score+=36000
			for tile in b.road:
				var p=Vector2i(Battle.center(tile))
				if r.intersects(Rect2i(p-Vector2i(31,39),Vector2i(62,58))):
					score+=20000
					break
			for t in b.towers:
				if r.intersects(Rect2i(Vector2i(t.p-t.span*16),Vector2i(t.span*32))):
					score+=16000
					break
			if score<best_score:
				best=r
				best_score=score
	return best

func draw_loot():
	loot_rects.clear()
	for f in b.effects:
		if f.k!=2:continue
		if not f.has("slot"):
			f.slot=loot_space(f.a)
		loot_rects.append(f.slot)
		var x=f.slot.position.x
		var y=f.slot.position.y+roundi(10*f.ttl/1.1)
		box(x+1,y,32,13,INK)
		box(x,y+1,34,11,INK)
		var coin=Vector2(x+6,y+6)
		if city:energon(coin)
		else:
			oval(coin,4,4,Color("bd641c"))
			oval(coin,3,3,GOLD)
			bar(coin,2,5,Color("ed952c"))
			dot(coin-Vector2(1,2),WHITE,2)
		text(x+13,y+3,"+%d"%f.value,currency_color())
