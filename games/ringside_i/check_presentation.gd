extends SceneTree
# Knockout replay, picture quality ladder, crowd reaction and Android
# lifecycle handling. Run: godot --headless -s check_presentation.gd
var ring
var failures := 0
const REST = [Vector3.ZERO,-1,0]

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func knockout() -> bool:
	ring.start_match(2,false)
	ring.active=true
	ring.b.position=Vector3.ZERO
	ring.a.position=Vector3(-0.9,0,0)
	ring.b.hp=0.1
	ring.b.falls=ring.b.MAX_FALLS
	for f in [ring.a,ring.b]: f.get_child(0).plant(f)
	# Some ordinary footwork first so the replay has a lead-in.
	for i in 60:
		ring.simulate(REST,REST)
		ring.present()
	ring.a.position=Vector3(-0.9,0,0)
	for i in 30:
		ring.simulate([Vector3.ZERO,3 if i==0 else -1,4],REST)
		ring.present()
		if ring.finished(): return true
	return false

func settle_fall():
	for i in 300:
		ring._physics_process(0)
		if ring.ending>=ring.ENDING: break

func replay_suite():
	check(knockout(),"Knockout for replay")
	settle_fall()
	check(ring.ending>=ring.ENDING,"Fall did not complete")
	var head=ring.b.get_child(0).rig["body"]
	var final_head:Transform3D=head.transform
	var final_cam:Transform3D=ring.cam.global_transform
	check(not ring.replay.playing,"Replay started before the hold")
	var started:=false
	var moved:=false
	var cam_moved:=false
	var in_view:=true
	for i in ring.replay.HOLD+5:
		ring._physics_process(0)
	started=ring.replay.playing
	check(started,"Replay did not start after the hold")
	var ticks:=0
	while ring.replay.playing and ticks<1000:
		ring._physics_process(0)
		ticks+=1
		if not head.transform.is_equal_approx(final_head): moved=true
		if not ring.cam.global_transform.is_equal_approx(final_cam): cam_moved=true
		in_view=in_view and ring.cam.is_position_in_frustum(ring.replay.focus())
	print("replay ticks ",ticks," window ",ring.replay.length)
	check(moved,"Replay did not move the fighters")
	check(cam_moved,"Replay camera did not move")
	check(in_view,"Replay lost the fighters")
	check(ticks>120 and ticks<400,"Replay length")
	check(head.transform.is_equal_approx(final_head),"Replay did not restore the final pose")
	check(ring.cam.global_transform.is_equal_approx(final_cam),"Replay did not restore the camera")
	for i in 120: ring._physics_process(0)
	check(not ring.replay.playing,"Replay repeated")
	# Skip with a button press.
	check(knockout(),"Second knockout")
	settle_fall()
	for i in ring.replay.HOLD+10: ring._physics_process(0)
	check(ring.replay.playing,"Second replay")
	var e:=InputEventJoypadButton.new()
	e.button_index=JOY_BUTTON_A
	e.pressed=true
	ring._input(e)
	check(not ring.replay.playing and ring.replay.watched,"Skip")
	# A decision has no replay.
	ring.start_match(0,false)
	ring.active=true
	ring.frame=ring.E.ROUND*ring.E.ROUNDS
	for i in 200: ring._physics_process(0)
	check(not ring.replay.playing and ring.replay.finish_at<0,"Decision replay")
	ring.reset()
	check(ring.replay.count==0 and not ring.replay.playing,"Reset replay")

func quality_suite():
	var perf=ring.perf
	var view=ring.get_viewport()
	perf.set_quality(perf.CINEMATIC)
	check(not ring.reduced and is_equal_approx(view.scaling_3d_scale,1.0),"Cinematic")
	perf.set_quality(perf.PERFORMANCE)
	check(ring.reduced and is_equal_approx(view.scaling_3d_scale,0.74),"Performance")
	perf.set_quality(perf.AUTO)
	perf.level=0
	perf.ceiling=0
	perf.apply()
	check(is_equal_approx(view.scaling_3d_scale,1.0),"Auto starts at full scale on desktop")
	perf.settle=0
	perf.last_misses=20
	perf.adapt()
	check(perf.level==1 and is_equal_approx(view.scaling_3d_scale,0.85),"Auto steps down")
	perf.adapt()
	check(perf.level==1,"Auto waits after a change")
	for i in 3:
		perf.settle=0
		perf.last_misses=20
		perf.adapt()
	check(perf.level==4 and ring.reduced,"Auto reaches reduced effects")
	perf.last_misses=0
	for i in perf.PROBE_AFTER:
		perf.settle=0
		perf.adapt()
	check(perf.level==3 and perf.probing>0,"Auto probes upward")
	perf.settle=0
	perf.last_misses=20
	perf.adapt()
	check(perf.level==4 and perf.ceiling==4,"Failed probe sets a ceiling")
	perf.last_misses=0
	for i in 30:
		perf.settle=0
		perf.adapt()
	check(perf.level==4,"Auto respects the ceiling")
	for i in 20:
		perf.settle=0
		perf.last_misses=20
		perf.adapt()
	check(perf.level==perf.LADDER.size()-1,"Auto floor")
	perf.set_quality(perf.CINEMATIC)

func crowd_suite():
	var fx=ring.fx
	ring.reset()
	check(is_equal_approx(fx.excitement,fx.CALM),"Calm crowd")
	fx.cheer(1.0)
	check(fx.excitement>0.99,"Cheer")
	fx.advance()
	var mat:ShaderMaterial=ring.extras[0].multimesh.mesh.material
	check(mat.get_shader_parameter("excite")>0.9,"Crowd shader excitement")
	for i in 600: fx.advance()
	check(fx.excitement<0.2,"Crowd calms down")
	fx.bell(3)
	for i in 60: fx.advance()
	check(fx.bells==0,"Bell sequence")
	ring.start_match(0,false)
	var head=ring.b
	head.position=Vector3.ZERO
	ring.a.position=Vector3(-0.9,0,0)
	ring.active=true
	var before:float=fx.excitement
	for i in 30:
		ring.simulate([Vector3.ZERO,3 if i==0 else -1,4],REST)
		ring.present()
	check(fx.excitement>before,"Clean power shot excites the crowd")

func lifecycle_suite():
	ring.start_match(0,false)
	ring.active=true
	ring._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(ring.menu.visible and ring.paused,"Focus loss pauses")
	ring.menu.resume()
	check(not ring.paused,"Resume")
	ring._on_joy_changed(0,false)
	check(ring.menu.visible and ring.menu.notice.contains("DISCONNECTED"),"Pad loss pauses")
	ring.menu.resume()
	check(ring.menu.notice=="","Notice clears")
	ring.main_menu()
	ring._on_joy_changed(0,false)
	check(ring.menu.notice=="","No notice on the main menu")

func run():
	ring=load("res://Ring.tscn").instantiate()
	root.add_child(ring)
	replay_suite()
	quality_suite()
	crowd_suite()
	lifecycle_suite()
	print("Presentation failures: ",failures)
	quit(1 if failures else 0)
