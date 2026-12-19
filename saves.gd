extends RefCounted
# Where the game keeps its files and how it writes them.
#
# A run started with `godot -s <script>` (the tests and the balance probe) has
# a script on its SceneTree. Such a run gets its own folder, user://tests, so a
# test never reads or changes the player's records, volume or maps.
#
# A file is never overwritten in place. The new text goes to <file>.tmp and is
# read back; only then the old file becomes <file>.bak and the new one takes its
# name. A failed or interrupted write therefore leaves the old file or its .bak,
# and read() falls back to the .bak when the file is missing or unreadable.

static func root():
	var tree=Engine.get_main_loop()
	return "user://tests" if tree!=null and tree.get_script()!=null else "user://"

static func testing():
	return root()!="user://"

static func path(file):
	return root().path_join(file)

static func write(target,text):
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var temp=target+".tmp"
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(temp)!=text:
		DirAccess.remove_absolute(temp)
		return false
	var backup=target+".bak"
	if FileAccess.file_exists(target):
		if FileAccess.file_exists(backup):DirAccess.remove_absolute(backup)
		if DirAccess.rename_absolute(target,backup)!=OK:
			DirAccess.remove_absolute(temp)
			return false
	if DirAccess.rename_absolute(temp,target)!=OK:
		# The .bak still holds the previous version; read() will use it.
		return false
	return true

# The text of the file, or of its .bak when the file is missing or `valid`
# rejects it. Empty when neither can be read.
static func read(target,valid=func(_text):return true):
	for candidate in [target,target+".bak"]:
		if not FileAccess.file_exists(candidate):continue
		var text=FileAccess.get_file_as_string(candidate)
		if text!="" and valid.call(text):return text
	return ""

static func read_config(target):
	var cfg=ConfigFile.new()
	var text=read(target,func(t):return ConfigFile.new().parse(t)==OK)
	if text!="":cfg.parse(text)
	return cfg

static func write_config(target,cfg):
	return write(target,cfg.encode_to_text())

static func remove(target):
	for candidate in [target,target+".bak",target+".tmp"]:
		if FileAccess.file_exists(candidate):DirAccess.remove_absolute(candidate)
