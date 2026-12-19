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
# Archers, knights, golems, monks. Enemy stats are never changed by a chapter:
# waves grow harder through numbers and through monks, whose aura shields the
# squad. The answer to a monk is the tower's aim order.
const FORCES=[[6,0,0,0],[9,2,0,0],[12,4,0,1],[15,8,2,2],[24,12,4,4]]
# Per wave: first archer squad, squad spacing, then the arrival times of
# knights, golems and monks. A monk follows a golem at his pace; in wave 3 he
# walks alone and the whole squad overtakes him through the aura.
const DEPLOY=[
	[0.0,4.8,[],[],[]],
	[0.0,4.4,[3.0,9.0],[],[]],
	[0.0,4.0,[2.4,3.4,8.0,13.0],[],[1.0]],
	[0.0,3.0,[2.0,4.2,6.4,8.6,10.8,13.0,15.2,17.4],[2.0,12.0],[3.0,13.0]],
	[0.0,2.6,[2.0,3.8,5.6,7.4,9.2,11.0,12.8,14.6,16.4,18.2,20.0,21.8],[1.6,8.0,14.0,20.0],[2.6,9.0,15.0,21.0]]]
const NOTES=[
	["ЛУЧНИЦЫ ИДУТ ТРОЙКАМИ.","СТАВЬ ТУРЕЛЬ У ПОВОРОТА,","ГДЕ ДОРОГА ПЕТЛЯЕТ."],
	["РЫЦАРИ НЕ ЗАМЕДЛЯЮТСЯ.","ИМ НУЖЕН УРОН. БУНКЕР","НАКРОЕТ ИХ С ЛУЧНИЦАМИ."],
	["МОНАХ ЗАЩИЩАЕТ ОТРЯД АУРОЙ.","ВЫБЕРИ БАШНЮ, НАЖМИ ПРИЦЕЛ","И УКАЖИ НА МОНАХА."],
	["ГОЛЕМОВ ВЕДУТ МОНАХИ.","СНАЧАЛА СНИМИ МОНАХА,","ПОТОМ ДОБЕЙ ГОЛЕМА."],
	["ПОСЛЕДНИЙ РУБЕЖ. ЧЕТЫРЕ","ГОЛЕМА, ЧЕТЫРЕ МОНАХА.","ДЕРЖИ ПРИЦЕЛ НА МОНАХАХ."]]
# The game stops once, when the first monk has stepped out of the portal, and
# Vega explains the aim order. Only this chapter stops for it.
const HINT={"title":"ВЕГА  /  НА ПОЛЕ МОНАХ","lines":[
	"МОНАХ ЗАЩИЩАЕТ ОТРЯД: ВСЕ РЯДОМ С НИМ ПОЛУЧАЮТ ВДВОЕ МЕНЬШЕ УРОНА.",
	"САМОГО МОНАХА АУРА НЕ БЕРЕЖЁТ. СНИМИ ЕГО ПЕРВЫМ.",
	"ВЫБЕРИ ТУРЕЛЬ ИЛИ БУНКЕР, НАЖМИ ПРИЦЕЛ И ЩЁЛКНИ ПО МОНАХУ:",
	"БАШНЯ БУДЕТ БИТЬ ЕГО, ПОКА ОН В РАДИУСЕ. ТЕСЛА БЬЁТ ВСЕХ СРАЗУ."]}
const START=175
const SUPPLY=110
const PAYOUT=[10,20,50,20]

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

var hint_shown=false
var hint_units=[]

func hint_due():
	if hint_shown:return false
	for u in units:
		if u.k==MONK and elapsed-u.born>=0.6:
			hint_shown=true
			hint_units=[u]
			return true
	return false

func wave_schedule():
	var counts=FORCES[wave]
	var times=DEPLOY[wave]
	var schedule=[]
	for i in counts[0]:
		schedule.append([times[0]+floori(i/3.0)*times[1]+0.46*(i%3),0,i%3])
	for k in [1,2,MONK]:
		for at in times[k+1]:schedule.append([at,k,0])
	return schedule
