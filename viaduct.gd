extends "res://city_battle.gd"
# Sci-Fi chapter 1. A rail cutting splits the district two columns before the
# reactor. The road crosses it once, over the viaduct. No special mechanics:
# the cutting only removes build cells, like the river on the Moon Crossing.
const TITLE="НЕОНОВЫЙ ВИАДУК"
const KEY="neon_viaduct"
const ROUTE=[
	Vector2(1,4),Vector2(4,4),Vector2(4,1),Vector2(8,1),Vector2(8,5),
	Vector2(11,5),Vector2(11,2),Vector2(16,2),Vector2(16,4),Vector2(18,4)]
const CUTTING=[13,14]
const BRIDGE_ROW=2
# Cargo containers and kiosks hold these cells, like the stones on the crossing.
const CRATES=[Vector2(2,2),Vector2(6,3),Vector2(17,1),Vector2(15,5),Vector2(2,6)]
# Archers, knights, golems.
const FORCES=[[6,0,0],[9,2,0],[12,4,0],[12,5,1],[15,6,2]]
const VITALS=[[48,135,1080],[52,145,1080],[58,160,1080],[66,180,1400],[76,200,1700]]
# First archer squad, squad spacing, first knight, knight spacing, golem arrivals.
const DEPLOY=[
	[0.0,4.8,0.0,0.0,[]],
	[0.0,4.4,3.0,6.0,[]],
	[0.0,4.0,2.4,5.2,[]],
	[0.0,4.0,2.0,5.0,[2.0]],
	[0.0,3.6,1.6,4.4,[1.6,14.0]]]
const NOTES=[
	["ЛУЧНИЦЫ ИДУТ ТРОЙКАМИ.","СТАВЬ ТУРЕЛЬ У ПОВОРОТА,","ГДЕ ДОРОГА ПЕТЛЯЕТ."],
	["РЫЦАРИ НЕ ЗАМЕДЛЯЮТСЯ.","ИМ НУЖЕН УРОН. БУНКЕР","НАКРОЕТ ИХ С ЛУЧНИЦАМИ."],
	["ВСЕ ИДУТ ЧЕРЕЗ ВИАДУК.","ДЕРЖИ ОГОНЬ ПЕРЕД МОСТОМ,","ЗА ПУТЯМИ МАЛО МЕСТА."],
	["ИДЁТ ГОЛЕМ! ОН МЕДЛЕННЫЙ,","НО ПРОЧНЫЙ. УЛУЧШИ БАШНИ","НА ЕГО ПУТИ."],
	["ДВА ГОЛЕМА. ВТОРОЙ ПОЗЖЕ.","СБЕРЕГИ ЧАСТЬ ЭНЕРГОНА","ДЛЯ ПОСЛЕДНЕГО РУБЕЖА."]]
const START=175
const SUPPLY=110
const PAYOUT=[10,20,50]

static func closed_cells():
	var cells=CRATES.duplicate()
	for x in CUTTING:
		for y in 8:cells.append(Vector2(x,y))
	return cells

func _init():
	super(false,ROUTE,closed_cells())
	campaign=true
	roster=FORCES
	gold=START
	reinforcement=SUPPLY
	rewards=PAYOUT

func health_for(index):
	return VITALS[index]

func wave_schedule():
	var counts=FORCES[wave]
	var times=DEPLOY[wave]
	var schedule=[]
	for i in counts[0]:
		schedule.append([times[0]+floori(i/3.0)*times[1]+0.46*(i%3),0,i%3])
	for i in counts[1]:
		schedule.append([times[2]+i*times[3],1,0])
	for at in times[4]:schedule.append([at,2,0])
	return schedule
