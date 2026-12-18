extends "res://city_battle.gd"
# A Sci-Fi battle on a map from the editor: the author's road, decor and waves.
# Enemies keep their base stats; the map sets the challenge by their numbers.
const MapStore=preload("res://map_store.gd")
var map

func _init(m):
	map=m
	super(false,MapStore.route(m).points,MapStore.blocks(m))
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
