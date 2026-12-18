extends SceneTree
# Pixel art source for the defenders of the grove.
# Run from project root with godot --headless -s source_art/paint.gd
const SWATCHES = {
	"#":"10122c", "@":"222047",
	"A":"38365d","B":"585682","C":"837fa7","D":"ada9cd","E":"d9d5eb","F":"fff7ef",
	"j":"482439","k":"743431","l":"a3512f","m":"d87b39","n":"ffaf55","o":"ffda92",
	"t":"99502a","u":"d08018","v":"fdb829","w":"ffe561","x":"fff7bc",
	"a":"0a453d","b":"12663e","c":"229547","d":"68bb38","e":"abe339","f":"e5fc77",
	"r":"c36757","s":"f69970","p":"ffcf90","q":"ffe0af",
	"1":"15509b","2":"008ce2","3":"12d5ff","4":"68fcff","5":"f1ffff"}
var palette={}
var im:Image
func px(x,y,c):
	if x>=0 and x<im.get_width() and y>=0 and y<im.get_height():
		im.set_pixel(x,y,palette[c])
func rect(x,y,w,h,c):
	im.fill_rect(Rect2i(x,y,w,h),palette[c])
func line(x,y,u,v,c):
	var n=maxi(abs(x-u),abs(y-v))
	for i in n+1:
		var t=float(i)/maxi(1,n)
		px(roundi(lerpf(x,u,t)),roundi(lerpf(y,v,t)),c)
func pattern(x,y,rows,mirror=false):
	for row in rows:
		for i in row.length():
			var sym=row[i]
			if sym!=".":
				px(x-i if mirror else x+i,y,sym)
		y+=1
func outline():
	var raw=im.duplicate()
	for x in im.get_width():
		for y in im.get_height():
			if raw.get_pixel(x,y).a==0: continue
			for v in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var p=Vector2i(x,y)+v
				if p.x>=0 and p.y>=0 and p.x<im.get_width() and p.y<im.get_height() and raw.get_pixelv(p).a==0:
					px(p.x,p.y,"#")
func wood(upgraded):
	for x in [5,21]:
		rect(x,16,4,11,"j")
		rect(x,16,3,11,"l")
		rect(x,19,2,7,"m")
		rect(x,19,1,4,"n")
		rect(x,17,4,2,"k")
		rect(x,18,3,1,"l")
		if upgraded:
			rect(x-1,25,6,2,"u")
			rect(x-1,25,5,1,"v")
			rect(x,25,2,1,"x")
	for i in 2:
		var x=[9,20][i]
		var dest=[20,9][i]
		for k in 4:
			line(x,16+k,dest,23+k,["j","l","m","k"][k])
	rect(3,14,24,4,"#")
	rect(3,14,24,1,"o" if upgraded else "n")
	rect(3,15,24,2,"v" if upgraded else "m")
	rect(3,16,24,1,"u" if upgraded else "l")
	for x in [4,24]:
		rect(x,15,2,1,"x" if upgraded else "n")
		px(x,16,"k")
	pattern(10,14,[
		"#xwwwwwwx#",
		"#waabbabw#",
		"#vbcffcbv#",
		"#vcexxecv#",
		"#ubcwwcbu#",
		"#vbbvvbbv#",
		".#vbbbbv#.",
		"..#vaav#..",
		"...#vv#...",
		"....##...."])
# Direction: 0 side, 1 back, 2 front. Poses: rest, draw, release, recover.
func elf(dir,pose):
	var x=5+([0,-1,0,0][pose] if dir==0 else 1)
	var y=1 if pose==3 else 0
	pattern(x-2,8,[
		".....#bbbbaaaj.",
		"...#bcddbcvvua#",
		"..#bddccbcwuvba#",
		".#cdcb#scbcvbba#",
		"#bdcb.#ppabbbba#",
		"aaab..#rraaabba#"])
	if dir==0:
		pattern(x,y,[
			".....cddddd.....",
			"...cdedccbcvv...",
			"..cdcccbvwwwvv..",
			".cdbbbavwxwwvvv.",
			"cbaaaavwxwvuvuwv",
			".pppstvwwupspptv",
			"..spptvvsp#pp#pt",
			"...rrutvpp#pp#pt",
			"...aatvspspppps.",
			"....auvtrpprpp..",
			".....att..rrr..."])
	elif dir==1:
		pattern(x,y,[
			".....cdddcc....",
			"...cddeeddcc...",
			"..cddcccccccb..",
			"..cdccbbccbcbb.",
			"..cccbbcbbbbba.",
			"ppcbbbcddcbbbpp",
			".spabbcbcbaaps.",
			"..rtaaaaabaar..",
			"...uvvattvvu...",
			"...tvuwvvuvt...",
			"....tuvvuvt...."])
	else:
		pattern(x,y,[
			".....cdddcc....",
			"...cdedccccb...",
			"..cccvwwwvvbb..",
			"..bbvwxwwvvab..",
			".aavwwvuvvwvaa.",
			"ppavuvpppsvvapp",
			".spv#ppppp#vps.",
			"..rv#ppppp#vr..",
			"...vpppppppvt..",
			"...utssppssvu..",
			"...tvtrrrrtvt.."])
func bow(dir,pose):
	if dir==0:
		var bx=[22,23,24,22][pose]
		var grip=[13,8,18,14][pose]
		line(bx-3,3,grip,10,"C")
		line(grip,10,bx-4,13,"B")
		pattern(bx-4,2,["vw","tuv",".#uv","..#uv","...#v","...#v","...#u","...#t","...#t","..#tu",".#tu","#tv"])
		rect(16,10,bx-15,2,"a")
		rect(16,10,bx-16,1,"d")
		rect(bx-1,9,2,3,"s")
		rect(bx-1,9,2,2,"p")
		if pose<=1:
			line(grip,10,bx+3,10,"o")
			pattern(bx+2,9,["E","FFB","C"])
		rect(grip-2,9,3,3,"r")
		rect(grip-2,9,3,2,"p")
	else:
		var y=[11,12,10,11][pose] if dir==2 else [3,2,1,3][pose]
		line(5,y+1,24,y+1,"u")
		line(6,y,23,y,"w")
		for x in [4,24]:
			rect(x,y+1,2,2,"l")
			rect(x,y+1,1,2,"v")
		rect(14,y-1,2,3,"j")
		rect(14,y-1,1,3,"o")
		if pose<=1:
			pattern(13,y+1 if dir==2 else y-2,["EFFE",".CC."] if dir==2 else [".FF.","CDDC"])
func ballista(dir,pose):
	if dir==0:
		var offset=[0,0,-2,-1][pose]
		pattern(3+offset,9,[
			"...##...........wwww...",
			"..vwxv##########u##vw..",
			".vxxwvttnnnnnnnnvwwuv..",
			"uvwwwvnnvvvvvvvvuuvut..",
			"tuvvulllllllllllutttt..",
			".tttt###########uvt...."])
		if pose<=1:
			pattern(23,9,["..F","..FE","FFEEE","CCDCCB","..DB","..C"])
	else:
		var y=10 if dir==2 else 2
		y+=[0,-1,0,1][pose]
		pattern(4,y,[
			"wuv..vwwwwwwwwwwv..vuw",
			".tvvwmllllllllllmwvvt.",
			"..#uvu###vwwv###uvu#..",
			".........vttv........."])
		if pose<=1:
			pattern(12,y+1 if dir==2 else y-2,["vCCEEv","DFEEED",".CDD.."] if dir==2 else ["..EE..",".DEEE.","CDEEDC"])
func crystal(x,y,pose,large):
	var rows=["...3...","..443..",".45443.","2455432","2344321",".23321.","..221..","...1..."] if not large else ["....3....","...343...","..34543..",".3455543.","245555432","234555321",".2344321.","..23321..","...121...","....1...."]
	var n=4 if large else 3
	for i in rows.size():
		for j in rows[i].length():
			if rows[i][j]=="." : continue
			var v=int(rows[i][j])
			px(x+j-n,y+i,str(clampi(v+[-1,1,2,0][pose],1,5)))
func statue(up,pose):
	if up:
		pattern(3,1,[
			".......DEEEE........",
			".....DEFFEEDD.......",
			"....DEFEDDDCBB......",
			"...CDEDA@@@AABC.....",
			"...DEC@#####@BC.....",
			"..DEC@#######@CD....",
			"..ECB@#######@BC....",
			".vwvuA@#####@Atvwv..",
			"vwxxwvBA@@@ABvwxxwv.",
			"wvvuutvDEEEECutuvvw.",
			"tuutcDvDFEEDBvDCttt.",
			".BCCCDvDFDEDvCDDCA..",
			".DCDCEvEEDCDBDEDBA..",
			".CCDEvCDEDBCuCDDCB..",
			".BCDDuCEDDBACuCDCBA.",
			".BCCBuDEDCBACuDCCBA.",
			".BCDCtDEECB@BAuCCBA.",
			".CCBuDEEDCB@CAvDCBA.",
			".BCBuDEDDCBAACvCCBA.",
			"ABCCtDEDCDBACBuvCBBA",
			"ABBCtCEDCDBACBBtCBBA",
			"ABBCtCDEDCBACBtCCBAA"])
		# Lift the cowl and keep its eyes inset even at maximum charge.
		for eye in [10,14]:
			rect(eye,6,2,1,["2","4","5","3"][pose])
			px(eye+1,7,["1","3","4","2"][pose])
		pattern(2,22,[
			"..uuwwwwwwwwwwwwwwuu..",
			".uvvtllllw33wtlllluvv.",
			".wxxvlllw3553wlllvxxw.",
			"uvvvtvvvt3443tvvvttvvu",
			"tttttttttu22uttttttttt"])
	else:
		pattern(5,1,[
			".......DEEEE....",
			".....DEEFFEED...",
			"....DEFFEDDEED..",
			"....DFEDBA@ACD..",
			"...DEEDA@@@#ACB.",
			"...EEEA@AA@@@BC.",
			"...DEDB@CBC@@BC.",
			"..CDDEBAAAC@AC..",
			".DEEEEDCBBAAB...",
			"DEEDDCCDDEEDC...",
			"EDDCBBCDEEDBBC..",
			"DCBCAABDEDCBBCB.",
			"BBCDEDBDECBCCCA.",
			"..DEEDCEDBCDCBA.",
			"..DEDCCECACDCBA.",
			"..DEDCDEBACDCBA.",
			"..DDCCEDBABDCBA.",
			"..DDCCEDBACCCBA.",
			".CDECCEDBACCDBA.",
			".CDEDCDDBACDCBA.",
			".CDDCCDDBACCCABA"])
		pattern(4,22,[
			"..DEEEEEEEEEEEEECC..",
			"..BBBBBBBCCCBBBBAA..",
			".DEEDDCCCCCDDDEEDCC.",
			"DFFEDDDDDCDDDDDDDDCC",
			"BCCCCBBBBBBBBBBBBAAA"])
	var sx=24
	var cy=1
	for x in 3:
		line(sx-3+x,21,sx+x-1,10,["#","l","#"][x])
	rect(sx-1,cy+(10 if up else 8),3,2,"u")
	rect(sx-1,cy+(10 if up else 8),2,1,"x")
	crystal(sx,cy,pose,up)
	pattern(17,15,["...#EED.","..#DDCC#","CBDCBA#.","AAAB#..."])
func golem(stage,up=false):
	var rise=[0,1,0,-2,-2,-1,0][stage]
	var head_y=5+rise
	# Mirrored stone plates surrounding a recessed luminous core.
	for side in 2:
		var flip=side==1
		pattern(16 if not flip else 45,13,[
			"....BBBBAAAA@@@",
			"..CCDDCCCBAA@@@",
			".CDEEDDDCCBA@@@",
			"BDEEDDCBABBBAAA",
			"CEDCCBA@BCCBBAA",
			"CCBAABDEEEEDCBA",
			"BA@BDEEDDDCBA@@",
			"@@BCDCBCBBBA@@@",
			"@ACCBAACCCBA@@@",
			".@ABBCCDEEDCBA@",
			"..@BCCDDEDDCBAA",
			"....ABCCDCBBBAA",
			"......AABCCCBBB",
			".........AABBBB"],flip)
		pattern(9 if not flip else 52,head_y,[
			"...bdeeb.........",
			"..defffeca...b...",
			".cefedeedcbbde...",
			"deecbcceeedeecb..",
			"ccDbbDEddbcccbBA.",
			"CDEEEFDDcdCDDDBA.",
			"DEEFEDDDbBCCDCB@.",
			"EEDDDCCCCBBBBA@..",
			"DCCCBAAAABBA@....",
			"BBAA@BCCBBB@.....",
			"@BCCDDDCBBA@.....",
			"DEDDDDCBBAA......",
			"CDCCCBBAA........"],flip)
		pattern(12 if not flip else 49,head_y-3,["de..e","ceded",".bcb.","..b.."],flip)
		if up:
			pattern(8 if not flip else 53,head_y+2,[
				"......wwwwvvu...",
				"....wxvuuuuuuvv.",
				"..wwvuCDDDDCBAuv",
				".wxuCDEEEEDDCBAt",
				"wvuDEEDuvDDCCBA@",
				"vuDEEDw43vCBBA@.",
				"uCDDCCv32uBB@...",
				"CDCBBAAuuAtvvu..",
				"BAA@tttvvwwut...",
				".uvwwwvutt@.....",
				"..ttttu@........"],flip)
	pattern(21,head_y-1,[
		"......DDDEEEED......",
		"....DEFFeeEEEDD.....",
		"...DEFEdecEDDDCC....",
		"..DEEDcCDDCCCCBBB...",
		".BEEDCCBBBBBBAABCBA.",
		".CDDDBAA@@@@@@@ABCB.",
		".DCCBA@########@ACB.",
		".CBBBA@########@ABB.",
		".ABCCA@########@BCB.",
		"..ACCBA@######@BCC..",
		"...ABCCCBBBBBCCCCA..",
		"....ABDDDDDDDDCBA...",
		"......ABBCCCBA......"])
	if up:
		pattern(21,head_y-3,[
			"...vw....ww....wv...",
			"...uxv..wxxw..vwu...",
			"...tvwwv4554vwwvt...",
			"..CBtuvx3443wvutBC..",
			".BEEDvvu2332uvvCCBA.",
			"..wvuuttv22vttuuvw..",
			"..tvwwwwvuuvwwwvut..",
			"..AtutuuttuttuuttA.."])
	for eye in [27,33]:
		rect(eye-1,head_y+5,4,3,"1")
		rect(eye,head_y+5,2,2,"4" if stage<3 else "5")
		px(eye,head_y+5,"5")
	var lit=stage in [2,3,4]
	var core_y=16+int(rise/2)
	if up:
		for side in 2:
			pattern(20 if side==0 else 41,core_y-1,[
				"wv......wwv",
				"vxwv...wxxv",
				"tuvxwwwxvut",
				".ttvwwvut..",
				"...uvvt....",
				"...wvt.....",
				"...vut.....",
				"...tvu.....",
				"....tvu....",
				".....tvuu..",
				"......tuvvu",
				"........tuu"],side==1)
	pattern(25,core_y,[
		"....@AA@....",
		"...@B33B@...",
		"..@B3553B@..",
		".@B345543B@.",
		"@A34555543A@",
		"@A23455432A@",
		".@A234432A@.",
		"..@B2332A@..",
		"...@B22A@...",
		"....@AA@...."])
	if lit:
		rect(29,18,4,4,"5")
		rect(26,19,10,1,"4")
		rect(30,15,2,8,"5")
	var fx=[4,2,1,1,2,3,4][stage]
	var fy=[16,17,11,4,1,8,16][stage]
	for side in 2:
		var flip=side==1
		var x=fx if not flip else 61-fx
		if stage in [2,3,4,5]:
			pattern(x,fy+7,[
				"..AABBCCCCCCBA@.",
				"..BCDDDEDDCBBBA.",
				"...ACDDDDDCCBBA@",
				"...ABBBCCCCBBAA@",
				"....AABBBBAAA@@.",
				".....ABCDDDDCBA@",
				"......CCDDCBBAA@",
				".......CCBBBA@@.",
				".........AAA@..."],flip)
		pattern(x,fy,[
			"......#CCCCB#.....",
			"....#DEEFFEDDC#...",
			"..#DEEDDDDEEDDCB#.",
			".#EDDCBBCCCDDCCBB#",
			".BCA#CDEEE#BCCBAA#",
			"#EDDD#EEDD#DDDBA@#",
			"FEDDC#EDDC#EDCB@B#",
			"DDCCB#DCCB#DCCB@C#",
			"CCBBA#CCBA#CBBA@A#",
			"BAAA#ABBAA#BAA@#..",
			".###..####.###...."],flip)
		if up:
			pattern(x+1 if not flip else x-1,fy,[
				".....wwwwvvu....",
				"...wxvuvvuvxwv..",
				".wwuttw44wttvvu.",
				"vut...v32u...tu.",
				"u.....tuu....tu.",
				".............tt.",
				".............u.."],flip)
func _initialize():
	for key in SWATCHES:
		palette[key]=Color(SWATCHES[key])
	var sheet=Image.create(240,448,false,Image.FORMAT_RGBA8)
	for row in 8:
		for pose in 4:
			im=Image.create(30,28,false,Image.FORMAT_RGBA8)
			if row in [2,3]:
				statue(row==3,pose)
			else:
				var dir=0 if row<2 else (1 if row<6 else 2)
				var up=row%2==1
				if dir==1:
					if up: ballista(dir,pose)
					else: bow(dir,pose)
				elf(dir,pose)
				if dir!=1:
					if up: ballista(dir,pose)
					else: bow(dir,pose)
				wood(up)
			outline()
			im.resize(60,56,Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(im,Rect2i(0,0,60,56),Vector2i(pose*60,row*56))
			if pose==0 and row<4:
				im.save_png("res://tile%d.png"%[1,3,2,4][row])
	sheet.save_png("res://towers.png")
	var atlas=Image.create(248,392,false,Image.FORMAT_RGBA8)
	for level in 2:
		for i in 7:
			im=Image.create(62,28,false,Image.FORMAT_RGBA8)
			golem(i,level==1)
			outline()
			im.resize(124,56,Image.INTERPOLATE_NEAREST)
			atlas.blit_rect(im,Rect2i(0,0,124,56),Vector2i(124*level,i*56))
	atlas.save_png("res://golem.png")
	quit()
