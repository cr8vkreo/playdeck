extends SkeletonModifier3D
# Bow, string and the arrow on it, after everything else has moved: the string is where the fingers are, the bow stands across the arrow.
# A bow with bones (arms/bow.glb: Upper1-3, Lower1-3, String) bends as far as its string needs; for one without, two thin cylinders are the string.
const Aim := preload("aim.gd")
const Arrows := preload("../arrows.gd")
const THIN := 0.0022; const FLIP := [0.36, 0.56]          # seconds of the draw clip: the arrow comes out of the quiver, lies on the bow
const LIMBS := [["Upper1", "Upper2", "Upper3"], ["Lower1", "Lower2", "Lower3"]]; const MOST := 0.45          # most a joint may bend
var figure: Node3D; var arrow: Node3D; var cords: Array = []; var limbs: Skeleton3D; var frame := Transform3D(); var shares: Array = []; var string_ := -1; var bent := 0.0
var top := Vector3.ZERO; var foot := Vector3.ZERO; var rest := Vector3.ZERO; var nock_ := Vector3.ZERO
var clip := 0.0; var on := false; var pulls := 0.0; var pulled := 0.0          # second of the draw clip; an arrow is in his hand; the fingers hold the string 0-1; how far it is drawn, metres
func build(f: Node3D) -> void:          # a new bow is in his hand
	figure = f; if arrow == null: arrow = Arrows.model(); add_child(arrow); arrow.top_level = true; arrow.visible = false
	top = spot("Top", Vector3(0, 0.717, -0.113)); foot = spot("Bottom", Vector3(0, -0.717, -0.113)); rest = spot("Rest", Vector3(0, 0.03, 0)); nock_ = spot("Nock", (top + foot) / 2); cords.clear(); shares.clear(); limbs = null; bent = 0.0
	for s: Skeleton3D in f.arm.find_children("*", "Skeleton3D", true, false): if s.find_bone("String") >= 0: limbs = s
	if limbs:
		string_ = limbs.find_bone("String"); frame = limbs.transform; var up := limbs.get_parent() as Node3D
		while up != f.arm: frame = up.transform * frame; up = up.get_parent() as Node3D
		for l: Array in LIMBS: shares.append(l.map(func(b: String) -> int: return limbs.find_bone(b)))
		return
	for i in 2:
		var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = THIN; c.bottom_radius = THIN; c.height = 1.0; c.radial_segments = 5; c.rings = 1; m.mesh = c; var p := StandardMaterial3D.new(); p.albedo_color = Color("cfc6ae"); p.roughness = 0.9; m.material_override = p; f.arm.add_child(m); cords.append(m)
func spot(n: String, else_: Vector3) -> Vector3: var e := figure.arm.find_child(n, true, false) as Node3D; return figure.place_in(e, figure.arm) if e else else_
func gone() -> void: on = false; cords.clear(); limbs = null; figure = null; if arrow: arrow.visible = false
func _process_modification_with_delta(_dt: float) -> void:
	if figure == null or not is_instance_valid(figure.arm): return
	var s := get_skeleton(); var w := s.global_transform; var bow: Node3D = figure.arm; var held: Transform3D = w * s.get_bone_global_pose(figure.ids.LeftHand) * figure.mount
	var fingers := w * Aim.pull(s, figure.ids.RightHand); var grip := held.origin; var size := held.basis.get_scale().x
	if pulls > 0.0:          # the bow turns a little in the hand until the arrow lies across it
		var line := (held * rest - fingers).normalized(); var y := held.basis.y.normalized(); y = (y - line * y.dot(line)).normalized(); var straight := Basis(y.cross(line), y, line)
		held.basis = Basis(held.basis.orthonormalized().get_rotation_quaternion().slerp(straight.get_rotation_quaternion(), pulls)).scaled(Vector3.ONE * size); held.origin = grip
	bow.global_transform = held; var nock := nock_.lerp(held.affine_inverse() * fingers, pulls); pulled = maxf(0.0, nock_.z - nock.z)
	if limbs: bend(nock)
	else:
		for i in 2:
			var end: Vector3 = [top, foot][i]; var d := end - nock; var up := d.normalized(); var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); (cords[i] as Node3D).transform = Transform3D(Basis(x, d, x.cross(up)), (end + nock) / 2)
	arrow.visible = on and clip >= FLIP[0]
	if not arrow.visible: figure.tip = Vector3.INF; return
	var body := figure.global_basis as Basis; var lies := (held * rest - fingers).normalized(); var out := (body * Vector3(-0.35, -0.75, -0.55)).normalized(); var over := (body * Vector3(-0.75, 0.0, 0.65)).normalized(); var f := smoothstep(FLIP[0], FLIP[1], clip)
	var way := out.slerp(over, minf(1.0, f * 2.0)) if f < 0.5 else over.slerp(lies, f * 2.0 - 1.0); Arrows.along(arrow, fingers + way * Arrows.LONG, way); figure.tip = fingers + way * Arrows.LONG
# The limbs bend until the string, which does not stretch, reaches from tip to fingers to tip.
func bend(nock: Vector3) -> void:
	if pulled < 0.003 and bent == 0.0: return
	var long := top.distance_to(nock_); var low := 0.0; var high := MOST
	if pulled < 0.003: high = 0.0
	for i in 9:
		var mid := (low + high) / 2
		if limb(0, mid, false).distance_to(Vector3(0, 0, nock.z)) > long: low = mid
		else: high = mid
	bent = high; limb(0, bent, true); limb(1, bent, true); limbs.set_bone_global_pose(string_, Transform3D(limbs.get_bone_global_rest(string_).basis, frame.affine_inverse() * nock))
func limb(side: int, angle: float, set_: bool) -> Vector3:          # where the tip of the limb is when each joint bends so far
	var turn := Transform3D(); var b := Basis(Vector3.RIGHT, -angle if side == 0 else angle); var back := frame.affine_inverse()
	for j: int in shares[side]:
		var at := frame * limbs.get_bone_global_rest(j); turn = turn * Transform3D(b, at.origin - b * at.origin); if set_: limbs.set_bone_global_pose(j, back * turn * at)
	return turn * (top if side == 0 else foot)
