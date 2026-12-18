extends "res://battle.gd"
# A Fantasy battle on a map from the editor: the author's road, decor and waves.
# Enemies keep their base stats; the map sets the challenge by their numbers.
const MapStore=preload("res://map_store.gd")
var map

func _init(m):
	map=m
	super(false,MapStore.route(m).points,MapStore.blocks(m))

func wave_plan():
	return map.waves

# Soldiers march in threes, spiders run in packs of three, mechs come apart.
func wave_queue():
	var counts=map.waves[wave]
	var queue=[]
	for i in counts[0]:queue.append([floori(i/3.0)*3.5+(i%3)*SOLDIER_PERIOD,0,i%3])
	for i in counts[1]:queue.append([1.8+floori(i/3.0)*3.6+(i%3)*0.30,1,i%3])
	for i in counts[2]:queue.append([6.0+i*9.0,2,0])
	return queue
