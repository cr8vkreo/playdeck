extends Node
# Knockout replay. Records the presented pose of both fighters every tick,
# then plays the finish back in slow motion from a low orbiting camera.
# Playback only sets node transforms. It never touches combat state.

const CAPACITY := 360
const LEAD_IN := 50
const FOLLOW := 190
const HOLD := 40
const SPEED := 0.85

var scene
var nodes := []
var frames := []
var write := 0
var count := 0
var finish_at := -1
var playing := false
var waiting := 0
var cursor := 0.0
var first := 0
var length := 0
var watched := false
var saved_cam := Transform3D.IDENTITY
var last := []                # the pose on screen when the replay began
var aim := Vector3.ZERO
var side := 1.0
var away := Vector3.BACK

func _ready():
	scene = get_parent()

func collect(node:Node, into:Array):
	for child in node.get_children():
		if child is Node3D:
			into.append(child)
			collect(child, into)

func bind():
	nodes.clear()
	for f in [scene.a, scene.b]:
		nodes.append(f)
		collect(f, nodes)
	frames.clear()
	frames.resize(CAPACITY)
	write = 0
	count = 0

func clear():
	if playing: restore()
	playing = false
	waiting = 0
	finish_at = -1
	watched = false
	write = 0
	count = 0

func snapshot() -> Array:
	var shot := []
	shot.resize(nodes.size()*2)
	for i in nodes.size():
		shot[i*2] = nodes[i].transform
		shot[i*2+1] = nodes[i].visible
	return shot

# Called after every presented simulation or knockout tick.
func record():
	if playing: return
	# A ten count outlasts the buffer. Keep the punch and the fall.
	if finish_at > FOLLOW+10: return
	var total := 0
	for f in [scene.a, scene.b]:
		total += 1+count_nodes(f)
	if total != nodes.size(): bind()
	frames[write] = snapshot()
	write = (write+1)%CAPACITY
	count = mini(count+1, CAPACITY)
	if finish_at >= 0: finish_at += 1

func count_nodes(node:Node) -> int:
	var n := 0
	for child in node.get_children():
		if child is Node3D: n += 1+count_nodes(child)
	return n

func mark_finish():
	if finish_at < 0: finish_at = 0

func wanted() -> bool:
	return finish_at >= 0 and not watched and count > LEAD_IN

# Advance one physics tick after the knockout settles.
func tick() -> bool:
	if not playing:
		if not wanted(): return false
		waiting += 1
		if waiting < HOLD: return false
		begin()
	cursor += SPEED
	if cursor >= length-1:
		stop()
		return false
	apply(cursor)
	return true

func begin():
	var back:int = mini(count, finish_at+LEAD_IN)
	first = back
	length = mini(back, LEAD_IN+mini(finish_at, FOLLOW))
	cursor = 0.0
	playing = true
	last = snapshot()
	saved_cam = scene.cam.global_transform
	side = -1.0 if scene.b.hp <= 0 or scene.a.finish != "" else 1.0
	# Nodes still hold the final pose. Film from the side the loser fell away from.
	var loser = scene.b if side < 0 else scene.a
	var winner = scene.a if side < 0 else scene.b
	var fell:Vector3 = loser.get_child(0).rig["hip"].global_position-winner.position
	fell.y = 0
	var normal:Vector3 = scene.axis.cross(Vector3.UP)
	away = -normal if normal.dot(fell) > 0 else normal
	apply(0.0)
	aim = focus()

func frame_at(offset:int) -> Array:
	# offset 0 is the oldest frame in the replay window
	var index:int = posmod(write-first+offset, CAPACITY)
	return frames[index]

func apply(t:float):
	var i := floori(t)
	var w := t-i
	var a := frame_at(i)
	var b := frame_at(mini(i+1, length-1))
	for n in nodes.size():
		var from:Transform3D = a[n*2]
		nodes[n].transform = from.interpolate_with(b[n*2], w)
		nodes[n].visible = a[n*2+1]
	place_camera(t/maxf(1.0, length-1))

# Centre on both fighters, drifting toward the loser as they fall.
func focus(progress:=0.0) -> Vector3:
	var loser = scene.b if side < 0 else scene.a
	var sum := Vector3.ZERO
	var weight := 0.0
	for f in [scene.a, scene.b]:
		var model = f.get_child(0)
		var w := lerpf(1.0, 3.0, smoothstep(0.35, 0.8, progress)) if f == loser else 1.0
		for key in ["head", "body", "hip"]:
			if model.rig.has(key):
				sum += model.rig[key].global_position*w
				weight += w
	if weight == 0: return (scene.a.position+scene.b.position)*0.5+Vector3.UP
	return sum/weight

func place_camera(progress:float):
	aim = aim.lerp(focus(progress), 0.08)
	var turn := lerpf(-0.6, 0.3, progress)*side
	var offset := away.rotated(Vector3.UP, turn)*lerpf(3.4, 3.6, progress)
	var low := Vector3(aim.x, 0.0, aim.z)
	var eye := low+offset+Vector3.UP*lerpf(1.05, 1.6, progress)
	eye.x = clampf(eye.x, -2.95, 2.95)
	eye.z = clampf(eye.z, -2.95, 2.95)
	scene.cam.global_position = eye
	scene.cam.look_at(Vector3(aim.x, lerpf(1.05, 0.6, progress), aim.z))
	scene.cull()

func skip():
	if playing: stop()
	else: watched = true

func stop():
	restore()
	playing = false
	watched = true

func restore():
	if last.size() != nodes.size()*2: return
	var latest := last
	for n in nodes.size():
		nodes[n].transform = latest[n*2]
		nodes[n].visible = latest[n*2+1]
	scene.cam.global_transform = saved_cam
	scene.cull()
