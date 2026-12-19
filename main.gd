extends "res://atelier.gd"
var settings_open=false
var paused=false
var acc=0.0
var closing=false
var menu=true
var slider=-1
var rails=[]
var panel_time=0.0
var hover_anchor=null
var portal_notice=-1
const Saves=preload("res://saves.gd")
const STARS_FILE="campaign.cfg"
# True while a record is shown but not yet on disk; written again on the way
# to the menu and on exit until the write succeeds.
var stars_unsaved=false

func stars_path():
	return Saves.path(STARS_FILE)

# Best rating per chapter. Sections are factions, keys are chapter ids.
func load_stars():
	var cfg=Saves.read_config(stars_path())
	for sci in [false,true]:
		for chapter in CHAPTERS[sci]:
			stars[chapter.KEY]=clampi(int(cfg.get_value(story_section(sci),chapter.KEY,0)),0,3)

func save_stars():
	if b.rating()<=stars.get(b.KEY,0):return
	stars[b.KEY]=b.rating()
	stars_unsaved=true
	flush_records()

# Writes every unsaved record. A record on disk is never lowered.
func flush_records():
	MapStore.flush()
	if not stars_unsaved:return
	var cfg=Saves.read_config(stars_path())
	for sci in [false,true]:
		for chapter in CHAPTERS[sci]:
			var best=maxi(stars.get(chapter.KEY,0),int(cfg.get_value(story_section(sci),chapter.KEY,0)))
			if best>0:cfg.set_value(story_section(sci),chapter.KEY,best)
	if Saves.write_config(stars_path(),cfg):stars_unsaved=false
	else:push_warning("Could not save campaign stars, will retry")

func story_section(sci):
	return "scifi" if sci else "fantasy"

func open_chapters(sci):
	buttons.clear()
	choosing=false
	briefing=false
	chapters_open=true
	story_sci=sci
	chapter_focus=0

func open_briefing(index):
	buttons.clear()
	chapters_open=false
	briefing=true
	brief_focus=1
	chapter_focus=index
	var chapter=CHAPTERS[story_sci][index]
	if story_sci:
		var keep=b
		b=chapter.new()
		viaduct_thumbnail()
		b=keep
	elif chapter==Thicket:grove.build(self,Thicket.new())
	else:river.build(self,Crossing.new())


# Until 0.7.0 the save folder name carried the version, e.g. "Sci-Fi vs. Fantasy TD 0.7.0".
# Copy the newest old record and volume once, so they survive the move to a fixed folder.
func migrate_saves():
	if Saves.testing():return
	var home=OS.get_user_data_dir()
	var parent=home.get_base_dir()
	var prefix=home.get_file()+" "
	for file in [STARS_FILE,mixer.PREFS_FILE]:
		var target=home.path_join(file)
		if FileAccess.file_exists(target):continue
		var source=""
		var newest=-1
		for dir in DirAccess.get_directories_at(parent):
			var path=parent.path_join(dir).path_join(file)
			if dir.begins_with(prefix) and FileAccess.file_exists(path) and FileAccess.get_modified_time(path)>newest:
				newest=FileAccess.get_modified_time(path)
				source=path
		if source!="":
			DirAccess.make_dir_recursive_absolute(home)
			if DirAccess.copy_absolute(source,target)!=OK:push_warning("Could not migrate "+source)

func _ready():
	get_tree().auto_accept_quit=false
	get_window().title="%s %s"%[ProjectSettings.get_setting("application/config/name"),ProjectSettings.get_setting("application/config/version")]
	migrate_saves()
	init_art()
	load_stars()
	init_poses()
	init_squad()
	create_vega()
	add_child(mixer)
	card_art=[art[1],art[2],grove_icon]
	b=Battle.new(true)
	make_forest()
	mixer.scene_audio(false)
	render()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not closing and is_inside_tree():
		if editing and unsaved:MapStore.save(draft)
		flush_records()
		closing=true
		set_process(false)
		set_process_input(false)
		mixer.shutdown()
		# AudioServer retires stopped streams on the following mix cycles.
		await get_tree().create_timer(0.15,true,false,true).timeout
		get_tree().quit()

func enter_mode(id):
	buttons.clear()
	match id:
		"editor":open_library()
		"lesson","free","campaign":
			pick_lesson=id=="lesson"
			pick_story=id=="campaign"
			choosing=true
			faction_focus=0
			faction_mouse=get_local_mouse_position()/2.0
		"options": action("mute")
		"exit": notification(NOTIFICATION_WM_CLOSE_REQUEST)
		"home":
			flush_records()
			briefing=false
			choosing=false
			chapters_open=false
			pick_story=false
			library=false
			editing=false
			naming=false
			waves_open=false
			stroke=null
			clear_selection()
			settings_open=false
			paused=false
			tactical=false
			hint=null
			slider=-1
			menu=true
			mixer.waiting.clear()
			mixer.scene_audio(false)
			front.enter()
			play(21)

func reset(lesson,sci=false,story=false,map=null):
	briefing=false
	choosing=false
	city=sci
	menu=false
	slider=-1
	portal_notice=-1
	buttons.clear()
	mixer.waiting.clear()
	mixer.scene_audio(true,city)
	settings_open=false
	if map!=null:b=CustomCity.new(map) if city else CustomBattle.new(map)
	elif story:b=CHAPTERS[city][chapter_focus].new()
	else:b=City.new(lesson) if city else Battle.new(lesson)
	if story and not city:(grove if b is Thicket else river).build(self,b)
	# A map from the editor gets its ground drawn anew for every battle.
	if map!=null:
		if city:city_maps.erase("custom")
		else:
			custom_floor=meadow.build(self,map)
			custom_seasons.clear()
	b.sound.connect(play)
	gate_opening=0.0
	b.wave_started.connect(begin_charge)
	paused=false
	tactical=false
	hint=null
	speed=1
	finish_delay=0
	scouting=-1
	result_page=0
	acc=0
	clear_selection()

# Show the first charge before starting the wave simulation.
func begin_charge():
	gate_opening=0.28
	play(25,48)

func clear_selection():
	aiming=false
	hover_anchor=null
	choice=-1
	selected=null

# A frozen construction must show the tower's full footprint immediately.
func reveal_builds():
	for tower in b.towers:
		tower.placed_at=minf(tower.placed_at,b.visual_time-1.0)

func _process(delta):
	if editing:
		editor_frame(delta)
		screen.update(frame)
		queue_redraw()
		return
	if settings_open: panel_time+=delta
	if menu:
		front.advance(self,delta)
		if closing: return
	elif not paused and not tactical and hint==null and scouting<0 and not lesson_waiting():
		clock+=delta*speed
		acc+=minf(delta,0.2)*speed
		while acc>=Battle.STEP:
			if gate_opening>0:
				b.advance_visual(Battle.STEP)
				gate_opening=maxf(0,gate_opening-Battle.STEP)
				acc-=Battle.STEP
				continue
			var before=b.phase
			b.tick(Battle.STEP)
			if lesson_waiting():
				reveal_builds()
				clear_selection()
				acc=0.0
				break
			if b.has_method("hint_due") and b.hint_due():
				hint=b.HINT
				reveal_builds()
				clear_selection()
				acc=0.0
				break
			if b.phase=="fight" and b.pending:
				var heavy=b.pending[0][0]==2
				if portal_notice!=b.pending.size() and b.spawn_time<=(0.44 if heavy else 0.28):
					portal_notice=b.pending.size()
					play(26 if heavy else 25,48)
			else:
				portal_notice=-1
			if b.campaign and b.phase=="won" and before=="fight":save_stars()
			if b.get("map")!=null and b.phase=="won" and before=="fight":MapStore.record(b.map,b.rating())
			if b.phase in ["won","lost"]:
				finish_delay+=Battle.STEP
			acc-=Battle.STEP
			if before!=b.phase and b.phase!="fight":
				clear_selection()
	mixer.fight_music(not menu and not paused and not tactical and hint==null and b.phase=="fight")
	var monks=[] if menu or paused or not city else b.units.filter(func(u):return u.k==City.MONK)
	mixer.monk_aura(not monks.is_empty(),monks.reduce(func(s,u):return s+u.p.x,0.0)/maxi(1,monks.size()))
	render()
	screen.update(frame)
	queue_redraw()

func cell(pos):
	return Battle.center(((pos-Vector2(0,24))/32).floor())

# A valid left anchor wins. At the right edge, use the adjacent legal pair.
func placement_anchor(p,k):
	if b.allowed(p,k):
		return p
	if not city and k==Battle.GOLEM and b.allowed(p-Vector2(32,0),k):
		return p-Vector2(32,0)
	return null

func slider_value(pos):
	var rail=rails[slider]
	var value=clampi(ceili(10*(pos.x-rail.position.x)/rail.size.x),0,10)
	if value!=mixer.level[slider]:
		mixer.adjust(slider,value-mixer.level[slider])
		play(30)

func _input(e):
	if closing: return
	if editing:
		editor_input(e)
		return
	if scouting>=0:
		if e is InputEventKey and e.pressed and not e.echo:
			match e.keycode:
				KEY_LEFT:scouting=maxi(0,scouting-1)
				KEY_RIGHT:scouting=mini(b.wave_plan().size()-1,scouting+1)
				KEY_SPACE,KEY_ENTER,KEY_ESCAPE:action("unscout")
		if e is InputEventMouseButton and e.pressed:
			if e.button_index==MOUSE_BUTTON_RIGHT:action("unscout")
			elif e.button_index==MOUSE_BUTTON_LEFT:click(e.position/2.0)
		if not (e is InputEventKey and e.keycode==KEY_F11):return
	if settings_open:
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			slider=-1
		if e is InputEventMouseMotion and slider>=0:
			slider_value(e.position/2.0)
			return
	if e is InputEventKey and e.pressed and not e.echo:
		if settings_open and e.keycode!=KEY_F11:
			if e.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]: action("back")
			return
		if menu and briefing and e.keycode!=KEY_F11:
			match e.keycode:
				KEY_LEFT,KEY_A:brief_focus=0
				KEY_RIGHT,KEY_D:brief_focus=1
				KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:action("crossing" if brief_focus else "return")
				KEY_ESCAPE:action("return")
			return
		if menu and library and e.keycode!=KEY_F11:
			if e.keycode in [KEY_ESCAPE,KEY_BACKSPACE]:action("return")
			return
		if menu and chapters_open and e.keycode!=KEY_F11:
			var rows=CHAPTERS[story_sci].size()+1
			match e.keycode:
				KEY_UP,KEY_W:chapter_hover(posmod(chapter_focus-1,rows))
				KEY_DOWN,KEY_S:chapter_hover(posmod(chapter_focus+1,rows))
				KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:action("return" if chapter_focus==rows-1 else "chapter%d"%chapter_focus)
				KEY_ESCAPE:action("return")
			return
		if menu and choosing and e.keycode!=KEY_F11:
			match e.keycode:
				KEY_LEFT,KEY_A: pick_focus(0)
				KEY_RIGHT,KEY_D: pick_focus(1)
				KEY_DOWN,KEY_S,KEY_UP,KEY_W: pick_focus(0 if faction_focus==2 else 2)
				KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: action(PICK[faction_focus])
				KEY_ESCAPE: action("return")
			return
		if menu and e.keycode!=KEY_F11:
			match e.keycode:
				KEY_UP,KEY_W: front.hover(self,posmod(front.focus-1,front.KEYS.size()))
				KEY_DOWN,KEY_S: front.hover(self,posmod(front.focus+1,front.KEYS.size()))
				KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: front.choose(self,front.focus)
				KEY_ESCAPE: front.hover(self,front.KEYS.size()-1)
			return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_F11:
				var win=get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_ESCAPE:
				if aiming:
					aiming=false
				elif not paused and (selected!=null or choice>=0):
					clear_selection()
				else:
					action("pause")
			KEY_SPACE: action("pause" if paused else ("hint_ok" if hint!=null else "tactical"))
			KEY_1: action("a")
			KEY_2: action("m")
			KEY_3: action("g")
			KEY_ENTER: action("hint_ok" if hint!=null and not paused else "go")
			KEY_U: action("up")
			KEY_T: action("aim")
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if settings_open: action("back")
			elif choosing or briefing or chapters_open or library:action("return")
			elif aiming: aiming=false
			elif not menu: clear_selection()
		elif e.button_index==MOUSE_BUTTON_LEFT:
			click(e.position/2.0)

func click(pos):
	if settings_open:
		for i in rails.size():
			if rails[i].has_point(pos):
				slider=i
				slider_value(pos)
				return
	for btn in buttons:
		if btn[0].has_point(pos):
			action(btn[1])
			return
	if menu or paused or hint!=null or scouting>=0 or b.phase in ["won","lost"] or pos.y<24 or pos.y>=280:
		return
	if aiming:
		var foe=enemy_at(pos)
		if foe!=null and can_aim():
			selected.focus=foe
			play(15)
		aiming=false
		return
	var p=cell(pos)
	if choice>=0:
		var anchor=placement_anchor(p,choice)
		if b.can_buy(choice) and anchor!=null:
			b.build(anchor,choice)
			if tactical or lesson_waiting():reveal_builds()
			clear_selection()
		elif not city and choice==Battle.GOLEM:
			play(24)
	elif not (city and b.awaiting_tesla()):
		selected=b.at(p)
		if selected!=null and city and b.awaiting_upgrade() and not b.can_upgrade(selected):
			selected=null

func action(id):
	if scouting>=0:
		if id=="unscout":
			scouting=-1
			buttons.clear()
		elif id.begins_with("wave") and int(id.substr(4)) in range(b.wave_plan().size()):scouting=int(id.substr(4))
		return
	if id=="scout" and not menu and not paused and hint==null and b.phase in ["prep","fight"]:
		scouting=mini(b.wave_plan().size()-1,b.wave+int(b.phase=="fight"))
		aiming=false
		buttons.clear()
		return
	if menu and library:
		library_action(id)
		return
	if menu and briefing:
		if id in ["crossing","return"]:
			play(21)
			buttons.clear()
			briefing=false
			if id=="crossing":reset(false,story_sci,true)
			else:open_chapters(story_sci)
		return
	if menu and chapters_open:
		if id=="return":
			play(21)
			buttons.clear()
			chapters_open=false
			enter_mode("campaign")
		elif id.begins_with("chapter") and int(id.substr(7)) in range(CHAPTERS[story_sci].size()):
			play(21)
			open_briefing(int(id.substr(7)))
		return
	if menu and choosing:
		if id in PICK:
			play(21)
			buttons.clear()
			choosing=false
			if id=="return":pick_story=false
			elif pick_story:open_chapters(id=="sci")
			else:reset(pick_lesson,id=="sci")
		return
	if menu and not settings_open and id in front.KEYS:
		front.choose(self,front.KEYS.find(id))
		return
	if id=="mute":
		rails.clear()
		panel_time=0.0
		settings_open=true
		paused=true
		return
	if settings_open:
		if id in ["back","pause"]:
			slider=-1
			play(21)
			settings_open=false
			paused=false
		elif id=="silence":
			muted=not muted
			mixer.muted=muted
			mixer.refresh()
		elif id.begins_with("vol"):
			mixer.adjust(int(id[3]),1 if id[4]=="+" else -1)
			play([15,0,4,12,15,30][int(id[3])])
		return
	if menu: return
	if id=="home":
		enter_mode("home")
		return
	if id=="reset":
		reset(b.tutorial,city,b.campaign,b.get("map"))
		return
	if id=="to_editor" and b.get("map")!=null:
		var map=MapStore.load_map(b.map.id)
		enter_mode("home")
		open_editor(map if map!=null else b.map)
		return
	if id=="chapter":
		var sci=city
		enter_mode("home")
		open_chapters(sci)
		return
	if id=="switch":
		if b.tutorial:
			reset(false,city)
		else:
			enter_mode("home")
			enter_mode("lesson")
		return
	if b.phase in ["won","lost"]:
		if id=="prev_result":result_page=maxi(0,result_page-1)
		if id=="next_result":result_page=mini(maxi(0,ceili(b.ledger.size()/4.0)-1),result_page+1)
		return
	if id=="pause":
		paused=not paused
		aiming=false
		return
	if paused:
		return
	if hint!=null:
		if id=="hint_ok":
			hint=null
			tactical=true
			play(21)
		return
	match id:
		"tactical":
			if tactical or not lesson_waiting():
				tactical=not tactical
				if tactical:reveal_builds()
		"speed": speed=3-speed
		"go":
			if b.ready_wave():
				tactical=false
				clear_selection()
				b.start()
		"a","m","g":
			var k=["a","m","g"].find(id)
			if b.can_buy(k):
				play(15)
				selected=null
				choice=k if choice!=k else -1
				hover_anchor=null
		"up":
			if selected!=null and b.can_upgrade(selected):
				b.upgrade(selected)
				if tactical or lesson_waiting():reveal_builds()
				clear_selection()
		"sell":
			b.sell(selected)
			clear_selection()
		"mode":
			if selected!=null and not b.tutorial and not (city and selected.k==1):
				selected.mode=(selected.mode+1)%4
				selected.erase("focus")
		"aim":
			if can_aim() and not paused and b.phase in ["prep","fight"]:
				aiming=not aiming
				play(15)
		"close": clear_selection()

func render():
	if menu:
		front.draw(self)
		return
	if city:city_field()
	else:forest()
	damage_scene()
	road_marks()
	var hover=cell((get_local_mouse_position()/2.0))
	if choice>=0:
		for x in 20:
			for y in 8:
				var p=Battle.center(Vector2(x,y))
				if placement_anchor(p,choice)!=null:
					if city or choice==Battle.GOLEM:
						frame.blend_rect(cell_tint,Rect2i(0,0,60,60),Vector2i((p-Vector2(15,15))*2))
					trim(p.x-15,p.y-15,30,30,INK)
					trim(p.x-14,p.y-14,28,28,MINT)
					if city:
						trim(p.x-12,p.y-12,24,24,Color("37cca0"))
						bar(p,13,5,INK)
						bar(p,5,13,INK)
						bar(p,11,3,MINT)
						bar(p,3,11,MINT)
					bar(p,7,3,INK)
					bar(p,3,7,INK)
					bar(p,5,1,MINT)
					bar(p,1,5,MINT)
				elif not city:
					trim(p.x-15,p.y-15,30,30,Color("a45d50"))
		if hover.y>24 and hover.y<280:
			var anchor=placement_anchor(hover,choice)
			var good=anchor!=null
			if not city and choice==Battle.GOLEM and not paused and hover_anchor!=anchor:
				play(20 if good else 24,hover.x)
				hover_anchor=anchor
			if good: hover=anchor
			reach(Battle.pivot(hover,b.spans[choice]),(b.reach if city else Battle.RANGES)[choice][0],good)
			for a in b.footprint(hover,b.spans[choice]):
				if a.x<640:
					trim(a.x-16,a.y-16,32,32,MINT if good else RED)
			if good:
				if not city and choice==Battle.GOLEM:
					trim(hover.x-15,hover.y-15,62,30,INK)
					trim(hover.x-14,hover.y-14,60,28,GOLD)
				draw_structure(b.dict_tower(hover,choice),true)
			else:
				for i in [-1,1]:
					segment(hover+Vector2(-6,6*i),hover+Vector2(6,-6*i),RED,3)
	elif selected!=null:
		reach(selected.p,(b.reach if city else Battle.RANGES)[selected.k][selected.lv],true)
	for zone in b.rubble:
		draw_rubble(zone)
	for volley in b.volleys:
		draw_landing(volley)
	for f in b.effects:
		if f.k==3:
			effect(f)
	for t in b.towers:
		animate_build(t,t==selected or (b.tutorial and b.can_upgrade(t)))
	draw_march()
	for f in b.effects:
		if f.k not in [2,3]:
			effect(f)
	for volley in b.volleys:
		draw_volley(volley)
	if city:shells()
	for t in b.towers:
		charge(t)
	badges()
	aim_marks()
	if hint!=null:
		for u in b.hint_units:
			if b.units.any(func(o):return is_same(o,u)):reticle(u,GOLD)
	draw_loot()
	buttons.clear()
	hud()
	if scouting>=0:
		dossier()
	elif settings_open:
		audio_panel()
	elif paused:
		overlay()
	elif finish_delay>=1.35:
		results()

func reach(p,r,good):
	var c=MINT if good else RED
	for i in 180:
		var a=p+Vector2.from_angle(TAU*i/180)*r
		dot(a,INK,3)
		dot(a,c,2)
	for line in b.paths:
		for j in range(0,int(line.get_baked_length()),4):
			var z=line.sample_baked(j)
			if p.distance_to(z)<=r:
				dot(z,INK,6)
				dot(z,c,4)

func hud():
	status_bar()
	if hint!=null:
		hint_panel()
		return
	if selected!=null:
		if city:city_select()
		else:selection_panel()
		if selected.has("entry"):
			bevel(8,289,22,14,IRON,2)
			text(19,292,str(selected.entry.id),WHITE,true)
	else:
		if b.tutorial:
			if city:vega()
			else:mentor()
		elif b.campaign and choice<0 and not tactical:campaign_tips()
		else:free_tips()
		tower_cards()
	wave_tile()

func mentor():
	var p=Vector2(40,320+roundi(sin(clock*2)*0.8))
	stamp(art[0],p)
	if fposmod(clock+1.3,4.4)<0.13:
		for eye in [Vector2(50,31),Vector2(61,31)]:
			var z=p-Vector2(39,39)+eye
			bar(z,6,5,Color("ffc28f"))
			bar(z,5,1,INK)
	if fposmod(clock,8)<1.8 and sin(clock*24)>0:
		bar(p+Vector2(12,2),4,2,Color("913846"))
	text(85,291,"ЭЙРА  /  НАСТАВНИЦА",GOLD)
	var lines
	if b.phase=="won":
		lines=["ДРЕВО СПАСЕНО!","ПОПРОБУЙ СВОЮ ТАКТИКУ","В СВОБОДНОЙ ИГРЕ."]
	elif b.phase=="lost":
		lines=["ДРЕВО ПАЛО.","ПОПРОБУЕМ СНОВА?",""]
	elif b.phase=="fight" and (tactical or (b.wave==0 and b.elapsed>=5.0)):
		lines=pause_tip()
	elif b.phase=="fight":
		if b.wave==0:
			lines=["КАМНИ БЬЮТ ПО ВСЕЙ ТРОЙКЕ.","БРОНЯ СМЯГЧАЕТ УДАР.","ЛУЧНИЦА ДОБИВАЕТ СОЛДАТ."]
		elif b.wave==1:
			lines=["МАГ ЗАМЕДЛЯЕТ ПАУКОВ.","ЛУЧНИЦА УСПЕВАЕТ СДЕЛАТЬ","ЕЩЁ ОДИН ВЫСТРЕЛ."]
		else:
			lines=["ПОСЛЕДНЯЯ ВОЛНА!","У МЕХА %d ОЧКОВ ЗДОРОВЬЯ."%Battle.HP[2],"ЗАЩИТИ ДРЕВО!"]
	elif choice>=0:
		lines=["НАЖМИ НА ЗЕЛЁНЫЙ ПЛЮС.","ЛИНИЯ НА ТРОПЕ ПОКАЖЕТ","ЗОНУ АТАКИ."]
	elif b.wave==0 and b.towers.is_empty():
		lines=["Я ЭЙРА. ВЫБЕРИ ЛУЧНИЦУ.","НАЖМИ НА ЗЕЛЁНЫЙ ПЛЮС.","ОНА ПРИКРОЕТ ДВА ПОВОРОТА."]
	elif b.wave==0:
		lines=["СОЛДАТЫ ИДУТ ТРОЙКАМИ.","ПОСТАВЬ ГОЛЕМА В НАЧАЛЕ","ПУТИ. ЕМУ НУЖНЫ 2 КЛЕТКИ."]
	elif b.wave==1 and b.ready_wave():
		lines=["ОБЕ ЛУЧНИЦЫ НА МЕСТЕ.","НАЧНИ ВТОРУЮ ВОЛНУ.","ПРОБЕЛ - ПАУЗА В БОЮ."]
	elif b.wave==1:
		lines=["ПОСТАВЬ СТАТУЮ МАГА.","ОНА ЗАМЕДЛИТ ПАУКОВ","ДЛЯ НАШИХ ЛУЧНИЦ."] if b.towers.size()==2 else ["ПРИКРОЙ ПОВОРОТ СПРАВА.","ПОСТАВЬ ВТОРУЮ ЛУЧНИЦУ","НА ОДИН ИЗ ТРЁХ ПЛЮСОВ."]
	elif b.ready_wave():
		lines=["ОБОРОНА ГОТОВА.","ПОРА НАЧАТЬ ВОЛНУ.","ЗАЩИТИ ДРЕВО!"]
	else:
		lines=["ВПЕРЕДИ МЕХА! УЛУЧШИ","ОБЕИХ ЛУЧНИЦ ИЛИ ЛУЧНИЦУ","И СТАТУЮ МАГА."] if b.gold>=300 else ["ЕЩЁ ОДНО УЛУЧШЕНИЕ!","ВЫБЕРИ ЛУЧНИЦУ ИЛИ МАГА","С ЗОЛОТОЙ РАМКОЙ."]
	for i in 3:
		text(84,308+15*i,lines[i])

func selection_panel():
	var k=selected.k
	var lv=selected.lv
	if k==Battle.GOLEM:
		stamp(grove_icon if lv==0 else elder_icon,Vector2(36,320))
		text(63,292,"ГОЛЕМ %d / 2×1 / %.1f С"%[lv+1,Battle.DELAY[k][lv]],GOLD)
		text(63,307,"УРОН %d×%d / ПЕХОТА %d×%d"%[Battle.RAIN_HITS,Battle.POWER[k][lv],Battle.RAIN_HITS,Battle.STONE_VS_INFANTRY])
		text(63,322,"ДАЛЬН. %d / РАДИУС %d"%[Battle.RANGES[k][lv],Battle.BLAST])
		text(63,337,"ЗАДЕРЖКА 0.2 С" if lv==0 else "ВЗРЫВ +%d ЧЕРЕЗ 1 С"%Battle.SHARD_DAMAGE,ICE)
		tower_controls()
		return
	stamp(art[1+k+2*lv],Vector2(28,320))
	text(57,294,Battle.NAMES[k][lv],GOLD)
	text(57,311,"УРОН %d / %.2f С"%[Battle.POWER[k][lv],Battle.DELAY[k][lv]])
	text(57,326,"РАДИУС %d"%Battle.RANGES[k][lv])
	text(57,341,"ОДНА ЦЕЛЬ" if k==0 else "%d ЦЕЛИ / -%d%% НА 1 С"%[3+lv,40+20*lv],ICE)
	tower_controls()

# The lesson shows the same panel as the Sci-Fi lesson: upgrade, close and
# what the second level gives. Free play adds aim, priority and sale.
func level_two(k):
	var p=Battle.POWER[k][1]
	var r=Battle.RANGES[k][1]
	match k:
		0:return ["БАЛЛИСТА: УРОН %d КАЖДЫЕ %.2f С."%[p,Battle.DELAY[k][1]],"ДАЛЬНОСТЬ %d. СИЛЬНА ПРОТИВ МЕХА."%r]
		1:return ["СТАТУЯ ГРОЗЫ: УРОН %d ПО 4 ЦЕЛЯМ."%p,"ЗАМЕДЛЕНИЕ 60%% НА 1 С. РАДИУС %d."%r]
	return ["ГОЛЕМ 2: ОБЛОМКИ ЛЕЖАТ %d С,"%Battle.SHARD_TIME,"ПОТОМ ВЗРЫВ +%d ВСЕМ В РАДИУСЕ %d."%[Battle.SHARD_DAMAGE,Battle.BLAST]]

func tower_controls():
	var k=selected.k
	var label="УЛУЧШИТЬ  %d"%Battle.UPGRADE[k] if selected.lv==0 else "МАКСИМУМ"
	if not b.tutorial:
		button(208,288,137,29,label,"up",b.can_upgrade(selected),true)
		button(208,323,137,29,"ЦЕЛЬ / "+Battle.TARGETS[selected.mode],"mode")
		button(350,288,100,29,"ПРОДАТЬ +%d"%b.refund(selected),"sell")
		aim_controls()
		return
	button(212,287,140,25,label,"up",b.can_upgrade(selected),true)
	button(357,287,94,25,"ЗАКРЫТЬ","close")
	text(214,320,"УРОВЕНЬ 2",accent())
	var tips=level_two(k)
	for i in 2:text(214,333+12*i,tips[i],DIM)

func overlay():
	modal(178,80,284,211,accent())
	text(320,99,"ПАУЗА",GOLD,true)
	text(320,119,("ПОБЕЖДЕНО %d   /   РЕАКТОР %d ИЗ 10" if city else "ПОБЕЖДЕНО %d   /   ДРЕВО %d ИЗ 10")%[b.kills,b.lives],DIM,true)
	button(209,140,222,30,"ПРОДОЛЖИТЬ","pause",true,true)
	button(209,179,222,30,"НАЧАТЬ ЗАНОВО","reset")
	if b.campaign:button(209,216,222,30,"К КАМПАНИИ","chapter")
	elif b.get("map")!=null:button(209,216,222,30,"К РЕДАКТОРУ","to_editor")
	else:button(209,216,222,30,"СВОБОДНАЯ ИГРА" if b.tutorial else "ПРОЙТИ ОБУЧЕНИЕ","switch")
	button(209,252,222,28,"ГЛАВНОЕ МЕНЮ","home")

func audio_panel():
	buttons.clear()
	rails.clear()
	var left=205 if menu else 156
	var top=156+roundi(10*(1.0-smoothstep(0,0.2,panel_time))) if menu else 49
	var width=640-left*2
	var height=196 if menu else 266
	var stride=10 if menu else 15
	var start=298 if menu else 292
	var edge=17 if menu else 23
	var row=21 if menu else 28
	var x=left+(10 if menu else 17)
	box(left,top,width,height,INK)
	trim(left+2,top+2,width-4,height-4,GOLD)
	text(320,top+(12 if menu else 24),"НАСТРОЙКИ ЗВУКА",GOLD,true)
	for i in 6:
		var y=top+(28 if menu else 48)+row*i
		text(x,y+6,["ОБЩИЙ","АТАКИ","ГОЛОСА","ОКРУЖЕНИЕ","ИНТЕРФЕЙС","МУЗЫКА"][i])
		button(start-edge-5,y,edge,18,"-","vol%d-"%i)
		button(start+stride*10+5,y,edge,18,"+","vol%d+"%i)
		rails.append(Rect2(start,y,10*stride,18))
		for j in 10:
			box(start+j*stride,y+4,stride-2,10,MINT if j<mixer.level[i] else Color("314563"))
	var bottom=top+height-38
	button(x,bottom,315-x,26,"ВКЛЮЧИТЬ ЗВУК" if muted else "ВЫКЛЮЧИТЬ ЗВУК","silence")
	button(325,bottom,315-x,26,"ВЕРНУТЬСЯ","back",true,true)
