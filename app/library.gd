extends Control
const MINT=Color("68f6c0")
const INK=Color("0d1019")
const PANEL=Color("191f2e")
const CARD=Color("242d40")
const MUTED=Color("afbdd1")
const ART={"ringside":preload("ringside.jpg"),"corner":preload("corner.jpg")}
const ICON=preload("icon.svg")
var vault=preload("vault.gd").new()
var wifi=preload("wifi.gd").new()
var releases=preload("releases.gd").new()
var playing=false
var game
var overlay
var pad
var tab=0
var selected="ringside"
var page=0
var update_page=0
var details=false
var host_index=0
var ui=Control.new()
var ip:LineEdit
var pin:LineEdit
var font=FontVariation.new()
var title_font=FontVariation.new()
var focus_target
var note=""
var low=OS.has_feature("mobile")
var last_ip=""
var last_code=""
var confirm_id=""
var picker:FileDialog
var inbox:=""
var next_scan:=0
var stamps:={}
# Interface sounds, synthesised so the launcher ships no audio files.
var click:=AudioStreamPlayer.new()
var tap:AudioStreamWAV
var go:AudioStreamWAV
var started_at:=0
var hero:TextureRect
var splash:Control


func _ready():
	font.base_font=ThemeDB.fallback_font
	font.variation_embolden=0.68
	title_font.base_font=ThemeDB.fallback_font
	title_font.variation_embolden=1.08
	title_font.variation_transform=Transform2D(Vector2(0.88,0),Vector2(-0.10,1),Vector2.ZERO)
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wifi)
	wifi.setup(vault)
	add_child(releases)
	releases.setup(wifi.config,vault)
	releases.changed.connect(on_change)
	last_ip=wifi.address
	last_code=wifi.code
	wifi.changed.connect(on_change)
	get_window().files_dropped.connect(dropped)
	inbox=wifi.config.get_value("host","inbox","")
	low=wifi.config.get_value("display","low",low)
	Engine.max_fps=30
	tap=tone(1500.0,0.045,140.0)
	go=tone(660.0,0.26,9.0,1.5)
	click.volume_db=-17
	add_child(click)
	get_viewport().gui_focus_changed.connect(func(_c): sound(tap))
	refresh()

func tone(freq:float,seconds:float,decay:float,step:=1.0) -> AudioStreamWAV:
	var rate:=22050
	var count:=int(rate*seconds)
	var data:=PackedByteArray()
	data.resize(count*2)
	for i in count:
		var t:=float(i)/rate
		var f:=freq*(step if t>seconds*0.3 else 1.0)
		var v:=sin(TAU*f*t)*exp(-t*decay)*minf(1,t*800)*minf(1,(count-i)/120.0)
		data.encode_s16(i*2,int(20000*v))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=data
	return wav

func sound(stream):
	if playing or DisplayServer.get_name()=="headless": return
	click.stream=stream
	click.play()

# Play time per game, kept beside the launcher settings.
func stats(id) -> Dictionary:
	return wifi.config.get_value("stats",id,{"last":0,"seconds":0,"plays":0})

func played_text(id) -> String:
	var st:=stats(id)
	if st.plays==0: return "Not played yet"
	var minutes:int=int(st.seconds/60)
	var span:="%d h %02d m"%[minutes/60,minutes%60] if minutes>=60 else "%d min"%maxi(1,minutes)
	var days:int=int((Time.get_unix_time_from_system()-st.last)/86400)
	var when:="today" if days<1 else ("yesterday" if days<2 else "%d days ago"%days)
	return "Played "+when+"     /     "+span

func on_change():
	if playing: return
	if tab==2 and is_instance_valid(ip) and (ip.has_focus() or pin.has_focus()): return
	call_deferred("refresh")

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if playing: leave()
		elif tab==3: change(1)
		elif tab or details: change(0)
		else: get_tree().quit()

func _input(e):
	if playing or not e.is_pressed() or (e is InputEventKey and e.echo): return
	if tab==2 and is_instance_valid(ip) and (ip.has_focus() or pin.has_focus()):
		if e.is_action_pressed("ui_cancel"): get_viewport().gui_release_focus()
		return
	if tab==3:
		if e.is_action_pressed("ui_cancel"): change(1)
		return
	var k=e.keycode if e is InputEventKey else -1
	var b=e.button_index if e is InputEventJoypadButton else -1
	if b==JOY_BUTTON_LEFT_SHOULDER or k==KEY_PAGEUP: change(posmod(tab-1,3))
	elif b==JOY_BUTTON_RIGHT_SHOULDER or k==KEY_PAGEDOWN: change(posmod(tab+1,3))
	elif e.is_action_pressed("ui_cancel"): change(0)

func box(c:Color,r:=13,edge:=Color.TRANSPARENT,w:=0):
	var b=StyleBoxFlat.new()
	b.bg_color=c
	b.set_corner_radius_all(r)
	b.set_border_width_all(w)
	b.border_color=edge
	return b

func panel(x,y,w,h,col,r:=13):
	var p=Panel.new()
	p.mouse_filter=MOUSE_FILTER_IGNORE
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	p.add_theme_stylebox_override("panel",box(col,r))
	ui.add_child(p)
	return p

func label(x,y,w,h,s,sz,col=Color.WHITE,bold=false,wrap=false):
	var l=Label.new()
	l.mouse_filter=MOUSE_FILTER_IGNORE
	l.position=Vector2(x,y)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",col)
	l.add_theme_font_size_override("font_size",sz)
	if bold: l.add_theme_font_override("font",font)
	if wrap: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.clip_text=true
	l.text=s
	l.size=Vector2(w,h)
	ui.add_child(l)
	return l

func button(x,y,w,h,s,fn,accent=false,subtle=false):
	var b=Button.new()
	b.position=Vector2(x,y)
	b.custom_minimum_size=Vector2(w,h)
	b.size=Vector2(w,h)
	b.text=s
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",19)
	for state in ["normal","hover","pressed","focus"]:
		var c=MINT if accent else (Color.TRANSPARENT if subtle else CARD)
		if state=="hover" or state=="pressed": c=Color("95ffdb") if accent else Color("344056")
		b.add_theme_stylebox_override(state,box(c,11) if state!="focus" else box(Color.TRANSPARENT,11,Color.WHITE,2))
	for role in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(role,INK if accent else Color.WHITE)
	b.pressed.connect(fn)
	ui.add_child(b)
	return b

func image_at(tex,x,y,w,h):
	var img=TextureRect.new()
	img.position=Vector2(x,y)
	img.size=Vector2(w,h)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.mouse_filter=MOUSE_FILTER_IGNORE
	img.texture=tex
	ui.add_child(img)
	return img

func refresh():
	if playing: return
	if is_instance_valid(ip):
		last_ip=ip.text
		last_code=pin.text
		ip=null
		pin=null
	for n in ui.get_children():
		ui.remove_child(n)
		n.queue_free()
	focus_target=null
	panel(0,0,1280,800,INK,0)
	image_at(ICON,38,17,66,66)
	label(108,15,245,66,"PLAYDECK",32,Color.WHITE,true).add_theme_font_override("font",title_font)
	var waiting=wifi.pending.keys()
	for id in releases.offers:
		if not waiting.has(id): waiting.append(id)
	var total=waiting.size()+int(releases.latest!="")
	for i in 3:
		var x=407+i*151
		button(x,21,143,56,["Library","Updates"+("  "+str(total) if total else ""),"Wi-Fi"][i],change.bind(i),false,true)
		if tab==i or (i==1 and tab==3): panel(x+26,76,91,4,MINT,2)
	var live=wifi.server.is_listening()
	panel(1040,47,10,10,MINT if live else MUTED,5)
	label(1061,28,196,47,"Sharing on Wi-Fi" if live else str(vault.installed.size())+" installed",18,MUTED)
	panel(0,97,1280,1,CARD,0)
	match tab:
		0: library()
		1: updates()
		2: network()
		3: launcher_updates()
	if focus_target: focus_target.grab_focus()

func change(id):
	tab=id
	note=""
	details=false
	confirm_id=""
	refresh()

func select(id):
	selected=id
	details=false
	note=""
	refresh()

func library():
	if vault.installed.is_empty():
		panel(43,121,1194,386,PANEL,18)
		label(83,180,1100,40,"No games installed yet",30,Color.WHITE,true)
		label(83,240,1100,80,"Connect to Wi-Fi and open Updates: Playdeck downloads its games by itself.",19,MUTED,false,true)
		return
	if not vault.installed.has(selected): selected=vault.installed.keys()[0]
	var d=vault.installed[selected]
	panel(43,121,1194,386,PANEL,18)
	var art=ART.get(selected,ICON)
	var clip=Control.new()
	clip.clip_contents=true
	clip.position=Vector2(537,121)
	clip.size=Vector2(700,386)
	clip.mouse_filter=MOUSE_FILTER_IGNORE
	ui.add_child(clip)
	hero=image_at(art,0,0,700,386)
	ui.remove_child(hero)
	clip.add_child(hero)
	hero.pivot_offset=Vector2(470,193)
	var drift=hero.create_tween().set_loops()
	drift.tween_property(hero,"scale",Vector2.ONE*1.06,9.0).set_trans(Tween.TRANS_SINE)
	drift.tween_property(hero,"scale",Vector2.ONE,9.0).set_trans(Tween.TRANS_SINE)
	var gradient=GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([PANEL,Color(PANEL,0)])
	image_at(gradient,537,121,260,386)
	label(83,154,532,35,d.genre+"     /     "+d.players,17,MINT,true)
	var title=label(78,189,600,102,d.title.to_upper(),72 if d.title.length()<11 else 45,Color.WHITE,true)
	title.add_theme_font_override("font",title_font)
	label(84,292,455,83,d.notes,21,Color("d8e1ed"),false,true)
	focus_target=button(83,403,185,65,"Play",launch,true)
	button(282,403,162,65,"Controls",show_info)
	label(465,405,122,60,"v"+d.version,18,MUTED)
	label(84,470,450,30,played_text(selected),15,MUTED)
	if wifi.pending.has(selected) or releases.offers.has(selected): button(1003,142,211,50,"Update ready",change.bind(1))
	label(45,523,700,45,"My games",25,Color.WHITE,true)
	var ids=vault.installed.keys()
	var pages=ceili(ids.size()/3.0)
	page=clampi(page,0,pages-1)
	if pages>1: button(1026,519,210,50,"Page %d of %d"%( [page+1,pages] ),flip.bind(false,pages))
	for i in mini(3,ids.size()-page*3):
		var id=ids[page*3+i]
		var data=vault.installed[id]
		var x=43+i*403
		panel(x,581,386,121,CARD if id==selected else PANEL)
		image_at(ART.get(id,ICON),x+13,594,132,95)
		label(x+161,598,216,46,data.title,23,Color.WHITE,true)
		label(x+161,645,216,34,"Update ready" if wifi.pending.has(id) or releases.offers.has(id) else "v"+data.version,17,MINT if id==selected else MUTED)
		var target=button(x,581,386,121,"",select.bind(id),false,true)
		target.add_theme_stylebox_override("normal",box(Color.TRANSPARENT,13,MINT if id==selected else Color.TRANSPARENT,2))
		target.add_theme_stylebox_override("hover",box(Color("ffffff0c"),13,MINT,2))
	label(45,723,847,55,note if note!="" else "Hold Options or press F10 to return from a game.",18,MUTED if note=="" else Color("ffcb84"))
	button(934,727,301,51,"Graphics    /    "+("Low" if low else "Auto"),toggle_low)
	if details:
		panel(0,0,1280,800,Color("080c14ea"),0)
		for n in ui.get_children():
			if n is Button:
				n.focus_mode=Control.FOCUS_NONE
				n.mouse_filter=MOUSE_FILTER_IGNORE
		panel(239,147,802,506,PANEL,20)
		label(287,180,710,64,d.title+"   /   Controls",33,Color.WHITE,true)
		label(287,256,695,164,d.controls,23,Color.WHITE,false,true)
		label(287,429,695,97,"Tap Library or hold Options to exit. Android touch controls appear during fights when no pad is connected." if selected in ART else "Tap Library or hold Options to exit.",20,MUTED,false,true)
		focus_target=button(286,557,193,58,"Done",show_info,true)

func show_info():
	details=not details
	refresh()

func toggle_low():
	low=not low
	wifi.config.set_value("display","low",low)
	wifi.config.save("user://wifi.cfg")
	refresh()

func flip(update,pages):
	if update: update_page=(update_page+1)%pages
	else: page=(page+1)%pages
	refresh()

func launcher_updates():
	label(45,120,900,66,"Playdeck   /   Online updates",36,Color.WHITE,true)
	button(982,127,253,56,"Game updates",change.bind(1))
	panel(45,211,1190,337,PANEL)
	label(78,237,1040,44,"Installed   v"+releases.installed+"      /      "+OS.get_name(),23,MINT,true)
	label(78,292,1080,110,releases.info,22,Color.WHITE,false,true)
	if releases.restart_ready:
		focus_target=button(78,428,330,65,"Restart Playdeck",releases.restart,true)
	elif releases.latest!="":
		var word="Download and install" if OS.get_name()=="Android" else ("Update and restart" if OS.get_name()=="Linux" else "Download")
		focus_target=button(78,428,380,65,word+"   v"+releases.latest,releases.download_launcher,true)
	else:
		focus_target=button(78,428,300,65,"Checking…" if releases.busy else "Check now",releases.check,true)
	if releases.busy: focus_target.disabled=true
	button(478,428,420,65,"Automatic game updates   /   "+("On" if releases.auto else "Off"),func(): releases.set_auto(not releases.auto))
	label(47,580,1170,170,"Playdeck checks for updates on its own whenever this device is online. Game updates install in the background and never interrupt a fight. Every download is checked against your publisher signature before it is used. Undo any game update under Game updates. On Android, Playdeck updates need one tap on Install. Your games and saves stay.",19,MUTED,false,true)

func updates():
	button(680,132,310,59,"Playdeck"+("   •   v"+releases.latest if releases.latest!="" else " online"),change.bind(3),releases.latest!="")
	label(44,124,520,65,"Game updates",38,Color.WHITE,true)
	label(45,193,1180,46,wifi.status,20,MUTED)
	focus_target=button(1009,132,226,59,"Check for updates" if wifi.address!="" else "Connect host",check_feed,true)
	var ids=wifi.pending.keys()
	for id in releases.offers:
		if not ids.has(id): ids.append(id)
	for id in vault.installed:
		if not ids.has(id): ids.append(id)
	var pages=ceili(ids.size()/3.0)
	update_page=clampi(update_page,0,pages-1)
	for i in mini(3,ids.size()-update_page*3):
		var id=ids[update_page*3+i]
		var cur=vault.installed.get(id)
		var online=releases.offers.has(id) and not wifi.pending.has(id)
		var d=wifi.pending.get(id,releases.offers.get(id,cur))
		var y=253+i*147
		panel(45,y,1190,134,PANEL)
		image_at(ART.get(id,ICON),60,y+15,145,104)
		label(228,y+10,315,45,d.title,24,Color.WHITE,true)
		label(545,y+12,409,44,("Installed  "+cur.version if cur else "New game")+("     /     Available  "+d.version if wifi.pending.has(id) or online else ""),18,MINT)
		label(228,y+55,710,69,d.notes,18,MUTED,false,true)
		if online:
			button(983,y+37,225,58,("Downloading…" if releases.current==id and releases.stage=="game" else ("Update" if cur else "Install")+"   "+String.humanize_size(d.size)),releases.get_game.bind(id),true)
		elif wifi.pending.has(id):
			button(983,y+37,225,58,("Update" if cur else "Install")+"   "+String.humanize_size(d.size),wifi.check.bind(id),true)
		elif cur.path.begins_with("user://"):
			button(980,y+37,230,58,("Confirm removal" if confirm_id==id else ("Undo update" if id in ART else "Remove build")),undo.bind(id))
		else: label(1038,y+40,161,50,"Bundled",19,MUTED)
	if pages>1: button(1001,711,231,59,"Page %d of %d"%[update_page+1,pages],flip.bind(true,pages))
	if not OS.has_feature("mobile"):
		button(45,711,250,59,"Import .deck file",browse)
		button(310,711,256,59,"Stop watching" if inbox!="" else "Watch folder",watch_folder)
		if inbox!="": label(585,713,390,54,inbox.get_file(),17,MUTED)
	else: label(45,711,900,59,"Updates are optional. Installed games work offline.",19,MUTED)

func undo(id):
	if wifi.peer: return
	if confirm_id!=id:
		confirm_id=id
		wifi.status="Remove this build? Your saves are kept. Bundled games return to their earlier version."
	else:
		confirm_id=""
		vault.rollback(id)
		if not vault.installed.has(selected): selected="ringside"
		wifi.status="Build removed. Check for updates to reinstall."
	refresh()

func check_feed():
	if wifi.address=="": change(2)
	else: wifi.check()

func edit(x,y,w,placeholder,value):
	var e=LineEdit.new()
	e.position=Vector2(x,y)
	e.size=Vector2(w,65)
	e.placeholder_text=placeholder
	e.text=value
	e.max_length=15 if w>200 else 6
	if w<200: e.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
	e.add_theme_font_size_override("font_size",24)
	e.add_theme_stylebox_override("normal",box(INK,10))
	e.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,10,MINT,2))
	e.alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(e)
	return e

func network():
	label(44,120,940,64,"Local Wi-Fi",38,Color.WHITE,true)
	label(45,186,1190,54,wifi.status,20,MUTED)
	panel(44,256,578,491,PANEL)
	panel(642,256,593,491,PANEL)
	label(78,279,516,56,"Join a library",28,Color.WHITE,true)
	label(78,341,492,94,"Connect both devices to the same Wi-Fi.\nEnter the address and code on the host.",20,MUTED,false,true)
	label(78,451,285,36,"Host address",18,MINT,true)
	label(412,451,178,36,"Pairing code",18,MINT,true)
	ip=edit(78,496,315,"192.168.1.10",last_ip)
	pin=edit(410,496,173,"6 digits",last_code)
	focus_target=button(78,603,216,63,"Connect",connect_host,true)
	if wifi.address!="": button(312,603,216,63,"Forget host",forget)
	label(678,279,522,56,"Share this library",28,Color.WHITE,true)
	label(678,341,510,94,"Share only on trusted Wi-Fi. Anyone on this\nnetwork with your code can get your games.",20,MUTED,false,true)
	var list=wifi.addresses()
	var live=wifi.server.is_listening()
	var addr=wifi.host_ip if live else (list[host_index%list.size()] if list.size() else "")
	label(678,451,280,36,"This address",18,MINT,true)
	label(991,451,207,36,"Pairing code",18,MINT,true)
	label(678,493,304,66,addr if addr!="" else "No local IP",26,Color.WHITE,true)
	label(991,493,202,66,wifi.host_code if live else "– – – – – –",27,Color.WHITE,true)
	button(678,603,235,63,"Stop sharing" if live else "Start sharing",wifi.share.bind(addr))
	if not live and list.size()>1: button(930,603,268,63,"Switch address",switch_ip)
	label(679,682,520,50,"Keep the host awake and Playdeck open.",17,MUTED)

func switch_ip():
	host_index+=1
	refresh()

func connect_host():
	wifi.pair(ip.text.strip_edges(),pin.text.strip_edges())
	if wifi.peer: change(1)

func forget():
	ip.text=""
	pin.text=""
	wifi.forget()

func watch_folder():
	if inbox!="":
		set_inbox("")
		return
	picker=FileDialog.new()
	picker.file_mode=FileDialog.FILE_MODE_OPEN_DIR
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.title="Choose a trusted folder for signed .deck updates"
	picker.use_native_dialog=true
	add_child(picker)
	picker.dir_selected.connect(set_inbox)
	picker.canceled.connect(picker.queue_free)
	picker.dir_selected.connect(func(_path): picker.queue_free())
	picker.popup_centered_ratio(0.8)

func set_inbox(path:String):
	inbox=path
	wifi.config.set_value("host","inbox",path)
	wifi.config.save("user://wifi.cfg")
	stamps.clear()
	next_scan=0
	wifi.notice("Watching for signed updates in "+path if path!="" else "Folder watching stopped.")

func _process(_dt):
	if inbox=="" or playing or wifi.peer or Time.get_ticks_msec()<next_scan: return
	next_scan=Time.get_ticks_msec()+5000
	var dir=DirAccess.open(inbox)
	if not dir: return
	for name in dir.get_files():
		if not name.ends_with(".deck"): continue
		var path=inbox.path_join(name)
		var stamp=FileAccess.get_modified_time(path)
		if stamps.get(name)==stamp: continue
		var data=vault.read(path)
		var d=vault.parse(data)
		if d.is_empty(): continue
		stamps[name]=stamp
		if vault.newer(d) and vault.install(data):
			wifi.pending.erase(d.id)
			wifi.notice(d.title+"  "+d.version+" installed from your folder.")

func browse():
	picker=FileDialog.new()
	picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.add_filter("*.deck","Playdeck game")
	picker.use_native_dialog=true
	add_child(picker)
	picker.file_selected.connect(func(f): dropped([f]))
	picker.canceled.connect(picker.queue_free)
	picker.file_selected.connect(func(_path): picker.queue_free())
	picker.popup_centered_ratio(0.8)

func dropped(paths):
	if playing or wifi.peer or paths.is_empty(): return
	for f in paths:
		if f.ends_with(".deck"):
			var data=vault.read(f)
			if vault.install(data):
				var d=vault.parse(data)
				wifi.pending.erase(d.id)
				wifi.status=d.title+"  "+d.version+" installed. Share it on Wi-Fi."
			else: wifi.status=vault.error
	change(1)

func launch():
	if playing: return
	if wifi.peer and wifi.wanted!="":
		note="Installing an update. Wait for it to finish."
		refresh()
		return
	sound(go)
	playing=true
	get_viewport().gui_release_focus()
	splash=Control.new()
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade=ColorRect.new()
	shade.color=INK
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash.add_child(shade)
	var name=Label.new()
	name.text=vault.installed[selected].title.to_upper()
	name.add_theme_font_override("font",title_font)
	name.add_theme_font_size_override("font_size",64)
	name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	name.position=Vector2(0,330)
	name.size=Vector2(1280,90)
	splash.add_child(name)
	var bar=ColorRect.new()
	bar.color=MINT
	bar.position=Vector2(560,438)
	bar.size=Vector2(160,4)
	splash.add_child(bar)
	add_child(splash)
	call_deferred("start_game")

func start_game():
	await get_tree().process_frame
	game=vault.open_game(selected)
	if is_instance_valid(splash): splash.queue_free()
	ui.hide()
	if not game:
		playing=false
		note=vault.error
		ui.show()
		refresh()
		return
	Engine.max_fps=60
	add_child(game)
	if selected=="ringside" and low:
		game.perf.level=5
		game.perf.ceiling=5
		game.perf.apply()
	overlay=CanvasLayer.new()
	overlay.layer=110
	add_child(overlay)
	pad=preload("pad.gd").new()
	pad.game=game
	pad.ring=selected=="ringside"
	pad.with_touch=selected in ART
	pad.leave.connect(leave)
	overlay.add_child(pad)
	started_at=Time.get_ticks_msec()

func leave():
	if not playing or not game or not pad.enabled: return
	pad.enabled=false
	pad.release_all()
	call_deferred("finish_game")

func finish_game():
	var st:=stats(selected)
	st.plays+=1
	st.seconds+=int((Time.get_ticks_msec()-started_at)/1000)
	st.last=int(Time.get_unix_time_from_system())
	wifi.config.set_value("stats",selected,st)
	wifi.config.save("user://wifi.cfg")
	overlay.free()
	game.free()
	game=null
	playing=false
	get_tree().paused=false
	get_viewport().scaling_3d_scale=1
	Engine.max_fps=30
	ui.show()
	refresh()
