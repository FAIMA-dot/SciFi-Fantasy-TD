extends RefCounted
# Ground of a Fantasy map from the editor, drawn once at viewport scale: the
# meadow of free play, the woodland frame, the author's road from the same road
# tiles, the decor and the Tree on the base cell. The portal is drawn live.
const River=preload("res://river.gd")
const Battle=preload("res://battle.gd")
const MapStore=preload("res://map_store.gd")
# Screen-space rows of the portal and Tree art in the free-play picture: the
# side strips of woodland are rebuilt without them.
const PORTAL=Rect2i(0,239,128,145)
const TREE=Rect2i(1104,230,176,156)
const STONE=Rect2i(136,135,53,34)
# The Tree cut out of the free-play picture (source_art/tree_cutout.gd), and the
# corner it came from there, in screen space: the Tree of the base cell (18, 4).
const TREE_ART=preload("res://ui/tree.png")
const TREE_AT=Vector2i(1123,236)
# Road tiles are 64 screen pixels; the rim of grass along a closed side is
# inside this band.
const RIM=10
var rand=RandomNumberGenerator.new()
var tree_art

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
	strip(g,source,0,52,PORTAL)
	strip(g,source,1224,56,TREE)
	for key in map.road:road_tile(g,source,key,map.road[key])
	for key in map.decor:decor(g,source,key,map.decor[key])
	if map.base!=null:tree(g,map.base)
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

# A woodland strip at the screen edge without the portal or the Tree of the
# free-play picture: its other rows repeat, top to bottom.
func strip(g,source,x,w,art):
	var rows=[]
	for y in range(48,560):
		if y<art.position.y or y>=art.end.y:rows.append(y)
	for i in 512:
		g.frame.blit_rect(source,Rect2i(x,rows[i%rows.size()],w,1),Vector2i(x,48+i))

# The road tile for a cell follows its links. Corners and straights come from the
# free-play picture as they are; forks, crossings and ends are put together from
# its straight tiles: a closed side takes the rim of a tile running along it, an
# open side the end of a tile running across it.
func road_tile(g,source,key,mask):
	var at=Vector2i(key)*64+Vector2i(0,48)
	var options=River.TILES.get(mask)
	if options!=null:
		var from=options[absi(int(key.x)*7+int(key.y)*13)%options.size()]*64+Vector2i(0,48)
		g.frame.blit_rect(source,Rect2i(from,Vector2i(64,64)),at)
		return
	var across=River.TILES[River.LEFT+River.RIGHT][0]*64+Vector2i(0,48)
	var along=River.TILES[River.UP+River.DOWN][0]*64+Vector2i(0,48)
	var inner=Rect2i(across+Vector2i(RIM,RIM),Vector2i(64-2*RIM,64-2*RIM))
	g.frame.blit_rect(source,inner,at+Vector2i(RIM,RIM))
	# Sides in link order: up, right, down, left. The band of a side, in tile space.
	var bands=[Rect2i(0,0,64,RIM),Rect2i(64-RIM,0,RIM,64),Rect2i(0,64-RIM,64,RIM),Rect2i(0,0,RIM,64)]
	for k in 4:
		var open=mask&(1<<k)!=0
		var vertical=k%2==0
		# An open top or bottom comes from the vertical tile, an open side from the
		# horizontal one; a closed side from the tile running along it.
		var tile=along if vertical==open else across
		g.frame.blit_rect(source,Rect2i(tile+bands[k].position,bands[k].size),at+bands[k].position)

func tree(g,base):
	var c=Battle.center(base)
	var shift=Vector2i(roundi(2*(c.x-600.0)),roundi(2*(c.y-168.0)))
	g.oval(c+Vector2(0,13),30,6,Color("3f9e4f"))
	g.oval(c+Vector2(0,13),22,4,Color("319257"))
	if tree_art==null:tree_art=TREE_ART.get_image()
	g.frame.blend_rect(tree_art,Rect2i(Vector2i.ZERO,tree_art.get_size()),TREE_AT+shift)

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
