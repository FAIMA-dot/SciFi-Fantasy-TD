extends RefCounted
# Ground of a Fantasy map from the editor, drawn once at viewport scale: the
# meadow of free play, the woodland frame, the author's road from the same road
# tiles, the decor, and the portal and the Tree moved to the rows the author chose.
const River=preload("res://river.gd")
const Battle=preload("res://battle.gd")
const MapStore=preload("res://map_store.gd")
# Screen-space rows of the portal and Tree art in the free-play picture (row 4).
const PORTAL=Rect2i(0,239,128,145)
const TREE=Rect2i(1104,230,176,156)
const STONE=Rect2i(136,135,53,34)
var rand=RandomNumberGenerator.new()

func span(a,b):
	return rand.randi_range(a,b)

func build(g,map):
	rand.seed=5003
	var old=g.frame
	g.frame=Image.create(1280,720,false,Image.FORMAT_RGBA8)
	var source=g.floor_art
	grass(g)
	g.frame.blit_rect(source,Rect2i(0,48,1280,59),Vector2i(0,48))
	g.frame.blit_rect(source,Rect2i(0,498,1280,62),Vector2i(0,498))
	var portal_dy=(map.portal-4)*64
	var tree_dy=(map.base-4)*64
	strip(g,source,0,52,PORTAL,portal_dy)
	strip(g,source,1224,56,TREE,tree_dy)
	g.frame.blit_rect(source,PORTAL,PORTAL.position+Vector2i(0,portal_dy))
	g.frame.blit_rect(source,TREE,TREE.position+Vector2i(0,tree_dy))
	var cells=map.road.duplicate()
	cells[MapStore.portal_cell(map)]=true
	cells[MapStore.base_cell(map)]=true
	for key in map.road:road_tile(g,source,key,cells)
	for key in map.decor:decor(g,source,key,map.decor[key])
	var ground=g.frame
	g.frame=old
	return ground

# The meadow under everything: the same grass, tufts and flowers as the
# Moon Crossing, from a fixed seed so editing never reshuffles the ground.
func grass(g):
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

# A woodland strip at the screen edge with a gap where the portal or the Tree
# now stands. Rows outside the gap come from the strip, top to bottom.
func strip(g,source,x,w,art,dy):
	var rows=[]
	for y in range(48,560):
		if y<art.position.y or y>=art.end.y:rows.append(y)
	var i=0
	for y in range(48,560):
		if y>=art.position.y+dy and y<art.end.y+dy:continue
		g.frame.blit_rect(source,Rect2i(x,rows[i%rows.size()],w,1),Vector2i(x,y))
		i+=1

# The road tile for a cell follows its neighbours. A dead end or a fork (the
# editor marks them) borrows a straight tile so the picture stays readable.
func road_tile(g,source,key,cells):
	var mask=0
	for k in 4:
		if cells.has(key+[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][k]):mask|=1<<k
	var options=River.TILES.get(mask)
	if options==null:
		var vertical=(mask&(River.UP|River.DOWN))!=0 and (mask&(River.LEFT|River.RIGHT))==0
		options=River.TILES[River.UP+River.DOWN if vertical else River.LEFT+River.RIGHT]
	var from=options[absi(int(key.x)*7+int(key.y)*13)%options.size()]*64+Vector2i(0,48)
	g.frame.blit_rect(source,Rect2i(from,Vector2i(64,64)),Vector2i(key)*64+Vector2i(0,48))

func decor(g,source,key,kind):
	var p=Battle.center(key)
	match kind:
		"stone":
			# The boulder of the free-play meadow with a ring of flowers.
			g.frame.blit_rect(source,STONE,Vector2i(p*2)-Vector2i(26,12))
			for i in 3:
				var x=p.x-12+i*4
				g.box(x,p.y+4,2,5,Color("f2d1ac"))
				g.box(x-1,p.y+4-i,4,2,Color("ad4c80"))
				g.box(x,p.y+3-i,2,2,Color("ff9eaa"))
		"bush":
			g.oval(p+Vector2(0,7),14,4,Color("1d4a3a"))
			g.oval(p+Vector2(-6,2),8,7,Color("23734d"))
			g.oval(p+Vector2(6,1),8,8,Color("23734d"))
			g.oval(p+Vector2(-5,0),7,6,Color("319257"))
			g.oval(p+Vector2(5,-1),7,7,Color("319257"))
			g.oval(p+Vector2(0,-5),8,6,Color("3f9e4f"))
			g.oval(p+Vector2(-2,-8),4,2,Color("8ccc51"))
			g.oval(p+Vector2(6,-3),3,2,Color("72c251"))
			for berry in [Vector2(-7,1),Vector2(3,-6),Vector2(8,3),Vector2(-1,4)]:
				g.bar(p+berry,2,2,Color("d0405e"))
				g.dot(p+berry+Vector2(-0.5,-0.5),Color("ff9eaa"))
		"flowers":
			var seed=int(key.x)*31+int(key.y)*17
			for i in 6:
				var q=p+Vector2(((seed+i*29)%21)-10,((seed*3+i*17)%19)-9)
				g.box(q.x,q.y+1,1,3,Color("23734d"))
				var petal=[Color("ff95bd"),g.WHITE,Color("ffd35a"),Color("df72b5")][(seed+i)%4]
				g.box(q.x-1,q.y-1,3,3,petal)
				g.dot(q,Color("fff18c") if petal!=Color("ffd35a") else Color("c3693a"))
