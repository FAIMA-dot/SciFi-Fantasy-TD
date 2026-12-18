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
	mix.scene_audio(false)
	assert(mix.layers[0].playing)
	mix.scene_audio(true)
	assert(not mix.layers[1].playing and mix.layers[2].playing)
	mix.fight_music(true)
	assert(mix.layers[1].playing and mix.layers[2].playing)
	var count=mix.Placement.resist()+1
	assert(mix.banks.size()==count)
	assert(mix.layers[1].stream==mix.MUSIC_FIELD)
	mix.scene_audio(true,true)
	assert(mix.layers[1].stream==mix.MUSIC_CITY)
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
	mix.shutdown()
	await create_timer(0.15).timeout
	print("PASS four native loops, all ",count," sound banks, concurrency cap, delayed links and release")
	quit()
