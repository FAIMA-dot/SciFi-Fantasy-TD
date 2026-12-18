extends Node2D
# Logical coordinates 640 x 360, backing texture 1280 x 720.
const INK=Color("10172e")
const DIM=Color("9cb5cf")
const GOLD=Color("ffda70")
const MINT=Color("6df4c3")
const ICE=Color("79eaff")
const WHITE=Color("fff7db")
const RED=Color("ff6659")
const GLYPHS={
"А":"0e11111f111111","Б":"1f10101e11111e","В":"1e11111e11111e","Г":"1f101010101010",
"Д":"0e0a0a0a121f11","Е":"1f10101e10101f","Ё":"0a001f101e101f","Ж":"1515150e151515",
"З":"1e01010e01011e","И":"11111315191111","Й":"0a041113151911","К":"11121418141211",
"Л":"0f090909091911","М":"111b1515111111","Н":"1111111f111111","О":"0e11111111110e",
"П":"1f111111111111","Р":"1e11111e101010","С":"0f10101010100f","Т":"1f040404040404",
"У":"1111110f01010e","Ф":"040e1515150e04","Х":"11110a040a1111","Ц":"12121212121f01",
"Ч":"1111110f010101","Ш":"1515151515151f","Щ":"15151515151f01","Ъ":"1810080e09090e",
"Ы":"1111111d15151d","Ь":"1010101e11111e","Э":"1e01010f01011e","Ю":"1215151d151512",
"Я":"0f11110f050911","0":"0e11131519110e","1":"040c040404040e","2":"0e11010204081f",
"3":"1e01010e01011e","4":"02060a121f0202","5":"1f10101e01011e","6":"0e10101e11110e",
"7":"1f010204080808","8":"0e11110e11110e","9":"0e11110f01010e","!":"04040404040004",
".":"00000000000606",",":"00000000000408","/":"01010204081010","-":"0000001f000000",
"+":"0004041f040400","×":"000a040a000000","%":"19190204081313",":":"00040000000400",
"?":"0e110102040004","•":"0000040e040000","<":"00020810080200",">":"00080201020800"}
var frame=Image.create(1280,720,false,Image.FORMAT_RGBA8)
var charset={}
var art=[]
var screen
var clock=0.0
var city=false

func init_art():
	for i in 9:
		art.append(load("res://tile%d.png"%i).get_image())
	screen=ImageTexture.create_from_image(frame)

# An offset for drawings with fixed coordinates, such as the reactor: on an
# editor map the base can stand on any cell. Zero everywhere else.
var nudge=Vector2.ZERO
# A vertical line to reflect drawings around, for a unit drawn by hand that
# walks left. Null draws everything as is.
var mirror=null
var flips={}
func box(x,y,w,h,c):
	if w>0 and h>0:
		var r=Rect2i(roundi(2*(x+nudge.x)),roundi(2*(y+nudge.y)),int(2*w),int(2*h))
		# Mirror whole backing pixels, so the reflection is exact.
		if mirror!=null:r.position.x=roundi(4*(mirror+nudge.x))-r.end.x
		frame.fill_rect(r,c)

func bar(p,w,h,c):
	box(p.x-w/2.0,p.y-h/2.0,w,h,c)

func dot(p,c,n=1):
	bar(p,n,n,c)

func segment(a,z,c,n=1):
	var v=z-a
	var count=maxi(1,ceili(maxf(absf(v.x),absf(v.y))))
	for j in count+1:
		dot(a+v*(float(j)/count),c,n)

func oval(p,w,h,c):
	for j in range(-h,h+1):
		var dx=roundi(w*sqrt(maxf(0,1.0-pow(float(j)/h,2))))
		box(p.x-dx,p.y+j,dx*2+1,1,c)

func stamp(im,p):
	var at=Vector2i((p*2).round())-im.get_size()/2
	if mirror!=null:
		if not flips.has(im):
			flips[im]=im.duplicate()
			flips[im].flip_x()
		at.x=roundi(4*mirror)-at.x-im.get_width()
		im=flips[im]
	frame.blit_rect_mask(im,im,Rect2i(Vector2i.ZERO,im.get_size()),at)

func text(x,y,s,c=WHITE,center=false):
	s=str(s).to_upper()
	if center:
		x-=int(s.length()*3)
	if not charset.has(c):
		var chars={}
		for k in GLYPHS:
			var glyph=Image.create(5,7,false,Image.FORMAT_RGBA8)
			for row in 7:
				var bits=GLYPHS[k].substr(row*2,2).hex_to_int()
				for col in 5:
					if bits & (16>>col):
						glyph.set_pixel(col,row,c)
			glyph.resize(10,14,Image.INTERPOLATE_NEAREST)
			chars[k]=glyph
		charset[c]=chars
	for k in s:
		if charset[c].has(k):
			frame.blit_rect_mask(charset[c][k],charset[c][k],Rect2i(0,0,10,14),Vector2i(x*2,y*2))
		x+=6

func trim(x,y,w,h,c):
	box(x+1,y,w-2,1,c)
	box(x+1,y+h-1,w-2,1,c)
	box(x,y+1,1,h-2,c)
	box(x+w-1,y+1,1,h-2,c)

func _draw():
	draw_texture(screen,Vector2.ZERO)

func currency_color():
	return ICE if city else GOLD

func energon(p):
	# Faceted cell with a cyan core. Also used on moving rewards.
	for j in 11:
		var w=[1,2,3,4,5,5,5,4,3,2,1][j]
		var y=p.y-5+j
		box(p.x-w,y,2*w+1,1,INK)
		box(p.x-w+1,y,w,1,Color("259ce7"))
		box(p.x+1,y,w-1,1,Color("4145c4"))
	bar(p,3,6,ICE)
	bar(p-Vector2(0,1),1,5,WHITE)
	dot(p-Vector2(2,2),WHITE,1)
