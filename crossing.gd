extends "res://battle.gd"
# Chapter 1. The ford is the only build-free span between the two ridges.
const TITLE="ЛУННАЯ ПЕРЕПРАВА"
const KEY="moon_bridge"
const ROUTE=[
	Vector2(1,4),Vector2(3,4),Vector2(3,6),Vector2(6,6),Vector2(6,1),
	Vector2(8,1),Vector2(8,3),Vector2(12,3),Vector2(12,6),Vector2(14,6),
	Vector2(14,2),Vector2(16,2),Vector2(16,4),Vector2(18,4)]
const STONES=[Vector2(2,2),Vector2(4,1),Vector2(7,5),Vector2(12,1),Vector2(17,1),Vector2(16,6)]
const BANK=[Vector2(2,3),Vector2(17,3),Vector2(17,5)]
# Soldiers, spiders, mechs and exo-soldiers. Enemies keep their base health in
# every wave: the last two waves are harder by their numbers, the mechs and the
# exo-soldiers, which wear armour and shrug off half of a slow.
const FORCES=[[6,3,0,0],[9,9,0,0],[12,12,0,0],[12,15,1,3],[15,18,2,6]]
# Start of first squad, spacing, start of first swarm, spacing, mech arrivals,
# exo-soldier arrivals.
const DEPLOY=[
	[0.0,5.0,13.5,0.0,[],[]],
	[0.0,4.1,2.3,4.5,[],[]],
	[1.8,3.5,0.0,3.6,[],[]],
	[0.0,3.8,1.4,3.8,[8.6],[4.5,9.0,13.5]],
	[0.0,3.5,1.6,3.5,[6.2,16.7],[4.5,9.0,13.5,18.0,22.5,27.0]]]
const NOTES=[
	["ДО РЕКИ ВРАГИ ИДУТ СТРОЕМ.","ПРИКРОЙ ПЕРВЫЙ ПОВОРОТ.","ЗА ПЕХОТОЙ БЕГУТ ПАУКИ."],
	["ПАУКИ ДОГОНЯЮТ СОЛДАТ.","СТАТУЯ ЗАДЕРЖИТ ИХ ПОД","ОБСТРЕЛОМ У ПЕРЕПРАВЫ."],
	["НА ЭТОТ РАЗ ПАУКИ ВПЕРЕДИ.","НА ПРАВОМ БЕРЕГУ ЕСТЬ","МЕСТО ДЛЯ ЗАСАДЫ."],
	["ИДУТ ЭКЗОСОЛДАТЫ И МЕХА!","РАМА ЭКЗО ГАСИТ ПОЛОВИНУ","ЗАМЕДЛЕНИЯ. БЕЙ БАЛЛИСТОЙ."],
	["ДВА МЕХА И ШЕСТЬ ЭКЗО.","СБЕРЕГИ ЧАСТЬ ЗОЛОТА","ДЛЯ ОБОРОНЫ У ДРЕВА."]]
func _init():
	var blocks=STONES+BANK
	for x in [9,10,11]:
		for y in range(1,7):blocks.append(Vector2(x,y))
	super(false,ROUTE,blocks)
	campaign=true
	gold=210
	reinforcement=120
	loot=[9,6,30,18]

func wave_plan():
	return FORCES

func wave_queue():
	var counts=FORCES[wave]
	var times=DEPLOY[wave]
	var queue=[]
	for k in 2:
		for i in counts[k]:
			var at_time=times[2*k]+(i/3)*times[2*k+1]+(i%3)*[SOLDIER_PERIOD,0.30][k]
			queue.append([at_time,k,i%3])
	for at_time in times[4]:queue.append([at_time,2,0])
	for at_time in times[5]:queue.append([at_time,EXO,0])
	return queue
