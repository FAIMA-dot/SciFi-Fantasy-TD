extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var mix=preload("res://mixer.gd").new()
	root.add_child(mix)
	mix.driver_enabled=true
	mix.level=[8,9,8,6,7,6]
	for layer in mix.layers:
		assert(layer.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
		assert(layer.stream.loop_begin==0)
		assert(layer.stream.loop_end==roundi(layer.stream.get_length()*layer.stream.mix_rate))
	assert(mix.MUSIC_MENU.mix_rate==32000 and mix.MUSIC_MENU.loop_end==1228800)
	# The monk's aura drone loops without a seam.
	var drone=mix.MONK_HUM
	assert(drone.loop_mode==AudioStreamWAV.LOOP_FORWARD and drone.loop_begin==0)
	assert(drone.loop_end==roundi(drone.get_length()*drone.mix_rate) and drone.loop_end==192000)
	# The Sci-Fi street bed is a 32 s stereo loop.
	var street=mix.CITY_BED
	assert(street.loop_mode==AudioStreamWAV.LOOP_FORWARD and street.loop_begin==0)
	assert(street.stereo and street.loop_end==roundi(street.get_length()*street.mix_rate) and street.loop_end==1024000)
	# The monk is heard on the environment slider: bell and drone at double the first mix.
	assert(mix.groups[mix.Placement.MONK_BELL]==3 and mix.gains[mix.Placement.MONK_BELL]==0.60 and mix.HUM_GAIN==0.24)
	mix.scene_audio(false)
	assert(mix.layers[0].playing)
	mix.scene_audio(true)
	assert(not mix.layers[1].playing and mix.layers[2].playing)
	mix.fight_music(true)
	assert(mix.layers[1].playing and mix.layers[2].playing)
	var count=mix.Placement.EXO_DOWN+1
	assert(mix.banks.size()==count)
	assert(mix.layers[1].stream==mix.MUSIC_FIELD)
	assert(mix.layers[2].stream==mix.banks[13][0])
	mix.scene_audio(true,true)
	assert(mix.layers[1].stream==mix.MUSIC_CITY)
	# A Sci-Fi map has its own street ambience instead of the forest.
	assert(mix.layers[2].stream==mix.CITY_BED and mix.layers[2].playing)
	assert(mix.MUSIC_CITY.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	assert(mix.MUSIC_CITY.loop_begin==0 and mix.MUSIC_CITY.loop_end==1536000)
	assert(mix.MUSIC_CITY.get_length()==48.0)
	mix.fight_music(true)
	await create_timer(0.14).timeout
	var session=mix.layers[1].get_stream_playback()
	mix.fight_music(false)
	assert(mix.layers[1].stream_paused)
	mix.fight_music(true)
	assert(mix.layers[1].get_stream_playback()==session and not mix.layers[1].stream_paused)
	mix.scene_audio(false)
	assert(mix.layers[0].stream==mix.MUSIC_MENU and mix.layers[0].playing)
	mix.scene_audio(true)
	assert(mix.layers[1].stream==mix.MUSIC_FIELD)
	assert(mix.layers[2].stream==mix.banks[13][0] and mix.layers[2].playing)
	for k in mix.banks.size():
		if k in [31,32]:assert(mix.banks[k].size()==4 and mix.groups[k]==2)
		if k in [16,17,18,19]: assert(mix.banks[k].size()==4 and mix.groups[k]==1)
		for stream in mix.banks[k]:
			assert(stream!=null and stream.get_length()>0.08)
		mix.trigger(k,180.0,0.0)
	assert(mix.active.size()==count-1)
	for a in mix.active:
		assert(a.player.playing)
	for i in 8:
		mix.trigger(0,300,0)
	assert(mix.active.size()==count+3)
	mix.trigger(9,320,0.02)
	assert(mix.waiting.size()==1)
	await create_timer(0.1).timeout
	assert(mix.waiting.is_empty())
	for a in mix.active:
		a.player.stop()
	await create_timer(0.55).timeout
	assert(mix.active.is_empty())
	# The bell is a single short cue among the unit sounds.
	assert(mix.banks[mix.Placement.MONK_BELL].size()==1 and mix.groups[mix.Placement.MONK_BELL]==3)
	# The exo-soldier has its own arrival, footfall and four takes of its fall.
	assert(mix.banks[mix.Placement.EXO_ARRIVE].size()==1 and mix.banks[mix.Placement.EXO_STEP].size()==1)
	assert(mix.banks[mix.Placement.EXO_DOWN].size()==4 and mix.groups[mix.Placement.EXO_DOWN]==2)
	# The drone fades in with the monks, follows them and fades out after them.
	assert(not mix.hum.playing)
	mix.monk_aura(true,100.0)
	mix._process(0.3)
	assert(mix.hum.playing and mix.hum_level>0.4 and mix.hum_level<0.5)
	assert(mix.hum.position.x<640)
	mix._process(1.0)
	assert(mix.hum_level==1.0)
	mix.monk_aura(false)
	mix._process(0.3)
	assert(mix.hum.playing and mix.hum_level<1.0)
	mix._process(1.0)
	assert(not mix.hum.playing and mix.hum_level==0.0)
	mix.shutdown()
	await create_timer(0.15).timeout
	print("PASS four native loops, forest and city beds, the monk drone, all ",count," sound banks, concurrency cap, delayed links and release")
	quit()
