extends RefCounted
# Who sounds like what: the grunts of a fighter (sfx/voice/<set>_e, _h and _d:
# effort, hurt, down), how deep, and whose words they speak (<name>_t0 to t2,
# _k, _w). See tools/sound for how all of it was made.
const R=preload("roster.gd")
const W=preload("wardrobe.gd")
const CRY:={0:["a",0.92],1:["d",0.95],2:["b",1.0],3:["c",0.78],4:["a",0.86],5:["b",1.06],6:["d",0.82],7:["a",0.9],8:["b",1.08],9:["c",0.82],10:["a",0.96],
	11:["b",0.94],12:["d",0.92],13:["c",0.72],14:["d",0.86],15:["r",1.0],16:["a",0.88],17:["f",1.0],100:["f",0.95],101:["b",0.96],102:["c",0.76],103:["f",0.88]}
const TAKES:={"e":5,"h":4,"d":2}

# {cry, pitch, words}
static func of(index:int) -> Dictionary:
	if CRY.has(index): return {cry=CRY[index][0],pitch=CRY[index][1],words=str(index)}
	var look:Array=R.card(index).look
	if look[W.FRAME]>0: return {cry="f",pitch=0.94,words="n"}
	# Made fighters: heavier people are deeper, and not all of them alike.
	return {cry=["a","b","d","c"][look[W.HAIR]%4],pitch=[0.98,0.92,0.86,0.8][clampi(look[W.BUILD],0,3)],words="m"}
