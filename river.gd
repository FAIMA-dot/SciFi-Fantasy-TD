extends RefCounted
# Static terrain is drawn once at viewport scale. The real route chooses
# every road tile. River motion is tied to the same clock as combat.
const Map=preload("res://crossing.gd")
const UP=1
const RIGHT=2
const DOWN=4
const LEFT=8
const TILES={
	UP+RIGHT:[Vector2i(8,6),Vector2i(16,4)],
	RIGHT+DOWN:[Vector2i(4,1),Vector2i(12,2)],
	DOWN+LEFT:[Vector2i(8,1),Vector2i(16,2)],
	LEFT+UP:[Vector2i(4,4),Vector2i(12,6)],
	UP+DOWN:[Vector2i(4,2),Vector2i(4,3),Vector2i(8,3),Vector2i(12,4)],
	LEFT+RIGHT:[Vector2i(2,4),Vector2i(5,1),Vector2i(6,1),Vector2i(10,6),Vector2i(14,2)]
}
const RIVER_X=336
const BRIDGE_Y=136
var floor_map
var thumbnail
var rand=RandomNumberGenerator.new()
var left=[]
var right=[]
var lamps=[]
var sparkles=[]
var petals=[]

func span(a,b):
	return rand.randi_range(a,b)

func shore(y):
	var phase=float(y)
	return RIVER_X+roundi((sin(phase*0.08)+1.4*sin(phase*0.035))*2.5)*2

func stream(g):
	for y in range(24,280,2):
		var x=shore(y)
		var size=36+2*roundi(sin(y*0.12)+cos(y*0.085))
		var a=x-size+span(-1,1)*2
		var z=x+size+span(-1,1)*2
		left.append(a)
		right.append(z)
		g.box(a-7,y,z-a+14,2,Color("286956"))
		g.box(a-5,y,z-a+10,2,Color("18374a"))
		g.box(a-3,y,z-a+6,2,Color("406780"))
		g.box(a,y,z-a,2,Color("70e7d4"))
		g.box(a+span(1,4),y,z-a-7,2,Color("27b9bf"))
		g.box(a+span(5,10),y,z-a-17,2,Color("168cba"))
		g.box(a+span(11,17),y,z-a-27,2,Color("216baa"))
		g.box(x-7+span(-6,4),y,span(12,23),2,Color("245798"))
		for bx in [a-5,z+4]:
			g.box(bx-2,y,span(2,6),2,[Color("78b957"),Color("419550"),Color("31545a")][span(0,2)])
	for j in 270:
		var y=span(25,277)
		var x=shore(y)+span(-27,23)
		g.box(x,y,span(2,8),1,[Color("3998be"),Color("43b4cf"),Color("3284b5")][span(0,2)])
	for j in 40:
		var y=span(26,275)
		var i=(y-24)/2
		var x=(left[i]-5 if j%2 else right[i]+4)
		var w=span(3,7)
		g.oval(Vector2(x,y),w,4,Color("142d48"))
		g.oval(Vector2(x,y-1),w-1,3,Color("416273"))
		g.oval(Vector2(x-1,y-3),w-2,1,Color("77a797"))
		g.box(x-3,y-4,3,1,Color("c4dca3"))
		for k in 3:g.box(x-3+k*2,y-6,1,span(2,6),Color("72b754"))
	for j in [42,74,176,212,261]:
		var x=shore(j)+(21 if j%2==0 and j!=74 else -21)
		for i in 3:
			var pos=Vector2(x+span(-6,6),j+span(-4,4))
			g.oval(pos+Vector2.DOWN,5,3,Color("15506a"))
			g.oval(pos,4,2,Color("48a879"))
			g.bar(pos+Vector2(-1,-1),4,1,Color("bbe767"))
		g.bar(Vector2(x,j-3),7,2,Color("df72b5"))
		g.bar(Vector2(x,j-4),3,3,Color("ffe6ed"))
		g.dot(Vector2(x,j-3),g.GOLD,2)
	for j in 43:sparkles.append([span(-25,23),span(0,255),span(2,7),rand.randf()*TAU])
	for j in 11:petals.append([span(-22,22),span(0,255),rand.randf()*TAU])

func bridge(g):
	var t=BRIDGE_Y
	var x=279
	var ink=Color("201934")
	var shadow=Color("633347")
	var timber=Color("a25342")
	var bark=Color("723d39")
	g.box(x+10,t-13,104,37,Color("17396a"))
	g.box(x+2,t-16,110,35,ink)
	g.box(x+3,t-14,108,31,shadow)
	for i in 14:
		var dx=x+1+8*i
		var yy=t-14+span(-1,1)
		var col=[Color("bb7045"),Color("d18650"),Color("c77a46")][i%3]
		g.box(dx,yy,7,29,bark)
		g.box(dx,yy,7,26,col)
		g.box(dx,yy+2,1,23,Color("ecab61"))
		g.box(dx+2,yy+2,2,span(4,12),timber)
		g.box(dx+4,yy+span(10,18),1,7,Color("9f553d"))
		for dy in [-10,9]:
			g.box(dx+3,t+dy,2,2,ink)
			g.box(dx+3,t+dy,1,1,Color("ffd385"))
	for side in [-1,1]:
		var y=t+side*15
		g.box(x-2,y-2,118,6,ink)
		g.box(x-1,y-1,116,3,bark)
		g.box(x-1,y-1,116,1,Color("f8be72"))
		for i in 5:
			var p=Vector2(x+1+i*28,y)
			g.bar(p,8,10,ink)
			g.bar(p,6,8,timber)
			g.bar(p+Vector2(0,1),6,3,shadow)
			g.bar(p-Vector2(0,3),6,2,Color("efb870"))
			if i!=0 and i!=4:continue
			var a=p-Vector2(0,8)
			lamps.append(a)
			g.bar(a,9,10,ink)
			g.bar(a,7,8,Color("cf6c36"))
			g.bar(a,5,6,g.GOLD)
			g.bar(a,3,4,Color("fff7bb"))
			g.bar(a-Vector2(0,5),11,2,ink)
			g.bar(a-Vector2(0,7),7,2,Color("355576"))
			g.bar(a-Vector2(0,9),3,2,g.GOLD)

func build(g,level):
	if floor_map:return
	rand.seed=7001
	var old=g.frame
	g.frame=Image.create(1280,720,false,Image.FORMAT_RGBA8)
	var source=g.floor_art
	g.box(0,24,640,256,Color("60b657"))
	for i in 106:
		var p=Vector2(span(-36,638),span(24,281))
		var col=[Color("54ab58"),Color("319257"),Color("8ccc51"),Color("5ab853"),Color("72c251")][i%5]
		for j in span(3,8):
			g.box(p.x+j*4,p.y-j*3,span(13,26),3,col)
	for j in 210:
		var x=span(20,620)
		var y=span(46,255)
		for i in 3:
			var h=span(2,6)
			g.box(x+3*i,y,2,h,Color("23734d"))
			g.box(x+3*i,y-1,2,h-1,Color("ccea56") if j%3 else Color("95dc65"))
			if i<2 and j%5==0:
				g.box(x+3*i-1,y-1,4,3,Color("ff95bd") if j%10 else g.WHITE)
				g.dot(Vector2(x+3*i,y),Color("fff18c"),1)
	# Keep the original portal, tree and frame of woodland intact.
	for r in [Rect2i(0,48,1280,59),Rect2i(0,498,1280,62),Rect2i(0,48,52,512),Rect2i(1224,48,56,512),Rect2i(0,239,128,145),Rect2i(1104,230,176,156)]:
		g.frame.blit_rect(source,r,r.position)
	for key in level.road:
		if key.x==1 or key.x==18:continue
		var mask=0
		for k in 4:
			if level.road.has(key+[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][k]):mask|=1<<k
		var options=TILES[mask]
		var from=options[span(0,options.size()-1)]*64+Vector2i(0,48)
		var to=Vector2i(key)*64+Vector2i(0,48)
		g.frame.blit_rect(source,Rect2i(from,Vector2i(64,64)),to)
	# Matching boulders mark the unavailable sites at the edge of the road.
	for key in Map.STONES+[Vector2(2,3)]:
		var p=Map.center(key)
		g.frame.blit_rect(source,Rect2i(136,135,53,34),Vector2i(p*2)-Vector2i(26,12))
		for i in 3:
			var x=p.x-12+i*4
			g.box(x,p.y+4,2,5,Color("f2d1ac"))
			g.box(x-1,p.y+4-i,4,2,Color("ad4c80"))
			g.box(x,p.y+3-i,2,2,Color("ff9eaa"))
	stream(g)
	bridge(g)
	# Twilight with a silver band near the water.
	var fog=Image.create(1280,8,false,Image.FORMAT_RGBA8)
	for y in range(24,280,4):
		fog.fill(Color(0.10,0.12,0.38,0.19+0.18*pow(absf(y-152.0)/128.0,2)))
		g.frame.blend_rect(fog,Rect2i(0,0,1280,8),Vector2i(0,y*2))
	floor_map=g.frame
	g.frame=floor_map.duplicate()
	moon(g,0.0)
	thumbnail=g.frame.get_region(Rect2i(0,48,1280,512))
	g.frame=old
	thumbnail.resize(800,320,Image.INTERPOLATE_NEAREST)

func moon(g,t):
	# The moon's reflection breaks at the crest of each ripple.
	var cx=shore(67)
	var cy=67
	for y in range(-12,13):
		if y==7 or y==-6:continue
		var a=roundi(sqrt(150-y*y))
		var ripple=roundi(sin(t*1.6+y*0.86)+sin(t*2.5-y*1.38))
		var lit=Color("ffefb5") if y%4 else Color("92dedd")
		for x in range(-a,a+1):
			if (x-5)*(x-5)+(y+4)*(y+4)>124:
				g.box(cx+x+ripple,cy+y,1,1,lit)
	for j in 7:
		var w=roundi(4+3*sin(j+t*2))
		var x=cx-4+roundi(4*cos(t*2-j*0.7))
		g.box(x,cy+14+j*3,w,1,Color("88ccda"))

func draw(g):
	g.frame.blit_rect(floor_map,Rect2i(0,0,1280,720),Vector2i.ZERO)
	var t=g.clock
	for a in sparkles:
		var y=24+floori(fposmod(a[1]+t*18,252))
		if y>109 and y<160:continue
		var x=shore(y)+a[0]+roundi(2*sin(t*2+a[3]))
		var v=sin(t*3+a[3])
		if v>0.1:g.box(x,y,a[2],1,Color("69e5eb") if v<0.98 else g.WHITE)
		if v>0.985:g.box(x+1,y-1,1,4,g.ICE)
	moon(g,t)
	for a in petals:
		var y=24+floori(fposmod(a[1]+t*10,251))
		if y>108 and y<160:continue
		var x=shore(y)+a[0]+roundi(4*sin(t+a[2]))
		g.box(x,y,3,2,Color("e891bd"))
		g.box(x+2,y-1,2,1,Color("ffe6ed"))
	for p in lamps:
		g.glow(p,0)
		g.bar(p,3,3+roundi(sin(t*6+p.x)),Color("fffbba"))
	for j in 27:
		var point=Vector2(23+fposmod(j*79+t*4,592),45+fposmod(j*103,209)+sin(j+t*1.2)*5)
		var f=sin(t*2.4+j*3)
		if f>0:
			g.bar(point,1,3 if f>0.85 else 1,g.WHITE)
			g.bar(point,3 if f>0.7 else 1,1,g.GOLD)
