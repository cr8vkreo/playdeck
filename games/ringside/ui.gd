extends RefCounted
const Signs := preload("signs.gd")
# The look every screen shares: one type family, one palette, and the pieces
# menus are made of. Drawn, not textured, so it stays sharp at any size and
# costs almost nothing.
const E=preload("edition.gd")
const GOLD := Color("5ff0e2")   # the edition's accent
const HOT := Color("2fb6ff")
const NIGHT := Color("050a14")
const PANEL := Color("0d1726")
const LINE := Color("24374f")
const PALE := Color("a9bcd3")
const DIM := Color("6d819c")
const BLUE := Color("4fb0ff")
const RED := Color("ff5a52")
static var made:={}

static func face(file:String) -> Font:
	if not made.has(file):
		var f:=FontFile.new()
		f.data=FileAccess.get_file_as_bytes("res://fonts/barlow-"+file+".woff2")
		f.fallbacks=[ThemeDB.fallback_font]
		f.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
		made[file]=f
	return made[file]

static func display() -> Font: return face("900-italic")   # names and titles
static func bold() -> Font: return face("700-normal")
static func medium() -> Font: return face("600-normal")
static func body() -> Font: return face("500-normal")

# Letter-spaced small capitals for headings.
static func wide() -> Font:
	if not made.has("wide"):
		var v:=FontVariation.new()
		v.base_font=bold()
		v.spacing_glyph=3
		made["wide"]=v
	return made["wide"]

static func text(on:CanvasItem,x:float,y:float,s:String,px:int,c:=Color.WHITE,font:Font=null,align:=HORIZONTAL_ALIGNMENT_LEFT,w:=-1.0):
	on.draw_string(font if font else medium(),Vector2(x,y),s,align,w,px,c)

static func width(s:String,px:int,font:Font=null) -> float:
	return (font if font else medium()).get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

# The biggest size at which it still fits.
static func fit(s:String,w:float,px:int,font:Font) -> int:
	var wide_now:=width(s,px,font)
	return px if wide_now<=w else maxi(10,floori(px*w/wide_now))

static func title(on:CanvasItem,x:float,y:float,s:String,px:int,c:=Color.WHITE,w:=-1.0,align:=HORIZONTAL_ALIGNMENT_LEFT):
	if w>0: px=fit(s,w,px,display())
	on.draw_string(display(),Vector2(x+px*0.035,y+px*0.045),s,align,w,px,Color(0,0,0,0.45*c.a))
	on.draw_string(display(),Vector2(x,y),s,align,w,px,c)

static func paragraph(on:CanvasItem,x:float,y:float,w:float,s:String,px:=21,c:=Color.WHITE,lines:=-1):
	on.draw_multiline_string(medium(),Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,w,px,lines,c)

# A bar with its ends cut on the slant everything here leans at.
static func slab(on:CanvasItem,r:Rect2,c:Color,lean:=0.26):
	var d:=r.size.y*lean
	on.draw_colored_polygon(PackedVector2Array([r.position+Vector2(d,0),Vector2(r.end.x+d,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),c)

static func slab_fade(on:CanvasItem,r:Rect2,from:Color,to:Color,lean:=0.26):
	var d:=r.size.y*lean
	on.draw_polygon(PackedVector2Array([r.position+Vector2(d,0),Vector2(r.end.x+d,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),PackedColorArray([from,to,to,from]))

static func slab_line(on:CanvasItem,r:Rect2,c:Color,w:=2.0,lean:=0.26):
	var d:=r.size.y*lean
	on.draw_polyline(PackedVector2Array([r.position+Vector2(d,0),Vector2(r.end.x+d,r.position.y),r.end,Vector2(r.position.x,r.end.y),r.position+Vector2(d,0)]),c,w,true)

# Darkness that lets the picture through on one side.
static func scrim(on:CanvasItem,r:Rect2,left:Color,right:Color):
	on.draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),PackedColorArray([left,right,right,left]))

static func veil(on:CanvasItem,r:Rect2,top:Color,bottom:Color):
	on.draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),PackedColorArray([top,top,bottom,bottom]))

# Five slanted cells.
static func pips(on:CanvasItem,x:float,y:float,value:float,c:Color,cell:=30.0,h:=9.0):
	for k in 5:
		slab(on,Rect2(x+k*(cell+4),y,cell,h),Color(1,1,1,0.13),0.4)
		var fill:=clampf(value-k,0,1)
		if fill>0: slab(on,Rect2(x+k*(cell+4),y,cell*fill,h),c,0.4)

static func chevron(on:CanvasItem,c:Vector2,dir:float,color:Color,r:=6.0):
	on.draw_polyline(PackedVector2Array([c+Vector2(-dir*r*0.5,-r),c+Vector2(dir*r*0.5,0),c+Vector2(-dir*r*0.5,r)]),color,3.0,true)

# Which way prompts are written: with a controller or with a keyboard.
static func on_pad() -> bool:
	return not Input.get_connected_joypads().is_empty()

# One button prompt. Returns where the next one starts.
static func prompt(on:CanvasItem,x:float,y:float,button:String,words:String,c:=PALE) -> float:
	var ink:=Color(1,1,1,0.95)
	var m:=Vector2(x+12,y-6)
	if on_pad():
		match button:
			"ok","back","alt","top":
				on.draw_circle(m,13,Color(1,1,1,0.14))
				on.draw_arc(m,13,0,TAU,28,Color(1,1,1,0.55),1.5,true)
				Signs.look()
				if Signs.maker!="sony": text(on,m.x-13,m.y+6,Signs.b({"ok":"A","back":"B","alt":"X","top":"Y"}[button]),16,ink,bold(),HORIZONTAL_ALIGNMENT_CENTER,26)
				elif button=="ok":
					on.draw_line(m-Vector2(5,5),m+Vector2(5,5),ink,2.4,true)
					on.draw_line(m+Vector2(-5,5),m+Vector2(5,-5),ink,2.4,true)
				elif button=="back": on.draw_arc(m,5.6,0,TAU,22,ink,2.4,true)
				elif button=="alt": on.draw_rect(Rect2(m-Vector2(5,5),Vector2(10,10)),ink,false,2.4)
				else: on.draw_polyline(PackedVector2Array([m+Vector2(0,-6.5),m+Vector2(6,4.5),m+Vector2(-6,4.5),m+Vector2(0,-6.5)]),ink,2.4,true)
				x+=32
			_: x=key_cap(on,x,y,{"move":"D-PAD","tabs":Signs.word("L1  R1"),"turn":"R STICK","pause":Signs.word("Options").to_upper(),"share":Signs.word("Share").to_upper()}.get(button,button.to_upper()))
	else:
		x=key_cap(on,x,y,{"ok":"ENTER","back":"ESC","alt":"X","top":"Y","move":"ARROWS","tabs":"Q  E","turn":"DRAG","pause":"ESC","share":"R"}.get(button,button.to_upper()))
	text(on,x,y,words,18,c,medium())
	return x+width(words,18,medium())+30

static func key_cap(on:CanvasItem,x:float,y:float,s:String) -> float:
	var w:=width(s,14,bold())+16
	on.draw_rect(Rect2(x,y-18,w,24),Color(1,1,1,0.13))
	on.draw_rect(Rect2(x,y-18,w,24),Color(1,1,1,0.42),false,1.2)
	text(on,x,y-1,s,14,Color.WHITE,bold(),HORIZONTAL_ALIGNMENT_CENTER,w)
	return x+w+9

# The strip along the bottom of every menu page.
static func footer(on:CanvasItem,prompts:Array,x:=56.0) -> float:
	veil(on,Rect2(0,716,1280,84),Color(NIGHT,0.0),Color(NIGHT,0.94))
	for p in prompts: x=prompt(on,x,775,p[0],p[1])
	return x
