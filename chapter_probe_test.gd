extends SceneTree
# Balance probe for campaign chapters. Not a pass/fail test.
# Plays a chapter with many random but sensible plans and prints the star
# distribution. Compare a new chapter with an existing one of similar rank.
#   godot --headless -s chapter_probe_test.gd -- crossing 1 25
#   godot --headless -s chapter_probe_test.gd -- viaduct 1 25
# Arguments: chapter script name, seed, number of games. Games with three
# stars print their plan in the format of viaduct_test.gd PLAN.
const STEP=1.0/60

func sci(b):
	return b.has_method("wave_schedule")

func price(b,k):
	return b.PRICING[k] if sci(b) else b.PRICES[k]

func up_cost(b,t):
	return b.costs[t.k] if sci(b) else b.UPGRADE[t.k]

# Seven best-covered sites per tower type. The bot builds only there.
func sites(b):
	var result=[[],[],[]]
	for k in 3:
		var scored=[]
		var r=b.reach[k][0] if sci(b) else b.RANGES[k][0]
		for p in b.cells:
			if b.allowed(p,k):scored.append([b.covered(b.pivot(p,b.spans[k]),r),p])
		scored.sort()
		scored.reverse()
		for s in scored.slice(0,7):result[k].append(s[1])
	return result

# Pick a step: build (40% turret/archer, 30% second, 30% third type) or,
# with three towers or more, upgrade a random tower in 40% of cases.
# A step waits until it is affordable. A wave starts once the step is not.
func play(b,rng):
	var where=sites(b)
	var plan=[]
	var intent=null
	for guard in 400000:
		if b.phase in ["won","lost"]:break
		if intent==null:
			var plain=b.towers.filter(func(t):return t.lv==0)
			if plain and b.towers.size()>=3 and rng.randf()<0.4:
				intent=["u",plain[rng.randi_range(0,plain.size()-1)]]
			else:
				var r=rng.randf()
				var k=0 if r<0.4 else (1 if r<0.7 else 2)
				var free=where[k].filter(func(p):return b.allowed(p,k))
				intent=["b",k,free[rng.randi_range(0,free.size()-1)]] if free else ["skip"]
		if intent[0]=="b":
			if not b.allowed(intent[2],intent[1]):
				intent=null
				continue
			if b.gold>=price(b,intent[1]):
				b.build(intent[2],intent[1])
				plan.append(intent)
				intent=null
				continue
		elif intent[0]=="u":
			if intent[1] not in b.towers:
				intent=null
				continue
			if b.gold>=up_cost(b,intent[1]):
				plan.append(["u",b.towers.find(intent[1])])
				b.upgrade(intent[1])
				intent=null
				continue
		else:
			intent=null
		if b.phase=="prep":b.start()
		b.tick(STEP)
	return plan

func _initialize():
	var args=OS.get_cmdline_user_args()
	var chapter=args[0]
	var seed0=int(args[1])
	var count=int(args[2])
	var stars=[0,0,0,0]
	var lives=0
	var lost_at=[]
	for i in count:
		var rng=RandomNumberGenerator.new()
		rng.seed=seed0*1000+i
		var b=load("res://"+chapter+".gd").new()
		var plan=play(b,rng)
		stars[b.rating()]+=1
		lives+=b.lives
		if b.phase=="lost":lost_at.append(b.wave+1)
		if b.rating()==3:print("THREE STARS seed ",seed0*1000+i," plan ",plan)
	print("RESULT ",chapter," stars 0-3 ",stars," average lives ",float(lives)/count," lost at waves ",lost_at)
	quit()
