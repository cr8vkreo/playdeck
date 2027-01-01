extends SkeletonModifier3D
# Feet that stand stay where they stand. While the clip has a foot on the ground it is held at its place in the world; when the body has gone too far
# from it, it takes a small step of its own. Also finds the height of the ground under each foot. TwoBoneIK3D bends the legs.
const DOWN := 0.045          # the toes are this near to the floor of the clip: he stands on that foot
const FAR := {stand = 0.13, move = 0.34, blow = 0.30, after = 0.10}          # metres from its place before it steps by itself
const STEP := 0.15; const LIFT := 0.07          # seconds and height of such a step; all lengths here are for a man of 1.80
const LET_GO := 0.10
const SETTLE := 0.12          # after a jump the legs come under him first, only then does a foot take its place
const AFTER := 0.30           # for so long after a roll or a slide the feet step to their new place sooner
const SINK := 0.25; const RAY := 0.5
var figure: Node3D; var size := 1.0; var loose := false; var moving := false; var ik := TwoBoneIK3D.new(); var legs: Array = []; var depth := 0.0; var dip_t := 9.0; var dip_much := 0.0; var hold := 1.0; var flew := false; var after_t := 9.0
var shape := PhysicsRayQueryParameters3D.new()

func build(f: Node3D) -> void:
	figure = f; size = f.who.tall / 1.8; shape.collision_mask = 1
	for side: String in ["Left", "Right"]:
		var l := {foot = f.ids[side + "Foot"], toes = f.ids[side + "Toes"], knee = f.ids[side + "LowerLeg"], hip = f.ids[side + "UpperLeg"], target = Marker3D.new(), pole = Marker3D.new(), on = false, place = Vector3.ZERO, off = Vector3.ZERO, time = 9.0, step = 0.0, stood = true, went = Vector3.ZERO, lift = 0.0, strained = false, long = 0.0, turned = Basis(), ground = 0.0, rest = f.bones.get_bone_global_rest(f.ids[side + "Toes"]).origin.y}
		l.long = f.bones.get_bone_global_rest(l.hip).origin.distance_to(f.bones.get_bone_global_rest(l.knee).origin) + f.bones.get_bone_global_rest(l.knee).origin.distance_to(f.bones.get_bone_global_rest(l.foot).origin)
		for m: Marker3D in [l.target, l.pole]: m.top_level = true; f.add_child(m)
		legs.append(l)
func after() -> void:          # the solver and the one that turns the feet back stand below this one
	var s := get_skeleton(); s.add_child(ik); ik.name = "FeetIK"; ik.setting_count = 2
	for i in 2: figure.limb(ik, i, ["Left", "Right"][i] + "UpperLeg", ["Left", "Right"][i] + "LowerLeg", ["Left", "Right"][i] + "Foot", legs[i].target, legs[i].pole)
	var b := Back.new(); b.feet = self; s.add_child(b)
func dip(much: float) -> void: dip_much = much; dip_t = 0.0

func _process_modification_with_delta(dt: float) -> void:
	var s := get_skeleton(); var w := s.global_transform; var floor_: float = figure.position.y; hold = move_toward(hold, 0.0, dt / 0.08) if loose else 1.0; ik.influence = hold
	if loose: flew = figure.who.in_air(); after_t = 0.0
	else: after_t += dt
	dip_t += dt; var sink := dip_much * sin(PI * pow(clampf(dip_t / 0.28, 0.0, 1.0), 0.6)) if dip_t < 0.28 else 0.0; var space := figure.get_world_3d().direct_space_state
	for l: Dictionary in legs:
		l.toe_now = w * s.get_bone_global_pose(l.toes).origin; var foot := s.get_bone_global_pose(l.foot); l.foot_now = w * foot.origin; l.turned = foot.basis; l.high = s.get_bone_global_pose(l.toes).origin.y - l.rest * 1.0
	var far: float = FAR.move * size if moving else FAR.blow * size if figure.who.state == "blow" else FAR.stand * size
	if after_t < AFTER and not moving: far = FAR.after * size
	for i in 2:
		var l: Dictionary = legs[i]; var other: Dictionary = legs[1 - i]; var down: bool = l.high < DOWN * size; l.time += dt
		if down and not l.stood and not loose: figure.who.events.stepped.emit(figure.who, l.toe_now, figure.who.pace)
		l.stood = down or l.stood and l.high < DOWN * size * 1.5
		if loose: l.on = false; l.off = Vector3.ZERO; l.time = -SETTLE if flew else 0.0; l.step = 0.0
		elif l.on:
			var gap: Vector3 = (l.toe_now - l.place) * Vector3(1, 0, 1)
			if not down: l.on = false; l.off = -gap; l.time = 0.0; l.step = 0.0
			elif gap.length() > far and (other.step <= 0.0 or gap.length() > far * 3.0 or l.strained and gap.length() > 0.08): l.on = false; l.off = -gap; l.time = 0.0; l.step = STEP
		var much := 0.0
		if not l.on:
			var span: float = l.step if l.step > 0.0 else LET_GO; much = 1.0 - smoothstep(0.0, 1.0, minf(1.0, l.time / span))
			if l.time >= span: l.step = 0.0
			if down and l.step <= 0.0 and l.time >= 0.0 and not loose: l.on = true; l.place = l.toe_now + l.off * much          # where it is seen, not where the clip has it
		var toe: Vector3 = l.place * Vector3(1, 0, 1) + Vector3(0, l.toe_now.y, 0) if l.on else l.place.lerp(l.toe_now, 1.0 - much) if l.step > 0.0 else l.toe_now + l.off * much
		if not loose: toe.y = maxf(toe.y, floor_ + l.rest)          # a blend of two clips can pass through the floor
		var speed: float = ((l.toe_now - l.went) * Vector3(1, 0, 1)).length() / maxf(dt, 0.001); l.went = l.toe_now          # a foot under way is lifted, it does not wipe over the floor
		l.lift = lerpf(l.lift, 0.0 if l.on or loose or moving or l.step > 0.0 else LIFT * size * minf(1.0, speed / 1.5), 1.0 - exp(-dt / 0.03)); toe.y += l.lift
		if l.step > 0.0: toe.y = maxf(l.toe_now.y, floor_ + l.rest) + LIFT * size * sin(PI * pow(minf(1.0, l.time / STEP), 0.7))
		var under := floor_
		if not loose:
			shape.from = Vector3(toe.x, floor_ + RAY * size, toe.z); shape.to = Vector3(toe.x, floor_ - RAY * size, toe.z); var r := space.intersect_ray(shape)
			if not r.is_empty(): under = r.position.y
		l.ground = lerpf(l.ground, under - floor_, 1.0 - exp(-dt / 0.05)); l.want = l.foot_now + toe - l.toe_now + Vector3.UP * l.ground
	depth = lerpf(depth, clampf(-minf(0.0, minf(legs[0].ground, legs[1].ground)), 0.0, SINK * size), 1.0 - exp(-dt / 0.06)); var lower := (depth + sink) * hold
	if lower > 0.001: var h: int = figure.ids.Hips; s.set_bone_pose_position(h, s.get_bone_pose_position(h) + Vector3.DOWN * lower)
	for l: Dictionary in legs:
		var hip: Vector3 = w * s.get_bone_global_pose(l.hip).origin; var knee: Vector3 = w * s.get_bone_global_pose(l.knee).origin; var foot: Vector3 = w * s.get_bone_global_pose(l.foot).origin; var mid := (hip + foot) / 2; var out := knee - mid; var front: Vector3 = w.basis * l.turned.y
		l.strained = l.on and hip.distance_to(l.want) > l.long * 0.995; l.target.global_position = l.want; l.pole.global_position = knee + (out.normalized() if out.length() > 0.03 else (front * Vector3(1, 0, 1)).normalized()) * 0.5
class Back extends SkeletonModifier3D:
	var feet: SkeletonModifier3D
	func _process_modification_with_delta(_dt: float) -> void:
		if feet.hold <= 0.0: return
		var s := get_skeleton()
		for l: Dictionary in feet.legs: var g := s.get_bone_global_pose(l.foot); g.basis = l.turned; s.set_bone_global_pose(l.foot, g)
