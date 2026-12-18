extends "res://city_units.gd"

var vega_image
# Polygon runs snapped to the 72-pixel portrait grid. Rendered once.
func patch(hex,xy):
	var bounds=[]
	for y in 72:
		bounds.clear()
		var prev=xy.size()-2
		for cur in range(0,xy.size(),2):
			var start=xy[prev+1]
			var finish=xy[cur+1]
			if (start<=y and y<finish) or (finish<=y and y<start):
				bounds.append(roundi(xy[prev]+(xy[cur]-xy[prev])*float(y-start)/(finish-start)))
			prev=cur
		bounds.sort()
		for i in range(0,bounds.size()-1,2):
			box(bounds[i],y,bounds[i+1]-bounds[i],1,Color(hex))

func create_vega():
	var cache=frame
	frame=Image.create(144,144,false,Image.FORMAT_RGBA8)
	# Flight suit, high collar and ceramic shoulder plates.
	patch("0e1631",[1,72,4,61,12,56,18,51,17,44,27,40,53,44,55,50,67,55,72,72])
	patch("25456e",[14,72,15,56,26,48,52,48,58,72])
	patch("0b2352",[19,72,23,52,48,52,60,72])
	patch("b0dcf4",[48,51,55,51,66,56,71,69,66,71,53,61])
	patch("f1faff",[54,52,64,56,66,60,56,58])
	patch("2a80cd",[50,56,60,60,70,72,54,72])
	patch("5a203b",[26,36,51,43,46,56,48,61,35,58,26,51])
	patch("e07a59",[29,38,49,44,44,55,46,60,37,57,31,50])
	patch("f8ad7a",[41,50,45,51,43,56,39,53])
	# Swept hair and side ponytail.
	patch("12172e",[22,20,9,16,4,20,1,30,7,28,2,39,7,38,3,52,13,47,17,56,26,42,33,32])
	patch("7e2a43",[20,22,9,18,5,21,3,27,11,23,4,36,10,34,5,49,14,42,17,49,23,36])
	patch("de5441",[9,21,6,25,14,22,8,32,13,30,8,44,17,36,18,26])
	patch("ff994d",[9,20,14,21,10,23,6,24])
	patch("141531",[12,30,12,20,18,11,27,6,32,2,45,3,55,8,65,9,62,14,67,21,60,27,61,35,58,39,58,44,52,51,45,53,33,48,28,45,23,52,19,46,14,49,16,38])
	patch("853148",[15,23,19,13,28,8,34,4,46,5,54,10,62,11,59,14,64,20,55,26,22,40,16,45,19,32])
	# Face planes, nose and jaw.
	patch("cd6756",[25,25,50,15,57,21,59,29,56,34,59,38,56,40,56,44,51,49,46,51,35,47,28,40])
	patch("ffb57e",[31,28,50,18,56,22,58,29,54,34,57,38,55,39,55,44,50,49,46,50,37,45,33,40])
	patch("ffda99",[39,29,50,21,54,25,53,30,50,33,54,39,49,41,54,42,52,46,46,48,39,43,35,38])
	patch("ee8960",[33,36,40,37,42,40,36,40])
	patch("8d3f47",[44,42,53,41,51,43,46,44])
	box(47,42,4,1,Color("fff0bb"))
	box(51,38,3,1,Color("bd5654"))
	# Brows and eyes.
	patch("62213c",[34,27,38,26,46,29,44,30,36,28])
	patch("62213c",[52,28,57,25,57,27,52,30])
	patch("211936",[33,30,42,30,46,32,43,36,38,36])
	box(37,32,7,3,WHITE)
	box(40,31,4,5,Color("0b456b"))
	box(41,31,2,3,NAVY)
	box(41,34,2,1,AQUA)
	box(40,31,1,1,WHITE)
	patch("19132e",[52,31,57,29,56,34,53,35])
	box(53,32,3,2,WHITE)
	box(54,31,2,3,Color("165077"))
	box(54,31,1,1,WHITE)
	# Copper fringe, cobalt headset and cyan comms display.
	patch("d34a3c",[16,25,21,15,31,9,33,5,45,6,53,11,62,12,55,16,63,20,55,21,50,17,46,23,39,25,33,32,29,40,26,34,19,35])
	patch("ff7943",[20,20,29,11,38,7,48,9,54,12,45,13,38,20,30,23,25,29,26,21])
	patch("ffb85c",[24,18,32,11,39,9,33,13,42,11,32,17])
	patch("fb8741",[39,24,45,15,49,15,45,21])
	patch("ffbc6e",[46,9,53,12,58,13,50,14])
	patch("11172e",[13,30,15,18,21,11,29,7,36,7,27,13,21,23,22,31])
	patch("7694ca",[15,25,17,17,23,11,32,8,25,13,20,20,19,26])
	patch("f1faff",[17,20,20,14,27,10,23,14,19,20])
	box(13,12,2,21,NAVY)
	box(13,12,2,4,ICE)
	oval(Vector2(21,31),10,11,NAVY)
	oval(Vector2(21,31),8,9,SILVER)
	oval(Vector2(22,30),7,8,SNOW)
	oval(Vector2(22,31),6,6,ARC)
	oval(Vector2(22,31),5,5,DEEP)
	box(19,30,7,3,AQUA)
	box(20,31,5,1,WHITE)
	segment(Vector2(22,38),Vector2(29,44),NAVY,3)
	segment(Vector2(29,44),Vector2(38,44),NAVY,2)
	box(36,42,5,3,DEEP)
	box(38,42,2,2,ICE)
	patch("153264",[30,26,35,26,32,35,27,38])
	patch("27ccf4",[31,28,34,28,31,34,29,35])
	box(32,28,1,3,WHITE)
	# Rank stripes.
	patch("121c3b",[16,44,26,48,40,58,45,64,48,61,53,53,56,55,53,66,45,71,28,61])
	patch("97c7ec",[19,47,28,51,42,62,41,65,28,58,21,56])
	patch("37ebfe",[23,51,29,54,37,61,26,56])
	patch("7ea5cf",[4,72,6,62,14,56,23,54,33,60,38,72])
	patch("f0faff",[6,66,10,60,21,56,30,60,33,65,21,62,12,63])
	patch("175baf",[5,72,8,67,19,63,28,65,32,72])
	patch("50eaff",[9,70,18,66,24,67,17,68,12,71])
	patch("b2d5ec",[39,67,46,70,55,64,61,72,39,72])
	box(49,66,6,2,AQUA)
	box(53,63,4,2,AQUA)
	vega_image=frame
	frame=cache
