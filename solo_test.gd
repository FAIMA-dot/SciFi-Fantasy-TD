extends SceneTree
const B=preload("res://battle.gd")
func _initialize():
	var b=B.new(false)
	var waves=[0,1,2]
	if OS.get_cmdline_user_args(): waves=[int(OS.get_cmdline_user_args()[0])]
	var failures=[]
	var runs=0
	for wave in waves:
		for k in [1,2]:
			for lv in 2:
				var peak=0
				var distribution={}
				for p in b.cells:
					if not b.allowed(p,k): continue
					for mode in 4:
						b.towers.clear()
						b.effects.clear()
						b.units.clear()
						b.volleys.clear()
						b.rubble.clear()
						b.lives=10
						b.gold=900
						b.kills=0
						b.wave=wave
						b.phase="prep"
						b.elapsed=0
						b.build(p,k)
						var t=b.towers[0]
						if lv: b.upgrade(t)
						assert(t.lv==lv)
						t.mode=mode
						b.start()
						# Every case is independent. Stop after the first escape.
						while b.phase=="fight" and b.lives==10:
							b.tick(B.STEP)
						if b.lives==10:
							failures.append([wave+1,k,lv+1,p,mode])
						runs+=1
						peak=maxi(b.kills,peak)
						distribution[b.kills]=distribution.get(b.kills,0)+1
						b.towers.clear()
				print("wave ",wave+1," tower ",k," lv ",lv+1," max before leak ",peak," distribution ",distribution)
				if failures: print("failed cases ",failures.size()," ",failures.slice(-4))
	print("Solo clears ",failures.size()," of ",runs)
	quit(1 if failures else 0)
