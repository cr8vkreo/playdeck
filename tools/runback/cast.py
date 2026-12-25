# Who is in Run It Back. All made up; none of them is a likeness of anybody.
ARM = {"armslegs/*-upperarm-shoulder-muscle-incr": .3, "armslegs/*-upperarm-muscle-incr": .3, "armslegs/*-lowerarm-muscle-incr": .35}
CAST = {
 "cass": dict(sex="female", eth={"african": .85, "caucasian": .15}, muscle=.62, weight=.44, height=.55, tall=1.72, skin="woman", tone=1.0, wear="female_casualsuit01", puffer={"row": .064, "gap": .05}, shoes="02", tuck=.115, pics={"shoes02": "shoe_cass"}, hair=None, afro=.075, dye=.045, eyes="brown", mods={"head/head-oval": .3}),
 "guard": dict(eth={"caucasian": .8, "african": .2}, muscle=.95, weight=.80, height=.7, tall=1.93, skin="middle", tone=.90, wear="male_elegantsuit01", shoes="03", hair=None, scalp=.3, beard=.5, eyes="brown", mods={**ARM, "head/head-square": .8, "neck/neck-scale-horiz-incr": .5}),
}
PICTURES = [
 ("skin", "skin_woman", "skin_young_african_female", 1024), ("skin", "skin_middle", "skin_middleage_caucasian_male", 1024),
 ("cloth", "female_casualsuit01", "outfit_female_casualsuit01", 1024, [([0, 0, 1, .42], "17181d"), ([.72, .42, 1, .9], "17181d"), ([0, .42, .72, 1], "20304f", .35)]), ("cloth", "male_elegantsuit01", "outfit_male_elegantsuit01", 1024),
 ("shoes", "shoes03", "outfit_shoes03", 512), ("hair", "brows", "eyebrows_eyebrow001", 256), ("eyes", "eyes_brown", "eyes_brown", 256),
]
SHOES = [("shoe_cass", "games/hoops/people/shoes.jpg", "efe9dc", "ef6a1f", "f4efe4")]
