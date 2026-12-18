extends SceneTree
class Simulator extends "res://battle.gd":
	var decisions=[]
	var history=[]
	var alternatives=[]
	func target(t):
		var choices=[]
		for mode in 4:
			t.mode=mode
			var u=super.target(t)
			if u!=null and u not in choices:
				choices.append(u)
		if not choices: return null
		if history.size()<decisions.size():
			var k=decisions[history.size()]
			history.append(k)
			return choices[k]
		for k in range(1,choices.size()): alternatives.append(history+[k])
		history.append(0)
		return choices[0]
func _initialize():
	var b=Simulator.new(false)
	var failed=false
	for k in [1,2]:
		var runs=0
		var failures=[]
		for p in b.cells:
			if not b.allowed(p,k):continue
			b.alternatives=[[]]
			while b.alternatives:
				b.decisions=b.alternatives.pop_back()
				b.history=[]
				b.units.clear()
				b.effects.clear()
				b.towers.clear()
				b.phase="prep"
				b.lives=10
				b.kills=0
				b.gold=900
				b.wave=0
				b.build(p,k)
				b.upgrade(b.towers[0])
				b.start()
				while b.phase=="fight" and b.lives==10:
					b.tick(b.STEP)
				if b.lives==10: failures.append([k,p,b.history])
				b.towers.clear()
				runs+=1
		if failures: failed=true
		print("switches type ",k, " variants ",runs, " solo wins ",failures.size()," ",failures.slice(0,5))
	quit(1 if failed else 0)
