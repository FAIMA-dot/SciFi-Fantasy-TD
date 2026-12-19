extends "res://spectacle.gd"
var scouting=-1
var briefing=false
# Chapters of each campaign in play order: false is Fantasy, true is Sci-Fi.
const CHAPTERS={false:[Crossing,Thicket],true:[Viaduct]}
var stars={}
var chapter_mouse=Vector2(-99,-99)
var brief_focus=1
var result_page=0
var card_art=[]
var finish_delay=0.0
var veil
# A chapter's one-time hint while it is shown: the game stands still and the
# bottom panel explains a mechanic. It closes into the tactical pause.
var hint=null
const PLATE=Color("1b2b48")
const EDGE=Color("486482")
const SHADE=Color("090f23")
const LEAF=Color("368f78")

func accent():
	return AQUA if city else MINT

func tile(x,y,w,h,fill=PLATE,line=EDGE):
	bevel(x,y+1,w,h,SHADE,3)
	bevel(x,y,w,h,line,3)
	bevel(x+1,y+1,w-2,h-2,fill,2)
	box(x+3,y+1,w-6,1,fill.lightened(0.065))
	box(x+3,y+h-3,w-6,2,fill.darkened(0.18))

func coin(p):
	if city:
		energon(p)
		return
	oval(p,5,5,SHADE)
	oval(p,4,4,Color("b86022"))
	oval(p-Vector2.DOWN,4,3,GOLD)
	oval(p-Vector2.DOWN,2,2,Color("f39727"))
	bar(p,1,5,GOLD)
	bar(p-Vector2(1,3),3,1,WHITE)

func heart_icon(p):
	for j in 9:
		var width=[3,5,6,6,5,4,3,2,1][j]
		var y=p.y-4+j
		box(p.x-width,y,width*2,1,Color("c0384c") if j>4 else CORAL)
		if j<2:box(p.x-2+j,y,4-2*j,1,PLATE)
	box(p.x-4,p.y-2,2,1,WHITE)

func flag(p):
	box(p.x-5,p.y-5,2,11,SILVER)
	box(p.x-5,p.y-6,2,2,GOLD)
	for j in 8:box(p.x-3+j,p.y-5+int(j/3),1,6-int(j/3),accent())

func status_bar():
	box(0,0,640,24,SHADE)
	box(0,23,640,1,accent().darkened(0.25))
	tile(3,2,95,19,Color("1a3650") if city else Color("163c39"),accent().darkened(0.5))
	var p=Vector2(15,12)
	if city:
		for j in 3:
			var w=[9,5,2][j]
			bar(p,w,11-2*j,[ARC,AQUA,SNOW][j])
		for s in [-1,1]:bar(p+Vector2(5*s,0),2,8,SILVER)
	else:
		bar(p+Vector2(0,2),3,8,EARTH)
		for j in [-1,1,0]:
			oval(p+Vector2(j*3,-4+abs(j)*3),4,3,LEAF)
			bar(p+Vector2(j*3,-5+abs(j)*3),5,2,MINT)
	text(60,8,"КАМПАНИЯ" if b.campaign else ("СВОЯ КАРТА" if b.get("map")!=null else ("ОБУЧЕНИЕ" if b.tutorial else "СВОБОДНАЯ")),accent(),true)
	tile(102,2,111,19)
	heart_icon(Vector2(114,12))
	text(125,6,("РЕАКТОР  " if city else "ДРЕВО    ")+"%d/10"%b.lives,CORAL if b.lives<=4 else WHITE)
	for j in 10:box(125+8*j,15,7,2,(MINT if b.lives>=5 else CORAL) if b.lives>j else EDGE)
	tile(217,2,94,19)
	coin(Vector2(229,12))
	text(238 if city else 239,8,"ЭНЕРГОН" if city else "ЗОЛОТО",DIM)
	text(295 if city else 291,8,str(b.gold),currency_color(),true)
	tile(315,2,116,19)
	flag(Vector2(327,12))
	var total=b.wave_plan().size()
	text(338,8,"ВОЛНА %d/%d"%[b.wave+1,total])
	var pips=wave_pips(total)
	for j in total:bar(Vector2(pips[0][j],12),pips[1],6,accent() if j<=b.wave else EDGE)
	button(435,2,51,19,"ТИХО" if muted else "ЗВУК","mute")
	button(490,2,32,19,"×%d"%speed,"speed")
	var waiting=lesson_waiting()
	var live=b.phase in ["prep","fight"]
	button(526,2,60,19,"ДАЛЕЕ >" if tactical else ("УРОК" if waiting else "ПАУЗА"),"tactical",live and (tactical or not waiting),tactical)
	button(590,2,47,19,"МЕНЮ","pause",live)
	if tactical:
		tile(173,26,294,18,Color("18263e"),accent())
		for x in [183,187]:box(x,31,2,8,accent())
		text(198,32,"ТАКТИЧЕСКАЯ ПАУЗА",accent())
		box(307,30,1,10,EDGE)
		text(317,32,"ПРОБЕЛ - ПРОДОЛЖИТЬ",WHITE)
	elif waiting:
		tile(220,26,200,18,PLATE,GOLD)
		text(320,32,"УРОК  /  ВРЕМЯ ОСТАНОВЛЕНО",GOLD,true)
	elif hint!=null:
		tile(206,26,228,18,PLATE,GOLD)
		text(320,32,"ПОДСКАЗКА  /  ВРЕМЯ ОСТАНОВЛЕНО",GOLD,true)
	elif b.wave==1 and b.phase=="prep":
		tile(231,26,178,18,PLATE,currency_color())
		coin(Vector2(244,35))
		text(256,32,"ЗА ПЕРВУЮ ВОЛНУ  +%d"%b.reinforcement,currency_color())
	box(0,280,640,80,SHADE)
	box(0,280,640,1,accent().darkened(0.25))
	tile(3,284,202 if selected!=null else 247,72)

func tower_cards():
	for i in 3:
		var x=254+67*i
		var cx=x+31
		var ok=b.can_buy(i)
		var hot=choice==i or (ok and b.tutorial)
		var pointer=Rect2(x,284,63,72)
		var over=pointer.has_point(get_local_mouse_position()/2.0)
		var cost=(City.PRICING if city else Battle.PRICES)[i]
		if ok:buttons.append([pointer,["a","m","g"][i]])
		var base=Color("204a5d") if city else Color("205042")
		var face=base if hot else (Color("263c58") if ok else Color("18263e"))
		tile(x,284,63,72,face.lightened(0.09) if over and ok else face,accent() if hot or (over and ok) else (SILVER if ok else IRON))
		bevel(x+3,287,57,36,INK,2)
		if city:city_tower(b.dict_tower(Vector2(cx,305),i),Vector2(cx,305))
		else:stamp(card_art[i],Vector2(cx,305))
		bevel(x+3,287,12,12,accent() if hot else EDGE,2)
		text(x+7,289,str(i+1),INK if hot else WHITE)
		text(cx,327,City.LABELS[i][0] if city else ["ЛУЧНИЦА","СТАТУЯ","ГОЛЕМ"][i],WHITE if ok else DIM,true)
		box(x+5,337,53,1,face.lightened(0.13))
		coin(Vector2(cx-12,346))
		text(cx+5,342,str(cost),currency_color() if ok else (CORAL if b.gold<cost else DIM),true)
		if hot:box(x+12,354,39,2,accent())

func free_tips():
	var i=choice if choice>=0 else 3
	var a=[
		["ЛУЧНИЦА   /   ОДНА ЦЕЛЬ","СТРЕЛЯЕТ КАЖДЫЕ 1.25 С.","СО СТАТУЕЙ УСПЕЕТ УДАРИТЬ ЕЩЁ РАЗ."],
		["СТАТУЯ   /   ЦЕПНАЯ МОЛНИЯ","БЬЁТ ДО 3 ЦЕЛЕЙ ОДНИМ РАЗРЯДОМ.","ЗАМЕДЛЯЕТ ВРАГОВ НА 40% НА 1 С."],
		["ГОЛЕМ   /   КАМНЕПАД","НУЖНЫ ДВЕ КЛЕТКИ ПО ГОРИЗОНТАЛИ.","КАМНИ ПАДАЮТ С ЗАДЕРЖКОЙ."],
		["ОБОРОНА ДРЕВА","ВЫБЕРИ БАШНЮ ИЛИ НАЖМИ 1, 2, 3.","НАЖМИ НА ПЛЮС, ЧТОБЫ ЕЁ ПОСТРОИТЬ."]
	][i]
	if city:
		a=[
			["ТУРЕЛЬ   /   ПУЛЕМЁТ","ЧЕРЕЗ 1 С БЕЗ ОГНЯ СТВОЛ ОСТЫВАЕТ.","ПРИ ПЕРЕГРЕВЕ ТУРЕЛЬ ПРЕКРАТИТ ОГОНЬ."],
			["ТЕСЛА   /   КРУГОВОЙ РАЗРЯД","БЬЁТ ВСЕХ В РАДИУСЕ ОДНОВРЕМЕННО.","НА ВТОРОМ УРОВНЕ ЗАМЕДЛЯЕТ ЛУЧНИЦ."],
			["БУНКЕР   /   НАВЕСНОЙ ОГОНЬ","ГРАНАТА ЛЕТИТ 0.85 С БЕЗ УПРЕЖДЕНИЯ.","ЦЕЛЬСЯ В ГРУППЫ НА ПОВОРОТЕ."],
			["ОБОРОНА РЕАКТОРА","ВЫБЕРИ БАШНЮ ИЛИ НАЖМИ 1, 2, 3.","НАЖМИ НА ПЛЮС, ЧТОБЫ ЕЁ ПОСТРОИТЬ."]
		][i]
	if choice<0 and tactical:
		a=["ТАКТИЧЕСКАЯ ПАУЗА","СТРОЙ, ПРОДАВАЙ И УЛУЧШАЙ БАШНИ.","ВРЕМЯ И ПЕРЕЗАРЯДКА ОСТАНОВЛЕНЫ."]
	text(12,292,a[0],accent())
	box(12,303,228,1,EDGE)
	text(12,309,a[1])
	text(12,324,a[2])
	text(12,340,"ПКМ ОТМЕНЯЕТ ВЫБОР." if choice>=0 else ("ПРОБЕЛ - ПРОДОЛЖИТЬ." if tactical else "ПРОБЕЛ - ТАКТИЧЕСКАЯ ПАУЗА."),DIM)

func wave_tile():
	var counts=b.wave_plan()[b.wave]
	var running=b.phase=="fight"
	var finished=b.phase in ["won","lost"]
	var next=mini(b.wave+int(running),b.wave_plan().size()-1)
	var rect=Rect2(456,284,181,38)
	var active=not finished and rect.has_point(get_local_mouse_position()/2.0)
	tile(456,284,181,38,Color("27425b") if active else PLATE,accent() if active else EDGE)
	if not finished:buttons.append([rect,"scout"])
	var label="СЛЕДУЮЩАЯ ВОЛНА  %d  >"%(next+1) if next!=b.wave else "СОСТАВ ВОЛНЫ  %d  >"%(b.wave+1)
	text(547,291,label if not finished else "СОСТАВ ВОЛНЫ",accent(),true)
	if next!=b.wave:counts=b.wave_plan()[next]
	var lineup=("ЛУЧ %d  РЫЦ %d  ГОЛ %d  МОН %d" if city else "ПЕХ %d  ПАУ %d  МЕХ %d  ЭКЗ %d") if counts.size()>3 else ("ЛУЧН. %d  РЫЦ. %d  ГОЛЕМ %d" if city else "ПЕХОТА %d  ПАУКИ %d  МЕХА %d")
	text(547,307,lineup%counts,WHITE,true)
	if b.ready_wave():
		var label_start="НАЧАТЬ ВОЛНУ  >"
		if not b.tutorial and b.wave>0:
			label_start=("СТАРТ +%d ЭНЕРГОНА / %d С" if city else "СТАРТ  +%d ЗОЛ.  /  %d С")%[ceili(b.remaining),ceili(b.remaining)]
		button(456,326,181,30,label_start,"go",true,true)
	else:
		tile(456,326,181,30)
		if running:
			var pending_count=b.units.size()+b.pending.size()
			var wave_counts=b.wave_plan()[b.wave]
			var total=wave_counts.reduce(func(a,n):return a+n,0)
			text(547,333,"ОСТАЛОСЬ ВРАГОВ   %d / %d"%[pending_count,total],GOLD,true)
			box(465,346,163,3,SHADE)
			box(465,346,roundi(163.0*(1-float(pending_count)/total)),3,accent())
		else:
			text(547,337,"БОЙ ОКОНЧЕН" if finished else "ПОДГОТОВКА БЕЗ ТАЙМЕРА",GOLD,true)

# Centres and width of the wave marks after "ВОЛНА 8/8": three waves keep wide
# marks, more waves share the room up to the tile's edge (x 431).
static func wave_pips(total):
	if total<=3:return [range(total).map(func(j):return 401+10*j),6]
	var step=minf(6.0,30.0/total)
	return [range(total).map(func(j):return 398+step*j),clampi(int(step)-2,2,4)]

func modal(x,y,w,h,edge):
	buttons.clear()
	if not veil:
		veil=Image.create(1280,720,false,Image.FORMAT_RGBA8)
		veil.fill(Color("040a20a8"))
	frame.blend_rect(veil,Rect2i(0,0,1280,720),Vector2i.ZERO)
	bevel(x-3,y-3,w+6,h+8,SHADE,9)
	bevel(x-1,y-1,w+2,h+2,edge,7)
	bevel(x,y,w,h,INK,6)
	for s in [-1,1]:
		var px=x+10 if s<0 else x+w-11
		for py in [y+9,y+h-10]:
			dot(Vector2(px,py),edge,3)
			dot(Vector2(px,py),WHITE)

func dossier_actor(k,p):
	var u={"dir":Vector2.RIGHT,"s":4.0}
	if city:
		match k:
			0:elf_unit(p,u,0,0)
			1:knight(p,u,0,0)
			2:siege_walk(p,u)
			3:monk(p,u,0,0)
	else:
		part(poses[0],Rect2i(0,k*72,72,72),p-Vector2(18,33))

func dossier():
	modal(86,39,468,282,accent())
	text(320,51,"РАЗВЕДКА   /   "+("ФЭНТЕЗИ" if city else "САЙ-ФАЙ"),accent(),true)
	var stride=88 if b.campaign else 147
	for j in b.wave_plan().size():
		button(102+stride*j,68,stride-5,23,"ВОЛНА %d"%(j+1)+("  •" if b.wave==j else ""),"wave"+str(j),true,scouting==j)
	var counts=b.wave_plan()[scouting]
	var names=["ЛУЧНИЦА","РЫЦАРЬ","ГОЛЕМ","МОНАХ"] if city else ["СОЛДАТ","ПАУК","МЕХА","ЭКЗОСОЛДАТ"]
	var traits=["ВЫХОДИТ В ТРОЙКЕ","ИММУНИТЕТ К ЗАМЕДЛЕНИЮ","ИММУНИТЕТ К ЗАМЕДЛЕНИЮ","АУРА ВДВОЕ СНИЖАЕТ УРОН ПО СОСЕДЯМ"] if city else ["БРОНЯ СМЯГЧАЕТ УДАР КАМНЕЙ","БЫСТРО БЕЖИТ В СТАЕ","ТЯЖЁЛАЯ МАШИНА","БРОНЯ ОТ КАМНЕЙ. ЗАМЕДЛЕНИЕ ВДВОЕ СЛАБЕЕ"]
	var columns=[230,304,370,434,505]
	for j in 5:text(columns[j],101,["ЧИСЛО","ЗДОРОВЬЕ","СКОРОСТЬ","ЭНЕРГОН" if city else "ЗОЛОТО","ПРОРЫВ"][j],DIM,true)
	# A chapter with monks or exo-soldiers needs a fourth, so all rows get shorter.
	var kinds=counts.size()
	var row=53 if kinds==3 else 41
	var lift=0 if kinds==3 else 5
	for k in kinds:
		var y=114+row*k-lift
		var on=counts[k]>0
		tile(102,y,436,row-4,PLATE if on else Color("151f36"),EDGE if on else Color("2a3b56"))
		var feet=([34,36,43,36] if city else [35,31,38,35])[k]-(0 if kinds==3 else [4,5,8,5][k])
		dossier_actor(k,Vector2(130,y+feet))
		var top=y+(11 if kinds==3 else 8)
		var low=y+(29 if kinds==3 else 23)
		text(160,top,names[k],WHITE if on else DIM)
		var nums=[counts[k],b.health_for(scouting)[k],(City.MARCH if city else Battle.SPEED)[k],(b.rewards if city else b.loot)[k],(City.CITY_DAMAGE if city else Battle.BASE_DAMAGE)[k]]
		for j in 5:text(columns[j],top,str(nums[j]) if on else "-",[accent(),WHITE,WHITE,currency_color(),CORAL][j] if on else EDGE,true)
		if on:
			var protected=(city and k in [1,2]) or (not city and k in [0,Battle.EXO])
			if protected:shield(Vector2(166,low+4),not city)
			if city and k==City.MONK:ring(Vector2(166,low+3),5,SUN)
			var marked=protected or (city and k==City.MONK)
			text(180 if marked else 160,low,traits[k],DIM)
		else:text(160,low,"В ЭТОЙ ВОЛНЕ НЕ ПОЯВИТСЯ",EDGE)
	text(104,283,"ПРОРЫВ ПОКАЗЫВАЕТ, СКОЛЬКО ЖИЗНЕЙ",DIM)
	text(104,296,"ОТНИМЕТ ОДИН ВРАГ. БОЙ ПРИОСТАНОВЛЕН.",DIM)
	button(386,278,152,29,"ВЕРНУТЬСЯ","unscout",true,true)

# Scanlines for a stepped, five-point medal. Split lower points leave a V cutout.
func medal(cx,cy,lit):
	var radius=[0,1,1,2,2,3,3,5,10,13,12,11,10,9,8,7,7,7,7,8,8,8,9,9]
	var hi=Color("fff8b5") if lit else Color("556686")
	var lo=Color("cb6b21") if lit else Color("253858")
	var main=GOLD if lit else Color("354969")
	var shadow=SUN if lit else Color("304562")
	for edge in [true,false]:
		for i in radius.size():
			var width=radius[i]
			var gap=maxi(0,(i-18)*2-1)
			for side in [-1,1]:
				var col=hi if (i<9 or side<0 and i<15) else lo
				if edge:col=SHADE
				var thick=int(edge)*2
				var start=cx-width if side<0 else cx+gap
				box(start-thick,cy-12+i-thick,width-gap+1+thick*2,1+thick*2,col)
				if edge or i<3 or i>21:continue
				var inner=maxi(0,width-2)
				var cut=0 if i<=16 else gap+2
				var x=cx-inner if side<0 else cx+cut
				box(x,cy-12+i,inner-cut+1,1,main if side<0 else shadow)
	if lit:
		bar(Vector2(cx-3,cy-2),3,1,WHITE)
		bar(Vector2(cx-2,cy-2),1,3,WHITE)

func results():
	var won=b.phase=="won"
	var tint=GOLD if won else CORAL
	modal(72,19,496,322,tint)
	var title=("ГОРОД СПАСЁН" if city else "ДРЕВО СПАСЕНО") if won else ("РЕАКТОР РАЗРУШЕН" if city else "ДРЕВО ПАЛО")
	if b.campaign:title=b.TITLE+"  /  "+("ПОБЕДА" if won else ("РЕАКТОР РАЗРУШЕН" if city else "ДРЕВО ПАЛО"))
	elif b.get("map")!=null:title=b.map.name+"  /  "+("ПОБЕДА" if won else ("РЕАКТОР РАЗРУШЕН" if city else "ДРЕВО ПАЛО"))
	text(320,31,title,tint,true)
	var n=b.rating()
	for i in 3:
		var dt=finish_delay-1.35-i*0.14
		var pop=clampf(dt/0.28,0,1)
		var h=61+abs(i-1)*4-roundi(5*sin(pop*PI))
		var x=320+(i-1)*37
		medal(x,h,i<n and dt>=0)
		if i<n and dt>0 and dt<0.44:
			glint(Vector2(x+11,h-8),WHITE,2)
	for s in [-1,1]:
		box(163 if s<0 else 389,62,88,1,EDGE)
		for j in 3:
			var q=Vector2(320+s*(65+6*j),62)
			dot(q,tint,4-j)
	var metrics=["ЖИЗНИ","УНИЧТОЖЕНО","ПРОРВАЛИСЬ","ПОТРАЧЕНО"]
	var values=["%d / 10"%b.lives,str(b.kills),str(b.breaches),str(b.gold_spent)]
	for i in 4:
		var x=88+117*i
		tile(x,86,113,36)
		text(x+56,93,metrics[i],DIM,true)
		text(x+56,107,values[i],[MINT if b.lives>=5 else CORAL,WHITE,CORAL if b.breaches else WHITE,currency_color()][i],true)
		if i==3:coin(Vector2(x+31,111))
	text(92,133,"БАШНЯ",accent())
	for j in 3:text([345,427,512][j],133,["УРОН","УБИЙСТВА","ЗАТРАТЫ"][j],accent(),true)
	var largest=1
	for entry in b.ledger:largest=maxi(largest,entry.damage)
	if b.ledger.is_empty():text(320,195,"БАШНИ НЕ ПОСТРОЕНЫ",DIM,true)
	for i in 4:
		var idx=result_page*4+i
		if idx>=b.ledger.size():break
		var entry=b.ledger[idx]
		var y=146+i*27
		var name0=(City.LABELS if city else Battle.NAMES)[entry.kind][entry.level]
		tile(88,y,464,24,PLATE if i%2==0 else Color("18273f"),Color("344961"))
		bevel(94,y+4,23,16,IRON,2)
		text(106,y+8,str(entry.id),WHITE,true)
		text(124,y+8,name0,DIM if entry.sold else WHITE)
		if entry.sold:text(253,y+8,"ПРОДАНА",DIM,true)
		elif entry.level==1:text(252,y+8,"УР. 2",GOLD,true)
		text(345,y+5,str(entry.damage),WHITE,true)
		box(314,y+16,62,3,INK)
		box(314,y+16,roundi(entry.damage*62.0/largest),3,accent())
		text(427,y+8,str(entry.kills),WHITE,true)
		text(512,y+8,str(entry.spent),currency_color(),true)
	var pages=maxi(1,ceili(b.ledger.size()/4.0))
	text(91,266,"ОБЩИЙ УРОН   %d"%b.total_damage,accent())
	if pages>1:
		button(427,259,29,21,"<","prev_result",result_page>0)
		text(490,266,"%d / %d"%[result_page+1,pages],WHITE,true)
		button(523,259,29,21,">","next_result",result_page+1<pages)
	else:text(514,266,"ВОЛНА %d / %d"%[b.wave+1,b.wave_plan().size()],DIM,true)
	box(88,285,464,1,EDGE)
	if b.tutorial and not city and won:
		button(88,294,90,31,"ПОВТОРИТЬ","reset")
		button(183,294,126,31,"СВОБОДНАЯ ИГРА","switch")
		button(314,294,136,31,"К КАМПАНИИ  >","chapter",true,true)
		button(455,294,97,31,"ГЛАВНОЕ МЕНЮ","home")
		return
	button(88,294,141,31,"НАЧАТЬ ЗАНОВО","reset",true,not won)
	if b.campaign:
		button(236,294,168,31,"К КАМПАНИИ","chapter",true,won)
	elif b.get("map")!=null:
		button(236,294,168,31,"К РЕДАКТОРУ","to_editor",true,won)
	else:
		button(236,294,168,31,"СВОБОДНАЯ ИГРА" if b.tutorial else "ПРОЙТИ ОБУЧЕНИЕ","switch",true,won)
	button(411,294,141,31,"ГЛАВНОЕ МЕНЮ","home")

func chapter_hover(i):
	if chapter_focus!=i:
		chapter_focus=i
		play(20)

# The faction's chapter list. One row per chapter, then the way back.
func chapter_list():
	var list=CHAPTERS[story_sci]
	var tint=AQUA if story_sci else MINT
	var height=96+38*list.size()
	var top=180-height/2
	var mouse=get_local_mouse_position()/2.0
	var rows=[]
	for i in list.size():rows.append(Rect2(176,top+42+38*i,288,32))
	if mouse!=chapter_mouse:
		chapter_mouse=mouse
		for i in rows.size():
			if rows[i].has_point(mouse):chapter_hover(i)
	modal(160,top,320,height,tint)
	text(320,top+14,("САЙ-ФАЙ" if story_sci else "ФЭНТЕЗИ")+"   /   КАМПАНИЯ",tint,true)
	for i in list.size():
		var r=rows[i]
		var lit=chapter_focus==i
		tile(r.position.x,r.position.y,r.size.x,r.size.y,Color("1d3a52") if lit else PLATE,tint if lit else EDGE)
		buttons.append([r,"chapter%d"%i])
		text(r.position.x+12,r.position.y+6,"ГЛАВА %d"%(i+1),tint)
		text(r.position.x+12,r.position.y+19,list[i].TITLE,WHITE if lit else SILVER)
		for j in 3:medal(int(r.position.x)+218+22*j,int(r.position.y)+17,j<stars.get(list[i].KEY,0))
	button(261,top+height-36,118,26,"НАЗАД","return",true,chapter_focus==list.size())

func chapter_panel():
	var chapter=CHAPTERS[story_sci][chapter_focus]
	var tint=AQUA if story_sci else MINT
	var best=stars.get(chapter.KEY,0)
	modal(100,10,440,340,tint)
	text(120,24,("САЙ-ФАЙ" if story_sci else "ФЭНТЕЗИ")+"   /   ГЛАВА %d"%(chapter_focus+1),tint)
	text(120,40,chapter.TITLE,GOLD)
	text(393,31,"РЕКОРД",DIM)
	for i in 3:medal(450+28*i,34,i<best)
	trim(118,55,404,164,EDGE)
	frame.blit_rect(viaduct_thumb if story_sci else (grove.thumbnail if chapter==Thicket else river.thumbnail),Rect2i(0,0,800,320),Vector2i(240,114))
	# The marker rings the base: the Tree stands lower on the deep forest map.
	var marker=Vector2(495,181) if chapter==Thicket else Vector2(495,141)
	var radius=roundi(10+sin(front.clock*2.2)*2)
	ring(marker,radius,GOLD)
	glint(marker,WHITE,3)
	if story_sci:
		stamp(vega_image,Vector2(151,264))
		text(192,228,"КАПИТАН ВЕГА   /   5 ВОЛН",GOLD)
		text(192,244,"ЛУЧНИЦЫ ВЫШЛИ К ГРУЗОВЫМ ПУТЯМ. К РЕАКТОРУ")
		text(192,256,"ВЕДЁТ ЛИШЬ ОДИН ВИАДУК. УДЕРЖИ ЕГО.")
		text(192,273,"ЗАЩИТИ РЕАКТОР ОТ ПЯТИ ВОЛН ПРОТИВНИКА.",AQUA)
	elif chapter==Thicket:
		stamp(art[0],Vector2(151,261))
		text(192,228,Thicket.BRIEF[0],GOLD)
		text(192,244,Thicket.BRIEF[1])
		text(192,256,Thicket.BRIEF[2])
		text(192,273,Thicket.BRIEF[3],MINT)
	else:
		stamp(art[0],Vector2(151,261))
		text(192,228,"ЭЙРА   /   5 ВОЛН",GOLD)
		text(192,244,"МАШИНЫ НАШЛИ СТАРЫЙ МОСТ. МЫ ВЫВОДИМ ЖИТЕЛЕЙ")
		text(192,256,"ИЗ РОЩИ, А ТЫ ПРИКРОЙ ПЕРЕПРАВУ.")
		text(192,273,"ЗАЩИТИ ДРЕВО ОТ ПЯТИ ВОЛН ПРОТИВНИКА.",MINT)
	button(120,302,120,31,"<  НАЗАД","return",true,brief_focus==0)
	button(249,302,271,31,"НАЧАТЬ МИССИЮ  >" if not best else "СЫГРАТЬ ЕЩЁ РАЗ  >","crossing",true,brief_focus==1)

# A chapter's one-time hint over the whole bottom panel: the mentor, what
# happened and what to do about it, and the button that closes it.
func hint_panel():
	tile(3,284,634,72,PLATE,GOLD)
	if city:stamp(vega_image,Vector2(40,roundi(321+sin(clock*2))))
	else:stamp(art[0],Vector2(40,320+roundi(sin(clock*2))))
	text(84,290,hint.title,AQUA if city else GOLD)
	for j in hint.lines.size():text(84,305+12*j,hint.lines[j])
	button(512,318,118,30,"ПОНЯТНО  >","hint_ok",true,true)
	text(571,303,"ПРОБЕЛ",DIM,true)

func campaign_tips():
	var lines=b.NOTES[b.wave]
	if city:
		stamp(vega_image,Vector2(40,roundi(321+sin(clock*2))))
		text(84,291,"ВЕГА  /  "+b.TITLE,AQUA)
		if b.phase=="won":
			lines=["ВИАДУК УДЕРЖАН!","РЕАКТОР ПОД ЗАЩИТОЙ.","ГОРОД СНОВА С ТОКОМ."]
		elif b.phase=="lost":
			lines=["ОНИ ПРОРВАЛИСЬ К РЕАКТОРУ.","СМЕНИ ПОЗИЦИИ И ПОПРОБУЙ","ЕЩЁ РАЗ."]
	else:
		stamp(art[0],Vector2(40,320+roundi(sin(clock*2))))
		text(84,291,"ЭЙРА  /  "+b.TITLE,GOLD)
		if b.phase=="won":
			lines=b.get("WON") if b.get("WON")!=null else ["МОСТ ВЫСТОЯЛ!","ДРЕВО СНОВА СВЕТИТСЯ.","ОБА БЕРЕГА В БЕЗОПАСНОСТИ."]
		elif b.phase=="lost":
			lines=["ОНИ ПРОРВАЛИСЬ К ДРЕВУ.","СМЕНИ ПОЗИЦИИ И ПОПРОБУЙ","ЕЩЁ РАЗ."]
	for j in 3:text(84,308+15*j,lines[j])
