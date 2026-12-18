extends SceneTree
func _initialize():
	call_deferred("verify")

func verify():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.reset(false)
	var b=game.b
	var checked=0
	for row in game.postures.size():
		var bottom=game.postures[row][0].get_region(Rect2i(0,40,60,16)).get_data()
		for pose in game.postures[row]:
			assert(pose.get_size()==Vector2i(60,56))
			assert(bottom==pose.get_region(Rect2i(0,40,60,16)).get_data())
			checked+=1
	for i in 4:
		var small=game.postures[2][i].get_used_rect().size
		var large=game.postures[3][i].get_used_rect().size
		var archer=game.postures[0][i].get_used_rect().size
		assert(large.x>small.x and large.y==small.y and small.y==archer.y)
		for row in [2,3]:
			var sprite=game.postures[row][i]
			for part in [Rect2i(0,0,38,56),Rect2i(40,0,20,56)]:
				var pixels=sprite.get_region(part).get_used_rect()
				assert(pixels.has_area() and pixels.position.y==0)
	for row in [2,3]:
		var idle=game.postures[row][0]
		assert(idle.get_data()!=game.postures[row][1].get_data())
		for pose in game.postures[row]:
			for y in 56:
				for x in 60:
					assert(idle.get_pixel(x,y).a==pose.get_pixel(x,y).a)
	var rewards=[]
	for k in 4:
		b.phase="fight"
		b.pending=[[k,2]]
		b.spawn_time=0
		b.tick(b.STEP)
		var u=b.units[0]
		var gold=b.gold
		u.hp=1
		b.fire(b.dict_tower(Vector2(112,136),0),u)
		assert(b.gold==gold+b.BOUNTY[k])
		rewards.append(b.effects.back().value)
	assert(rewards==[15,10,80,30])
	var balance=b.gold
	game.render()
	assert(balance==b.gold)
	for i in 68: b.tick(b.STEP)
	assert(not b.effects.any(func(f):return f.k==2))
	print("PASS ",checked," poses, fixed bases, statue scale, gold ",rewards)
	quit()
