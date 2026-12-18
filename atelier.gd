extends "res://console.gd"
# The map editor, built into the game. The main menu opens a list of the
# player's maps; a map opens on the field: paint the road from the portal to the
# base, move the portal and the base along their edges, place decor, set the
# waves, save and play. Maps live in user://maps (see map_store.gd).
const MapStore=preload("res://map_store.gd")
const CustomBattle=preload("res://custom_battle.gd")
const CustomCity=preload("res://custom_city.gd")
const PAGE=5
const TOOL_NAMES={"road":"ТРОПА","erase":"ЛАСТИК","portal":"ПОРТАЛ","stone":"КАМЕНЬ","bush":"КУСТ",
	"flowers":"ЦВЕТЫ","crate":"КОНТЕЙНЕР","substation":"ПОДСТАНЦИЯ","pylon":"ОПОРА ЛЭП"}
var meadow=preload("res://meadow.gd").new()
var library=false
var library_maps=[]
var library_page=0
var library_confirm=""
var editing=false
var draft=null
var draft_route=null
var draft_dirty=true
var preview=null
var since_bake=0.0
var tool=0
var stroke=null
var history=[]
var unsaved=false
var naming=false
var waves_open=false
var notice=["",0.0]

# ---------- The list of maps ----------
func open_library():
	buttons.clear()
	library=true
	library_maps=MapStore.list()
	library_page=clampi(library_page,0,maxi(0,ceili(library_maps.size()/float(PAGE))-1))
	library_confirm=""

func map_library():
	modal(110,20,420,320,GOLD)
	text(320,33,"РЕДАКТОР КАРТ",GOLD,true)
	button(130,48,186,26,"НОВАЯ КАРТА: ФЭНТЕЗИ","new_fantasy")
	button(324,48,186,26,"НОВАЯ КАРТА: САЙ-ФАЙ","new_sci")
	if library_maps.is_empty():
		text(320,160,"ПОКА НЕТ НИ ОДНОЙ КАРТЫ.",DIM,true)
		text(320,176,"НАРИСУЙ ПЕРВУЮ: ОНА СОХРАНИТСЯ ЗДЕСЬ.",DIM,true)
	for i in PAGE:
		var index=library_page*PAGE+i
		if index>=library_maps.size():break
		var map=library_maps[index]
		var y=84+40*i
		var tint=AQUA if map.sci else MINT
		var issue=MapStore.problem(map)
		tile(130,y,380,36)
		text(140,y+7,map.name,WHITE)
		if issue=="":text(140,y+21,("САЙ-ФАЙ" if map.sci else "ФЭНТЕЗИ")+"  /  ВОЛН %d"%map.waves.size(),tint)
		else:text(140,y+21,"НЕ ГОТОВА",CORAL)
		for j in 3:medal(288+25*j,y+18,j<map.best)
		button(366,y+6,52,24,"ИГРАТЬ","lplay%d"%index,issue=="",issue=="")
		button(422,y+6,62,24,"ИЗМЕНИТЬ","ledit%d"%index)
		button(488,y+6,18,24,"?" if library_confirm==map.id else "×","ldel%d"%index,true,library_confirm==map.id)
	if library_confirm!="":text(320,289,"НАЖМИ ? ЕЩЁ РАЗ, ЧТОБЫ УДАЛИТЬ КАРТУ",CORAL,true)
	var pages=ceili(library_maps.size()/float(PAGE))
	if pages>1:
		button(130,306,28,26,"<","lprev",library_page>0)
		button(482,306,28,26,">","lnext",library_page+1<pages)
		text(196,315,"%d / %d"%[library_page+1,pages],DIM,true)
	button(261,306,118,26,"НАЗАД","return",true,true)

func library_action(id):
	var keep=library_confirm
	library_confirm=""
	if id=="return":
		play(21)
		buttons.clear()
		library=false
		return
	if id in ["new_fantasy","new_sci"]:
		play(21)
		var map=MapStore.blank(id=="new_sci")
		map.name="КАРТА %d"%(library_maps.size()+1)
		open_editor(map)
		return
	if id in ["lprev","lnext"]:
		play(15)
		library_page+=1 if id=="lnext" else -1
		return
	for prefix in ["lplay","ledit","ldel"]:
		if not id.begins_with(prefix):continue
		var index=int(id.substr(prefix.length()))
		if index<0 or index>=library_maps.size():return
		var map=library_maps[index]
		match prefix:
			"lplay":play_map(map)
			"ledit":
				play(21)
				open_editor(map)
			"ldel":
				if keep==map.id:
					play(30)
					MapStore.remove(map.id)
					open_library()
				else:
					play(15)
					library_confirm=map.id
		return

func play_map(map):
	if MapStore.problem(map)!="":return
	play(21)
	editing=false
	library=false
	# reset() lives in main.gd, the last script of the chain.
	call("reset",false,map.sci,false,map)

# ---------- The editor ----------
func tools():
	return ["road","erase","portal","base"]+MapStore.DECOR[draft.sci]

func tool_name(t):
	if t=="base":return "РЕАКТОР" if draft.sci else "ДРЕВО"
	return TOOL_NAMES[t]

func open_editor(map):
	buttons.clear()
	library=false
	editing=true
	draft=map
	draft_dirty=true
	preview=null
	tool=0
	stroke=null
	history=[]
	unsaved=false
	naming=false
	waves_open=false
	notice=["",0.0]
	city=map.sci

func leave_editor():
	if unsaved:MapStore.save(draft)
	editing=false
	naming=false
	waves_open=false
	city=false
	play(21)
	open_library()

func say(message):
	notice=[message,2.4]

func editor_frame(delta):
	clock+=delta
	since_bake+=delta
	notice[1]=maxf(0.0,notice[1]-delta)
	if draft_dirty and (stroke==null or since_bake>0.15):bake_preview()
	editor_render()

# Rebuild the field picture from the draft. A finished route gets the same
# road as in battle; a route still being drawn is shown cell by cell.
func bake_preview():
	draft_dirty=false
	since_bake=0.0
	draft_route=MapStore.route(draft)
	if not draft.sci:
		preview=meadow.build(self,draft)
		return
	var road=draft.road.duplicate()
	road[MapStore.portal_cell(draft)]=true
	road[MapStore.base_cell(draft)]=true
	var path=null
	if draft_route.ok:
		path=Curve2D.new()
		for point in draft_route.points:path.add_point(Battle.center(point))
	var old=frame
	frame=Image.create(1280,720,false,Image.FORMAT_RGBA8)
	make_custom_city(draft,path,road)
	preview=district
	frame=old

func field_cell(pos):
	if pos.x<0 or pos.x>=640 or pos.y<24 or pos.y>=280:return null
	return Vector2(floorf(pos.x/32),floorf((pos.y-24)/32))

func editor_render():
	buttons.clear()
	frame.blit_rect(preview,Rect2i(0,48,1280,512),Vector2i(0,48))
	stage_rows=[draft.portal,draft.base]
	if draft.sci:
		forest_gate()
		core()
	else:
		gate()
		heart_light()
	stage_rows=null
	var t=tools()[tool]
	for x in range(MapStore.FIRST_COL,MapStore.LAST_COL+2):
		for y in range(MapStore.TOP_ROW,MapStore.BOTTOM_ROW+2):
			dot(Vector2(x*32,24+y*32),Color(1,1,1,0.55) if draft.sci else Color("1d4a3a"))
	if not draft_route.ok:
		var pulse=0.5+0.5*sin(clock*6)
		for cell in draft_route.bad:
			var c=Battle.center(cell)
			trim(c.x-15,c.y-15,30,30,CORAL.lerp(WHITE,pulse*0.4))
			trim(c.x-14,c.y-14,28,28,INK)
	var hover=field_cell(get_local_mouse_position()/2.0)
	if hover!=null and not waves_open:
		var target=hover
		if t=="portal":target=Vector2(1,clampi(int(hover.y),1,6))
		if t=="base":target=Vector2(18,clampi(int(hover.y),1,6))
		var good=can_apply(t,target)
		var c=Battle.center(target)
		trim(c.x-16,c.y-16,32,32,INK)
		trim(c.x-15,c.y-15,30,30,MINT if good else RED)
	editor_top()
	editor_bottom(t)
	if waves_open:waves_panel()
	if notice[1]>0:
		var w=notice[0].length()*6+24
		box(320-w/2,250,w,18,INK)
		trim(320-w/2,250,w,18,GOLD)
		text(320,256,notice[0],GOLD,true)

func can_apply(t,cell):
	match t:
		"road":return MapStore.paintable(cell)
		"erase":return draft.road.has(cell) or draft.decor.has(cell)
		"portal","base":return true
	return MapStore.paintable(cell) and not draft.road.has(cell)

func editor_top():
	box(0,0,640,24,SHADE)
	box(0,23,640,1,accent().darkened(0.25))
	var rect=Rect2(3,2,222,19)
	var lit=naming or rect.has_point(get_local_mouse_position()/2.0)
	tile(3,2,222,19,Color("27425b") if lit else PLATE,accent() if naming else EDGE)
	buttons.append([rect,"rename"])
	var caret="_" if naming and fposmod(clock,1.0)<0.6 else ""
	text(11,8,"КАРТА  /  ",DIM)
	text(71,8,draft.name+caret,GOLD if naming else WHITE)
	button(230,2,70,19,"ОТМЕНИТЬ","undo",not history.is_empty())
	button(304,2,76,19,"СОХРАНИТЬ","save",true,unsaved)
	button(384,2,74,19,"ИГРАТЬ  >","play",MapStore.problem(draft)=="",true)
	button(462,2,72,19,"К КАРТАМ","leave")
	tile(538,2,99,19,Color("1a3650") if draft.sci else Color("163c39"),accent().darkened(0.5))
	text(587,8,"САЙ-ФАЙ" if draft.sci else "ФЭНТЕЗИ",accent(),true)

func editor_bottom(t):
	box(0,280,640,80,SHADE)
	box(0,280,640,1,accent().darkened(0.25))
	var list=tools()
	for i in list.size():
		button(6+63*i,286,62,24,tool_name(list[i]),"tool%d"%i,true,i==tool)
	var name=tool_name(t)
	var hint
	match t:
		"road":hint=[name+"  /  ЛКМ - ПРОЛОЖИТЬ, ПКМ - СТЕРЕТЬ","ВРАГИ ИДУТ ПО НЕЙ ОТ ПОРТАЛА К "+("РЕАКТОРУ." if draft.sci else "ДРЕВУ.")]
		"erase":hint=[name+"  /  ЛКМ ИЛИ ПКМ - СТЕРЕТЬ","УБИРАЕТ ТРОПУ И ДЕКОР С КЛЕТКИ."]
		"portal":hint=[name+"  /  ЛКМ - ВЫБРАТЬ СТРОКУ","ПОРТАЛ СТОИТ У ЛЕВОГО КРАЯ ПОЛЯ."]
		"base":hint=[name+"  /  ЛКМ - ВЫБРАТЬ СТРОКУ",name+" СТОИТ У ПРАВОГО КРАЯ ПОЛЯ."]
		_:
			hint=[name+"  /  ЛКМ - ПОСТАВИТЬ, ПКМ - УБРАТЬ",
				"УКРАШЕНИЕ: БАШНЮ ПОСТАВИТЬ МОЖНО." if t in MapStore.OPEN_DECOR else "ЗАНИМАЕТ КЛЕТКУ: БАШНЮ ТУТ НЕ ПОСТАВИТЬ."]
	text(10,318,hint[0],accent())
	text(10,332,hint[1])
	text(10,346,"КЛАВИШИ 1-7 ВЫБИРАЮТ ИНСТРУМЕНТ.",DIM)
	tile(452,284,184,38)
	if draft_route.ok:
		text(544,291,"ТРОПА ГОТОВА  /  ДЛИНА %d"%(draft_route.walk.size()-2),MINT,true)
	else:
		text(544,291,draft_route.error,CORAL,true)
	var total=0
	for wave in draft.waves:total+=wave.reduce(func(a,n):return a+n,0)
	text(544,306,"ВОЛН %d  /  ВРАГОВ %d"%[draft.waves.size(),total],WHITE,true)
	button(452,326,184,30,"ВОЛНЫ И ВРАГИ  >","waves")

func waves_panel():
	var sci=draft.sci
	var names=["ЛУЧНИЦЫ","РЫЦАРИ","ГОЛЕМЫ","МОНАХИ"] if sci else ["ПЕХОТА","ПАУКИ","МЕХИ"]
	var n=names.size()
	var rows=draft.waves.size()
	var w=112+92*n
	var h=104+24*rows
	var x0=320-w/2
	var y0=maxi(28,180-h/2)
	modal(x0,y0,w,h,accent())
	text(320,y0+11,"ВОЛНЫ  /  "+("САЙ-ФАЙ" if sci else "ФЭНТЕЗИ"),accent(),true)
	text(320,y0+25,"ЗДОРОВЬЕ ВРАГОВ ОБЫЧНОЕ. СЛОЖНОСТЬ - ИХ ЧИСЛО.",DIM,true)
	for j in n:text(x0+158+92*j,y0+41,names[j],GOLD,true)
	for i in rows:
		var y=y0+54+24*i
		text(x0+16,y+6,"ВОЛНА %d"%(i+1))
		for j in n:
			var cx=x0+112+92*j
			var value=draft.waves[i][j]
			button(cx+4,y,20,19,"-","w%d_%d-"%[i,j],value>0)
			text(cx+46,y+6,str(value),WHITE if value else DIM,true)
			button(cx+68,y,20,19,"+","w%d_%d+"%[i,j],value<MapStore.CAP[sci][j])
	var by=y0+h-32
	button(x0+16,by,92,24,"+ ВОЛНА","wave_add",rows<MapStore.MAX_WAVES)
	button(x0+114,by,92,24,"- ВОЛНА","wave_del",rows>1)
	button(x0+w-108,by,92,24,"ГОТОВО","waves_done",true,true)

func snapshot():
	return {"portal":draft.portal,"base":draft.base,"road":draft.road.duplicate(),"decor":draft.decor.duplicate()}

func editor_action(id):
	if id=="rename":
		naming=true
		play(15)
	elif id=="undo":
		if history.is_empty():return
		var state=history.pop_back()
		for key in state:draft[key]=state[key]
		draft_dirty=true
		unsaved=true
		play(15)
	elif id=="save":
		if MapStore.save(draft):
			unsaved=false
			say("КАРТА СОХРАНЕНА")
		else:say("НЕ УДАЛОСЬ СОХРАНИТЬ КАРТУ")
		play(21)
	elif id=="play":
		var issue=MapStore.problem(draft)
		if issue!="":
			say(issue)
			play(24)
			return
		MapStore.save(draft)
		unsaved=false
		play_map(draft)
	elif id=="leave":leave_editor()
	elif id=="waves":
		waves_open=true
		play(15)
	elif id=="waves_done":
		waves_open=false
		play(21)
	elif id=="wave_add":
		draft.waves.append(draft.waves.back().duplicate())
		unsaved=true
		play(15)
	elif id=="wave_del":
		draft.waves.pop_back()
		unsaved=true
		play(15)
	elif id.begins_with("tool"):
		tool=clampi(int(id.substr(4)),0,tools().size()-1)
		play(15)
	elif id.begins_with("w") and "_" in id:
		var parts=id.substr(1,id.length()-2).split("_")
		var i=int(parts[0])
		var j=int(parts[1])
		var step=MapStore.STEP[draft.sci][j]*(1 if id.ends_with("+") else -1)
		draft.waves[i][j]=clampi(draft.waves[i][j]+step,0,MapStore.CAP[draft.sci][j])
		unsaved=true
		play(30)

func begin_stroke(pos,erase):
	if field_cell(pos)==null:return
	history.append(snapshot())
	if history.size()>60:history.pop_front()
	stroke={"erase":erase,"cell":null,"changed":false,"failed":false}
	continue_stroke(pos)

func continue_stroke(pos):
	var cell=field_cell(pos)
	if stroke==null or cell==null or cell==stroke.cell:return
	stroke.cell=cell
	var changed=apply_tool(cell,stroke.erase)
	if changed:
		stroke.changed=true
		draft_dirty=true
		unsaved=true
	elif changed==null and not stroke.failed:
		stroke.failed=true
		play(24)

func end_stroke():
	if stroke!=null and not stroke.changed:history.pop_back()
	stroke=null

# true: the map changed, false: nothing to do, null: the tool cannot act here.
func apply_tool(cell,erase):
	var t=tools()[tool]
	if erase or t=="erase":
		if draft.road.erase(cell) or draft.decor.erase(cell):
			play(30)
			return true
		return false
	match t:
		"road":
			if not MapStore.paintable(cell):return null
			if draft.road.has(cell):return false
			draft.road[cell]=true
			draft.decor.erase(cell)
			play(30)
			return true
		"portal","base":
			var row=clampi(int(cell.y),MapStore.TOP_ROW,MapStore.BOTTOM_ROW)
			if draft[t]==row:return false
			draft[t]=row
			play(15)
			return true
	if not MapStore.paintable(cell) or draft.road.has(cell):return null
	if draft.decor.get(cell)==t:return false
	draft.decor[cell]=t
	play(15)
	return true

func editor_input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11:
		var win=get_window()
		win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if naming:
		if e is InputEventKey and e.pressed:
			match e.keycode:
				KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE:
					naming=false
					if draft.name.strip_edges()=="":draft.name="БЕЗ НАЗВАНИЯ"
					play(15)
				KEY_BACKSPACE:
					draft.name=draft.name.substr(0,draft.name.length()-1)
					unsaved=true
				_:
					var ch=String.chr(e.unicode).to_upper() if e.unicode>0 else ""
					if ch!="" and (ch==" " or GLYPHS.has(ch)) and draft.name.length()<16:
						draft.name+=ch
						unsaved=true
			return
		if e is InputEventMouseButton and e.pressed:
			naming=false
			if draft.name.strip_edges()=="":draft.name="БЕЗ НАЗВАНИЯ"
	if e is InputEventKey and e.pressed and not e.echo:
		if waves_open:
			if e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:editor_action("waves_done")
			return
		if e.keycode==KEY_ESCAPE:editor_action("leave")
		elif e.keycode==KEY_Z and e.ctrl_pressed:editor_action("undo")
		elif e.keycode>=KEY_1 and e.keycode<KEY_1+tools().size():editor_action("tool%d"%(e.keycode-KEY_1))
		return
	if e is InputEventMouseButton:
		var pos=e.position/2.0
		if not e.pressed:
			end_stroke()
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			for btn in buttons:
				if btn[0].has_point(pos):
					editor_action(btn[1])
					return
			if not waves_open:begin_stroke(pos,false)
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			if waves_open:editor_action("waves_done")
			else:begin_stroke(pos,true)
	elif e is InputEventMouseMotion and stroke!=null:
		continue_stroke(e.position/2.0)
