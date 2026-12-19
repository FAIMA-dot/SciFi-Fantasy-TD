extends "res://district.gd"
var operators=[]
var elf_heads=[]
var siege=[]

func init_squad():
	if operators:return
	# The actual infantry helmet and the green hood used on the forest map.
	var soldier=poses[0].get_region(Rect2i(18,26,38,29))
	operators=[soldier,soldier.duplicate()]
	operators[1].flip_x()
	for row in [0,6,4]:
		elf_heads.append(postures[row][0].get_region(Rect2i(7,0,38,24)))
	for index in [0,1,2,1]:
		var stone_body=elder[index].duplicate()
		stone_body.resize(96,52,Image.INTERPOLATE_NEAREST)
		siege.append(stone_body)

func draw_structure(t,focus):
	if not city:
		super.draw_structure(t,focus)
		return
	if focus:trim(t.p.x-16,t.p.y-16,32,32,GOLD)
	city_tower(t,t.p)

func city_tower(t,p,gunner=true):
	var lv=t.lv
	var x=roundi(p.x)
	var y=roundi(p.y)
	var since=b.elapsed-t.last_shot
	var pulse=sin(clock*6+x)*0.5+0.5
	var w=[11+3*lv,11+2*lv,14+lv][t.k]
	bevel(x-w,y+1,2*w,11,NAVY,3)
	bevel(x-w+1,y-1,2*w-2,10,IRON,2)
	bevel(x-w+2,y-1,2*w-4,7,SILVER,2)
	for d in [-1,1]:
		var foot=x+d*(w-3)
		box(foot-2,y+6,4,4,NAVY)
		box(foot-2,y+6,4,2,ARC)
		box(foot-1,y+6,2,1,AQUA)
	if t.k==0:
		var forward=t.facing.normalized()
		var side=1 if forward.x>=0 else -1
		var mount=p+Vector2(side*2,-1)
		var temp=City.heat_ratio(t)
		var heat=IRON.lerp(Color("ff3a14"),clampf((temp-0.10)/0.7,0,1))
		var muzzle=mount+forward*(14 if since>0.045 else 12)
		oval(p+Vector2(0,4),10+2*lv,5,NAVY)
		oval(p+Vector2(0,3),9+2*lv,4,IRON)
		if not lv:
			for i in [-1,1]:
				bevel(x+8*i-3,y-3,6,10,IRON,1)
				box(x+8*i-2,y-2,4,3,SILVER)
				box(x+8*i-1,y+3,2,2,AQUA)
		if gunner:stamp(operators[0 if side>0 else 1],Vector2(x-side*4,y-8))
		bevel(x-8-lv*3,y-1,16+lv*6,8,NAVY)
		bevel(x-7-lv*3,y,14+lv*6,5,IRON,1)
		box(x-5,y,10,1,SILVER)
		for j in 4:box(x-5+j*3,y+3,2,1,SUN if j<temp*4 else DEEP)
		if lv:
			for d in [-1,1]:
				var xx=x+9*d
				bevel(xx-5,y-8,10,16,NAVY)
				bevel(xx-4,y-7,8,13,SNOW)
				box(xx-3,y-4,6,9,ARC)
				box(xx-3,y-3,6,3,AQUA)
				box(xx+1,y,2,5,IRON)
			bevel(x-10,y+2,20,7,NAVY)
			bevel(x-9,y+2,18,5,SILVER,1)
			box(x-6,y+2,12,2,SNOW)
			box(x-3,y+3,6,4,ARC)
			box(x-2,y+4,4,1,AQUA)
		if forward.y< -0.35:
			mount.x=x+side*5
			muzzle=mount+forward*(13 if since>0.045 else 11)
		barrel(mount,muzzle,heat,temp,lv)
		bar(mount,6,5,NAVY)
		bar(mount,4,3,SILVER)
		bar(mount,2,2,heat)
		if since<0.059:
			bar(muzzle,5,2,SUN)
			bar(muzzle,2,5,SUN)
			bar(muzzle,3,3,WHITE)
		if t.cooling:
			for j in 3:
				var life=fposmod(clock*1.6+j/3.0,1.0)
				var s=muzzle+Vector2(sin(life*5+j)*2,-life*10)
				bar(s,2+life*2,2,SNOW.lerp(IRON,life))
	elif t.k==1:
		var copper=Color("db5837")
		bevel(x-9,y-2,18,10,NAVY)
		bevel(x-8,y-1,16,6,ARC,1)
		box(x-7,y-1,14,1,ICE)
		for d in [-1,1]:
			var xx=x+d*(7+lv*3)
			box(xx-2,y-4-lv*5,5,11+lv*5,NAVY)
			box(xx-1,y-3-lv*5,3,9+lv*5,SILVER)
			box(xx-1,y-2-lv*5,1,7+lv*5,SNOW)
			if lv:
				oval(Vector2(xx,y-8),3,3,NAVY)
				oval(Vector2(xx,y-8),2,2,ARC)
				bar(Vector2(xx,y-9),2,2,AQUA)
				segment(Vector2(xx,y-8),Vector2(x+d*4,y-11+roundi(pulse*3)),ICE)
		box(x-4,y-12,9,18,NAVY)
		box(x-2,y-12,5,18,ARC)
		box(x-1,y-11,2,15,AQUA)
		for i in 3:
			var coil=Vector2(x,y+1-4*i)
			oval(coil,6-i,2,NAVY)
			oval(coil,5-i,1,copper)
			bar(coil+Vector2(-1,0),7-i,1,SUN)
			dot(coil+Vector2(-3,0),WHITE)
		var bulb=Vector2(x,y-11)
		oval(bulb,6+lv,5+lv,NAVY)
		oval(bulb,5+lv,4+lv,SILVER)
		oval(bulb,4+lv,3+lv,Color("345fe2"))
		oval(bulb,3+lv,2+lv,ARC.lerp(AQUA,pulse))
		bar(bulb+Vector2(-1,-1),3,2,SNOW)
		if since<0.17:oval(bulb,5+lv,4+lv,WHITE)
		for d in [-1,1]:
			var arc_start=bulb+Vector2(d*4,1)
			var tip=bulb+Vector2(d*(8+lv*2),6)
			var mid=arc_start+Vector2(d*(3+roundi(2*sin(clock*26))),3)
			segment(arc_start,mid,AQUA)
			segment(mid,tip,SNOW)
		for j in 2:
			var angle=clock*4+PI*j
			dot(bulb+Vector2(7*cos(angle),3*sin(angle)),AQUA,2)
	else:
		var steel=Color("7389a5")
		var tint=Color("435773")
		bevel(x-w,y-6-lv*2,w*2,16+lv*2,NAVY,3)
		bevel(x-w+1,y-5-lv*2,w*2-2,13+lv*2,tint,2)
		bevel(x-11-lv*2,y-9-lv*2,22+lv*4,10,steel,3)
		bevel(x-9-lv*2,y-10-lv*2,18+lv*4,8,SILVER,2)
		box(x-9-lv,y-7-lv*2,17+lv*2,2,SNOW)
		box(x-5,y-10-lv*2,10,5,IRON)
		for j in 3:box(x-4+j*3,y-9-lv*2,2,3,DEEP)
		for d in [-1,1]:
			var xx=x+d*(w-3)
			box(xx-1,y-2,3,9,SILVER)
			box(xx-1,y+3,3,3,SUN)
			box(xx-1,y+4,3,1,IRON)
			if lv:
				box(xx-1,y-10,3,6,ARC)
				box(xx-1,y-10,3,2,AQUA)
		if lv:
			box(x+9,y-16,1,7,NAVY)
			box(x+8,y-15,3,2,CORAL)
		for j in 1+lv:
			var xx=x+(12*j-6)*lv
			bevel(xx-5,y-3,11,7,NAVY,1)
			box(xx-4,y-3,9,1,SILVER)
			box(xx-3,y-1,7,2,IRON)
			box(xx-2,y,5,2,NAVY)
			box(xx-1,y,3,1,CORAL if since<0.2 else SUN)
			if since<0.12:
				bar(Vector2(xx,y),7,4,SUN)
				bar(Vector2(xx,y),4,6,WHITE)
		box(x-6,y+6,12,1,DEEP)
		box(x-3,y+6,6,1,AQUA)

func barrel(root,tip,metal,heat,lv):
	segment(root,tip,NAVY,5+2*lv)
	segment(root,tip,metal,3+2*lv)
	segment(root-Vector2(0,1),tip-Vector2(0,1),SILVER.lerp(SUN,heat),1)
	bar(tip,4+lv,5+lv,NAVY)
	bar(tip,2+lv,3+lv,IRON.lerp(CORAL,heat))
	if lv:segment(root+Vector2(0,1),tip+Vector2(0,1),AQUA.lerp(SUN,heat))
	if heat>=0.68:
		segment(root.lerp(tip,0.3),tip,Color("ff5814"),3)
		segment(root.lerp(tip,0.35),tip,GOLD)
		dot(tip,WHITE,2)

func charge(t):
	if not city:
		super.charge(t)
		return
	var ratio=clampf(1.0-t.cd/City.RATE[t.k][t.lv],0,1)
	var col=AQUA if t.k==1 else SUN
	if t.k==0:
		ratio=City.heat_ratio(t)
		col=CORAL if t.cooling else ICE.lerp(CORAL,ratio)
	box(t.p.x-15,t.p.y+12,30,3,NAVY)
	box(t.p.x-14,t.p.y+13,roundi(28*ratio),1,col)
	if t.k==0 and t.cooling:
		box(t.p.x-3,t.p.y+12,2,3,SNOW)
		box(t.p.x+1,t.p.y+12,2,3,SNOW)

func elf_unit(p,u,step,bob):
	var x=roundi(p.x)
	var y=roundi(p.y)
	var view=1 if u.dir.y>0.65 else (2 if u.dir.y< -0.65 else 0)
	var shadow=Color("0e4b45")
	for d in [-1,1]:
		var xx=x+2*d+2*step*d
		var yy=y-(2 if step*d<0 else 0)
		segment(Vector2(x+2*d,y-7),Vector2(xx,yy),NAVY,4)
		box(xx-1,yy-4,3,4,Color("9d573d"))
		box(xx-1,yy-3,3,1,Color("e19358"))
		box(xx-2,yy,5,2,NAVY)
		box(xx-1,yy,3,1,Color("ac653e"))
	if view==0:
		segment(Vector2(x-2,y-13),Vector2(x-9,y-7+bob),NAVY,5)
		segment(Vector2(x-2,y-13),Vector2(x-9,y-7+bob),shadow,3)
		segment(Vector2(x-2,y-14),Vector2(x-8,y-8+bob),Color("33bc51"))
	bevel(x-6,y-13+bob,12,9,NAVY)
	bevel(x-5,y-12+bob,10,7,Color("12874b"),1)
	box(x-4,y-10+bob,2,4,Color("53c540"))
	box(x-4,y-7+bob,9,2,Color("8e4532"))
	box(x,y-7+bob,3,2,GOLD)
	if view==2:
		box(x-4,y-9+bob,8,6,shadow)
		box(x-2,y-7+bob,4,1,MINT)
	stamp(elf_heads[view],Vector2(x-1,y-16+bob))
	var side=1 if view==0 else -1
	var a=Vector2(x+8*side,y-9+bob)
	segment(Vector2(x,y-11+bob),a,NAVY,4)
	segment(Vector2(x,y-11+bob),a,Color("a6693d"),2)
	segment(a-Vector2(4*side,0),a+Vector2(3*side,0),GOLD)
	for sign0 in [-1,1]:
		var elbow=a+Vector2(2*side,4*sign0)
		var end=a+Vector2(-1*side,7*sign0)
		segment(a,elbow,NAVY,3)
		segment(elbow,end,NAVY,3)
		segment(a,elbow,SUN)
		segment(elbow,end,GOLD)
		segment(a+Vector2(-2*side,0),end,WHITE)
	bar(a-Vector2(side,0),4,2,Color("ffcc88"))

func knight(p,u,step,bob):
	var x=roundi(p.x)
	var y=roundi(p.y)+bob
	var side=-1 if u.dir.y>0.6 else 1
	for d in [-1,1]:
		var boot=x+4*d+step*d
		box(boot-3,y-6,6,7,NAVY)
		box(boot-2,y-6,4,5,IRON)
		box(boot-2,y-3,4,2,SILVER)
	bevel(x-9,y-15,18,12,NAVY,3)
	bevel(x-8,y-14,16,9,Color("16725b"))
	box(x-6,y-9,12,2,GOLD)
	bevel(x-7,y-22,14,13,NAVY,3)
	bevel(x-6,y-21,12,11,SILVER)
	box(x-4,y-20,5,9,SNOW)
	box(x-6,y-18,13,2,Color("c09349"))
	box(x-6,y-17,13,1,GOLD)
	box(x-5,y-16,11,5,IRON)
	box(x-4,y-16,9,2,NAVY)
	box(x-4,y-16,7,1,Color("326479"))
	for j in 4:box(x-4+j*2,y-13,1,3,NAVY)
	box(x+side,y-20,1,9,GOLD)
	box(x-3,y-21,4,1,WHITE)
	bevel(x-side*6-4,y-13,8,6,NAVY)
	box(x-side*6-3,y-12,6,3,SILVER)
	box(x-side*6-3,y-12,5,1,WHITE)
	box(x-side*6-3,y-9,6,1,GOLD)
	bevel(x-4,y-25,7,5,NAVY,1)
	box(x-3,y-24,5,3,Color("bd294a"))
	box(x-8,y-24,7,3,Color("8e2247"))
	box(x-10,y-23+bob,4,4,Color("cf3343"))
	box(x-8,y-24,8,1,Color("ff8760"))
	box(x-1,y-23,1,2,GOLD)
	var s=x+side*6
	for i in 14:
		var w=6-maxi(0,i-8)
		box(s-w,y-14+i,w*2+1,1,NAVY)
		if i>0 and i<13:
			box(s-w+1,y-14+i,w*2-1,1,GOLD)
			if i>1 and w>1:
				box(s-w+2,y-14+i,w*2-3,1,Color("156550"))
				box(s-w+2,y-14+i,w-1,1,Color("238764"))
	box(s-1,y-11,3,8,GOLD)
	box(s-3,y-9,7,2,GOLD)
	box(s,y-11,1,7,WHITE)
	var blade=x-side*9
	box(blade-1,y-16,3,12,NAVY)
	box(blade,y-16,2,9,SNOW)
	box(blade-2,y-8,6,2,SUN)

func siege_walk(p,u):
	# One step per audible footfall. Project the stride onto a three-quarter stance.
	var stride=17.0
	var beat=u.s/stride
	var swing=fposmod(beat,1.0)
	var lead=1 if int(beat)%2==0 else -1
	var lift=sin(PI*swing)
	var roll=roundi(-lead*lift*1.6)
	var body=p+Vector2(roll,-24-roundi(2*lift))
	var rock=Color("4a466e")
	var edge=Color("968ec3")
	var dark=Color("272444")
	var gold_edge=Color("f1aa39")
	var light=Color("c1bde7")
	var forward=Vector2(0.52*u.dir.x,0.55*u.dir.y)
	var footprints=[]
	for side in [-1,1]:
		var high=side==lead
		var travel=(2*smoothstep(0.0,1.0,swing)-1) if high else (1-2*swing)
		var anchor=p+Vector2(side*9,side)+forward*(travel*stride*0.5)
		footprints.append([anchor.y,side,anchor,high])
	footprints.sort()
	for step in footprints:
		var side=step[1]
		var anchor=step[2]
		var high=step[3]
		var foot=(anchor-Vector2(0,4*lift if high else 0)).round()
		var hip=body+Vector2(5*side,8)
		var knee=(hip.lerp(foot,0.50)+Vector2(1.0+lift*2.0 if high else 0,-1)).round()
		oval(anchor.round(),6,2,Color("11162d"))
		segment(hip,knee,INK,10)
		segment(hip,knee,rock,7)
		segment(knee,foot-Vector2(0,3),INK,9)
		segment(knee,foot-Vector2(0,3),edge,6)
		var x=foot.x
		var y=foot.y
		bevel(x-6,y-6,14,8,INK,2)
		bevel(x-5,y-5,12,6,rock,1)
		box(x-4,y-5,9,2,edge)
		box(x-4,y-5,4,1,light)
		for n in 3:
			box(x-4+n*4,y-3,3,3,edge)
			box(x-4+n*4,y-3,2,1,light)
			box(x-4+n*4,y-1,3,1,rock)
		bevel(knee.x-6,knee.y-5,12,10,INK,2)
		bevel(knee.x-5,knee.y-4,10,8,rock,2)
		bar(knee+Vector2(0,2),8,2,dark)
		bar(knee-Vector2(0,3),7,2,edge)
		bar(knee-Vector2(1,4),4,1,light)
		bar(knee,10,2,gold_edge)
		bar(knee,5,4,Color("743e36"))
		bar(knee,3,3,ARC)
		bar(knee,2,2,AQUA)
		if not high and swing<0.26 and beat>1:
			for k in [-1,1]:
				bar(foot+Vector2(k*(6+17*swing),-10*swing),2,1,edge)
	stamp(siege[int(beat*2)%4],body)
	oval(body+Vector2(0,4),2,2,ICE.lerp(SNOW,absf(sin(clock*3))))

# A wandering monk of the forest: hooded robe, rope belt, a staff with a lamp.
func monk(p,u,step,bob):
	var x=roundi(p.x)
	var y=roundi(p.y)+bob
	var side=-1 if u.dir.x<-0.3 else 1
	var robe=Color("9b5530")
	var fold=Color("6e3420")
	var lit=Color("cf8746")
	var skin=Color("e9b48a")
	for d in [-1,1]:
		var foot=x+3*d+step*d
		box(foot-2,y-2,4,3,NAVY)
		box(foot-1,y-2,2,1,skin)
	for i in 17:
		var w=4+int(i/4.0)
		box(x-w-1,y-18+i,2*w+3,1,NAVY)
		box(x-w,y-18+i,2*w+1,1,robe)
		if i>1:box(x-w+1,y-18+i,2,1,lit)
	box(x+1,y-14,1,12,fold)
	box(x-3,y-13,1,10,fold)
	box(x-5,y-11,11,2,Color("e2c27a"))
	box(x-side,y-10,1,4,Color("e2c27a"))
	bevel(x-6,y-27,12,11,NAVY,3)
	bevel(x-5,y-26,10,9,robe,3)
	box(x-4,y-25,3,6,lit)
	box(x-3,y-22,6,5,INK)
	box(x-2,y-21,4,3,skin)
	box(x-1,y-21,1,1,INK)
	box(x+1,y-21,1,1,INK)
	var staff=x+side*8
	segment(Vector2(staff,y+1),Vector2(staff,y-30),NAVY,3)
	segment(Vector2(staff,y+1),Vector2(staff,y-30),Color("a6693d"))
	segment(Vector2(x+side*3,y-15),Vector2(staff,y-14),NAVY,4)
	segment(Vector2(x+side*3,y-15),Vector2(staff,y-14),robe,2)
	box(staff-1,y-15,3,3,skin)
	var glow=0.5+0.5*sin(clock*4+u.get("born",0.0))
	oval(Vector2(staff,y-32),3,3,NAVY)
	oval(Vector2(staff,y-32),2,2,SUN.lerp(WHITE,glow))
	if glow>0.7:
		bar(Vector2(staff,y-32),1,7,WHITE)
		bar(Vector2(staff,y-32),7,1,WHITE)

# The monk's aura: a warm translucent disc of its true radius with a bright
# rim and turning marks, and a warm ring at the feet of every unit it shields.
var aura_disc=null
func make_aura_disc():
	var r=City.AURA
	var small=Image.create(2*r+3,2*r+3,false,Image.FORMAT_RGBA8)
	var c=Vector2(r+1,r+1)
	for y in small.get_height():
		for x in small.get_width():
			var d=Vector2(x+0.5,y+0.5).distance_to(c+Vector2(0.5,0.5))
			if d<=r-1.5:small.set_pixel(x,y,Color(SUN,0.09))
			elif d<=r+0.5:small.set_pixel(x,y,Color(SUN,0.55))
	small.resize(small.get_width()*2,small.get_height()*2,Image.INTERPOLATE_NEAREST)
	aura_disc=small

func ground_marks():
	if not city:return
	if aura_disc==null:make_aura_disc()
	var size=aura_disc.get_size()
	for u in b.units:
		var p=u.get("draw_at",u.p)
		if u.k==b.MONK:
			frame.blend_rect(aura_disc,Rect2i(Vector2i.ZERO,size),Vector2i((p*2).round())-size/2)
			for j in 6:
				var a=clock*0.8+j*TAU/6.0
				bar((p+Vector2(cos(a),sin(a))*b.AURA).round(),3,3,WHITE if j==0 else SUN)
		elif u.get("guard",false):
			ring(p+Vector2(0,1),[9,11,19][u.k]+2,SUN,1,0.35)

func enemy(u,age=-1.0):
	if not city:
		super.enemy(u,age)
		return
	var since=b.elapsed-u.born
	var p=u.get("draw_at",u.p).round()
	if age>=0:
		if age>0.55:return
		for j in 12:
			var s=p+Vector2.from_angle(TAU*j/12)*(5+age*22)-Vector2(0,10+age*11)
			bar(s,3-int(age*4),3-int(age*4),GOLD if j%3==0 else MINT)
		return
	var phase0=int(u.s/[5.0,6.0,8.0,5.0][u.k])%4
	var step=[0,1,0,-1][phase0]
	var bob=phase0%2
	# Archers, knights and the golem are drawn facing right. Walking left they
	# are drawn mirrored, as if walking right. The monk turns his staff himself.
	var left=u.k!=City.MONK and u.dir.x< -0.3 and absf(u.dir.y)<=0.65
	if left:
		mirror=p.x
		u=u.merged({"dir":Vector2(-u.dir.x,u.dir.y)},true)
	oval(p+Vector2(0,1),[9,11,19,9][u.k],3,DEEP)
	if u.cloud>0:bar(p,15,2,ICE)
	if since<0.2:
		p.x-=roundi(6*(1.0-smoothstep(0,0.2,since)))
	match u.k:
		0:elf_unit(p,u,step,bob)
		1:knight(p,u,step,bob)
		2:siege_walk(p,u)
		3:monk(p,u,step,bob)
	mirror=null
	if u.cloud>0:frost(p,u.sprite_h)
	if u.flash>0:
		var z=p-Vector2(0,20 if u.k==2 else 10)
		for d in 4:
			var ray=Vector2.from_angle(d*PI/2+0.8)
			segment(z+ray*4,z+ray*7,WHITE if u.hit==0 else AQUA,2)

func effect(f):
	if not city or f.k<10:
		super.effect(f)
		return
	match f.k:
		10:
			var t=1.0-f.ttl/0.075
			segment(f.a.lerp(f.b,t*0.78),f.a.lerp(f.b,minf(1,t+0.31)),SUN,2)
			dot(f.a.lerp(f.b,t),SNOW,2)
		13:
			var pct=1.0-f.ttl/0.36
			if pct<0.35:oval(f.a,roundi(14*(1+pct)),8,Color("fb7042"))
			for j in 14:
				var d=Vector2.from_angle(j*TAU/14)
				var point=f.a+d*pct*City.RADIUS
				bar(point,4-2*pct,4-2*pct,SUN if j%2 else WHITE)
				if j%2==0:
					oval(f.a+d*pct*17-Vector2(0,pct*11),roundi(5*(1-pct))+1,3,Color("ffb743") if pct<0.42 else IRON)

func shell_point(f,t):
	# Ballistic arc. Keep the peak below the HUD even on the top lane.
	var high=minf(70.0,pow(sqrt(f.a.y-33.0)+sqrt(f.b.y-33.0),2)*0.25)
	var arc=Vector2(11.0*f.side,-high)
	return f.a.lerp(f.b,t)+arc*4.0*t*(1.0-t)

func shells():
	for f in b.grenades:
		var t=clampf(f.age/City.FLIGHT,0,1)
		var p=shell_point(f,t)
		var back=maxf(0,t-0.075)
		var mid=shell_point(f,(back+t)*0.5)
		segment(shell_point(f,back),mid,SUN)
		segment(mid,p,GOLD,2)
		oval(p,4,4,NAVY)
		oval(p,3,3,IRON)
		bar(p,5,2,SUN)
		dot(p-Vector2(1,2),SNOW,2)
