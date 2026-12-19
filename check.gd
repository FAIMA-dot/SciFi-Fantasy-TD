extends SceneTree
const B=preload("res://battle.gd")
var g

func _initialize():
	call_deferred("check")

func click(p):
	g.render()
	g.click(p)
	g.render()

func snap(tag):
	if OS.has_environment("RIFT_TEST_FRAMES"):
		g.frame.save_png(OS.get_environment("RIFT_TEST_FRAMES")+"/"+tag+".png")

func advance():
	for step in 5400:
		if g.b.phase!="fight":
			g._process(0.02)
			return
		if g.gate_opening>0:
			g._process(0.1)
		else:
			g.b.tick(B.STEP)
	assert(false,"Timeout")

func check():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.reset(true)
	g.muted=true
	var b=g.b
	g.render()
	snap("start")
	click(Vector2(286,310))
	assert(g.choice==0)
	var p=B.center(Vector2(10,2))
	click(p)
	assert(b.phase=="prep" and b.gold==120)
	click(Vector2(420,310))
	assert(g.choice==B.GOLEM)
	var right=B.center(Vector2(6,4))
	click(right)
	assert(b.phase=="fight" and b.at(right).k==B.GOLEM)
	g.action("pause")
	g._process(0.15)
	assert(b.elapsed==0)
	g.action("pause")
	advance()
	assert(b.gold==260 and b.phase=="prep")
	click(right)
	snap("golem")
	click(Vector2(404,299))
	click(Vector2(353,310))
	var mage=B.center(Vector2(10,4))
	click(mage)
	assert(b.phase=="prep" and b.gold==150 and not b.ready_wave())
	snap("mentor")
	click(Vector2(286,310))
	click(B.center(Vector2(14,4)))
	assert(b.ready_wave())
	click(Vector2(550,339))
	advance()
	assert(b.gold==315 and not b.ready_wave())
	click(mage)
	click(Vector2(254,300))
	assert(b.gold==165 and not b.ready_wave())
	click(p)
	click(Vector2(254,300))
	assert(b.gold==15 and b.ready_wave())
	snap("last")
	click(Vector2(550,339))
	advance()
	assert(b.phase=="won" and b.kills==56 and b.gold==435 and b.lives==10)
	print("PASS tutorial through interface. Kills ",b.kills," lives ",b.lives," gold ",b.gold)
	g.finish_delay=2.0
	click(Vector2(300,309))
	b=g.b
	assert(not b.tutorial)
	b.build(p,0)
	b.sell(b.towers[0])
	assert(b.gold==B.START_GOLD)
	b.build(p,0)
	b.start()
	advance()
	assert(b.wave==1 and not g.lesson_waiting())
	b.remaining=7.8
	var before=b.gold
	b.start()
	assert(b.gold==before+8)
	g.reset(false)
	b=g.b
	b.start()
	advance()
	assert(b.lives==4)
	for j in 605:b.tick(B.STEP)
	assert(b.phase=="fight")
	advance()
	assert(b.phase=="lost")
	print("PASS free game. No training pause, full refund, early start, timer and defeat.")
	quit()
