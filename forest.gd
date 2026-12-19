extends "res://pixels.gd"
const Battle=preload("res://battle.gd")
var b
const Crossing=preload("res://crossing.gd")
const Viaduct=preload("res://viaduct.gd")
const Thicket=preload("res://thicket.gd")
var river=preload("res://river.gd").new()
var grove=preload("res://grove.gd").new()
var floor_art
var glows=[]
var gate_opening=0.0
var gates
var cell_tint=Image.create(60,60,false,Image.FORMAT_RGBA8)
# Built-in maps keep the portal in column 1 and the base in column 18; the
# Neon Viaduct moves them along the edges. A map from the editor can put each of
# them on any cell, centred on it; the art follows by these offsets from the
# places drawn on the built-in maps. The editor shows its draft through `stage`.
var custom_floor=null
var stage=null
var heart:
	get:return Vector2(602,162)+base_offset()

func editor_cells():
	if stage!=null:return stage
	if b.get("map")!=null:return [b.map.portal,b.map.base]
	if b.get("portal_cell")!=null:return [b.portal_cell,b.base_cell]
	return [null,null]

func portal_offset():
	var cells=editor_cells()
	if cells[0]!=null:
		var c=Battle.center(cells[0])
		return Vector2(c.x-(45.0 if city else 40.0),c.y-168.0)
	return Vector2(0,b.path.get_point_position(0).y-168.0)

func base_offset():
	var cells=editor_cells()
	if cells[1]!=null:
		var c=Battle.center(cells[1])
		return Vector2(c.x-(602.0 if city else 600.0),c.y-168.0)
	return Vector2(0,b.path.get_point_position(b.path.point_count-1).y-168.0)

func make_forest():
	cell_tint.fill(Color("00443377"))
	gates=preload("res://ui/rift.png").get_image()
	gates.resize(1920,1280,Image.INTERPOLATE_NEAREST)
	var field=preload("res://clearing.png").get_image()
	field.convert(Image.FORMAT_RGBA8)
	frame.blit_rect(field,Rect2i(0,0,1280,512),Vector2i(0,48))
	floor_art=frame.duplicate()
	for i in 3:
		var im=Image.create(60,60,false,Image.FORMAT_RGBA8)
		for x in 60:
			for y in 60:
				var v=maxf(0,1-Vector2(x-30,y-30).length()/30)
				var c=[ICE,GOLD,RED][i]
				c.a=0.65*v*v
				im.set_pixel(x,y,c)
		im.resize(120,120,Image.INTERPOLATE_NEAREST)
		glows.append(im)
# In the deep forest the portal and the Tree shine as dimly as the light there.
func in_grove():
	return b!=null and b is Thicket

func glow(p,idx):
	frame.blend_rect((grove.dim_glows(glows) if in_grove() else glows)[idx],Rect2i(0,0,120,120),Vector2i(p*2)-Vector2i(60,60))
func forest():
	if in_grove():
		grove.draw(self)
		gate()
		heart_light()
		return
	if b.campaign:
		river.draw(self)
		gate()
		heart_light()
		return
	var ground=custom_floor if b.get("map")!=null and custom_floor!=null else floor_art
	frame.blit_rect(ground,Rect2i(0,0,1280,720),Vector2i.ZERO)
	for y in [48,558]:
		for x in range(2,1240,40):
			var drift=roundi(1.2*sin(clock*2.3+x*0.025+y))
			frame.blit_rect(ground,Rect2i(x+drift,y,40,14),Vector2i(x,y))
	for i in 28:
		var p=Vector2(fposmod(53*i+clock*9,640),fposmod(i*38+clock*5,260)+20+sin(clock+i)*6)
		if i%3==0:
			bar(p,3,2,Color("cee665"))
			dot(p+Vector2.RIGHT,Color("60a748"))
		elif sin(clock*2+i)>0:
			dot(p,WHITE,2)
			dot(p+Vector2.UP*2,GOLD)
	gate()
	heart_light()

func heart_light():
	glow(heart+Vector2(0,4+2*sin(clock*3)),0)
	for i in 10:
		var t=fposmod(clock*10+i*17,52)
		bar(heart+Vector2(sin(i*16)*33+sin(clock+i)*6,t-24),3,2,Color("ffbad8"))

func gate_index():
	if gate_opening>0:
		return 40+clampi(floori(12*(1.0-gate_opening/0.28)),0,11)
	var anticipation=-1
	if b.phase=="fight" and b.pending:
		var heavy=b.pending[0][0]==2
		var span=0.44 if heavy else 0.28
		if b.spawn_time<=span:
			anticipation=(68 if heavy else 40)+clampi(floori(12*(1-b.spawn_time/span)),0,11)
	for i in range(b.effects.size()-1,-1,-1):
		var fx=b.effects[i]
		if fx.k!=5: continue
		var age=0.6-fx.ttl
		if age<0.512 and (age<0.17 or anticipation<0):
			return (80 if fx.heavy else 52)+clampi(floori(age/0.032),0,15)
		break
	if anticipation>=0: return anticipation
	return floori(clock*17.2)%40

func gate():
	var i=gate_index()
	var at=(portal_offset()*2).round()
	frame.blend_rect(grove.dim_gates(gates) if in_grove() else gates,Rect2i((i%12)*160,(i/12)*160,160,160),Vector2i(int(at.x),228+int(at.y)))

# Foliage drawn over the walking enemies, after their bodies and before their
# health meters. Only the deep forest has it.
func canopy():
	if in_grove():grove.canopy(self)
