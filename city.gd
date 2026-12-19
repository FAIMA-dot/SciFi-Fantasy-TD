extends "res://vega.gd"
var choosing=false
var pick_lesson=true
# Campaign: faction choice, then the faction's chapter list, then the briefing.
var pick_story=false
var chapters_open=false
var story_sci=false
var chapter_focus=0
var faction_focus=0
var faction_mouse=Vector2(-99,-99)
const PICK=["sci","fantasy","return"]
const CARD=[Rect2(207,178,110,127),Rect2(323,178,110,127),Rect2(261,314,118,26)]

var front=preload("res://front.gd").new()
var buttons=[]
var choice=-1
var selected=null
# The selected tower waits for a click on the enemy it must shoot first.
var aiming=false
var muted=false
var mixer=preload("res://mixer.gd").new()
var speed=1
var tactical=false

func lesson_waiting():
	return city and (b.awaiting_tesla() or b.awaiting_upgrade())

func pause_tip():
	if tactical:
		return ["В СВОБОДНОЙ ИГРЕ НА ПАУЗЕ", "МОЖНО И ПРОДАВАТЬ БАШНИ.", "ПРОБЕЛ - ПРОДОЛЖИТЬ."]
	return ["ПРОБЕЛ - ТАКТИЧЕСКАЯ ПАУЗА.", "СТРОЙ И УЛУЧШАЙ БАШНИ.", "ЕЩЁ РАЗ - ПРОДОЛЖИТЬ."]

func play(k,x=320.0,delay=0.0):
	if not muted:
		mixer.trigger(k,x,delay,speed)


func button(x,y,w,h,title,id,enabled=true,hot=false):
	var rect=Rect2(x,y,w,h)
	var c=Color("254566") if enabled else Color("192641")
	if hot and enabled:
		c=Color("146357")
	if enabled:
		buttons.append([rect,id])
		if rect.has_point((get_local_mouse_position()/2.0)):
			c=c.lightened(0.16)
	box(x,y,w,h,c)
	trim(x,y,w,h,MINT if hot and enabled else Color("537292"))
	if title!="":
		text(x+w/2,y+h/2-3,title,WHITE if enabled else DIM,true)

# The aim order button: a crosshair the player recognises, then a close button.
func aim_controls():
	var can=can_aim()
	button(350,323,64,29,"","aim",can,aiming)
	var c=WHITE if can else DIM
	crosshair(Vector2(360,337),c)
	text(370,334,"ПРИЦЕЛ",c)
	button(418,323,32,29,"×","close")

func can_aim():
	return selected!=null and not b.tutorial and b.can_focus(selected.k)

func crosshair(p,c):
	ring(p,4,c)
	for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		segment(p+d*3,p+d*7,c)
	box(p.x,p.y,1,1,c)

func pick_focus(i):
	if faction_focus!=i:
		faction_focus=i
		play(20)

func draw_factions():
	var mouse=get_local_mouse_position()/2.0
	if mouse!=faction_mouse:
		faction_mouse=mouse
		for i in 3:
			if CARD[i].has_point(mouse):pick_focus(i)
	var a=front.clock
	bevel(205,150,230,23,NAVY,5)
	text(320,158,("КАМПАНИЯ" if pick_story else ("ОБУЧЕНИЕ" if pick_lesson else "СВОБОДНАЯ ИГРА"))+"  /  ВЫБЕРИ ФРАКЦИЮ",GOLD,true)
	for i in 2:
		var x=int(CARD[i].position.x)
		var y=178
		var tint=AQUA if i==0 else GOLD
		var lit=faction_focus==i
		var bg=Color("152e52") if i==0 else Color("153829")
		bevel(x-1,y+2,112,129,NAVY,6)
		bevel(x,y,110,127,tint if lit else tint.darkened(0.45),5)
		bevel(x+2,y+2,106,123,NAVY,4)
		bevel(x+4,y+4,102,80,bg,3)
		for j in 10:
			var v=fposmod(j*13.8-a*8,65)
			dot(Vector2(x+10+fposmod(j*39,86),y+11+v),tint.darkened(0.3),1+j%2)
		for j in 3:
			var r=32+j*4+sin(a*1.5)*2
			ring(Vector2(x+55,y+46),r,bg.lerp(tint,0.1+0.05*j))
		stamp(vega_image if i==0 else art[0],Vector2(x+55,y+47+roundi(sin(a*2+i))))
		box(x+3,y+82,104,1,tint)
		text(x+55,y+90,"САЙ-ФАЙ" if i==0 else "ФЭНТЕЗИ",tint,true)
		text(x+55,y+104,"КАПИТАН ВЕГА" if i==0 else "ЭЙРА",WHITE,true)
		for side in [-1,1]:
			for j in 3:box(x+54+side*(7+j*4),y+118,2,1,tint)
		if lit:
			bar(Vector2(x+55,y+118),6,3,tint)
			box(x+9+int(fposmod(a*45,77)),y,14,2,WHITE)
		buttons.append([CARD[i],PICK[i]])
	button(261,314,118,26,"НАЗАД","return",true,faction_focus==2)

func vega():
	var y=roundi(285+sin(clock*2))
	stamp(vega_image,Vector2(40,y+36))
	if fposmod(clock,4.5)<0.12:
		for eye in [[40,9],[56,4]]:
			box(eye[0],y+31,eye[1],5,Color("ffbc87"))
			box(eye[0],y+33,eye[1],1,NAVY)
	if sin(7*clock)>0:box(24,y+30,5,2,WHITE)
	text(85,291,"ВЕГА  /  КАПИТАН",AQUA)
	var lines=[]
	if b.phase=="won":
		lines=["РЕАКТОР В БЕЗОПАСНОСТИ!","ГОРОД СНОВА ПОЛУЧАЕТ ТОК.","ОТЛИЧНАЯ РАБОТА!"]
	elif b.phase=="lost":
		lines=["МЫ ПОТЕРЯЛИ РЕАКТОР.","ДАВАЙ ПОПРОБУЕМ СНОВА.",""]
	elif b.awaiting_tesla():
		lines=["СТОП! ОДНОЙ ТУРЕЛИ МАЛО.","ВЫБЕРИ ТЕСЛУ И ПОСТАВЬ","ЕЁ НА ПЛЮС СПРАВА."]
		if choice>=0:lines=["НАЖМИ НА ЗЕЛЁНЫЙ ПЛЮС.","ТЕСЛА БЬЁТ ВСЕХ ВРАГОВ","В РАДИУСЕ РАЗРЯДА."]
	elif b.awaiting_upgrade():
		if b.towers[2].lv==0:
			lines=["ЕСТЬ ЭНЕРГОН! БОЙ ЖДЁТ.","УЛУЧШИ БУНКЕР ДЛЯ СТРЕЛЬБЫ","СРАЗУ В ДВЕ СТОРОНЫ."]
		else:
			lines=["ЕСТЬ ЭНЕРГОН! БОЙ ЖДЁТ.","УЛУЧШИ ТЕСЛУ. ОНА ЗАМЕДЛИТ","ЛУЧНИЦ У ПОВОРОТА."]
	elif tactical and b.phase=="fight":
		lines=pause_tip()
	elif b.phase=="fight":
		if b.wave==0 and b.towers.size()>1:
			lines=pause_tip()
		elif b.wave==0 and b.towers.size()==1:
			lines=["ТУРЕЛЬ СТРЕЛЯЕТ ОЧЕРЕДЬЮ.","СТВОЛ КРАСНЕЕТ ПРИ НАГРЕВЕ.","КОПИ %d ЭНЕРГОНА НА ТЕСЛУ."%City.PRICING[1]]
		elif b.wave==1:
			lines=["ГРАНАТА ЛЕТИТ ПО ДУГЕ.","ЦЕЛЬ УСПЕЕТ УЙТИ, ЗАТО","СЛЕДОМ ИДЁТ ВЕСЬ ОТРЯД."]
		elif b.towers[2].lv==1 and b.elapsed-b.towers[2].last_shot<2.6:
			lines=["БУНКЕР БЬЁТ НА ДВА ФЛАНГА.","ЦЕЛЬ ОДНА? ОБЕ ГРАНАТЫ","ПОЛЕТЯТ В НЕЁ."]
		else:
			lines=["ГОЛЕМУ НЕ СТРАШЕН КОНТРОЛЬ.","ОН МЕДЛЕННЫЙ, НО ПРОЧНЫЙ.","ЗАЩИТИ РЕАКТОР!"]
	elif choice>=0:
		lines=["НАЖМИ НА ЗЕЛЁНЫЙ ПЛЮС.","ЛИНИЯ НА ДОРОГЕ ПОКАЖЕТ","ЗОНУ ПОРАЖЕНИЯ."]
	elif b.wave==0:
		lines=["Я КАПИТАН ВЕГА. ПРИКРОЙ","РЕАКТОР ОТ ЛУЧНИЦ!","СТАВЬ ТУРЕЛЬ У ПОВОРОТА."]
	elif b.wave==1:
		lines=["РЫЦАРИ НЕ ЗАМЕДЛЯЮТСЯ.","ПОСТАВЬ БУНКЕР У ТЕСЛЫ.","ПОТОМ НАЧНИ ВТОРУЮ ВОЛНУ."] if b.towers.size()==2 else ["ВПЕРЕДИ %d ЛУЧНИЦ И %d РЫЦАРЯ."%[b.roster[1][0],b.roster[1][1]],"НАЧНИ ВТОРУЮ ВОЛНУ.","ПРОБЕЛ - ПАУЗА В БОЮ."]
	elif b.ready_wave():
		lines=["СИСТЕМЫ ГОТОВЫ.","НАЧНИ ФИНАЛЬНУЮ ВОЛНУ.","ДЕРЖИ ОБОРОНУ!"]
	elif b.towers[0].lv==1:
		lines=["ЭНЕРГОНА ХВАТИТ ЕЩЁ НА","ОДНО УЛУЧШЕНИЕ. ВЫБЕРИ","ТЕСЛУ ИЛИ БУНКЕР."]
	else:
		lines=["ВПЕРЕДИ ГОЛЕМ! НАЖМИ","НА ТУРЕЛЬ И УЛУЧШИ ЕЁ.","ОНА БУДЕТ ЧАЩЕ СТРЕЛЯТЬ."]
	for i in 3:text(84,308+15*i,lines[i])

func city_select():
	var k=selected.k
	var lv=selected.lv
	city_tower(selected,Vector2(28,320))
	text(52,289,City.LABELS[k][lv],AQUA)
	text(52,304,"РАДИУС %d / %.2f С"%[b.reach[k][lv],City.RATE[k][lv]])
	var stats=["УРОН %d / %d ПУЛЬ"%[b.power[0],City.BURST[lv]],"УРОН %d / ВСЕМ"%b.power[1][lv],"УРОН %d×%d / ВЗРЫВ %d"%[lv+1,b.power[2],City.RADIUS]]
	text(52,319,stats[k])
	text(52,334,["ОСТЫВАНИЕ %.1f С"%City.COOL[lv],"ЗАМЕДЛЕНИЕ 55% НА 1 С" if lv else "КРУГОВОЙ РАЗРЯД","ПО ЛУЧНИЦЕ %d ЗА ЗАЛП"%City.ARCHER_SALVO][k],GOLD)
	if not b.tutorial:
		button(208,288,137,29,"УЛУЧШИТЬ  %d"%b.costs[k] if lv==0 else "МАКСИМУМ","up",b.can_upgrade(selected),true)
		button(208,323,137,29,"ВСЕ В РАДИУСЕ" if k==1 else "ЦЕЛЬ / "+Battle.TARGETS[selected.mode],"mode",k!=1)
		button(350,288,100,29,"ПРОДАТЬ +%d"%b.refund(selected),"sell")
		aim_controls()
		return
	button(212,287,140,25,"УЛУЧШИТЬ  %d"%b.costs[k] if lv==0 else "МАКСИМУМ","up",b.can_upgrade(selected),true)
	button(357,287,94,25,"ЗАКРЫТЬ","close")
	var tips=[
		["ЩИТ ДЛЯ СТРЕЛКА. ТУРЕЛЬ СТРЕЛЯЕТ","ЧАЩЕ И БЫСТРЕЕ ОСТЫВАЕТ."],
		["УРОН 10. РАДИУС 90. ЗАМЕДЛЯЕТ ЛУЧНИЦ.","РЫЦАРИ И ГОЛЕМ НЕУЯЗВИМЫ К КОНТРОЛЮ."],
		["ДВА ВЫСТРЕЛА ПО ФЛАНГАМ ИЛИ ВМЕСТЕ.","ДАЛЬНОСТЬ 126. ПОЛЁТ 0.85 С."]]
	text(214,320,"УРОВЕНЬ 2",AQUA)
	for i in 2:text(214,333+12*i,tips[k][i],DIM)
