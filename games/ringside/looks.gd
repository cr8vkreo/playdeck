extends RefCounted
# What everybody wears, as one plain list of choices per fighter. flesh.gd turns
# it into meshes. Three sources end here: the original sixteen (HOUSE), the
# wardrobe looks of made fighters, and the machine.
const W=preload("wardrobe.gd")
const BUILDS:=["lean","athletic","powerful","heavy"]
const JAWS:=["slim","natural","square","round"]
const HAIR:=["","","","","short_afro","big_afro","big_curls","curly_top","high_top","cornrows","short_locs","long_locs","box_braids","top_knot","mohawk","ponytail","slicked","spikes","two_puffs","bob","long_straight","long_waves","sleek_tail"]
const SCALP:=["shadow","buzz","fade","waves","solid","solid","solid","fade","fade","rows","solid","solid","solid","solid","","solid","solid","fade","solid","solid","solid","solid","solid"]
const BEARD:=["","stubble","moustache","goatee","chin","strap","full","full"]
const MARK:=["","brow_scar","cheek_scar","eye_black","war_paint","strip","star"]
const MARK_COLOR:=["000000","6b2f2b","6b2f2b","0d0c10","f4f1ea","f4f1ea","f4f1ea"]
const HAT:=["","headband","bandana","beanie","cap","durag","crown","crown","halo","horns"]
const TOP:=["","tank","tee","sports","vest","compression"]
const DESIGN:=["plain","stripe","two_tone","flames","stars","checked","split","bolt"]
const BLACK:="16161b"
const WHITE:="f4f1ea"
const GOLD:="e8b23c"
const ROBOT:=15

# Everything there is to say, with plain answers.
const BASE:={frame="m_athletic",face="man_natural",skin="b97a50",eyes="2a1710",brows=1,hair="",scalp="shadow",hair_color="18141b",beard="",long_beard=false,beard_color="",
	freckles=0,mark="",mark_color="f4f1ea",tattoo=0,hat="",hat_color=WHITE,glasses="",stud=false,hoop=false,chain=false,top="",top_color=WHITE,top_trim=BLACK,
	trunks=BLACK,trim=WHITE,accent=WHITE,design="plain",band=WHITE,plate=BLACK,plate_edge=GOLD,plate_text=WHITE,belt=false,belt_ink="f0b53a",gems=false,ice_hat=false,shine="",boot_shine="",
	glove="cf2422",glove_trim=WHITE,glove_accent=BLACK,glove_kind="plain",metallic=false,wrap=WHITE,boot="cf2422",boot_panel=BLACK,boot_sole=WHITE,r_edge=GOLD,r_letter="cf2422",
	tassel=false,sock=WHITE,knees="",legs="",crew="",lips="",robot=false}
# The original sixteen, in roster order.
const HOUSE:=[
	{face="brass",skin="ad5f3d",hair="top_knot",scalp="solid",hair_color="18141b",beard="chin",stud=true,tattoo=1,trunks="141b2b",trim="1687d4",accent=WHITE,design="stripe",glove="1687d4",glove_trim=WHITE,glove_kind="striped",boot="1687d4",r_letter="1687d4"},
	{frame="m_powerful",face="fuse",skin="dd9467",eyes="3f78a8",brows=2,hair="mohawk",scalp="shadow",hair_color="b23018",beard="full",long_beard=true,beard_color="5a2a14",trunks="7d1420",trim=WHITE,accent="cf2422",design="stripe",band=WHITE,plate="4a0c14",glove="cf2422",glove_trim="f4c53a",glove_kind="two_tone",boot="cf2422",r_letter="f4c53a",r_edge=WHITE},
	{frame="m_lean",face="kite",skin="ba704d",eyes="4d6b3a",hair="short_afro",scalp="solid",hair_color="231819",trunks="19bca0",trim=WHITE,accent="0a4a44",design="two_tone",glove="19bca0",glove_trim=WHITE,glove_kind="striped",boot="19bca0",boot_panel="0a4a44",r_letter="19bca0",r_edge=WHITE},
	{frame="m_heavy",face="ox",skin="6a3a28",brows=2,scalp="",hair_color="140f12",beard="full",trunks=BLACK,trim=WHITE,accent="f38b2c",design="stripe",band=WHITE,plate=BLACK,glove="1b1b21",glove_trim="f38b2c",glove_kind="plain",wrap="f38b2c",boot="24242b",boot_panel=BLACK,r_letter="f38b2c",r_edge=WHITE},
	{frame="m_lean",face="vesper",skin="d49d79",eyes="7b8794",hair="sides",scalp="",hair_color="8d8a92",beard="goatee",beard_color="8d8a92",mark="cheek_scar",mark_color="8a4a3f",trunks="2c1b48",trim="a574e8",accent="a574e8",design="split",band="a574e8",plate="2c1b48",glove="a574e8",glove_trim="2c1b48",glove_kind="two_tone",boot="a574e8",boot_panel="2c1b48",r_letter="a574e8",r_edge=WHITE},
	{face="switch",skin="d08957",hair="top_knot",scalp="solid",hair_color="100f1a",mark="strip",trunks="e8edf2",trim="2ea8ff",accent="1b2436",design="stripe",band="1b2436",plate="1b2436",glove="eef2f6",glove_trim="2ea8ff",glove_kind="two_tone",wrap="1b2436",boot="e8edf2",boot_panel="1b2436",boot_sole="2ea8ff",r_letter="2ea8ff",r_edge=WHITE},
	{frame="m_powerful",face="crown",skin="884934",brows=2,hair="cornrows",scalp="rows",hair_color="1a1214",beard="full",chain=true,trunks=BLACK,trim="efb83e",accent="efb83e",design="stars",band="efb83e",plate=BLACK,belt=true,glove="efb83e",glove_trim=BLACK,glove_kind="striped",metallic=true,wrap=BLACK,boot="efb83e",r_letter="efb83e",r_edge=WHITE},
	{face="banks",skin="754334",hair="top_knot",scalp="solid",hair_color="d6c2a2",hat="headband",hat_color="6de3b7",stud=true,beard="moustache",beard_color="8a7454",trunks="0f3b32",trim="6de3b7",accent="6de3b7",design="checked",band="6de3b7",plate="0f3b32",glove="6de3b7",glove_trim="0f3b32",glove_kind="two_tone",boot="6de3b7",boot_panel="0f3b32",r_letter="6de3b7",r_edge=WHITE},
	{frame="m_lean",face="zip",skin="ba7552",hair="curly_top",scalp="fade",hair_color="251620",mark="eye_black",mark_color="0d0c10",trunks=BLACK,trim="ffd84a",accent="f3762b",design="flames",band="ffb82d",glove="ffb82d",glove_trim="d3262b",glove_kind="two_tone",boot="ffb82d",r_letter="d3262b",r_edge="ffd84a"},
	{frame="m_powerful",face="slate",skin="bc896a",eyes="7b8794",brows=2,scalp="shadow",hair_color="2c2222",beard="full",long_beard=true,mark="brow_scar",mark_color="7d3f35",trunks="33475c",trim="b9cadb",accent="7c99b7",design="two_tone",band="b9cadb",plate="1d2a38",glove="7c99b7",glove_trim="1d2a38",glove_kind="two_tone",boot="7c99b7",boot_panel="1d2a38",r_letter="7c99b7",r_edge=WHITE},
	{frame="m_lean",face="ghost",skin="d9a680",eyes="7b8794",brows=0,hair="slicked",scalp="solid",hair_color="1d1b20",hat="headband",hat_color="eee5cd",stud=true,trunks="eee5cd",trim=BLACK,accent=BLACK,design="stripe",band=BLACK,plate="eee5cd",plate_edge=BLACK,plate_text=BLACK,glove="eee5cd",glove_trim=BLACK,glove_kind="striped",boot="eee5cd",r_letter=BLACK,r_edge=WHITE},
	{face="relay",skin="87442e",hair="spikes",scalp="fade",hair_color="b23d1c",mark="war_paint",mark_color="ec5893",trunks="5a1636",trim="ec5893",accent="ec5893",design="stars",band="ec5893",plate="5a1636",glove="ec5893",glove_trim=WHITE,glove_kind="striped",boot="ec5893",boot_panel="5a1636",r_letter="ec5893",r_edge=WHITE},
	{face="jinx",skin="b88258",eyes="4d6b3a",hair="sides",scalp="shadow",hair_color="201926",beard="goatee",hat="headband",hat_color="afcc40",stud=true,trunks="4a2a8f",trim="afcc40",accent="afcc40",design="split",band="afcc40",plate="2a174f",glove="afcc40",glove_trim="4a2a8f",glove_kind="two_tone",boot="afcc40",boot_panel="4a2a8f",r_letter="4a2a8f",r_edge=WHITE},
	{frame="m_heavy",face="anvil",skin="67372a",brows=2,hair="mohawk",scalp="rows",hair_color="2b2529",beard="full",long_beard=true,trunks="2a0f10",trim="f35138",accent="f35138",design="plain",band="f35138",plate=BLACK,glove="f35138",glove_trim=BLACK,glove_kind="plain",wrap=BLACK,boot="f35138",r_letter="f35138",r_edge=WHITE,knees="pad"},
	{face="ace",skin="c9834f",brows=2,hair="curly_top",scalp="waves",hair_color="2a190e",beard="stubble",hat="headband",hat_color=WHITE,trunks="1f5fe0",trim=WHITE,accent="55c9f3",design="stripe",band=WHITE,plate="123a94",glove="2f78f0",glove_trim=WHITE,glove_kind="plain",boot="1f5fe0",boot_panel="123a94",r_letter="55c9f3",r_edge=WHITE},
	{frame="m_powerful",robot=true,trunks="1d4a1a",trim="6fdc4e",accent=WHITE,design="stripe",band="6fdc4e",plate="1f2630",glove="6fdc4e",glove_trim="1f2630",glove_kind="two_tone",wrap="1f2630"}]
# The four who carry the round card. crew says what goes over the hips.
const CREW:=[
	{face="crew_a",skin="7f4b2f",eyes="2a1710",hair="long_waves",scalp="solid",hair_color="17110f",hoop=true,top_color="e2b437",trunks="e2b437",crew="bikini",lips="8e2436",boot="f4f1ea",boot_panel="d9b13c",boot_sole=WHITE,sock=WHITE},
	{face="crew_b",skin="c68a5c",eyes="4a2c18",hair="long_waves",scalp="solid",hair_color="4a2716",hoop=true,top_color="d3262b",trunks="d3262b",crew="bikini",lips="b3202f",boot="d3262b",boot_panel=WHITE,sock=WHITE},
	{face="crew_c",skin="e6b48c",eyes="2a1710",hair="long_straight",scalp="solid",hair_color="100e13",stud=true,top_color="1593bd",trunks="1593bd",crew="bikini",lips="c23a56",boot="e9edf2",boot_panel="1593bd",sock=WHITE},
	{face="crew_d",skin="f0c3a0",eyes="3f78a8",hair="sleek_tail",scalp="solid",hair_color="d8ab5c",hoop=true,top_color="f4f1ea",trunks="ec5893",crew="bikini",lips="d2456a",boot="15161c",boot_panel="ec5893",sock=WHITE}]
# The second corner in a mirror match wears another outfit altogether.
#                   frame build skin freck mark tat jaw eye brow hair hc beard hat hc gls jwl top tc trk tc trim belt glv gc wrap boot bc sock knee guard plan pose home height reach
const DARIUS_ALT:=[0,1,3,2,0,0,0,0,1,6,0,4,0,4,0,1,0,4,7,9,4,0,4,4,9,0,9,0,0,2,3,2,7,3,2]
const SHARKIESHA_ALT:=[1,1,8,0,0,0,1,1,0,12,0,0,1,14,0,2,3,14,1,16,9,0,0,14,9,1,14,1,0,0,5,2,6,3,2]

static func at(look:Array,row:int) -> String:
	return W.COLORS[look[row]]

static func dark(c:String) -> bool:
	return Color(c).get_luminance()<0.12

# look is the numbered look of model.gd (-1 Brass, 0 and up the others).
static func spec(look:int,data,alt:bool) -> Dictionary:
	var s:=BASE.duplicate()
	if data is int:
		s.merge(CREW[data],true)
		s.frame="w_crew"
		return s
	if data!=null:
		var d:Array=data
		if alt and d==W.DARIUS: d=DARIUS_ALT
		elif alt and d==W.SHARKIESHA: d=SHARKIESHA_ALT
		s.merge(from_wardrobe(d),true)
		if data==W.DARIUS or data==W.SHARKIESHA:
			s.face="sharkiesha"
			if data==W.DARIUS: s.merge({face="darius",skin="d8a27c",beard="mine",lips="b5796a",eyes="22120c"},true)
			return s
	else: s.merge(HOUSE[look+1],true)
	return recolor(s) if alt else s

# The same outfit in another colour, so that nobody is mistaken for the other.
static func recolor(s:Dictionary) -> Dictionary:
	var main:=Color(s.glove)
	if main.s<0.3: main=Color(s.accent)
	var to:=Color("cf2422") if absf(main.h-0.6)<0.12 else Color("2467e0")
	for key in ["hat_color","top_color","top_trim","trunks","trim","accent","band","plate","glove","glove_trim","wrap","boot","boot_panel","boot_sole","r_edge","r_letter"]:
		var c:=Color(s[key])
		if c.s>0.25: s[key]=Color.from_hsv(fposmod(c.h+to.h-main.h,1.0),clampf(c.s*1.05,0,1),c.v).to_html(false)
	if Color(s.glove).s<0.3: s.glove=to.to_html(false)
	return s

static func from_wardrobe(d:Array) -> Dictionary:
	var woman:bool=d[W.FRAME]==1
	var trunks:=at(d,W.TRUNKS_COLOR)
	var trim:=at(d,W.TRIM)
	var glove:=at(d,W.GLOVES_COLOR)
	var boot:=at(d,W.BOOTS_COLOR)
	var design:String=DESIGN[d[W.TRUNKS]]
	var style:int=d[W.HAIR]
	var hat:String=HAT[d[W.HAT]]
	var top:int=d[W.TOP]
	if woman and top==0: top=3
	var out:={frame=("w_" if woman else "m_")+BUILDS[d[W.BUILD]],face=("woman_" if woman else "man_")+JAWS[d[W.JAW]],skin=W.SKINS[d[W.SKIN]],eyes=W.EYES[d[W.EYE]],brows=d[W.BROW],
		hair=HAIR[style],scalp=SCALP[style] if not (style==0 and woman) else "",hair_color=W.HAIRS[d[W.HAIR_COLOR]],beard=BEARD[d[W.BEARD]],long_beard=d[W.BEARD]==7,
		freckles=d[W.FRECKLES],mark=MARK[d[W.MARK]],mark_color=MARK_COLOR[d[W.MARK]],tattoo=d[W.TATTOO],hat=hat,hat_color=at(d,W.HAT_COLOR),glasses=["","shades","glasses"][d[W.GLASSES]],
		stud=d[W.JEWELRY] in [1,4,6,7],hoop=d[W.JEWELRY] in [2,5],chain=d[W.JEWELRY] in [3,4,5,7],gems=d[W.JEWELRY]>=6,ice_hat=d[W.HAT]==7,top=TOP[top],top_color=at(d,W.TOP_COLOR),
		trunks=trunks,trim=trim,accent=trim,design=design,belt=d[W.BELT]>=2,belt_ink="dfe8f2" if d[W.BELT]==3 else "f0b53a",glove=glove,glove_kind=["plain","two_tone","striped","plain","smiley","plain","two_tone","plain"][d[W.GLOVES]],metallic=d[W.GLOVES]==3,shine=["","","","","","gold","neon","diamond"][d[W.GLOVES]],boot_shine=["","","","gold","neon"][d[W.BOOTS]],
		wrap=at(d,W.WRAPS),boot=boot,tassel=d[W.BOOTS]==2,knees=["","pad","sleeve"][d[W.KNEES]],legs="1b1d26" if d.size()>W.OPTIONS.size() else ""}
	out.top_trim=WHITE if dark(out.top_color) else Color(out.top_color).darkened(0.55).to_html(false)
	out.band=trim if d[W.BELT]==1 else (WHITE if trunks!=W.COLORS[0] else BLACK)
	out.plate=trunks if dark(trunks) else Color(trunks).darkened(0.62).to_html(false)
	if design=="bolt": out.accent=glove
	out.glove_trim=(WHITE if glove!=W.COLORS[0] else BLACK) if trim==glove else trim
	if d[W.GLOVES]==4: out.glove_trim=W.COLORS[9] if glove!=W.COLORS[9] else WHITE
	out.boot_panel="33363f" if dark(boot) else BLACK
	out.r_edge=W.COLORS[9] if boot!=W.COLORS[9] else WHITE
	out.r_letter=boot if not dark(boot) else glove
	out.sock=[WHITE,"",trim][d[W.SOCKS]]
	if d[W.BOOTS]==1: out.sock=boot
	match out.shine:
		"gold": out.merge({glove="ffcf4a",glove_trim=BLACK},true)
		"neon": out.glove_trim=BLACK
		"diamond": out.merge({glove="dcf3ff",glove_trim="8fd2ff"},true)
	match out.boot_shine:
		"gold": out.merge({boot="ffcf4a",boot_panel=BLACK,r_letter="f0b53a",r_edge=WHITE},true)
		"neon": out.merge({boot_panel=BLACK,boot_sole=BLACK,r_letter=boot,r_edge=boot},true)
	# Hats sit on short hair; the big styles go under.
	if hat in ["beanie","cap","durag"]:
		out.scalp="solid" if out.hair!="" else out.scalp
		if out.hair not in ["long_locs","box_braids","ponytail","bob","long_straight","long_waves"]: out.hair=""
	elif hat=="crown" and out.hair in ["short_afro","big_afro","big_curls","curly_top","high_top","mohawk","top_knot","spikes","two_puffs"]:
		out.hair=""
		out.scalp="solid"
	return out
