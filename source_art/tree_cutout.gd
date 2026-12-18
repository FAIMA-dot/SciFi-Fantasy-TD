extends SceneTree
# The Tree of the meadow as a sprite of its own, for maps from the editor where
# the Tree can stand on any cell. Cut from clearing.png: the grass and the road
# around it are flood-filled away from the edges of the box, then only the piece
# joined to the heart is kept.
# Run from project root: godot --headless -s source_art/tree_cutout.gd
# Prints the sprite's top-left corner in clearing.png; meadow.gd uses it.
const BOX=Rect2i(1100,170,180,180)
const HEART=Vector2i(100,110)

func ground(c):
	if c.a<0.1:return true
	if c.g>c.r and c.g>=c.b*0.95:return true
	# Sand of the road: warm and bright.
	return c.r>c.g and c.g>c.b and c.g>c.r*0.62 and c.r>0.75

func _initialize():
	var field=load("res://clearing.png").get_image()
	field.convert(Image.FORMAT_RGBA8)
	var img=field.get_region(BOX)
	var w=img.get_width()
	var h=img.get_height()
	var seen={}
	var stack=[]
	for x in w:
		stack.append(Vector2i(x,0))
		stack.append(Vector2i(x,h-1))
	for y in h:
		stack.append(Vector2i(0,y))
		stack.append(Vector2i(w-1,y))
	while stack:
		var p=stack.pop_back()
		if p.x<0 or p.y<0 or p.x>=w or p.y>=h or seen.has(p):continue
		if not ground(img.get_pixelv(p)):continue
		seen[p]=true
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:stack.append(p+d)
	for p in seen:img.set_pixelv(p,Color(0,0,0,0))
	# Keep the piece joined to the heart: drops the neighbour trunk and road crumbs.
	var keep={}
	var todo=[HEART]
	while todo:
		var p=todo.pop_back()
		if p.x<0 or p.y<0 or p.x>=w or p.y>=h or keep.has(p) or img.get_pixelv(p).a<0.1:continue
		keep[p]=true
		for dx in [-1,0,1]:
			for dy in [-1,0,1]:todo.append(p+Vector2i(dx,dy))
	for x in w:
		for y in h:
			if x<20 or not keep.has(Vector2i(x,y)):img.set_pixel(x,y,Color(0,0,0,0))
	# The road's upper rim touches the crown on the left: drop runs a few pixels tall.
	for x in 45:
		var y=0
		while y<h:
			if img.get_pixel(x,y).a<0.1:
				y+=1
				continue
			var z=y
			while z<h and img.get_pixel(x,z).a>=0.1:z+=1
			if z-y<=4:
				for q in range(y,z):img.set_pixel(x,q,Color(0,0,0,0))
			y=z
	var used=img.get_used_rect()
	img.get_region(used).save_png("res://ui/tree.png")
	print("tree sprite ",used.size," at ",BOX.position+used.position," of clearing.png")
	quit()
