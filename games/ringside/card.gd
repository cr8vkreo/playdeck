extends Control
# Fight card loading screen: shown when a fight is set up, holds the fight
# while it fills its bar, then fades. Any button skips it after a moment.
const HOLD := 2.15
const FADE := 0.7
const E=preload("edition.gd")
const TIPS := [
	"Hold R1 and push up for a high guard. Flick it just as an uppercut comes to catch it." if E.FIRST else "Release R1 between punches. Tap again just before impact to save your arms.",
	"Push R1 toward a hook's side as it lands to parry it, then counter while they are open." if E.FIRST else "Keep R1 held and flick the right stick to punch out of your guard.",
	"Power punches drain your stamina. Mix in jabs to keep the pressure without gassing out.",
	"Body shots slow a fighter down. Work the body early, go upstairs late.",
	"A rocked fighter can't defend well. Press when you see them wobble.",
	"Bare knuckle: one clean shot can end it. Patience wins.",
	"Click the left stick to show frame rate. Click the right stick to change graphics, including RETRO for a PS1 look.",
	"Turn music on or off from the menu.",
]
var shown := false
var t := 0.0
var left := ""
var right := ""
var heading := ""
var tip := ""
var tip_index := randi()%TIPS.size()
var bold := FontVariation.new()
var poster := FontVariation.new()
var colors := [Color("2a62d8"),Color("cf2422")]

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=0.62
	poster.base_font=ThemeDB.fallback_font
	poster.variation_embolden=1.25
	poster.variation_transform=Transform2D(Vector2(0.88,0),Vector2(0.13,1),Vector2.ZERO)
	hide()

func open(a:String,b:String,title:String,a_color:Color,b_color:Color):
	if DisplayServer.get_name()=="headless": return   # nothing to show
	left=a
	right=b
	heading=title
	colors=[a_color,b_color]
	tip_index=(tip_index+1)%TIPS.size()
	tip=TIPS[tip_index]
	t=0.0
	shown=true
	modulate.a=1.0
	show()
	queue_redraw()

# True while the card should hold the fight back.
func holding() -> bool:
	return shown and t<HOLD

func skip():
	if shown and t>0.4: t=maxf(t,HOLD)

func _process(delta:float):
	if not shown: return
	t+=delta
	if t>HOLD: modulate.a=clampf(1.0-(t-HOLD)/FADE,0,1)
	if t>HOLD+FADE:
		shown=false
		hide()
	queue_redraw()

func _draw():
	var w:=1280.0
	var h:=800.0
	draw_rect(Rect2(0,0,w,h),Color("070b14"))
	# Corner colour washes sweeping in from each side.
	var sweep:=ease(clampf(t/0.5,0,1),0.3)
	for i in 2:
		var c:Color=colors[i]
		var edge:=Color(c.r,c.g,c.b,0.34*sweep)
		var clear:=Color(c.r,c.g,c.b,0.0)
		var x0:=0.0 if i==0 else w
		draw_polygon(PackedVector2Array([Vector2(x0,0),Vector2(w*0.5,0),Vector2(w*0.5,h),Vector2(x0,h)]),PackedColorArray([edge,clear,clear,edge]))
	draw_line(Vector2(w*0.5+28,190),Vector2(w*0.5-28,520),Color(1,1,1,0.12),3)
	draw_string(bold,Vector2(0,150),heading,HORIZONTAL_ALIGNMENT_CENTER,w,22,Color("ffca64"))
	var slide:=(1.0-sweep)*120.0
	draw_string(poster,Vector2(40-slide,400),left,HORIZONTAL_ALIGNMENT_CENTER,w*0.5-80,78,Color.WHITE)
	draw_string(poster,Vector2(w*0.5+40+slide,400),right,HORIZONTAL_ALIGNMENT_CENTER,w*0.5-80,78,Color.WHITE)
	draw_string(bold,Vector2(40,440),"BLUE CORNER",HORIZONTAL_ALIGNMENT_CENTER,w*0.5-80,15,colors[0].lightened(0.35))
	draw_string(bold,Vector2(w*0.5+40,440),"RED CORNER",HORIZONTAL_ALIGNMENT_CENTER,w*0.5-80,15,colors[1].lightened(0.35))
	draw_string(poster,Vector2(0,392),"VS",HORIZONTAL_ALIGNMENT_CENTER,w,44,Color("ffca64"))
	# Tip and loading bar.
	draw_string(ThemeDB.fallback_font,Vector2(160,600),"TIP",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("ffca64"))
	draw_multiline_string(ThemeDB.fallback_font,Vector2(210,600),tip,HORIZONTAL_ALIGNMENT_LEFT,900,18,2,Color("dfe7f2"))
	var fill:=clampf(t/HOLD,0,1)
	draw_rect(Rect2(160,680,960,4),Color("1c2536"))
	draw_rect(Rect2(160,680,960*ease(fill,0.6),4),Color("ffca64"))
	draw_string(ThemeDB.fallback_font,Vector2(160,712),"GETTING READY" if fill<1.0 else "FIGHT",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("8c9ab0"))
	if t>0.4: draw_string(ThemeDB.fallback_font,Vector2(160,712),"PRESS ANY BUTTON TO SKIP",HORIZONTAL_ALIGNMENT_RIGHT,960,13,Color("8c9ab0"))
