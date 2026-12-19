extends SceneTree
# Saves: tests keep to user://tests and never touch the player's files, a write
# never leaves a broken file, and a record that failed to write is kept and
# written on the next try (the way to the menu or exit).
const Saves=preload("res://saves.gd")
const MapStore=preload("res://map_store.gd")
var g

func _initialize():
	call_deferred("run")

# The player's own files: path -> modified time (0 when missing).
func player_files():
	var home=OS.get_user_data_dir()
	var times={}
	for file in ["campaign.cfg","first_rift03.cfg"]:
		var p=home.path_join(file)
		times[p]=FileAccess.get_modified_time(p) if FileAccess.file_exists(p) else 0
	var maps=home.path_join("maps")
	if DirAccess.dir_exists_absolute(maps):
		for file in DirAccess.get_files_at(maps):
			times[maps.path_join(file)]=FileAccess.get_modified_time(maps.path_join(file))
	return times

func clear(path):
	Saves.remove(path)
	if DirAccess.dir_exists_absolute(path+".tmp"):DirAccess.remove_absolute(path+".tmp")

# A folder in place of <file>.tmp makes the next write fail.
func block(path):
	DirAccess.make_dir_recursive_absolute(path+".tmp")

func unblock(path):
	DirAccess.remove_absolute(path+".tmp")

func run():
	var before=player_files()
	# Where test runs keep their files.
	assert(Saves.testing() and Saves.root()=="user://tests")
	assert(MapStore.dir()=="user://tests/maps")
	# Writing: the old version stays as .bak, a broken file falls back to it.
	var p=Saves.path("probe.txt")
	clear(p)
	assert(Saves.write(p,"one") and Saves.read(p)=="one")
	assert(Saves.write(p,"two") and Saves.read(p)=="two")
	assert(FileAccess.get_file_as_string(p+".bak")=="one")
	var broken=FileAccess.open(p,FileAccess.WRITE)
	broken.store_string("")
	broken.close()
	assert(Saves.read(p)=="one")
	DirAccess.remove_absolute(p)
	assert(Saves.read(p)=="one")
	block(p)
	assert(not Saves.write(p,"three"))
	unblock(p)
	assert(Saves.read(p)=="one")
	clear(p)
	# A campaign record survives a failed write and is written on the way home.
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	var stars=g.stars_path()
	assert(stars=="user://tests/campaign.cfg")
	clear(stars)
	g.load_stars()
	g.reset(false,false,true)
	g.b.phase="won"
	g.b.lives=10
	block(stars)
	g.save_stars()
	assert(g.stars_unsaved and g.stars[g.b.KEY]==3)
	assert(Saves.read_config(stars).get_value("fantasy",g.b.KEY,0)==0)
	unblock(stars)
	g.enter_mode("home")
	assert(not g.stars_unsaved)
	assert(Saves.read_config(stars).get_value("fantasy",g.b.KEY,0)==3)
	# A record on disk is never lowered, and a lost file is read from its .bak.
	g.stars[g.b.KEY]=1
	g.stars_unsaved=true
	g.flush_records()
	assert(Saves.read_config(stars).get_value("fantasy",g.b.KEY,0)==3)
	DirAccess.remove_absolute(stars)
	g.load_stars()
	assert(g.stars[g.b.KEY]==3)
	clear(stars)
	# A map record that failed to write waits in MapStore.pending.
	var map=MapStore.blank(false)
	map.name="ПРОБА"
	assert(MapStore.save(map))
	var file=MapStore.path_of(map.id)
	block(file)
	MapStore.record(map,2)
	assert(map.best==2 and MapStore.pending.size()==1)
	assert(MapStore.load_map(map.id).best==0)
	unblock(file)
	MapStore.flush()
	assert(MapStore.pending.is_empty() and MapStore.load_map(map.id).best==2)
	MapStore.remove(map.id)
	assert(not FileAccess.file_exists(file) and not FileAccess.file_exists(file+".bak"))
	# The player's files are untouched.
	assert(player_files()==before)
	print("PASS saves: tests in user://tests, safe writes, .bak fallback, retried records")
	quit()
