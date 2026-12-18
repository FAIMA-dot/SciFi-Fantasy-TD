extends SceneTree
const Battle=preload("res://battle.gd")
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.reset(false)
	var sim=g.b
	var checks=0
	for dx in 3:
		for dy in 3:
			var shape=Vector2i(dx+1,dy+1)
			sim.spans[0]=shape
			var found=false
			for pos in sim.cells:
				if not sim.allowed(pos,0):
					continue
				found=true
				sim.gold=1000
				sim.build(pos,0)
				var t=sim.at(pos)
				assert(t!=null and t.occupied.size()==shape.x*shape.y)
				sim.upgrade(t)
				assert(t.lv==1 and t.span==Vector2(shape))
				for cell in t.occupied:
					assert(sim.at(cell)==t and not sim.allowed(cell,1))
				sim.sell(t)
				assert(sim.fits(pos,shape))
				break
			assert(found)
	sim.spans[0]=Vector2i.ONE
	assert(not sim.fits(Vector2(112,136),Vector2i(2,2)))
	for a in 4:
		for z in 4:
			for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				var point=Vector2(208,136)
				var t=sim.dict_tower(point,a%2)
				var u=sim.dict_tower(point+d*32,z%2)
				t.lv=a/2
				u.lv=z/2
				g.frame.fill(Color.TRANSPARENT)
				g.draw_structure(t,false)
				g.charge(t)
				var rect=Rect2i(Vector2i(point*2)-Vector2i(30,30),Vector2i(60,60))
				assert(rect.encloses(g.frame.get_used_rect()))
				var first=g.frame.get_region(rect).get_data()
				g.draw_structure(u,false)
				g.charge(u)
				assert(first==g.frame.get_region(rect).get_data())
				checks+=1
	for key in sim.road:
		if int(key.x) in [1,18]: continue
		var pos=Vector2i(Battle.center(key)*2)
		var color=g.floor_art.get_pixelv(pos)
		assert(color.r>color.g and color.g>color.b, str(key))
	g.action("mute")
	g.render()
	assert(g.settings_open and g.paused)
	g.action("back")
	assert(not g.paused)
	print("PASS footprints 9, adjacent pairs ",checks,", road clearance and sound menu")
	quit()
