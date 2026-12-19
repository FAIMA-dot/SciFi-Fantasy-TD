extends "res://city.gd"

# A placement changes only the drawing. The normal tower fires from its own cell.
func animate_build(t,focus):
	var age=b.visual_time-t.get("placed_at",-10.0)
	if age>=Battle.BUILD_LOCK:
		draw_structure(t,focus)
		return
	var p=t.p
	if focus:trim(p.x-t.span.x*16,p.y-16,t.span.x*32,32,GOLD)
	if t.lv:
		upgrade_scene(t,age)
	elif city:
		workshop(t,age)
	else:
		sprout(t,age)

func glint(p,c,r=3):
	bar(p,1,2*r+1,c)
	bar(p,2*r+1,1,c)
	dot(p,WHITE,2)

func chips(p,a,extent,iron=false):
	if a<0.0 or a>=1.0:return
	for i in 12:
		var dx=(1 if i%2 else -1)*(0.3+0.7*a)*(extent-2*(i%5))
		var h=4*a*(1-a)*(6+(i*7)%11)
		var point=(p+Vector2(dx,-h+i%3)).round()
		bar(point,3-floori(2*a),2 if a<0.7 else 1,([AQUA,SILVER,GOLD] if iron else [SHALE,EARTH,SAND])[i%3])

func part(img,r,p):
	frame.blit_rect_mask(img,img,r,Vector2i((p*2).round()))

func sprout(t,a):
	var p=t.p
	var x=p.x
	var y=p.y
	if t.k==2:
		# Fingers appear first. The guardian pulls his face through the soil.
		var f=smoothstep(0.10,0.48,a)
		var radius=roundi(29*smoothstep(0.0,0.20,a)*(1-smoothstep(0.47,0.72,a)))
		if radius>0:
			oval(p+Vector2(0,9),radius,4,SHALE)
			oval(p+Vector2(0,8),radius,3,INK)
		if a<0.55 and not t.has("last_shot"):
			var dy=roundi(23*(1-f)-3*sin(f*PI))
			var texture=guardian[1 if a<0.26 else 2]
			part(texture,Rect2i(0,0,124,56-dy*2),p+Vector2(-31,-15+dy))
			for side in [-1,1]:
				var hand=Vector2(x+side*(14+5*f),y+9-4*sin(PI*minf(a*2,1)))
				var sx=6 if side<0 else 79
				part(guardian[0],Rect2i(sx,37,39,17),hand-Vector2(10,5))
		else:draw_structure(t,false)
		chips(p+Vector2(0,9),(a-0.14)/0.56,33)
	elif t.k==0:
		# A log watchpost springs open and the archer hops up from inside it.
		if a<0.54 and not t.has("last_shot"):
			var planks=postures[0][0]
			var h=roundi(28*smoothstep(0.01,0.20,a))
			var f=clampf((a-0.055)/0.475,0,1)
			if f>0:
				var foot=p+Vector2(roundi(-11*cos(f*PI*0.5)),roundi(11-18*sin(f*PI)))
				elf_unit(foot,{"dir":Vector2.RIGHT},1 if f<0.5 else -1,0)
			if h>0:part(planks,Rect2i(0,28,60,h),p+Vector2(-15,13-h/2.0))
		else:draw_structure(t,false)
		chips(p+Vector2(0,10),a*3.0,15)
		if a>0.48:
			for s in [-1,1]:
				var v=(a-0.48)/0.28
				bar(p+Vector2(s*(8+7*v),-5-9*sin(PI*v)),4,2,MINT)
	else:
		# Three stone courses drop with a tiny bounce. The staff lights last.
		if a<0.57 and not t.has("last_shot"):
			for i in 3:
				var f=clampf((a-i*0.106)/0.30,0,1)
				if f==0:continue
				var dy=roundi(-32*(1-f*f))
				var top=[37,19,0][i]
				var dest=p+Vector2(-15,-15+top*0.5+dy)
				if i>0 and dy<0:
					bar(dest+Vector2(15,8),14,3,Color("625f87"))
					bar(dest+Vector2(15,9),12,1,ICE)
				part(postures[2][0],Rect2i(0,top,60,[19,18,19][i]),dest)
		else:draw_structure(t,false)
		chips(p+Vector2(0,10),(a-0.26)/0.4,16)
		if a>0.50:glint(p+Vector2(9,-11),ICE,1+int(4*sin((a-0.5)*PI/0.26)))

func workshop(t,a):
	var p=t.p
	var x=p.x
	var y=p.y
	if t.k==0:
		# The mount works immediately. The late gunner falls in from off screen.
		var f=clampf(a/0.41,0,1)
		var extra=clampf((a-0.41)/0.20,0,1)
		city_tower(t,p,a>=0.61)
		if a<0.61:
			var ground=Vector2(x+(4 if t.facing.x<0 else -4),y+1)
			var feet=Vector2(ground.x+roundi(sin(f*TAU)*3),roundi(lerpf(-6.0,ground.y,f*f)-6*sin(extra*PI)))
			if f<1.0:
				for i in [-1,1]:
					bar(feet+Vector2(9*i,-23),1,11+3*i,SILVER)
					bar(feet+Vector2(6*i,-29),1,9,WHITE)
				frame.blit_rect_mask(poses[0],poses[0],Rect2i(72,0,72,72),Vector2i(feet*2)-Vector2i(36,66))
			else:
				stamp(operators[1 if t.facing.x<0 else 0],feet-Vector2(0,9))
				bar(feet,13,3,NAVY)
				bar(feet-Vector2(0,1),10,1,SILVER)
		chips(p+Vector2(0,6),(a-0.41)*3.3,18,true)
		if a>0.45 and a<0.69:
			var q=p+Vector2(12,-22)
			bar(q,4,8,INK)
			bar(q,2,6,SUN)
			dot(q+Vector2(0,6),INK,4)
			dot(q+Vector2(0,6),SUN,2)
	elif t.k==1:
		# Each copper coil springs out, the last one overshoots its socket.
		if a<0.50 and t.last_shot<0:
			bevel(x-11,y+3,22,9,NAVY)
			bevel(x-9,y+4,18,5,IRON)
			bar(p+Vector2(0,6),10,2,AQUA)
			for i in range(3,-1,-1):
				var f=clampf((a-0.055*i)/0.32,0,1)
				if f==0:continue
				var center=p+Vector2(0,roundi(3-(2+4*i)*f-4*sin(f*PI)))
				segment(p+Vector2(0,4),center,ARC,2)
				oval(center,6,2 if i<3 else 5,NAVY)
				oval(center,5,1 if i<3 else 4,SUN if i<3 else AQUA)
				bar(center-Vector2(1,1),4,1,WHITE)
		else:city_tower(t,p)
		if a>0.43:
			for s in [-1,1]:spark(p-Vector2(0,10),p+Vector2(14*s,7),a)
	else:
		# The pillbox unfolds from a hatch. Its two doors slam apart.
		var v=smoothstep(0,0.32,a)
		var gap=roundi(v*10*(1.0-smoothstep(0.31,0.47,a)))
		if a<0.47:
			bevel(x-15,y+2,30,9,NAVY)
			for s in [-1,1]:
				var d=x+s*(7+gap)
				bevel(d-7,y+2,14,9,IRON)
				box(d-6,y+3,12,2,SILVER)
				for i in 3:box(d-5+i*4,y+7,2,2,SUN)
		if a>0.16 or t.last_shot>=0:
			var dy=roundi(-6*sin(clampf((a-0.16)/0.34,0,1)*PI))
			city_tower(t,p+Vector2(0,dy))
		chips(p+Vector2(0,9),(a-0.48)*4.0,17,true)

func spark(a,z,t):
	var elbow=a.lerp(z,0.55)+Vector2(3*roundi(sin(t*55)),2)
	segment(a,elbow,ARC,3)
	segment(elbow,z,ARC,3)
	segment(a,elbow,SNOW)
	segment(elbow,z,ICE)

func upgrade_scene(t,a):
	var p=t.p
	var f=clampf(a/0.46,0,1)
	var jump=roundi(12*sin(f*PI))
	var gap=roundi(17*(1-smoothstep(0,1,f)))
	var c=AQUA if city else GOLD
	if f>=1.0 or b.elapsed-t.get("last_shot",-99.0)<0.22:
		draw_structure(t,false)
	elif city:
		var base=t.duplicate()
		base.lv=0
		city_tower(base,p)
		for side in [-1,1]:
			match t.k:
				0: # shield plates slide in
					var q=p+Vector2(side*(9+gap),-jump)
					bar(q,10,17,NAVY)
					bar(q,8,14,SILVER)
					bar(q,6,9,ARC)
					bar(q-Vector2(0,3),6,3,AQUA)
				1: # twin terminals arc into place
					var q=p+Vector2(side*(10+gap),-8-jump)
					spark(q,p-Vector2(0,10),a)
					oval(q,4,4,IRON)
					oval(q,2,2,AQUA)
				2: # each port pops out on a spring
					var q=p+Vector2(side*(6+gap),-jump)
					segment(p,q,IRON,4)
					bar(q,11,7,NAVY)
					bar(q-Vector2(0,2),9,2,SILVER)
					bar(q,4,1,SUN)
	else:
		if t.k==0:
			stamp(postures[0][0],p-Vector2(0,1))
			# A heavy crossbow briefly hangs over her head, then clicks into its stock.
			var bolt=p-Vector2(0,3+gap+jump)
			for side in [-1,1]:
				var tip=bolt+Vector2(13*side,-5)
				segment(bolt,tip,SHALE,4)
				segment(bolt-Vector2.DOWN,tip,GOLD,2)
				segment(tip,bolt-Vector2(0,7),WHITE)
				bar(tip,3,4,EARTH)
			bar(bolt,4,14,SHALE)
			bar(bolt,2,12,SUNLIT)
			bar(bolt-Vector2(0,7),6,3,SILVER)
			bar(bolt-Vector2(0,9),2,2,SNOW)
			dot(bolt,INK,5)
			dot(bolt,MINT,3)
		elif t.k==1:
			stamp(postures[2][1],p-Vector2(0,1))
			var q=p+Vector2(9,-11)
			spark(q-Vector2(0,38),q,a)
			glint(q,ICE,4)
		else:
			stamp(guardian[2],p-Vector2(0,1))
			part(elder[0],Rect2i(41,0,42,16),p-Vector2(10.5,15+gap+jump))
			for s in [-1,1]:
				stone(p+Vector2(s*(20+gap),-jump),4,s+1)
	if a>0.42:
		var lift=(a-0.42)/0.34
		for i in 6:
			var q=p+Vector2(12*cos(PI*i/3),-6-14*lift+5*sin(PI*i/3))
			glint(q,c,1+int((1-lift)*2))
		for j in 2:
			var q=p-Vector2(0,13+lift*11+j*5)
			for s in [-1,1]:segment(q,q+Vector2(4*s,3),GOLD,2)

# Small, transient damage decals live underneath actors, hints and projectiles.
func road_marks():
	for mark in b.marks:
		var age=b.visual_time-mark.born
		var fade=smoothstep(4.0,8.0,age)
		var seed=mark.seed
		var p=mark.p
		var base=Color("415979") if city else Color("ffbb70")
		var dark=(Color("192a47") if city else Color("924c37")).lerp(base,fade)
		var rim=(Color("71879d") if city else SUNLIT).lerp(base,fade)
		if mark.kind==0:
			p+=Vector2((seed%13)-6,((seed/7)%13)-6)
			bar(p+Vector2.DOWN,4,2,rim)
			bar(p,4,2,dark)
			dot(p+Vector2(-1,0),SUN if age<0.12 else dark)
		elif mark.kind==1:
			for j in 4:
				var radial=Vector2.from_angle(PI*0.5*j+seed)
				var elbow=p+radial*4
				var tip=p+radial*(8+j%3)+radial.orthogonal()*(3 if j%2 else -2)
				segment(p,elbow,dark,2)
				segment(elbow,tip,dark)
				if age<0.6:
					dot(tip,ICE if age<0.30 else rim,2)
					segment(elbow,elbow+radial*3,AQUA)
			bar(p,6,2,dark)
		else:
			for j in 5:
				var dir=Vector2.from_angle(seed+j*TAU/5)
				var q=p+dir*6+dir.orthogonal()*2
				var end=q+dir*5-dir.orthogonal()*3
				segment(p+Vector2.DOWN,q+Vector2.DOWN,rim,3)
				segment(p,q,dark,2)
				segment(q,end,dark)
				bar(end+Vector2(1,2),3,2,EARTH.lerp(base,fade))
			bar(p,8,3,dark)

func shield(p,armor):
	var c=GOLD if armor else AQUA
	var fill=Color("98452d") if armor else Color("21438b")
	for i in 3:
		var color=[INK,c,fill][i]
		bar(p+Vector2(0,-1),13-i*2,9-i*2,color)
		for j in 4-i:
			bar(p+Vector2(0,3-i+j),11-2*i-2*j,1,color)
	if armor:
		bar(p-Vector2(0,2),6,1,WHITE)
		bar(p-Vector2(0,1),2,5,WHITE)
	else:
		segment(p+Vector2(1,-4),p-Vector2(2,0),WHITE,1.5)
		bar(p,5,1,WHITE)
		segment(p+Vector2(2,0),p+Vector2(-1,3),WHITE,1.5)

# The enemy under the cursor, measured on its drawn body.
func enemy_at(pos):
	var best=null
	var near=INF
	for u in b.units:
		var h=sprite_h(u)
		var w=sprite_w(u)
		var d=pos-(u.get("draw_at",u.p)-Vector2(0,h*0.5))
		if absf(d.x)>w+5 or absf(d.y)>h*0.5+6:continue
		if d.length()<near:
			best=u
			near=d.length()
	return best

# The same crosshair as on the aim button, around the enemy's body.
# Four thin corner brackets hug the enemy's sprite: they mark the target
# without hiding it, and breathe by one pixel so the order reads as live.
func reticle(u,c):
	var w=sprite_w(u)
	var at=Vector2(u.get("draw_at",u.p)).round()
	var gap=2+int(clock*4)%2
	var arm=3 if w<20 else 4
	var left=at.x-ceili(w*0.5)-gap
	var right=at.x+ceili(w*0.5)+gap-1
	var top=at.y-sprite_h(u)-gap
	var bottom=at.y+gap
	var corners=[[left,top,1,1],[right,top,-1,1],[left,bottom,1,-1],[right,bottom,-1,-1]]
	# The ink outline is half a pixel wide, so the bracket stays one pixel thin.
	for pass_color in [INK,c]:
		var o=0.5 if pass_color==INK else 0.0
		for k in corners:
			var hx=k[0] if k[2]>0 else k[0]-arm+1
			var vy=k[1] if k[3]>0 else k[1]-arm+1
			box(hx-o,k[1]-o,arm+2*o,1+2*o,pass_color)
			box(k[0]-o,vy-o,1+2*o,arm+2*o,pass_color)

# Aim orders: a red reticle on every ordered enemy, a dotted line from the
# selected tower, and, while the player is aiming, the hint and a white
# reticle on the enemy under the cursor.
func aim_marks():
	var marked=[]
	for t in b.towers:
		var f=t.get("focus")
		if f==null or not b.units.any(func(u):return is_same(u,f)):continue
		if not marked.any(func(m):return is_same(m,f)):marked.append(f)
		if t==selected:
			var goal=f.get("draw_at",f.p)-Vector2(0,f.get("sprite_h",20)*0.5)
			var steps=int(t.p.distance_to(goal)/8)
			for i in range(1,steps):
				dot(t.p.lerp(goal,float(i)/steps),INK,2)
				dot(t.p.lerp(goal,float(i)/steps),CORAL,1)
	for u in marked:reticle(u,CORAL)
	if aiming:
		var hover=enemy_at(get_local_mouse_position()/2.0)
		if hover!=null:reticle(hover,WHITE)
		box(150,27,340,14,INK)
		trim(150,27,340,14,CORAL)
		text(320,31,"ПРИЦЕЛ / ЛКМ ПО ВРАГУ, ПКМ - ОТМЕНА",GOLD,true)

func badges():
	for u in b.units:
		var left=u.get("block_until",-1.0)-b.visual_time
		if left<=0:continue
		var p=Vector2i(u.get("draw_at",u.p).round())
		var h=u.get("sprite_h",20)
		var offsets=[Vector2i(0,-h-13),Vector2i(0,15),Vector2i(17,-h-6),Vector2i(-17,-h-6),Vector2i(0,-h-22)]
		var badge=Rect2i()
		for off in offsets:
			var r=Rect2i(p+off-Vector2i(7,7),Vector2i(15,15))
			if not free_meter(r):continue
			badge=r
			break
		if not badge.has_area():badge=Rect2i(p.x-7,clampi(p.y-h-21,25,262),15,15)
		health_rects.append(badge)
		var q=Vector2(badge.get_center())
		shield(q,u.armor_block)
		if left>0.68:glint(q-Vector2(5,4),WHITE,2)

# Recolour the existing blossom pixels only. The route and silhouettes stay intact.
var seasons=[]
var river_seasons=[]
var custom_seasons=[]
const CANOPY=Rect2i(1120,236,158,116)
func canopy_at():
	return CANOPY.position+Vector2i((base_offset()*2).round())

func season_cache():
	if in_grove():return grove.seasons
	if b.campaign:return river_seasons
	return custom_seasons if b.get("map")!=null else seasons

func make_seasons():
	var source=river.floor_map if b.campaign else (custom_floor if b.get("map")!=null else floor_art)
	var base=source.get_region(Rect2i(canopy_at(),CANOPY.size))
	for n in range(1,5):season_cache().append(wither(base,n))

# The Tree's crown at damage tier n: its blossom fades towards autumn colours.
# The deep forest withers its Tree before the light of the forest falls on it.
func wither(base,n):
	var img=base.duplicate()
	for y in img.get_height():
		for x in img.get_width():
			var c=base.get_pixel(x,y)
			var tone=n*0.24
			if c.r>0.42 and c.r>c.g*1.15 and c.b>c.g and c.b>0.35 and y<96:
				var dull=Color("5e3042").lerp(Color("d89949"),c.g)
				img.set_pixel(x,y,c.lerp(dull,tone))
			elif c.b>0.7 and c.g>0.6 and c.r<0.4 and x>60 and x<100 and y>75:
				img.set_pixel(x,y,c.lerp(Color("94505c"),tone))
	return img

func damage_scene():
	if b.lives>=10:return
	var tier=1 if b.lives>=8 else (2 if b.lives>=5 else (3 if b.lives>0 else 4))
	if not city:
		if season_cache().is_empty():make_seasons()
		var img=season_cache()[tier-1]
		frame.blit_rect(img,Rect2i(Vector2i.ZERO,CANOPY.size),canopy_at())
		if b.lives>0:glow(heart,1 if tier<3 else 2)
		else:
			for i in 7:
				bar(heart+Vector2(-2,2+i),13-2*i,1,Color("643246"))
			for x in [-6,1]:bar(heart+Vector2(x,1),6,3,Color("643246"))
			segment(heart+Vector2(-1,0),heart+Vector2(-4,3),INK,2)
			segment(heart+Vector2(-4,3),heart+Vector2(-1,6),INK,2)
		for j in 4+tier*2:
			var f=fposmod(clock*(0.39+0.03*j)+0.28*j,1.0)
			var q=heart+Vector2(23*sin(j*11)+7*sin(f*7+j),-24+51*f)
			bar(q,2+int(f*2),2,Color("ffd898") if j%2 else Color("c3693a"))
			dot(q+Vector2(1,1),SHALE)
		for j in tier*4:
			bar(heart+Vector2(sin(j*21)*27,22+cos(j*17)*4),3,1,Color("bf603c"))
	else:
		nudge=base_offset()
		var origin=Vector2(602,148)
		var dim=Color("45314d")
		var alarm=(SUN if tier<3 else CORAL).lerp(dim,0.23+0.17*sin(clock*6)) if b.lives else dim
		var fill=roundi(26*b.lives/10.0)
		box(591,138,22,26,DEEP)
		if fill>0:
			box(591,164-fill,22,fill,alarm)
			box(599,164-fill,6,fill,WHITE if tier<3 else SUN)
			box(591,164-fill,22,1,WHITE)
		oval(Vector2(602,127),10,3,alarm)
		for side in [-1,1]:
			box(600+18*side,134,3,18,alarm)
			var q=origin+Vector2(18*side,2*side)
			for j in tier+2:
				var f=fposmod(clock*1.85+0.251*j+side*0.18,1.0)
				if f>0.78:continue
				var dir=Vector2(side*(5+j*2),-13+j)
				var at=q+dir*f+Vector2(0,f*f*27)
				segment(at,at+dir*0.14,WHITE if f<0.22 else SUN,1.5)
			if tier>=2 and sin(clock*13+side)>0.33:spark(q,origin-Vector2(0,7),clock)
		if tier>=3:
			for i in 4:
				var f=fposmod(clock*0.69+i/4.0,1.0)
				var q=origin+Vector2(16+6*sin(i*2+f*5),-17-24*f)
				oval(q,roundi(4+f*3),4,Color("434863") if i%2 else Color("66617a"))
		nudge=Vector2.ZERO
