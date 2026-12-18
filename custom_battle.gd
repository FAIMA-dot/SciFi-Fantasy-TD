extends "res://battle.gd"
# A Fantasy battle on a map from the editor: the author's routes, decor and waves.
# Enemies keep their base stats; the map sets the challenge by their numbers.
# Towers may stand in columns 1 to 18: the portal and the base can be anywhere.
const MapStore=preload("res://map_store.gd")
var map

func _init(m):
	map=m
	var routes=MapStore.route(m).paths
	super(false,routes[0],MapStore.blocks(m),routes.slice(1),Vector2i(MapStore.FIRST_COL,MapStore.LAST_COL))

func wave_plan():
	return map.waves

# Soldiers march in threes, spiders run in packs of three, mechs come apart,
# exo-soldiers one by one between them.
func wave_queue():
	var counts=map.waves[wave]
	var queue=[]
	for i in counts[0]:queue.append([floori(i/3.0)*3.5+(i%3)*SOLDIER_PERIOD,0,i%3])
	for i in counts[1]:queue.append([1.8+floori(i/3.0)*3.6+(i%3)*0.30,1,i%3])
	for i in counts[2]:queue.append([6.0+i*9.0,2,0])
	for i in (counts[3] if counts.size()>3 else 0):queue.append([4.5+i*4.5,EXO,0])
	return queue
