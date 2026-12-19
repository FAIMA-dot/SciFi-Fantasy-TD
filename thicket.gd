extends "res://battle.gd"
# Fantasy chapter 2, "Глубь леса": the test of what the player has learned.
# A clearing at the edge of an old forest, with a giant tree in its middle.
# The road leaves the portal in the upper left corner, winds down and up
# again, and splits at the giant: the upper way runs under its crown, the
# lower one along its roots. Both join behind it and wind on to the Tree in
# the lower right corner. Squads take either way, so the player must read
# each squad and choose whom to focus. This map uses the whole field.
const TITLE="ГЛУБЬ ЛЕСА"
const KEY="deep_thicket"
const PORTAL=Vector2(1,1)
const BASE=Vector2(18,6)
const FORK=Vector2(7,3)
const JOIN=Vector2(12,4)
const BEFORE=[Vector2(1,1),Vector2(3,1),Vector2(3,6),Vector2(5,6),Vector2(5,3),Vector2(7,3)]
const AFTER=[Vector2(12,4),Vector2(14,4),Vector2(14,1),Vector2(16,1),Vector2(16,6),Vector2(18,6)]
const UPPER_WAY=[Vector2(7,1),Vector2(12,1)]
const LOWER_WAY=[Vector2(7,6),Vector2(12,6)]
# The green island between the two ways, exactly in the middle of the field,
# and the giant tree on it. Only the trunk takes cells: towers stand under
# the crown beside the upper way and below the trunk beside the lower one.
const ISLAND=Rect2i(8,2,4,4)
const GIANT=Rect2i(8,3,4,2)
# Cells under the giant's crown beside the upper way, under the portal and
# under the Tree at the base.
const SHADED=[Vector2(6,1),Vector2(13,1),Vector2(1,2),Vector2(17,5),Vector2(18,5),Vector2(17,7),Vector2(18,7)]
const STUMPS=[Vector2(1,5),Vector2(9,7),Vector2(15,6),Vector2(18,2)]
# Mossy stones along the top and bottom edges: the lower way has no cells
# below it, so both ways are held from the island alone.
const STONES=[Vector2(5,1),Vector2(17,1),Vector2(7,7),Vector2(8,7),Vector2(10,7),Vector2(11,7),Vector2(12,7)]
# Soldiers, spiders, mechs and exo-soldiers. Enemies keep their base health in
# every wave: the test is in their numbers, in the exo-soldiers from the second
# wave on and in the two ways around the oak.
const FORCES=[[6,3,0,0],[6,6,0,2],[12,12,1,4],[12,15,2,8],[15,21,3,12]]
# Per wave, the groups in order: start time, kind, way (0 under the crown,
# 1 along the roots) and size. Soldiers walk in threes, spiders run in swarms
# of three and exo-soldiers march alone or in packs a second apart. A swarm
# sent with exo-soldiers takes the other way and leaves 2.2 s after the first
# of them, so both reach the oak together; later in the wave the two kinds
# trade ways.
const GROUPS=[
	[[0.0,0,0,3],[6.0,0,1,3],[12.0,1,1,3]],
	[[0.0,0,0,3],[4.0,0,1,3],[6.0,3,0,1],[8.2,1,1,3],[12.0,3,1,1],[14.2,1,0,3]],
	[[0.0,0,1,3],[3.5,0,0,3],[5.0,3,1,2],[7.2,1,0,3],[9.0,2,0,1],[11.0,0,1,3],[14.0,3,0,2],[16.2,1,1,3],
		[18.0,0,0,3],[21.0,1,0,3],[24.0,1,1,3]],
	[[0.0,0,0,3],[3.0,0,1,3],[4.0,3,0,4],[6.2,1,1,3],[9.0,2,1,1],[12.0,0,0,3],[13.0,3,1,4],[15.2,1,0,3],
		[17.0,2,0,1],[20.0,0,1,3],[22.0,1,1,3],[24.5,1,0,3],[27.0,1,1,3]],
	[[0.0,0,1,3],[3.0,0,0,3],[3.5,3,0,3],[5.7,1,1,3],[7.0,2,0,1],[9.0,0,1,3],[10.0,3,1,3],[12.2,1,0,3],
		[14.0,2,1,1],[16.0,0,0,3],[17.0,3,0,3],[19.2,1,1,3],[21.0,2,0,1],[24.0,0,1,3],[25.0,3,1,3],[27.2,1,0,3],
		[30.0,1,1,3],[32.0,1,0,3],[34.0,1,1,3]]]
const GAPS=[SOLDIER_PERIOD,0.30,0.0,1.0]
const NOTES=[
	["У ДУБА ТРОПА РАЗДВАИВАЕТСЯ.","ОТРЯДЫ ИДУТ ТО ВЕРХОМ,","ТО НИЗОМ. ПРИКРОЙ ОБА."],
	["ЭКЗО И ПАУКИ РАЗОЙДУТСЯ.","КОГО БИТЬ ПЕРВЫМ, РЕШАТЬ","ТЕБЕ. ПОМНИ ПРО ПРИЦЕЛ."],
	["ПЕРВЫЙ МЕХА ИДЁТ ВЕРХОМ,","ПОД КРОНОЙ. ЭКЗО И ПАУКИ","СНОВА СМЕНЯТ ТРОПЫ."],
	["ВОСЕМЬ ЭКЗО И ДВА МЕХА.","РЕЖИМ ЦЕЛИ СИЛЬНЫЙ БЬЁТ","САМОГО КРЕПКОГО В РАДИУСЕ."],
	["ПОСЛЕДНЯЯ ВОЛНА: ТРИ МЕХА,","ДВЕНАДЦАТЬ ЭКЗО МЕНЯЮТ","ТРОПЫ. ДЕРЖИСЬ!"]]
const WON=["ДУБ И ДРЕВО ВЫСТОЯЛИ!","ПРОВЕРКА ПРОЙДЕНА.","ЛЕС СНОВА СПОКОЕН."]
const BRIEF=["ЭЙРА   /   5 ВОЛН   /   ИСПЫТАНИЕ",
	"У СТАРОГО ДУБА ТРОПА РАЗДВАИВАЕТСЯ. ОТРЯДЫ МАШИН",
	"ИДУТ ОБЕИМИ ДОРОГАМИ И МЕНЯЮТ ИХ ПРЯМО В БОЮ.",
	"ЗАЩИТИ ДРЕВО ОТ ПЯТИ ВОЛН ПРОТИВНИКА."]
# The game stops once, the first time an exo-soldier and a spider walk
# different ways around the oak, and Eira explains how to pick a target.
const HINT={"title":"ЭЙРА  /  ВРАГИ РАЗДЕЛИЛИСЬ","lines":[
	"ЭКЗОСОЛДАТЫ И ПАУКИ ПОШЛИ РАЗНЫМИ ТРОПАМИ ВОКРУГ ДУБА.",
	"ПАУКИ БЫСТРЫЕ И ХРУПКИЕ. ЭКЗО КРЕПЧЕ, ЗАМЕДЛЕНИЕ ИХ БЕРЁТ",
	"ВДВОЕ СЛАБЕЕ, А ПРОРЫВ ЭКЗО ОТНИМАЕТ 2 ЖИЗНИ. КОГО БИТЬ ПЕРВЫМ?",
	"ВЫБЕРИ БАШНЮ, НАЖМИ ПРИЦЕЛ И ЩЁЛКНИ ПО ВРАГУ: ОНА УДАРИТ ЕГО."]}
var portal_cell=PORTAL
var base_cell=BASE
var hint_shown=false
var hint_units=[]
# Distances along both routes where the ways part and meet again.
var fork_at=0.0
var join_at=0.0

static func route(way):
	return BEFORE+way+AFTER

static func giant_cells():
	return cells_of(GIANT)

static func island_cells():
	return cells_of(ISLAND)

static func cells_of(area):
	var cells=[]
	for x in range(area.position.x,area.end.x):
		for y in range(area.position.y,area.end.y):cells.append(Vector2(x,y))
	return cells

static func way_length(points):
	var total=0.0
	for i in range(1,points.size()):total+=(points[i]-points[i-1]).length()*32
	return total

func _init():
	super(false,route(UPPER_WAY),giant_cells()+SHADED+STUMPS+STONES,[route(LOWER_WAY)],Vector2i(1,18),Vector2i(1,7))
	campaign=true
	gold=210
	reinforcement=150
	loot=[9,6,30,18]
	fork_at=way_length(BEFORE)
	join_at=fork_at+way_length([FORK]+UPPER_WAY+[JOIN])

func wave_plan():
	return FORCES

func wave_queue():
	var queue=[]
	for group in GROUPS[wave]:
		var k=group[1]
		for i in group[3]:queue.append([group[0]+i*GAPS[k],k,i%3 if k<2 else 0,group[2]])
	return queue

# True once, when an exo-soldier and a spider are between the fork and the
# join on different ways. The two are marked while the hint is shown.
func hint_due():
	if hint_shown:return false
	var between=units.filter(func(u):return u.k in [1,EXO] and u.s>fork_at+20 and u.s<join_at-20)
	for exo in between:
		if exo.k!=EXO:continue
		for spider in between:
			if spider.k==1 and spider.r!=exo.r:
				hint_shown=true
				hint_units=[exo,spider]
				return true
	return false
