extends SceneTree
const B=preload("res://battle.gd")

func _initialize():
	verify_waves()
	var won=0
	for spot in B.LESSON_CELLS[3]:
		for pick in [0,2,3]:
			var b=B.new(true)
			assert(b.gold==210 and not b.ready_wave())
			b.build(B.center(Vector2(10,2)),0)
			assert(b.gold==120 and b.phase=="prep")
			b.build(B.center(Vector2(5,4)),2)
			assert(b.gold==20 and b.phase=="fight")
			run_wave(b)
			assert(b.phase=="prep" and b.wave==1 and b.kills==6 and b.gold==260)
			b.build(B.center(Vector2(10,4)),1)
			assert(b.phase=="prep" and b.gold==150 and not b.ready_wave())
			b.build(B.center(spot),0)
			assert(b.gold==60 and b.ready_wave())
			b.start()
			run_wave(b)
			assert(b.phase=="prep" and b.wave==2 and b.kills==27 and b.gold==315)
			assert(not b.can_upgrade(b.towers[1]) and not b.ready_wave())
			b.upgrade(b.towers[pick])
			assert(b.gold==165 and not b.ready_wave())
			b.upgrade(b.towers[{0:2,2:3,3:0}[pick]])
			assert(b.gold==15 and b.ready_wave())
			b.start()
			run_wave(b)
			print(spot," upgrade ",pick," ",b.phase," kills ",b.kills," lives ",b.lives," gold ",b.gold)
			if b.phase=="won" and b.kills==56 and b.lives==10 and b.gold==435:won+=1
	print("Tutorial perfect outcomes ",won,"/9")
	quit(0 if won==9 else 1)

func run_wave(b):
	for i in 5400:
		if b.phase!="fight":return
		b.tick(B.STEP)
	assert(false,"Timeout")

func verify_waves():
	for w in 3:
		var b=B.new(false)
		b.wave=w
		b.start()
		var seen=[0,0,0]
		var spawn=[]
		for step in 1600:
			if not b.pending:break
			var n=b.pending.size()
			b.tick(B.STEP)
			if b.pending.size()==n:continue
			var u=b.units.back()
			assert(u.hp==[50,48,1050][u.k])
			if u.k==0:
				var i=seen[0]
				assert(step==180*(i/3)+12*(i%3))
				assert(u.member==i%3)
				spawn.append(step)
			seen[u.k]+=1
		assert(seen==[[6,0,0],[9,12,0],[12,16,1]][w])
		print("Wave ",w+1," units ",seen," soldier ticks ",spawn)
