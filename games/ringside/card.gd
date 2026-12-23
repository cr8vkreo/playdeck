extends Control
# Fight card loading screen: shown when a fight is set up, holds the fight
# while it fills its bar, then fades. Any button skips it after a moment.
const HOLD := 2.15
const FADE := 0.7
const E=preload("edition.gd")
const U=preload("ui.gd")
const P=preload("portraits.gd")
const R=preload("roster.gd")
const V=preload("venue.gd")
const TIPS := [
	"Hold R1 and push up for a high guard. Flick it just as an uppercut comes to catch it." if E.FIRST else "Release R1 between punches. Tap again just before impact to save your arms.",
	"Push R1 toward a hook's side as it lands to parry it, then counter while they are open." if E.FIRST else "Hooks and uppercuts are drawn: half a circle on the right stick, on the side of the hand.",
	"Power punches drain your stamina. Mix in jabs to keep the pressure without gassing out.",
	"Body shots slow a fighter down. Work the body early, go upstairs late.",
	"A rocked fighter can't defend well. Press when you see them wobble.",
	"Hold a hook or an uppercut half way and the punch loads up. Let go and it was only a feint.",
	"The D-pad taunts. If they swing at it and miss, they are wide open.",
	"Keep hitting the same spot and it gets sore. Watch the small figure beside the health bar.",
	"Three or four good punches, then reset. Hands that never rest arrive late.",
	"Bare knuckle: one clean shot can end it. Patience wins.",
	"Knocked down? Push the sticks against the lean and stay in the circle to beat the count.",
	"Stunned? Cover up first. The slow motion is there so you can get ready.",
]
var shown := false
var t := 0.0
var left := ""
var right := ""
var heading := ""
var tip := ""
var tip_index := randi()%TIPS.size()
var scene
var colors := [Color("2a62d8"),Color("cf2422")]

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	scene=get_parent().get_parent()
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
	var k:=ease(clampf(t/0.45,0,1),0.25)
	draw_rect(Rect2(0,0,1280,800),U.NIGHT)
	# Two halves meet on a slant.
	for i in 2:
		var c:Color=colors[i]
		var off:=(1.0-k)*(-700.0 if i==0 else 700.0)
		var deep:=Color(c.darkened(0.72))
		var lit:=Color(c.darkened(0.3))
		var pts:=PackedVector2Array([Vector2(0,96),Vector2(716,96),Vector2(556,596),Vector2(0,596)]) if i==0 else PackedVector2Array([Vector2(724,96),Vector2(1280,96),Vector2(1280,596),Vector2(564,596)])
		for n in 4: pts[n].x+=off
		draw_polygon(pts,PackedColorArray([deep,lit,lit.darkened(0.3),deep] if i==0 else [lit,deep,deep,lit.darkened(0.3)]))
		var shot:=P.of(scene.who[i])
		if shot:
			var r:=Rect2((150.0 if i==0 else 760.0)+off,133,372,403)
			if i==1: draw_set_transform(Vector2(r.position.x*2+r.size.x,0),0,Vector2(-1,1))
			draw_texture_rect(shot,r,false)
			if i==1: draw_set_transform(Vector2.ZERO)
	U.veil(self,Rect2(0,430,1280,167),Color(U.NIGHT,0),U.NIGHT)
	for i in 2:
		var c:Color=colors[i]
		var off:=(1.0-k)*(-700.0 if i==0 else 700.0)
		var data:=R.card(scene.who[i])
		var x:=56.0 if i==0 else 724.0
		var edge:=HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_RIGHT
		U.title(self,x+off*0.3,540,left if i==0 else right,96,Color(1,1,1,k),500,edge)
		U.text(self,x+off*0.3,572,data.full+"   /   "+data.style,20,Color(c.lightened(0.45),k),U.bold(),edge,500)
	var pop:=1.0+0.6*(1.0-ease(clampf((t-0.25)/0.25,0,1),0.4))
	if t>0.25: U.title(self,0,390,"VS",int(110*pop),U.GOLD,1280,HORIZONTAL_ALIGNMENT_CENTER)
	U.text(self,0,62,heading.replace("     /     ","   /   ")+"   /   "+(V.NAMES[maxi(0,scene.venue.id)]),23,U.GOLD,U.wide(),HORIZONTAL_ALIGNMENT_CENTER,1280)
	U.text(self,56,650,"TIP",18,U.GOLD,U.wide())
	U.paragraph(self,116,650,1100,tip,22,Color.WHITE,2)
	var fill:=clampf(t/HOLD,0,1)
	draw_rect(Rect2(56,722,1168,4),Color(1,1,1,0.14))
	draw_rect(Rect2(56,722,1168*ease(fill,0.6),4),U.GOLD)
	if t>0.4: U.text(self,56,756,"Press any button to skip",17,U.PALE,null,HORIZONTAL_ALIGNMENT_RIGHT,1168)
