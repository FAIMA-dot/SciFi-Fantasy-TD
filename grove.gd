extends RefCounted
# Picture of "Глубь леса": a clearing at the edge of an old forest with a giant
# tree in its middle. The ground is drawn once at viewport scale: the meadow
# and road tiles of the free-play picture laid out for the winding forked
# road, a forest trail over them, moss, ferns, roots and stumps, the giant's
# trunk, the wall of the forest along the edges and the Tree at the base.
# Then the light of the forest falls on all of it: dim and cool in the shade,
# warm in the pools where sun breaks through the canopy, in slanted shafts.
# The giant's crown is a layer of its own, drawn over the walking enemies;
# around an enemy under it the leaves thin out, so it shows through.
const Map=preload("res://thicket.gd")
const Battle=preload("res://battle.gd")
const Meadow=preload("res://meadow.gd")
# Pools of sunlight on the ground, in logical pixels: centre and half extents.
const POOLS=[Vector4(140,214,56,24),Vector4(470,236,64,22),Vector4(566,112,42,28),
	Vector4(122,128,30,18),Vector4(262,254,40,12),Vector4(438,166,26,14),
	Vector4(56,78,46,32),Vector4(594,214,42,36),Vector4(300,166,24,20)]
# The giant's crown and the shadow it throws down and to the right.
const CROWN=Vector2(320,80)
const CROWN_HALF=Vector2(86,54)
const SHADE=Vector4(340,148,84,30)
const TRUNK_X=320.0
const TRUNK_TOP=124.0
const TRUNK_FOOT=180.0
# Leaves thin out around an enemy under the crown in two rings.
# Oak bark from the deep furrows to the sunlit ridges.
const BARK=[Color("2c1d15"),Color("5a3f2c"),Color("76563c"),Color("9a7652"),Color("c09a6c")]
const HOLLOW=Vector2(316,154)
# The crown from its deepest shade to the sunlit top.
const LEAVES=[Color("08120a"),Color("0e2212"),Color("143218"),Color("1c4620"),
	Color("28602a"),Color("3a7e32"),Color("58a03c"),Color("80c24c")]
# A small bird lives in the hollow and flies out now and then.
const BIRD_CYCLE=15.0
const VEILS=[0.55,0.22]
const RADII=[24,17]
var meadow=Meadow.new()
var floor_map
var thumbnail
var crown
var crown_at=Vector2i.ZERO
var veils=[]
var masks=[]
var seasons=[]
var lights_map=PackedFloat32Array()
var shafts_map=PackedFloat32Array()
var gates_dim
var glows_dim=[]
var rand=RandomNumberGenerator.new()
var spores=[]
var fireflies=[]

func span(a,b):
	return rand.randi_range(a,b)

func key_of(p):
	return ((p-Vector2(16,40))/32.0).round()

func occupied(level,p):
	var key=key_of(p)
	return level.road.has(key) or key in Map.island_cells() or key in Map.STUMPS or near_giant(p)

func near_giant(p):
	return absf(p.x-TRUNK_X)<62 and p.y>TRUNK_TOP-6 and p.y<TRUNK_FOOT+12

func build(g,level):
	if floor_map:return
	rand.seed=8113
	var old=g.frame
	g.frame=Image.create(1280,720,false,Image.FORMAT_RGBA8)
	var source=g.floor_art
	ground(g)
	for key in level.road:
		var mask=0
		for k in 4:
			if level.road.has(key+[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][k]):mask|=1<<k
		meadow.road_tile(g,source,key,mask)
	trail(g,level)
	litter(g,level)
	roots(g,level)
	ferns(g,level)
	for key in Map.STUMPS:stump(g,Battle.center(key))
	mushrooms(g,level)
	for key in Map.STONES:stones(g,Battle.center(key))
	trunk(g)
	edges(g)
	meadow.tree(g,Map.BASE)
	measure_light()
	# The Tree withers on damage; its four states get the same light.
	var c=Battle.center(Map.BASE)
	var at=g.CANOPY.position+Vector2i(roundi(2*(c.x-600.0)),roundi(2*(c.y-168.0)))
	var base=g.frame.get_region(Rect2i(at,g.CANOPY.size))
	seasons.clear()
	for n in range(1,5):
		var img=g.wither(base,n)
		shine(img,at)
		seasons.append(img)
	shine(g.frame,Vector2i.ZERO)
	g.frame.fill_rect(Rect2i(0,0,1280,48),Color(0,0,0,0))
	g.frame.fill_rect(Rect2i(0,560,1280,160),Color(0,0,0,0))
	floor_map=g.frame
	dim_gates(g.gates)
	dim_glows(g.glows)
	make_crown(g)
	var picture=floor_map.duplicate()
	picture.blend_rect(crown,Rect2i(Vector2i.ZERO,crown.get_size()),crown_at)
	thumbnail=picture.get_region(Rect2i(0,48,1280,512))
	thumbnail.resize(800,320,Image.INTERPOLATE_NEAREST)
	g.frame=old
	for j in 40:spores.append([span(20,620),span(30,270),rand.randf()*TAU,span(0,2)])
	for j in 20:fireflies.append([span(250,390),span(96,226),rand.randf()*TAU])

# --- Light -----------------------------------------------------------------

# Light and the strength of the shafts for every logical pixel of the field.
func measure_light():
	lights_map.resize(640*256)
	shafts_map.resize(640*256)
	shafts_map.fill(0.0)
	for y in 256:
		var ly=y+24.0
		var fall=pow((ly-160.0)/150.0,2)*0.4
		for x in 640:
			lights_map[y*640+x]=0.50*clampf(1.0-pow((x-320.0)/360.0,2)*0.5-fall,0.5,1.0)
	for p in POOLS:
		spread(p,func(i,d):lights_map[i]+=0.27*(1.0-d)*(1.0-d))
	# Small flecks of sun through the leaves, thickest around the pools.
	var lit={}
	for p in POOLS:
		for j in 14:
			var f=Vector4(p.x+rand.randf_range(-1.6,1.6)*p.z,p.y+rand.randf_range(-1.6,1.6)*p.w,span(2,6),span(1,3))
			spread(f,func(i,_d):
				if not lit.has(i):
					lit[i]=true
					lights_map[i]+=0.10)
	spread(SHADE,func(i,d):lights_map[i]*=1.0-0.28*(1.0-d))
	# The trunk's own shadow falls softly down and to the right.
	spread(Vector4(TRUNK_X+26,TRUNK_FOOT+3,46,12),func(i,d):lights_map[i]*=1.0-0.32*pow(1.0-d,1.6))
	# Shafts slant down to the right and end in their pools.
	for p in POOLS:
		var w=p.z*0.55
		for y in range(maxi(0,int(p.y-230-24)),mini(256,int(p.y-24))):
			var rise=p.y-(y+24.0)
			var strength=0.11*clampf(rise/50.0,0.0,1.0)*clampf(1.2-rise/200.0,0.0,1.0)
			var axis=p.x-rise*0.45
			for x in range(maxi(0,int(axis-w)),mini(640,int(axis+w)+1)):
				var off=absf(x-axis)/w
				if off<1.0:shafts_map[y*640+x]=maxf(shafts_map[y*640+x],strength*(1.0-off*off))

# Calls `act` with the index and the squared distance of every logical pixel
# of the field inside an ellipse given by its centre and half extents.
func spread(e,act):
	for y in range(maxi(0,int(e.y-e.w-24)),mini(256,int(e.y+e.w-24)+1)):
		for x in range(maxi(0,int(e.x-e.z)),mini(640,int(e.x+e.z)+1)):
			var d=pow((x-e.x)/e.z,2)+pow((y+24.0-e.y)/e.w,2)
			if d<1.0:act.call(y*640+x,d)

# The light of the forest on an image whose upper left corner sits at `origin`
# on the viewport. Shade turns blue-green, light turns warm; the warm trail
# and bark keep a little more light than the moss.
func shine(im,origin):
	var warm_light=Color(0.96,0.95,0.74)
	for y in im.get_height():
		var ly=(y+origin.y)/2-24
		if ly<0 or ly>=256:continue
		for x in im.get_width():
			var lx=(x+origin.x)/2
			if lx<0 or lx>=640:continue
			var c=im.get_pixel(x,y)
			if c.a==0:continue
			var l=lights_map[ly*640+lx]
			var t=clampf((l-0.38)/0.40,0.0,1.0)
			if c.r>c.g*0.95:l*=lerpf(1.22,1.0,t)
			var out=Color(c.r*l*lerpf(0.80,1.02,t),c.g*l*lerpf(0.96,1.04,t),c.b*l*lerpf(1.22,0.88,t)+0.02*(1.0-t),c.a)
			var a=shafts_map[ly*640+lx]
			if a>0.0:out=out.lerp(warm_light,a)
			im.set_pixel(x,y,out)

func dim_gates(gates):
	if gates_dim==null:
		gates_dim=gates.duplicate()
		gates_dim.adjust_bcs(0.66,1.02,0.78)
	return gates_dim

func dim_glows(glows):
	if glows_dim.is_empty():
		for im in glows:
			var copy=im.duplicate()
			for y in copy.get_height():
				for x in copy.get_width():
					var c=copy.get_pixel(x,y)
					c.a*=0.5
					copy.set_pixel(x,y,c)
			glows_dim.append(copy)
	return glows_dim

# --- Ground ----------------------------------------------------------------

func ground(g):
	meadow.grass(g)
	# Moss in patches, darker where the forest is old.
	for j in 140:
		var p=Vector2(span(0,640),span(24,280))
		g.oval(p,span(8,22),span(3,8),[Color("3f9a4f"),Color("2f8048"),Color("4aa552"),Color("2a7444")][j%4])
	for j in 260:
		var p=Vector2(span(0,640),span(24,280))
		g.box(p.x,p.y,span(1,3),1,[Color("1f6e44"),Color("8ccc51"),Color("2f8048")][j%3])
	# Clover in the clearing.
	for j in 40:
		var p=Vector2(span(40,600),span(60,270))
		for i in 3:g.dot(p+Vector2([0,2,1][i],[0,0,-2][i]),Color("7cc75a"),2)

# The road as an old forest trail: fallen leaves and pebbles on it, moss and
# grass along its edges and roots crossing it here and there.
func trail(g,level):
	var dirs=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	for key in level.road:
		var c=Battle.center(key)
		for i in 7:
			var p=c+Vector2(span(-14,14),span(-14,14))
			g.box(p.x,p.y,span(1,2),1,[Color("8a4b24"),Color("b8692d"),Color("d89a3e"),Color("6e3c22")][span(0,3)])
		for i in 2:
			var p=c+Vector2(span(-12,12),span(-12,12))
			g.box(p.x,p.y,2,1,Color("8d8476"))
			g.box(p.x,p.y+1,2,1,Color("4f4840"))
		for k in 4:
			if level.road.has(key+dirs[k]):continue
			var side=dirs[k]
			for i in 5:
				var along=Vector2(side.y,side.x)*span(-14,14)
				var p=c+side*14+along
				g.box(p.x-1,p.y-1,span(2,4),2,[Color("2f8048"),Color("3f9a4f"),Color("23734d")][i%3])
		var straight=level.road.has(key+Vector2.LEFT) and level.road.has(key+Vector2.RIGHT) and not level.road.has(key+Vector2.UP)
		var upright=level.road.has(key+Vector2.UP) and level.road.has(key+Vector2.DOWN) and not level.road.has(key+Vector2.LEFT)
		if (straight or upright) and span(0,4)==0:
			var a=c+(Vector2(span(-6,6),-17) if straight else Vector2(-17,span(-6,6)))
			var z=c+(Vector2(span(-6,6),17) if straight else Vector2(17,span(-6,6)))
			var mid=(a+z)/2+Vector2(span(-3,3),span(-3,3))
			for pair in [[a,mid],[mid,z]]:
				g.segment(pair[0]+Vector2(1,1),pair[1]+Vector2(1,1),Color("2a1b19"),3)
				g.segment(pair[0],pair[1],Color("5b3a2c"),2)
				g.segment(pair[0]+Vector2(0,-1),pair[1]+Vector2(0,-1),Color("8d5a3f"),1)

func litter(g,level):
	for j in 600:
		var p=Vector2(span(4,636),span(26,278))
		if occupied(level,p):continue
		var c=[Color("7a4a2a"),Color("a0612f"),Color("c78a3a"),Color("5a3a26"),Color("3f6d3e")][j%5]
		g.box(p.x,p.y,span(1,3),1,c)
	for j in 70:
		var p=Vector2(span(8,632),span(30,276))
		if occupied(level,p):continue
		g.oval(p,span(4,8),span(2,3),[Color("24452f"),Color("2d5a37"),Color("1d3a2a")][j%3])

func roots(g,level):
	for j in 20:
		var p=Vector2(span(12,628),span(60,272))
		if occupied(level,p):continue
		var dir=Vector2.from_angle(rand.randf()*TAU)
		var q=p
		for i in span(5,11):
			var next=q+dir*2+Vector2(span(-1,1),span(-1,1))*0.6
			if occupied(level,next):break
			g.segment(q+Vector2(0,1),next+Vector2(0,1),Color("1d1a1c"),2)
			g.segment(q,next,Color("5b3a2c"),1)
			q=next

func fern(g,p,size):
	var dark=Color("1f4a2c")
	var mid=Color("2f6e3a")
	var lit=Color("5fa24a")
	for side in [-1,1]:
		for i in 3:
			var a=Vector2(side*(3+i*2),-size+i*3)
			g.segment(p,p+a,dark,2)
			for k in 3:
				var leaf=p+a*(0.35+k*0.3)
				g.box(leaf.x-1,leaf.y-1,3,1,mid)
				g.box(leaf.x+side,leaf.y-2,1,1,lit)
	g.segment(p,p-Vector2(0,size+2),mid,1)

func ferns(g,level):
	for j in 70:
		var p=Vector2(span(14,626),span(64,272))
		if occupied(level,p) or occupied(level,p+Vector2(0,-8)):continue
		fern(g,p,span(5,9))

func stump(g,p):
	g.oval(p+Vector2(3,8),15,4,Color("142318"))
	g.box(p.x-11,p.y-4,22,10,Color("3b2621"))
	g.box(p.x-10,p.y-4,4,10,Color("5b3a2c"))
	g.box(p.x+5,p.y-3,3,9,Color("2a1b19"))
	for side in [-1,1]:
		g.segment(p+Vector2(side*10,5),p+Vector2(side*15,8),Color("3b2621"),2)
	g.oval(p+Vector2(0,-5),11,4,Color("8d6a4a"))
	g.oval(p+Vector2(0,-5),8,3,Color("b08a5c"))
	g.oval(p+Vector2(0,-5),5,2,Color("8d6a4a"))
	g.oval(p+Vector2(0,-5),2,1,Color("b08a5c"))
	g.box(p.x-6,p.y-1,4,2,Color("3f7a3c"))
	g.box(p.x+3,p.y+1,3,2,Color("4f8f44"))
	mushroom(g,p+Vector2(9,6),false)

# Two mossy boulders that fill a cell, so nothing can be built there.
func stones(g,p):
	g.oval(p+Vector2(2,11),16,4,Color("0b140e"))
	g.oval(p+Vector2(-3,1),12,11,Color("141a17"))
	g.oval(p+Vector2(8,7),8,6,Color("141a17"))
	g.oval(p+Vector2(-3,1),11,10,Color("56625a"))
	g.oval(p+Vector2(-5,-1),9,8,Color("7d8a7c"))
	g.oval(p+Vector2(-7,-4),5,4,Color("a3b09e"))
	g.box(p.x-9,p.y-6,3,1,Color("cfd8c2"))
	g.box(p.x-10,p.y-5,1,2,Color("cfd8c2"))
	g.box(p.x+1,p.y-1,4,1,Color("3a4540"))
	g.box(p.x+4,p.y,1,4,Color("3a4540"))
	g.box(p.x-6,p.y+4,1,4,Color("3a4540"))
	g.box(p.x+2,p.y+7,6,1,Color("3a4540"))
	g.oval(p+Vector2(8,7),7,5,Color("56625a"))
	g.oval(p+Vector2(7,5),5,3,Color("7d8a7c"))
	g.box(p.x+4,p.y+3,3,1,Color("a3b09e"))
	g.oval(p+Vector2(-2,-8),8,2,Color("3f7a3c"))
	g.oval(p+Vector2(-4,-9),5,1,Color("72b04e"))
	g.box(p.x+3,p.y-7,2,4,Color("3f7a3c"))
	g.box(p.x-11,p.y-5,2,3,Color("3f7a3c"))
	g.box(p.x+8,p.y+2,3,1,Color("4f8f44"))
	g.box(p.x-13,p.y+7,4,2,Color("2f6e3a"))
	fern(g,p+Vector2(14,12),5)

func mushroom(g,p,glow):
	var cap=Color("63e0e8") if glow else Color("c8453e")
	var shade=Color("2a8fae") if glow else Color("7a2430")
	g.box(p.x-1,p.y-3,2,4,Color("e7d9b8"))
	g.oval(p+Vector2(0,-4),3,2,shade)
	g.oval(p+Vector2(0,-5),3,1,cap)
	if not glow:g.dot(p+Vector2(-1,-5),Color("fff1d6"))

func mushrooms(g,level):
	for j in 30:
		var p=Vector2(span(14,626),span(64,274))
		if occupied(level,p):continue
		for i in span(1,3):mushroom(g,p+Vector2(i*4,span(-1,1)),false)

# --- The giant -------------------------------------------------------------

func trunk_half(y):
	var flare=maxf(0.0,(y-(TRUNK_FOOT-36))/36.0)
	var crotch=maxf(0.0,(TRUNK_TOP+16-y)/16.0)
	return 20.0+2.0*sin(y*0.13)+1.5*sin(y*0.31+1.0)+flare*flare*20.0+crotch*crotch*3.0

func trunk_mid(y):
	return TRUNK_X+2.0*sin(y*0.05+0.5)

# A short, stout oak trunk lit from the upper left: knobby roots, deep furrowed
# bark, a burl, moss on its shaded foot and the hollow. Its top disappears
# under the crown layer.
func trunk(g):
	var cx=TRUNK_X
	for side in [-1,1]:
		for i in 4:
			var a=Vector2(cx+side*(10+i*5),TRUNK_FOOT-20+i*5)
			var bend=Vector2(cx+side*(25+i*6),TRUNK_FOOT-2+i)
			var z=Vector2(cx+side*(35+i*5),TRUNK_FOOT+5-i*2+span(-1,1))
			for pair in [[a,bend,9-i],[bend,z,maxi(2,6-i)]]:
				g.segment(pair[0]+Vector2(1,2),pair[1]+Vector2(1,2),BARK[0],pair[2]+1)
				g.segment(pair[0],pair[1],BARK[2] if side<0 else BARK[1],pair[2])
				g.segment(pair[0]+Vector2(0,-pair[2]/2.0),pair[1]+Vector2(0,-pair[2]/2.0),BARK[3] if side<0 else BARK[2],1)
			g.box(z.x-2,z.y-1,3,2,Color("3f7a3c"))
	for y in range(int(TRUNK_TOP),int(TRUNK_FOOT)):
		var half=trunk_half(y)
		var left=roundi(trunk_mid(y)-half)
		var w=roundi(half*2)
		g.box(left-1,y,w+2,1,Color("140f10"))
		g.box(left,y,w,1,BARK[2])
		g.box(left,y,roundi(w*0.2),1,BARK[3])
		g.box(left,y,2,1,BARK[4])
		g.box(left+roundi(w*0.6),y,roundi(w*0.4),1,BARK[1])
		g.box(left+w-3,y,3,1,BARK[0])
	# Deep furrows that wander, part and meet again, and cracks across them.
	for f in 11:
		var at=lerpf(-0.85,0.85,f/10.0)+rand.randf_range(-0.05,0.05)
		var drift=rand.randf()*TAU
		for y in range(span(int(TRUNK_TOP),int(TRUNK_TOP)+12),span(int(TRUNK_FOOT)-22,int(TRUNK_FOOT)-2)):
			var x=trunk_mid(y)+at*trunk_half(y)+sin(y*0.15+drift)*1.6
			g.box(x,y,1,1,BARK[0])
			g.box(x-1,y,1,1,BARK[3] if at<0.2 else BARK[2])
	for j in 40:
		var y=span(int(TRUNK_TOP)+4,int(TRUNK_FOOT)-6)
		var x=trunk_mid(y)+rand.randf_range(-0.8,0.7)*trunk_half(y)
		g.box(x,y,span(2,4),1,BARK[0])
	var burl=Vector2(cx+13,170)
	g.oval(burl,6,5,BARK[0])
	g.oval(burl+Vector2(-1,-1),4,3,BARK[1])
	g.oval(burl+Vector2(-2,-2),2,1,BARK[3])
	for j in 50:
		var y=span(int(TRUNK_FOOT)-34,int(TRUNK_FOOT)-1)
		var x=trunk_mid(y)+rand.randf_range(-0.1,0.9)*trunk_half(y)
		g.box(x,y,span(2,4),span(1,2),[Color("2f6e3a"),Color("3f7a3c"),Color("5fa24a")][j%3])
	g.oval(HOLLOW,9,11,Color("140f10"))
	g.oval(HOLLOW+Vector2(0,1),7,9,Color("070a0c"))
	g.oval(HOLLOW+Vector2(0,10),8,2,BARK[3])
	g.box(HOLLOW.x-6,HOLLOW.y+9,12,1,BARK[4])
	for p in [Vector2(-44,6),Vector2(-26,12),Vector2(36,10),Vector2(48,4),Vector2(16,14)]:
		mushroom(g,Vector2(cx,TRUNK_FOOT)+p,true)

func leaf(g,p,c,edge):
	g.box(p.x-1,p.y,3,1,c)
	g.dot(p+Vector2(0,-1),c)
	g.dot(p+Vector2(0,1),edge)

# The crown on its own layer, drawn at viewport scale into a transparent image.
func make_crown(g):
	var old=g.frame
	g.frame=Image.create(1280,720,false,Image.FORMAT_RGBA8)
	# A round crown of leafy clumps, painted pixel by pixel at logical scale:
	# every clump is a small sphere lit from the upper left, and the whole
	# crown goes from the sunlit top down to deep shade at its bottom.
	var w=int(CROWN_HALF.x*2+24)
	var h=int(CROWN_HALF.y*2+24)
	var origin=(CROWN-Vector2(w,h)/2.0).floor()
	var value=PackedFloat32Array()
	value.resize(w*h)
	value.fill(-1.0)
	var top=CROWN.y-CROWN_HALF.y
	var height=CROWN_HALF.y*2
	var clumps=[]
	for i in 30:
		var ang=TAU*i/30.0+rand.randf_range(-0.08,0.08)
		clumps.append([CROWN+Vector2(cos(ang)*CROWN_HALF.x*0.84,sin(ang)*CROWN_HALF.y*0.80),span(10,15),rand.randf()*TAU])
	for i in 46:
		var ang=rand.randf()*TAU
		var r=sqrt(rand.randf())*0.72
		clumps.append([CROWN+Vector2(cos(ang)*CROWN_HALF.x*r,sin(ang)*CROWN_HALF.y*r),span(10,16),rand.randf()*TAU])
	clumps.sort_custom(func(m,n):return m[0].y<n[0].y)
	for y in h:
		for x in w:
			var p=origin+Vector2(x,y)
			if pow((p.x-CROWN.x)/(CROWN_HALF.x*0.86),2)+pow((p.y-CROWN.y)/(CROWN_HALF.y*0.84),2)<1.0:
				value[y*w+x]=0.70*pow(clampf(1.0-(p.y-top)/height,0.0,1.0),1.2)
	for c in clumps:
		var reach=int(c[1]*1.16)+1
		for y in range(maxi(0,int(c[0].y-origin.y)-reach),mini(h,int(c[0].y-origin.y)+reach+1)):
			for x in range(maxi(0,int(c[0].x-origin.x)-reach),mini(w,int(c[0].x-origin.x)+reach+1)):
				var p=origin+Vector2(x,y)
				var off=p-c[0]
				var ang=atan2(off.y,off.x)
				var r=c[1]*(1.0+0.10*sin(ang*6.0+c[2])+0.05*sin(ang*11.0+c[2]*2.0))
				var dist=off.length()/r
				if dist>1.0:continue
				var n=off/r
				var v=0.04+0.92*pow(clampf(1.0-(p.y-top)/height,0.0,1.0),1.3)-0.18*(n.x*0.5+n.y*0.85)
				if dist>0.8 and n.y>-0.2:v-=0.10
				value[y*w+x]=v
	for y in h:
		for x in w:
			var v=value[y*w+x]
			if v<0.0:continue
			# Leaves as short flecks a step lighter or darker.
			v+=(fposmod(sin(floor(x/2.0)*12.9898+y*78.233)*43758.5453,1.0)-0.5)*0.11
			var i=clampi(int(v*LEAVES.size()),0,LEAVES.size()-1)
			var outline=false
			for k in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var q=Vector2i(x,y)+k
				if q.x<0 or q.y<0 or q.x>=w or q.y>=h or value[q.y*w+q.x]<0.0:outline=true
			if outline:i=0 if origin.y+y>CROWN.y-12 else maxi(1,i-2)
			g.frame.fill_rect(Rect2i(int(origin.x+x)*2,int(origin.y+y)*2,2,2),LEAVES[i])
	var whole=Rect2i(Vector2i(((CROWN-CROWN_HALF-Vector2(8,8))*2).floor()),Vector2i(((CROWN_HALF+Vector2(8,10))*4).ceil()))
	whole=whole.intersection(Rect2i(0,48,1280,512))
	crown=g.frame.get_region(whole)
	crown_at=whole.position
	g.frame=old
	veils.clear()
	masks.clear()
	for n in 2:
		var veil=crown.duplicate()
		for y in veil.get_height():
			for x in veil.get_width():
				var c=veil.get_pixel(x,y)
				if c.a>0:
					c.a*=VEILS[n]
					veil.set_pixel(x,y,c)
		veils.append(veil)
		var r=RADII[n]
		var mask=Image.create(r*4,r*4,false,Image.FORMAT_RGBA8)
		for y in r*2:
			for x in r*2:
				if Vector2(x-r+0.5,y-r+0.5).length()<=r:mask.fill_rect(Rect2i(x*2,y*2,2,2),Color.WHITE)
		masks.append(mask)

# Leaves over the enemies and towers, thinned around every one under them.
# While a tower is being placed or one is selected, the whole crown thins so
# the cells, the range and the towers under it show.
func canopy(g):
	var size=crown.get_size()
	var bounds=Rect2i(Vector2i.ZERO,size)
	if g.choice>=0 or g.selected!=null:
		g.frame.blend_rect(veils[0],bounds,crown_at)
		return
	var spots=[]
	var reach=RADII[0]*2
	var bodies=[]
	for u in g.b.units:bodies.append(u.get("draw_at",u.p)-Vector2(0,g.sprite_h(u)*0.5))
	for t in g.b.towers:bodies.append(t.p-Vector2(0,10))
	for p in bodies:
		var at=Vector2i((p*2).round())-crown_at
		if Rect2i(at-Vector2i(reach,reach),Vector2i(reach*2,reach*2)).intersects(bounds):spots.append(at)
	if spots.is_empty():
		g.frame.blend_rect(crown,bounds,crown_at)
		return
	var work=crown.duplicate()
	for n in 2:
		var mask=masks[n]
		var r=mask.get_width()/2
		for at in spots:
			var rect=Rect2i(at-Vector2i(r,r),mask.get_size())
			var clip=rect.intersection(bounds)
			if clip.size.x<=0 or clip.size.y<=0:continue
			var part=work.get_region(clip)
			part.blit_rect_mask(veils[n].get_region(clip),mask.get_region(Rect2i(clip.position-rect.position,clip.size)),Rect2i(Vector2i.ZERO,clip.size),Vector2i.ZERO)
			work.blit_rect(part,Rect2i(Vector2i.ZERO,clip.size),clip.position)
	g.frame.blend_rect(work,bounds,crown_at)

# --- Edge of the forest ----------------------------------------------------

func trunk_column(g,x,top,bottom,w,far):
	var bark=Color("1a1213") if far else Color("3b2621")
	g.box(x,top,w,bottom-top,bark)
	if far:return
	g.box(x,top,2,bottom-top,Color("6b4434"))
	g.box(x+w-3,top,3,bottom-top,Color("221617"))
	for y in range(int(top),int(bottom),5):
		g.box(x+3+(y/5)%3,y,1,3,Color("2a1b19"))
	for side in [-1,1]:
		var foot=Vector2(x+w/2.0+side*w/2.0,bottom)
		g.segment(foot+Vector2(0,-6),foot+Vector2(side*5,1),bark,3)
	g.box(x+1,bottom-6,w-2,4,Color("2f6e3a"))

# The wall of the forest: tall old trunks along the top, undergrowth along the
# sides and a hem of ferns along the bottom. The corners with the portal and
# the Tree stay open.
func edges(g):
	g.box(0,24,640,22,Color("0b1610"))
	for x in range(-4,644,7):
		g.box(x,24,span(3,5),span(16,24),Color("15100f"))
	var x=-6
	while x<646:
		var w=span(11,18)
		trunk_column(g,x,24,span(44,50),w,false)
		x+=w+span(22,40)
	for i in 110:
		var p=Vector2(span(-10,650),span(24,30))
		g.oval(p,span(10,20),span(4,7),[Color("0c1a12"),Color("10241a"),Color("16301f")][i%3])
	for i in 120:
		var p=Vector2(span(-10,650),span(44,54))
		g.oval(p,span(6,13),span(3,6),[Color("10241a"),Color("16301f"),Color("1d4126"),Color("24502c")][i%4])
		if i%4==0:fern(g,p+Vector2(0,2),span(5,8))
	for i in 40:
		var y=span(96,280)
		g.oval(Vector2(span(-6,10),y),span(6,12),span(4,8),[Color("10241a"),Color("16301f"),Color("1d4126")][i%3])
	for i in 36:
		var y=span(40,170)
		g.oval(Vector2(span(630,646),y),span(6,12),span(4,8),[Color("10241a"),Color("16301f"),Color("1d4126")][i%3])
	for i in 90:
		var p=Vector2(span(-6,646),span(274,284))
		g.oval(p,span(6,12),span(2,5),[Color("10241a"),Color("16301f"),Color("1d4126")][i%3])
		if i%5==0:fern(g,p+Vector2(0,1),span(4,6))

# --- Motion ----------------------------------------------------------------

func draw(g):
	g.frame.blit_rect(floor_map,Rect2i(0,0,1280,720),Vector2i.ZERO)
	var t=g.clock
	for a in spores:
		var y=a[1]+sin(t*0.7+a[2])*6
		var x=a[0]+sin(t*0.4+a[2]*2)*10
		var f=sin(t*1.8+a[2])
		if f>0.2:g.dot(Vector2(x,y),[Color("cfe8a0"),Color("e8f5c8"),Color("9fd0a8")][a[3]])
	for a in fireflies:
		var f=sin(t*2.2+a[2])
		if f>0.3:
			var p=Vector2(a[0]+sin(t+a[2])*8,a[1]+cos(t*0.8+a[2])*5)
			g.dot(p,Color("63e0e8"),2 if f>0.85 else 1)
	bird(g,t)

# The bird of the hollow: it looks out, turns its head, hops onto the lip,
# sits a moment and flies up into the crown, where the leaves hide it.
func bird(g,clock):
	var t=fposmod(clock+4.0,BIRD_CYCLE)
	var lip=HOLLOW+Vector2(0,9)
	if t<0.7:
		bird_head(g,HOLLOW+Vector2(0,lerpf(7,1,t/0.7)),1,false)
	elif t<3.0:
		bird_head(g,HOLLOW+Vector2(0,1),1 if int(t*1.6)%2 else -1,fposmod(t,1.3)<0.12)
	elif t<3.3:
		var s=(t-3.0)/0.3
		bird_body(g,HOLLOW.lerp(lip,s)+Vector2(0,-6*sin(s*PI)),-1,false,0)
	elif t<4.6:
		bird_body(g,lip+Vector2(0,-1 if fposmod(t,0.5)<0.1 else 0),-1 if t<4.0 else 1,false,0)
	elif t<6.6:
		var s=(t-4.6)/2.0
		bird_body(g,lip+Vector2(-72*s-10*sin(s*PI),-30*s-58*s*s),-1,true,int(t*12)%2)

func bird_head(g,p,facing,blink):
	g.oval(p,3,3,Color("5c3e2a"))
	g.box(p.x-2,p.y+1,4,2,Color("b89068"))
	g.box(p.x+facing*3-(1 if facing<0 else 0),p.y,2,1,Color("d8a040"))
	if blink:g.box(p.x+facing*1-1,p.y-1,2,1,Color("2a1b19"))
	else:
		g.dot(p+Vector2(facing*1,-1),Color("0b0b0b"))
		g.dot(p+Vector2(facing*1-1,-2),Color("e8e0d0"))

func bird_body(g,p,facing,flying,flap):
	if flying:
		var body=p+Vector2(0,-3)
		for side in [-1,1]:
			var tip=body+(Vector2(side*5,-5) if flap==0 else Vector2(side*5,2))
			g.segment(body,tip,Color("4a3324"),2)
		g.oval(body,4,2,Color("6b4a32"))
		g.segment(body+Vector2(-facing*3,0),body+Vector2(-facing*6,1),Color("4a3324"),1)
		bird_head(g,body+Vector2(facing*4,-1),facing,false)
		return
	var body=p+Vector2(0,-3)
	g.segment(body+Vector2(-facing*3,0),body+Vector2(-facing*7,-3),Color("4a3324"),2)
	g.oval(body,4,3,Color("6b4a32"))
	g.box(body.x+(0 if facing>0 else -3),body.y,3,2,Color("b89068"))
	g.box(body.x-facing*2-1,body.y-1,3,2,Color("4a3324"))
	g.dot(body+Vector2(-1,3),Color("d8a040"))
	g.dot(body+Vector2(1,3),Color("d8a040"))
	bird_head(g,body+Vector2(facing*2,-4),facing,false)
