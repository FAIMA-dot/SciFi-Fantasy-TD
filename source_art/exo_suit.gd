extends SceneTree
# Builds the exo-soldier, row 3 of scouts.png, from the soldier in row 0:
# the same trooper strapped into a powered frame. Steel legs with amber knee
# servos, a power pack on the back with a cyan core, servos on the shoulders.
# The core dims while the exo falls. Row 0 stays the source, so the tool can
# run again after the soldier changes.
#   godot --headless -s source_art/exo_suit.gd
# Frames, 72 x 72 each, drawn in 2 x 2 blocks: march 0-2, death 3-5,
# walking down 6-8, walking up 9-11. The march faces right.
const CELL=36
const OUT=Color("151633")
const STEEL=[Color("2a2a55"),Color("3f3f6a"),Color("55557f"),Color("6a6a94"),Color("7f7faa"),Color("aaaad4")]
const AMBER=Color("ffaa15")
const AMBER_LIT=Color("ffe9a0")
const CORE=[Color("2ad4ff"),Color("e9ffff"),Color("15aaff")]
const CORE_DIM=[Color("3f7fd4"),Color("94d4e9"),Color("2a3f6a")]
const CORE_OFF=[Color("2a3f6a"),Color("3f3f6a"),Color("2a2a55")]

# Per frame: the steel zones (legs), the pack box behind or on the body
# (outline included), the core state, the knee servos and shoulder servos.
const FRAMES=[
	{"legs":[Rect2i(9,28,17,7)],"pack":Rect2i(4,16,6,11),"knees":[Vector2i(13,30),Vector2i(20,30)],"servos":[Vector2i(11,21)]},
	{"legs":[Rect2i(9,28,17,7)],"pack":Rect2i(4,16,6,11),"knees":[Vector2i(12,30),Vector2i(20,31)],"servos":[Vector2i(11,21)]},
	{"legs":[Rect2i(9,28,14,7)],"pack":Rect2i(4,17,6,11),"knees":[Vector2i(13,31),Vector2i(16,30)],"servos":[Vector2i(11,22)]},
	{"legs":[Rect2i(12,28,17,7)],"pack":Rect2i(4,16,6,11),"knees":[Vector2i(21,30)],"servos":[Vector2i(11,21)],"core":1},
	{"legs":[Rect2i(9,29,8,6)],"pack":Rect2i(8,19,5,7),"knees":[],"servos":[],"core":2},
	{"legs":[Rect2i(7,28,9,7)],"pack":Rect2i(14,21,8,5),"knees":[],"servos":[],"core":2},
	{"legs":[Rect2i(12,28,12,7)],"stacks":[Vector2i(9,15),Vector2i(24,15)],"knees":[Vector2i(15,30),Vector2i(20,30)],"servos":[Vector2i(11,21),Vector2i(24,21)]},
	{"legs":[Rect2i(12,28,12,7)],"stacks":[Vector2i(9,16),Vector2i(24,16)],"knees":[Vector2i(15,31),Vector2i(20,30)],"servos":[Vector2i(11,22),Vector2i(24,22)]},
	{"legs":[Rect2i(12,28,12,7)],"stacks":[Vector2i(9,15),Vector2i(24,15)],"knees":[Vector2i(15,30),Vector2i(20,31)],"servos":[Vector2i(11,21),Vector2i(24,21)]},
	{"legs":[Rect2i(12,27,12,8)],"back":Rect2i(14,19,8,8),"knees":[Vector2i(15,30),Vector2i(20,30)],"servos":[Vector2i(12,21),Vector2i(24,21)]},
	{"legs":[Rect2i(11,27,13,8)],"back":Rect2i(14,19,8,8),"knees":[Vector2i(15,31),Vector2i(20,30)],"servos":[Vector2i(11,22),Vector2i(24,22)]},
	{"legs":[Rect2i(11,27,13,8)],"back":Rect2i(14,19,8,8),"knees":[Vector2i(15,30),Vector2i(20,31)],"servos":[Vector2i(11,21),Vector2i(24,21)]}]

var atlas
var art

func _initialize():
	# The file itself, not the imported copy, which may be out of date.
	atlas=Image.load_from_file(ProjectSettings.globalize_path("res://scouts.png"))
	atlas.convert(Image.FORMAT_RGBA8)
	var sheet=Image.create(864,288,false,Image.FORMAT_RGBA8)
	sheet.blit_rect(atlas,Rect2i(0,0,864,mini(216,atlas.get_height())),Vector2i.ZERO)
	for f in 12:
		art=Image.create(CELL,CELL,false,Image.FORMAT_RGBA8)
		build(f,FRAMES[f])
		art.resize(72,72,Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(art,Rect2i(0,0,72,72),Vector2i(f*72,216))
	sheet.save_png(ProjectSettings.globalize_path("res://scouts.png"))
	print("scouts.png: exo-soldier row written")
	quit()

func soldier(f,x,y):
	return atlas.get_pixel(f*72+x*2,y*2)

func put(x,y,c):
	if x>=0 and y>=0 and x<CELL and y<CELL:art.set_pixel(x,y,c)

func empty(x,y):
	return x<0 or y<0 or x>=CELL or y>=CELL or art.get_pixel(x,y).a==0

func steel(c):
	# Light armour plates become dark gunmetal, so the frame stands out
	# against the white armour of the soldier. The outline stays.
	if c.v<0.3:return c
	if c.v>0.88:return STEEL[4] if c.s<0.12 else STEEL[3]
	if c.v>0.72:return STEEL[2]
	if c.v>0.55:return STEEL[1]
	return STEEL[0]

func build(f,d):
	var core=[CORE,CORE_DIM,CORE_OFF][d.get("core",0)]
	# Behind the body: the power pack in profile or its two stacks seen from the front.
	if d.has("pack"):pack(d.pack,core)
	for s in d.get("stacks",[]):stack(s,core)
	for y in CELL:
		for x in CELL:
			var c=soldier(f,x,y)
			if c.a==0:continue
			for zone in d.legs:
				if zone.has_point(Vector2i(x,y)):c=steel(c)
			put(x,y,c)
	# On top of the body seen from behind: the whole pack.
	if d.has("back"):back(d.back,core)
	for k in d.knees:servo(k)
	for s in d.servos:servo(s)

# A block with an outline, drawn only where the body leaves the cell empty.
# Its core glows in a lit housing, an amber hazard band runs along the bottom.
func pack(r,core):
	for y in range(r.position.y,r.end.y):
		for x in range(r.position.x,r.end.x):
			var edge=x==r.position.x or y==r.position.y or x==r.end.x-1 or y==r.end.y-1
			var c=OUT if edge else (STEEL[4] if y==r.position.y+1 else (STEEL[1] if x==r.position.x+1 else STEEL[2]))
			put(x,y,c)
	var mid=Vector2i(r.position.x+r.size.x/2,r.position.y+r.size.y/2-1)
	if r.size.x>=5 and r.size.y>=6:
		lamp(mid,core)
		for x in range(r.position.x+1,r.end.x-1):put(x,r.end.y-2,AMBER if x%2==0 else OUT)
	# An antenna on top of the pack.
	if r.size.y>=8:
		put(r.position.x+1,r.position.y-1,OUT)
		put(r.position.x+1,r.position.y-2,OUT)
		put(r.position.x+1,r.position.y-3,core[0])

func stack(p,core):
	for y in range(p.y,p.y+6):
		for x in range(p.x,p.x+3):
			var edge=x==p.x or x==p.x+2 or y==p.y
			put(x,y,OUT if edge else STEEL[3])
	put(p.x+1,p.y+1,core[0])

func back(r,core):
	for y in range(r.position.y,r.end.y):
		for x in range(r.position.x,r.end.x):
			var edge=x==r.position.x or y==r.position.y or x==r.end.x-1 or y==r.end.y-1
			var c=OUT if edge else (STEEL[4] if y==r.position.y+1 else STEEL[2])
			put(x,y,c)
	lamp(Vector2i(r.position.x+r.size.x/2,r.position.y+r.size.y/2-1),core)
	for x in range(r.position.x+1,r.end.x-1):put(x,r.end.y-2,AMBER if x%2==0 else OUT)

# The core: two by three bright cells in a dark housing.
func lamp(p,core):
	for y in range(p.y-2,p.y+2):
		for x in range(p.x-2,p.x+2):put(x,y,OUT)
	put(p.x-1,p.y-1,core[1])
	put(p.x,p.y-1,core[0])
	put(p.x-1,p.y,core[0])
	put(p.x,p.y,core[0])

func servo(p):
	for x in [p.x,p.x+1]:
		if empty(x,p.y):continue
		put(x,p.y,AMBER)
		if not empty(x,p.y-1):put(x,p.y-1,AMBER_LIT)
