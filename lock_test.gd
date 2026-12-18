extends SceneTree
# A tower must not fire while its construction animation plays (BUILD_LOCK),
# even with an enemy right next to it. Both factions, every tower type.
const B=preload("res://battle.gd")
const C=preload("res://city_battle.gd")

func _initialize():
	for sci in [false,true]:
		for k in 3:check(sci,k)
	print("PASS build lock %.2f s for all six towers"%B.BUILD_LOCK)
	quit()

func check(sci,k):
	var b=C.new(false) if sci else B.new(false)
	b.gold=5000
	b.start()
	# Let the first enemy walk in, then build the tower on the best cell next to it.
	for i in 60*8:
		b.tick(B.STEP)
	assert(b.units.size()>0)
	var u=b.units[0]
	var best=null
	for p in b.cells:
		if b.allowed(p,k) and (best==null or p.distance_to(u.p)<best.distance_to(u.p)):best=p
	b.build(best,k)
	var t=b.towers.back()
	assert(t.ready_at==b.visual_time+B.BUILD_LOCK)
	var damage=b.total_damage
	var steps=0
	while true:
		b.tick(B.STEP)
		steps+=1
		if b.visual_time>=t.ready_at:break
		assert(not t.has("last_shot") or t.last_shot<0,"fired during construction")
		assert(b.total_damage==damage)
	assert(steps==ceili(B.BUILD_LOCK/B.STEP))
	# Right after construction the tower opens fire.
	var fired=false
	for i in 60*2:
		b.tick(B.STEP)
		if t.has("last_shot") and t.last_shot>=0:
			fired=true
			break
	assert(fired,"no shot after construction")
