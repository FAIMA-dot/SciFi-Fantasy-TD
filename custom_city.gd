extends "res://city_battle.gd"
# A Sci-Fi battle on a map from the editor: the author's routes, decor and waves.
# Enemies keep their base stats; the map sets the challenge by their numbers.
# Towers may stand in columns 1 to 18: the portal and the base can be anywhere.
const MapStore=preload("res://map_store.gd")
var map

func _init(m):
	map=m
	var routes=MapStore.route(m).paths
	super(false,routes[0],MapStore.blocks(m),routes.slice(1),Vector2i(MapStore.FIRST_COL,MapStore.LAST_COL))
	roster=m.waves
	# A monk pays as on the Neon Viaduct.
	rewards=PAY+[20]

# Archers in threes, knights one by one, each monk a step behind a golem.
func wave_schedule():
	var counts=roster[wave]
	var schedule=[]
	for i in counts[0]:schedule.append([floori(i/3.0)*4.4+0.46*(i%3),0,i%3])
	for i in counts[1]:schedule.append([2.4+2.2*i,1,0])
	for i in counts[2]:schedule.append([2.0+7.0*i,2,0])
	for i in counts[3]:schedule.append([3.0+7.0*i,MONK,0])
	return schedule
