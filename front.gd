extends RefCounted

const KEYS=["lesson","free","campaign","editor","options","exit"]
const WIDTH=208
var clock=0.0
var focus=0
var pressed=-1
var wait=0.0
var valley
var logo
var left=[]
var right=[]
var tabs=[]
var last_mouse=Vector2(-500,-500)
var step=-1
# Kind, fixed ground point, zoom and starting phase (seconds).
const FORMATION=[
	[0,168,216,2.25,0.10],[2,68,237,3.85,0.04],
	[0,148,286,3.0,0.21],[0,54,302,2.6,0.03],
	[1,97,317,2.35,0.03],[1,178,311,2.2,0.10]]
var march=[]


func enlarged(img):
	img.resize(2*img.get_width(),2*img.get_height(),Image.INTERPOLATE_NEAREST)
	return img

func _init():
	valley=enlarged(preload("res://ui/valley.png").get_image())
	logo=enlarged(preload("res://ui/logo.png").get_image())
	var sci=preload("res://ui/sci.png").get_image()
	var fantasy=preload("res://ui/fantasy.png").get_image()
	for i in 32:
		var rect=Rect2i((i%8)*224,(i/8)*224,224,224)
		left.append(enlarged(sci.get_region(rect)))
		right.append(enlarged(fantasy.get_region(rect)))
	var sheet=preload("res://ui/tabs.png").get_image()
	for i in 4:
		for j in 3:
			tabs.append(enlarged(sheet.get_region(Rect2i(WIDTH*j,40*i,WIDTH,40))))

func enter():
	clock=0
	focus=0
	pressed=-1
	wait=0
	step=-1
	last_mouse=Vector2(-500,-500)

# Six tabs under the logo: the logo sits 8 px higher than with five.
func row_y(i):
	return 142+36*i+roundi(12*(1-smoothstep(0,0.36,clock-0.07*i)))

func hover(g,i):
	if i!=focus and pressed<0:
		focus=i
		g.play(20)

func choose(g,i):
	if pressed>=0: return
	pressed=i
	focus=i
	wait=0.115
	g.play(21)
	if i<4: g.play(29)
	if i==4: g.play(22)

func advance(g,delta):
	clock+=delta
	if pressed>=0:
		wait-=delta
		if wait<=0:
			var id=KEYS[pressed]
			pressed=-1
			g.enter_mode(id)
			return
	if g.settings_open or g.choosing or g.briefing or g.chapters_open or g.library: return
	var foot=floori(clock*2.5)
	if step!=foot:
		step=foot
		g.play(23,128 if foot%2 else 512)
	var mouse=g.get_local_mouse_position()/2.0
	if mouse!=last_mouse:
		last_mouse=mouse
		for i in KEYS.size():
			if Rect2(220,row_y(i),200,34).has_point(mouse):
				hover(g,i)

# Same corner treatment as the other menu characters, applied once to
# the game's own walk frames. Each source pixel occupies a 2x2 block.
func menu_frame(img):
	var out=img.duplicate()
	for y in range(2,70,2):
		for x in range(2,70,2):
			var l=img.get_pixel(x-2,y)
			var r=img.get_pixel(x+2,y)
			var u=img.get_pixel(x,y-2)
			var d=img.get_pixel(x,y+2)
			if l==r or u==d: continue
			if l==u: out.set_pixel(x,y,l)
			if r==u: out.set_pixel(x+1,y,r)
			if l==d: out.set_pixel(x,y+1,l)
			if r==d: out.set_pixel(x+1,y+1,r)
	return out

func draw_squad(g):
	if march.is_empty():
		for unit in FORMATION:
			var frames=[]
			var size=roundi(72*unit[3])
			for col in 3:
				var frame=menu_frame(g.poses[0].get_region(Rect2i(col*72,unit[0]*72,72,72)))
				frame.resize(size,size,Image.INTERPOLATE_NEAREST)
				frames.append(frame)
			march.append(frames)
	for i in FORMATION.size():
		var unit=FORMATION[i]
		var k=unit[0]
		var distance=(clock+unit[4])*g.Battle.SPEED[k]
		var img=march[i][g.march_frame(k,distance)]
		g.stamp(img,Vector2(unit[1],unit[2]-17*unit[3]))

func draw(g):
	var dst=g.frame
	dst.blit_rect(valley,Rect2i(0,0,1280,720),Vector2i.ZERO)
	for j in 70:
		var x=fposmod((j+0.4)*974/70.0+clock*(9 if j%2 else -8),640)
		var y=fposmod(j*123-clock*(j%6+5),360)
		var p=Vector2(x,y).round()
		if y<170 and j%7==0:
			g.bar(p,3,1,g.GOLD)
			g.bar(p,1,3,g.GOLD)
		else:
			g.bar(p,1+j%2,1,g.ICE if x<320 else g.MINT)
	var f=floori(clock*20)%32
	for pair in [[left[f],0],[right[f],416]]:
		dst.blend_rect(pair[0],Rect2i(0,0,448,448),Vector2i(2*pair[1],224))
	draw_squad(g)
	var dy=roundi(-29*(1-smoothstep(0,0.43,clock))+sin(clock*1.96)*1.6)-8
	dst.blit_rect_mask(logo,logo,Rect2i(0,0,1280,312),Vector2i(0,2*dy))
	for i in 5:
		var a=fposmod(clock*1.25+i*0.42,3)
		var r=roundi(maxf(0,1-absf(a-0.21)*5)*7)
		if r>0:
			var p=Vector2([247,377,320,247,418][i],[12,44,46,82,106][i]+dy)
			g.bar(p,r*2+1,1,g.WHITE)
			g.bar(p,1,r*2+1,g.WHITE)
	g.buttons.clear()
	if g.library:
		g.map_library()
		return
	if g.chapters_open:
		g.chapter_list()
		return
	if g.briefing:
		g.chapter_panel()
		return
	if g.choosing:
		g.draw_factions()
		return
	if g.settings_open:
		g.audio_panel()
		return
	for i in KEYS.size():
		var y=row_y(i)
		var state=2 if pressed==i else (1 if i==focus else 0)
		var img=tabs[3*[0,1,0,0,2,3][i]+state]
		dst.blit_rect_mask(img,img,Rect2i(0,0,416,80),Vector2i(432,(y-3)*2))
		if i==2:label_tab(g,img,y-3,state,"КАМПАНИЯ",false)
		if i==3:label_tab(g,img,y-3,state,"РЕДАКТОР",true)
		g.buttons.append([Rect2(220,y,200,34),KEYS[i]])
		if i==focus:
			for d in [-1,1]:
				var x=320+d*(109+roundi(2*sin(clock*7)))
				for j in 7:
					g.box(x+d*j,y+15-j,1,2*j+1,g.GOLD if j>0 else g.INK)
	if pressed in [0,1,2,3]:
		var k=1-wait/0.115
		for i in 18:
			var p=Vector2(320,row_y(pressed)+15)+Vector2.from_angle(i*TAU/18)*Vector2(130,40)*k
			g.dot(p,g.GOLD if p.x>320 else g.ICE,2)

# Use the same frame, palette, letter height and three button states as the atlas.
# The campaign shows crossed swords, the editor a map sheet with a pencil.
func label_tab(g,img,y,state,word,editor):
	for j in range(8,31):
		g.box(238,y+j,164,1,img.get_pixel(90,2*j))
	var lit=[Color("98c3ee"),g.GOLD,Color("ffc746")][state]
	var face=[Color("dce8ff"),g.WHITE,Color("fffbe1")][state]
	var edge=[Color("122041"),Color("073433"),Color("795637")][state]
	var off=2 if state==2 else 0
	if editor:
		g.trim(240,y+11+off,17,14,lit)
		for j in 3:g.box(243+4*j,y+14+off,1,8,lit.darkened(0.35))
		for j in 2:g.box(241,y+16+4*j+off,15,1,lit.darkened(0.35))
		g.segment(Vector2(262,y+9+off),Vector2(252,y+19+off),face,2)
		g.dot(Vector2(250,y+21+off),lit,2)
	else:
		for side in [-1,1]:
			var a=Vector2(248+side*7,y+11+off)
			var z=Vector2(248-side*6,y+24+off)
			g.segment(a,z,lit,2)
			g.segment(z+Vector2(side*3,-5),z+Vector2(side*5,-3),lit,2)
			g.dot(a,face,2)
	for layer in [1,0]:
		var x=280
		for ch in word:
			for row in 7:
				var bits=g.GLYPHS[ch].substr(2*row,2).hex_to_int()
				for col in 5:
					if bits & (16>>col):
						g.box(x+2*col+layer,y+12+2*row+off+layer,2,2,face if not layer else edge)
			x+=12
