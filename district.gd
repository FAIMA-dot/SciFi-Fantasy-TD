extends "res://actors.gd"

const City=preload("res://city_battle.gd")
const MapStore=preload("res://map_store.gd")
const NAVY=Color("101932")
const DEEP=Color("17294a")
const IRON=Color("36537b")
const SILVER=Color("86aace")
const SNOW=Color("e5f6ff")
const AQUA=Color("49efff")
const ARC=Color("188ce4")
const SUN=Color("ffba52")
const CORAL=Color("ff6961")
const VIOLET=Color("8a87ed")
var district
var lamps=[]
var neon=[]
var circuit=[]
var rng=RandomNumberGenerator.new()
var road_lights=[]

func bevel(x,y,w,h,c,n=2):
	box(x+n,y,w-2*n,h,c)
	for i in n:
		box(x+i,y+n-i,1,h-2*n+2*i,c)
		box(x+w-1-i,y+n-i,1,h-2*n+2*i,c)

func tower_block(x,y,w,height,layer):
	var dark=[Color("7b669a"),Color("4d5087"),Color("263c6d"),Color("131f43")][layer]
	var lit=[Color("ac7fa3"),Color("7c6da0"),Color("3d5c8f"),Color("25406a")][layer]
	var tint=[Color("fac8a7"),Color("8fcef5"),AQUA,Color("f47999")][rng.randi_range(0,3)]
	var broad=int(w*0.65)
	var antenna=rng.randi_range(4,16)
	box(x+3,y-antenna,1,antenna,dark)
	box(x+2,y-3,w/2,3,dark)
	if layer>=2:lamps.append(Vector2(x+3,y-antenna))
	box(x,y,w,height,dark)
	box(x,y,broad,height,lit)
	box(x,y,w,1,lit.lightened(0.22))
	for i in range(3,height-1,4):
		for j in range(2,w-2,4):
			if rng.randf()<0.52:
				box(x+j,y+i,2,1,dark.lerp(tint,rng.randf_range(0.22,0.93)))
	if w>14 and layer>=2:
		box(x+broad+1,y+2,2,height-6,dark.lightened(0.10))
		box(x+broad+1,y+4,1,height/2,tint)
		if layer==3:
			box(x+2,y+3,broad-3,2,tint)
			box(x+2,y+7,broad-3,1,tint.darkened(0.4))

func cable(a,z,sag):
	for wire in [0,4]:
		var prev=a+Vector2(0,wire)
		for j in range(1,19):
			var t=j/18.0
			var p=a.lerp(z,t)+Vector2(0,wire+4*t*(1-t)*sag)
			segment(prev,p,NAVY)
			if wire==0 and j%5==0:neon.append(p)
			prev=p

func pylon(x,y):
	box(x-2,y,5,34,NAVY)
	box(x-1,y+3,2,30,IRON)
	for off in [0,7]:
		box(x-8,y+off,17,2,NAVY)
		for side in [-6,6]:
			box(x+side-1,y+off-3,3,4,NAVY)
			box(x+side-1,y+off-2,3,1,AQUA)
	lamps.append(Vector2(x,y-3))

func deck_tile(x,y):
	var metal=[Color("304968"),Color("344d6c"),Color("2c4464")][rng.randi_range(0,2)]
	box(x,y,32,32,Color("182943"))
	bevel(x+1,y+1,31,30,Color("4c6986"))
	bevel(x+1,y+2,30,29,metal)
	box(x+3,y+29,26,1,Color("263c5d"))
	for a in [3,27]:
		for b0 in [3,27]:
			box(x+a,y+b0,2,2,Color("213550"))
			box(x+a,y+b0,1,1,Color("64809c"))
	if rng.randf()<0.35:
		for j in 3:box(x+5+3*j,y+25,2,2,Color("273d5c"))
	if rng.randf()<0.3:
		box(x+11,y+1,10,1,Color("5080a2"))
		box(x+13,y+1,4,1,Color("64c6d6"))
	for j in 6:
		box(x+rng.randi_range(4,23),y+rng.randi_range(4,24),rng.randi_range(1,4),1,metal.lightened(0.035))

# The road along the route of a built-in map.
func street():
	var path=b.path
	for layer in 5:
		var width=[36,33,31,28,24][layer]
		var color=[NAVY,Color("87a2b6"),Color("334459"),Color("8999b2"),Color("697e99")][layer]
		for i in range(1,path.point_count):
			var a=path.get_point_position(i-1)
			var z=path.get_point_position(i)
			bevel(minf(a.x,z.x)-width/2,minf(a.y,z.y)-width/2,absf(a.x-z.x)+width,absf(a.y-z.y)+width,color,5)
	road_edges(b.road)
	lane_marks(path)

# Kerb lights where the road ends on a side, and grit on the asphalt.
func road_edges(road):
	for p in road:
		var center=Battle.center(p)
		for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if road.has(p+dir):continue
			var edge=center+dir*15
			bar(edge,1 if dir.x else 14,14 if dir.x else 1,NAVY)
			bar(edge,1 if dir.x else 8,8 if dir.x else 1,SUN)
		for j in 8:
			box(center.x+rng.randi_range(-10,8),center.y+rng.randi_range(-10,10),rng.randi_range(1,3),1,Color("7589a2"))

func lane_marks(path):
	for s in range(10,int(path.get_baked_length()-12),14):
		var p=path.sample_baked(s)
		var d=(path.sample_baked(s+3)-p).normalized()
		if s%70==38:
			road_lights.append([p,d])
			for k in [-1,1]:
				segment(p-d*2+d.orthogonal()*k*4,p+d*2,Color("dfe7e5"),2)
		else:
			segment(p-d*2,p+d*2,Color("b7c3ca"),2)
	# Reflective bollards at the outside corners of the overpass.
	for i in range(1,path.point_count-1):
		var turn=path.get_point_position(i)
		var a=(turn-path.get_point_position(i-1)).normalized()
		var z=(turn-path.get_point_position(i+1)).normalized()
		var v=turn+(a+z)*13
		bar(v,6,6,NAVY)
		bar(v,4,4,IRON)
		bar(v,3,2,SUN)
		neon.append(v)

func make_district():
	lamps=[]
	neon=[]
	circuit=[]
	road_lights=[]
	rng.seed=71281
	skyline()
	for site in [[9,53,21],[35,81,17],[55,42,20],[572,62,22],[607,46,24],[20,185,32],[585,184,28],[617,209,25]]:
		tower_block(site[0],site[1],site[2],280-site[1],3)
	for x in range(-5,640,24):
		tower_block(x,rng.randi_range(226,262),22,rng.randi_range(58,78),3)
	var tops=[152,120,120,56,56,56,56,56,56,56,88,56,56,56,56,56,56,88,120,152]
	var base=[184,216,216,248,248,248,216,248,248,248,248,248,248,248,216,248,248,248,216,184]
	decks(tops,base,[])
	# Utility substations occupy the original blocked map cells.
	for xy in [Vector2(9,0),Vector2(13,0),Vector2(17,3),Vector2(17,5),Vector2(2,2),Vector2(10,1),Vector2(14,6),Vector2(6,6)]:
		var v=Battle.center(xy)
		if xy.y==0:continue
		if xy.y==6:v.y+=18
		bevel(v.x-12,v.y-11,24,22,NAVY)
		bevel(v.x-11,v.y-10,22,18,IRON)
		for j in 5:box(v.x-8,v.y-7+j*3,16,2,DEEP)
		box(v.x-7,v.y+9,7,1,AQUA)
		box(v.x+3,v.y+9,4,1,SUN)
		if xy.x==17 or xy==Vector2(2,2):pylon(v.x,v.y-26)
	for pt in [[17,110],[124,259],[285,258],[456,258],[572,226],[623,103]]:
		pylon(pt[0],pt[1])
	for wire in [[17,110,80,78,9],[560,78,623,103,9],[2,239,124,259,13],[124,259,285,258,12],[285,258,456,258,14],[456,258,572,226,13],[572,226,647,209,15]]:
		cable(Vector2(wire[0],wire[1]),Vector2(wire[2],wire[3]),wire[4])
	street()
	district=frame.duplicate()

# Sunset sky and three layers of distant towers, shared by every city map.
func skyline():
	for y in range(24,280):
		box(0,y,640,1,Color("47417a").lerp(Color("ff9e83"),clampf((y-24)/72.0,0,1)))
	for k in 3:
		var x=-1
		while x<640:
			var w=rng.randi_range(10,18)+k*5
			var y=rng.randi_range(34+k*19,71+k*20)
			tower_block(x,y,w,280-y,k)
			x+=w+rng.randi_range(1,5)

# Elevated city decks, one column of tiles per map column. Skipped columns stay open.
func decks(tops,base,skip):
	for i in 20:
		var x=i*32
		var y=tops[i]
		var z=base[i]
		if i in skip:continue
		box(x,y-4,32,z-y+16,NAVY)
		box(x,y-3,32,2,IRON)
		box(x+5,y-3,21,1,AQUA)
		box(x,z+2,30,7,DEEP)
		box(x+3,z+2,25,1,IRON)
		if i%3==0:
			for j in 5:box(x+4+j*5,z+4,3,2,SUN)
		else:
			box(x+4,z+5,24,1,ARC)
			circuit.append(Vector2(x+4,z+5))
		for row in range(y,z,32):deck_tile(x,row)
		if i>0 and i-1 not in skip:
			var r=minf(tops[i-1],y)
			box(x-1,r,2,absf(tops[i-1]-y),NAVY)

# ---------- Sci-Fi chapter 1: Neon Viaduct ----------
var city_maps={}
var viaduct_thumb
var signals=[]
const TRAIN_PERIOD=15.0

# The cutting spans two columns. Each holds one track; trains pass under the viaduct.
func cutting_x():
	return Viaduct.CUTTING[0]*32

func bridge_band():
	var y=Battle.center(Vector2(0,Viaduct.BRIDGE_ROW)).y
	return Vector2(y-20,y+20)

func make_viaduct():
	lamps=[]
	neon=[]
	circuit=[]
	road_lights=[]
	signals=[]
	rng.seed=90417
	skyline()
	for site in [[9,53,21],[35,81,17],[572,62,22],[607,46,24],[585,184,28],[617,209,25]]:
		tower_block(site[0],site[1],site[2],280-site[1],3)
	for x in range(-5,640,24):
		tower_block(x,rng.randi_range(226,262),22,rng.randi_range(58,78),3)
	var tops=[152,120,56,56,56,56,56,56,56,56,56,56,56,0,0,56,56,56,120,152]
	var base=[184,216,248,248,248,248,248,248,248,248,248,248,248,0,0,248,248,248,216,184]
	decks(tops,base,Viaduct.CUTTING)
	cutting()
	for key in Viaduct.CRATES:container(Battle.center(key))
	for pt in [[17,110],[124,259],[285,258],[572,226],[623,103]]:pylon(pt[0],pt[1])
	for wire in [[17,110,80,78,9],[2,239,124,259,13],[124,259,285,258,12],[572,226,647,209,15]]:
		cable(Vector2(wire[0],wire[1]),Vector2(wire[2],wire[3]),wire[4])
	street()
	viaduct_span()
	district=frame.duplicate()

func cutting():
	var x0=cutting_x()
	box(x0-2,24,68,256,NAVY)
	box(x0,24,64,256,Color("0b1226"))
	for j in 220:
		box(x0+rng.randi_range(2,60),rng.randi_range(26,277),rng.randi_range(1,3),1,[Color("1a2440"),Color("232f52"),Color("141c33")][rng.randi_range(0,2)])
	for lane in [x0+16,x0+48]:
		for y in range(26,280,6):box(lane-9,y,18,2,Color("3a2e2c"))
		for side in [-6,5]:
			box(lane+side,24,2,256,Color("5d7290"))
			box(lane+side,24,1,256,Color("a9bfd6"))
	# Concrete lips with hazard marks. Signals blink along both edges.
	for x in [x0-2,x0+62]:
		box(x,24,4,256,IRON)
		for y in range(28,278,10):box(x,y,4,4,SUN if (y/10)%2 else NAVY)
	for y in [44,196,252]:
		for x in [x0+2,x0+58]:
			box(x,y-6,4,10,NAVY)
			box(x+1,y-5,2,2,CORAL)
			signals.append(Vector2(x+2,y-4))

func container(p):
	var tint=[CORAL,ARC,SUN,VIOLET][rng.randi_range(0,3)]
	box(p.x-14,p.y-9,29,21,NAVY)
	box(p.x-13,p.y-10,26,19,tint.darkened(0.25))
	box(p.x-13,p.y-10,26,2,tint.lightened(0.35))
	for i in range(-10,12,4):box(p.x+i,p.y-7,1,15,tint.darkened(0.5))
	box(p.x-13,p.y+7,26,2,tint.darkened(0.55))

func viaduct_span():
	var x0=cutting_x()
	var band=bridge_band()
	var mid=(band.x+band.y)/2
	# Deck shadow on the cutting floor, girders and a neon railing on both sides.
	box(x0,band.y,64,6,Color("05070f"))
	for y in [band.x,band.y-4]:
		box(x0-4,y,72,4,NAVY)
		box(x0-4,y+1,72,2,SILVER)
	for i in 8:
		var x=x0-2+i*9
		for y in [band.x-3,band.y+1]:
			box(x,y,2,3,NAVY)
			box(x,y,2,1,AQUA)
			neon.append(Vector2(x,y))
	box(x0+30,band.y+2,4,8,IRON)
	lamps.append(Vector2(x0+32,mid))

func city_map():
	var key="viaduct" if b.campaign else ("custom" if b.get("map")!=null else "district")
	if not city_maps.has(key):
		if b.campaign:make_viaduct()
		elif key=="custom":make_custom_city(b.map)
		else:make_district()
		city_maps[key]={"image":district,"lamps":lamps,"neon":neon,"circuit":circuit,"lights":road_lights,"signals":signals}
	var m=city_maps[key]
	district=m.image
	lamps=m.lamps
	neon=m.neon
	circuit=m.circuit
	road_lights=m.lights
	signals=m.signals

# Briefing preview: the map with its portal and reactor, at the panel's scale.
func viaduct_thumbnail():
	if viaduct_thumb:return
	city_map()
	var old=frame
	frame=district.duplicate()
	forest_gate()
	core()
	viaduct_thumb=frame.get_region(Rect2i(0,48,1280,512))
	frame=old
	viaduct_thumb.resize(800,320,Image.INTERPOLATE_NEAREST)

# A maglev passes under the viaduct now and then. It only livens the map.
func maglev():
	var x0=cutting_x()
	var band=bridge_band()
	for lane in 2:
		var t=fposmod(clock+lane*TRAIN_PERIOD/2,TRAIN_PERIOD)
		var head=-90+t*240.0 if lane==0 else 370-t*240.0
		if head<-100 or head>380:continue
		var x=x0+[16,48][lane]
		for car in 3:
			var y=head-car*30 if lane==0 else head+car*30
			train_box(x-7,y-13,14,26,NAVY,band)
			train_box(x-6,y-12,12,24,AQUA if car==0 else Color("2e4d7a"),band)
			train_box(x-4,y-9,8,18,DEEP,band)
			for w in 3:train_box(x-3,y-7+w*6,6,2,SUN,band)
	for p in signals:
		if sin(clock*3+p.y)>0:box(p.x-1,p.y-1,2,2,CORAL)

# Draw only the parts of a rectangle that are outside the viaduct deck and the field.
func train_box(x,y,w,h,col,band):
	var top=maxf(y,24)
	var bottom=minf(y+h,280)
	for part in [[top,minf(bottom,band.x)],[maxf(top,band.y),bottom]]:
		if part[1]>part[0]:box(x,part[0],w,part[1]-part[0],col)

func ring(c,r,col,n=1,scale_y=1.0):
	var old=c+Vector2(r,0)
	for j in range(1,41):
		var a=j*TAU/40.0
		var pt=c+Vector2(cos(a),sin(a)*scale_y)*r
		segment(old.round(),pt.round(),col,n)
		old=pt

func city_field():
	city_map()
	frame.blit_rect(district,Rect2i(0,48,1280,512),Vector2i(0,48))
	for p in lamps:
		if p.y>24 and (p.x<70 or p.x>572 or p.y<49 or p.y>258) and sin(clock*4+p.x)>0.3:
			bar(p,2,2,CORAL)
	for p in neon:bar(p,2,1,WHITE if sin(4*clock+p.x)>0.8 else SUN)
	for p in circuit:box(p.x+fposmod(clock*11+p.x,20),p.y,4,1,AQUA)
	for j in road_lights.size():
		if fposmod(clock*4-j,8.0)>1:continue
		var p=road_lights[j][0]
		var d=road_lights[j][1]
		for k in [-1,1]:segment(p-d*2+d.orthogonal()*k*4,p+d*2,WHITE,2)
	if b.campaign:maglev()
	forest_gate()
	core()

var mirror_frames=[]

func make_mirror():
	# Cache one revolution of the liquid surface at the game's pixel scale.
	var colors=[Color("28104e"),Color("401279"),Color("531da9"),Color("7225d8"),Color("9a43f6"),Color("bc72ff"),Color("db9dff"),Color("f4d6ff"),Color("fffaff")]
	for i in 36:
		var surface=Image.create(44,64,false,Image.FORMAT_RGBA8)
		var phase=TAU*i/36.0
		for y in 64:
			for x in 44:
				var v=Vector2((x-21.5)/21.0,(y-31.5)/31.0)
				var r=v.length()
				if r>1.035:continue
				var a=v.angle()
				var arm=3.0*a-13.0*r+phase
				var wave=sin(arm+0.55*sin(2*a+phase-5*r))+0.42*cos(2*arm-4*r+phase)
				var value=2.9+wave*1.28+0.68*sin(5*a-28*r+2*phase)
				value+=maxf(0.0,1.0-r*2.6)*5.9
				# The rim catches light, with two diagonal reflections across the glass.
				var shine=v.x+0.64*v.y
				if (absf(shine+0.59)<0.077 or absf(shine+0.39)<0.028) and v.y<0.1:value+=1.6
				if r>0.77:value+=(r-0.77)*14.0
				if r>0.91:value=6.6+sin(a*4+phase)*1.2
				if r>0.959:value=3.4+1.4*cos(a*3+phase)
				if r>1.0:value=0
				surface.set_pixel(x,y,colors[clampi(roundi(value),0,8)])
		surface.resize(88,128,Image.INTERPOLATE_NEAREST)
		mirror_frames.append(surface)

func forest_gate():
	if mirror_frames.is_empty():make_mirror()
	var p=Vector2(45,152)+portal_offset()
	var energy=clampf(gate_opening/0.28,0,1)
	for fx in b.effects:
		if fx.k==5:energy=maxf(energy,fx.ttl/0.6)
	oval(p+Vector2(0,28),24,5,NAVY)
	oval(p+Vector2(0,28),18,3,Color("54369d"))
	oval(p+Vector2(0,28),13,2,Color("aa63ed"))
	stamp(mirror_frames[int(clock*22)%mirror_frames.size()],p)
	for j in 17:
		var a=2.4*j-clock*(0.68+0.08*(j%4))
		var radius=1.09+0.1*sin(j*3+clock*2)
		var pt=(p+Vector2(21*cos(a),31*sin(a))*radius).round()
		dot(pt,Color("da98ff") if j%3 else Color("9e52fa"),1+j%2)
		if sin(clock*4+j*2)>0.8:
			bar(pt,1,5,Color("e6aeff"))
			bar(pt,3,1,Color("fffaff"))
	if energy>0.0:
		for j in 14:
			var a=TAU*j/14-2*energy
			var pt=p+Vector2(cos(a)*23,sin(a)*32)*(1.12-energy)
			bar(pt.round(),2,2,Color("af62fb").lerp(WHITE,energy))
		oval(p,roundi(1+energy*4),roundi(2+energy*6),Color("f8dcff"))
		bar(p,17*energy,1,WHITE)
		bar(p,1,26*energy,WHITE)

func core():
	nudge=base_offset()
	var p=Vector2(602,157)
	oval(p+Vector2(0,15),26,10,NAVY)
	for j in [15,11,7]:
		oval(p+Vector2(0,j),23,8,[IRON,ARC,SILVER][(15-j)/4])
	box(590,133,25,31,ARC)
	box(593,133,19,30,AQUA)
	box(599,133,7,30,SNOW)
	for s in [-1,1]:
		var x=602+s*18
		bevel(x-5,129,11,42,NAVY)
		bevel(x-4,130,9,34,IRON)
		box(x-3,131,4,26,SILVER)
		box(x-2,134,2,17,AQUA)
		box(x-3,158,7,3,SUN)
	for y in [134,130,127]:oval(Vector2(602,y),16,5,[NAVY,SILVER,DEEP][(134-y)/3])
	oval(Vector2(602,127),10,3,AQUA)
	oval(Vector2(602,126),6,2,SNOW)
	for j in 3:
		var y=162-int(fposmod(j*10+clock*16,30))
		box(591,y,22,1,WHITE)
	ring(p-Vector2(0,8),22,ICE,1,0.35)
	bar(Vector2(602,119+sin(clock*4)),2,5,WHITE)
	nudge=Vector2.ZERO

# ---------- Sci-Fi maps from the editor ----------
# The district skyline and decks over the whole field, the author's decor and
# road. The road follows the links of the map, so the editor and the battle show
# the same streets, side lanes stay apart and forks join cleanly.
func make_custom_city(map):
	lamps=[]
	neon=[]
	circuit=[]
	road_lights=[]
	signals=[]
	rng.seed=52023
	skyline()
	for site in [[9,53,21],[572,62,22],[607,46,24]]:
		tower_block(site[0],site[1],site[2],280-site[1],3)
	for x in range(-5,640,24):
		tower_block(x,rng.randi_range(226,262),22,rng.randi_range(58,78),3)
	var tops=[]
	var base=[]
	for i in 20:
		tops.append(56)
		base.append(248)
	decks(tops,base,[0,19])
	for pt in [[124,259],[285,258],[456,258]]:pylon(pt[0],pt[1])
	for wire in [[2,239,124,259,13],[124,259,285,258,12],[285,258,456,258,14],[456,258,640,236,13]]:
		cable(Vector2(wire[0],wire[1]),Vector2(wire[2],wire[3]),wire[4])
	for cell in map.decor:city_decor(cell,map.decor[cell])
	link_street(map)
	district=frame.duplicate()

func city_decor(cell,kind):
	var v=Battle.center(cell)
	rng.seed=int(cell.x)*97+int(cell.y)*13
	match kind:
		"crate":container(v)
		"substation":
			bevel(v.x-12,v.y-11,24,22,NAVY)
			bevel(v.x-11,v.y-10,22,18,IRON)
			for j in 5:box(v.x-8,v.y-7+j*3,16,2,DEEP)
			box(v.x-7,v.y+9,7,1,AQUA)
			box(v.x+3,v.y+9,4,1,SUN)
		"pylon":
			bevel(v.x-7,v.y+10,14,6,NAVY)
			box(v.x-5,v.y+11,10,2,IRON)
			pylon(v.x,v.y-18)

# Which way the enemies cross each link: along the routes of a finished road,
# else away from the portal.
func flow_of(map):
	var flow={}
	var r=MapStore.route(map)
	if r.ok:
		for walk in r.walks:
			for i in range(1,walk.size()):flow[[walk[i-1],walk[i]]]=true
		return flow
	if map.portal==null:return flow
	var seen={map.portal:true}
	var queue=[map.portal]
	while queue:
		var c=queue.pop_front()
		for n in MapStore.links(map,c):
			if seen.has(n):continue
			seen[n]=true
			flow[[c,n]]=true
			queue.append(n)
	return flow

# Asphalt on every road cell and along every link; kerb lights where a cell has
# no link; lane marks along the links, their arrows the way the enemies go, and
# bollards at the outside of turns.
func link_street(map):
	var steps=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	var flow=flow_of(map)
	for layer in 5:
		var width=[36,33,31,28,24][layer]
		var color=[NAVY,Color("87a2b6"),Color("334459"),Color("8999b2"),Color("697e99")][layer]
		for p in map.road:
			var c=Battle.center(p)
			bevel(c.x-width/2,c.y-width/2,width,width,color,5)
			for k in [1,2]:
				if map.road[p]&(1<<k)==0:continue
				var z=c+steps[k]*32
				box(minf(c.x,z.x)-width/2+5,minf(c.y,z.y)-width/2+5,absf(c.x-z.x)+width-10,absf(c.y-z.y)+width-10,color)
	var count=0
	for p in map.road:
		var center=Battle.center(p)
		for k in 4:
			if map.road[p]&(1<<k):continue
			var dir=steps[k]
			var edge=center+dir*15
			bar(edge,1 if dir.x else 14,14 if dir.x else 1,NAVY)
			bar(edge,1 if dir.x else 8,8 if dir.x else 1,SUN)
		for j in 8:
			box(center.x+rng.randi_range(-10,8),center.y+rng.randi_range(-10,10),rng.randi_range(1,3),1,Color("7589a2"))
		for k in [1,2]:
			if map.road[p]&(1<<k)==0:continue
			var d=steps[k]
			var start=center
			var known=flow.has([p,p+d]) or flow.has([p+d,p])
			if flow.has([p+d,p]) and not flow.has([p,p+d]):
				d=-d
				start+=steps[k]*32
			for at in [9,23]:
				var q=start+d*at
				count+=1
				if count%5==3 and known:
					road_lights.append([q,d])
					for side in [-1,1]:segment(q-d*2+d.orthogonal()*side*4,q+d*2,Color("dfe7e5"),2)
				else:segment(q-d*2,q+d*2,Color("b7c3ca"),2)
		var out=[]
		for k in 4:
			if map.road[p]&(1<<k):out.append(steps[k])
		if out.size()==2 and out[0].dot(out[1])==0 and p!=map.portal and p!=map.base:
			var v=center-(out[0]+out[1])*13
			bar(v,6,6,NAVY)
			bar(v,4,4,IRON)
			bar(v,3,2,SUN)
			neon.append(v)
