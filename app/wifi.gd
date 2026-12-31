extends Node
# One request per TCP connection. A length prefix caps allocations. No remote
# path is opened. Only installed, signed releases are offered to peers.
const Keep = preload("keep.gd")
signal changed
const PORT=46940
var vault
var server=TCPServer.new()
var clients=[]
var peer:StreamPeerTCP
var host_ip:=""
var host_code:=""
var address:=""
var code:=""
var pending:={}
var status:="Play offline or connect to a host on the same Wi-Fi."
var wanted:=""
var big:=false               # its big part comes first
var incoming:=PackedByteArray()
var size:=-1
var staged: FileAccess
var written := 0
var digest: HashingContext      # of what comes in, without the line in front
var line_left := 0
var pulling := false
const TEMP := "user://modules/lan.part"
const BLOCK := 65536
const HUGE := 0xFFFFFFFF      # the real size follows, in 8 bytes. Older launchers refuse it

func discard_partial():
	staged = null
	written = 0
	if FileAccess.file_exists(TEMP): DirAccess.remove_absolute(TEMP)

var deadline:=0
var next_check:=0
var config:=ConfigFile.new()
var wrong:=0
var cooldown:=0

func setup(v):
	vault=v
	Keep.open(config)
	address=config.get_value("feed","address","")
	code=config.get_value("feed","code","")
	host_code=config.get_value("host","pin","")
	if host_code=="":
		host_code="%06d"%(Crypto.new().generate_random_bytes(4).decode_u32(0)%1000000)
		config.set_value("host","pin",host_code)
		Keep.save(config)
	if address!="": check()

static func local(ip:String):
	if not ip.is_valid_ip_address() or ip.count(".")!=3: return false
	return ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)) or ip=="127.0.0.1"

func addresses():
	var list=[]
	for ip in IP.get_local_addresses():
		if local(ip) and ip!="127.0.0.1": list.append(ip)
	return list

func notice(s:String):
	status=s
	changed.emit()

func share(ip:String):
	if server.is_listening():
		server.stop()
		clients.clear()
		notice("Sharing stopped.")
		return
	if not local(ip) or server.listen(PORT,ip)!=OK:
		notice("Cannot host here. Connect to Wi-Fi and check the selected address.")
		return
	host_ip=ip
	notice("Sharing installed games on "+ip+". Keep Playdeck open.")

func pair(ip:String,pin:String):
	if not local(ip) or pin.length()!=6 or not pin.is_valid_int():
		notice("Enter the host’s local IPv4 address and six-digit code.")
		return
	if peer: return
	address=ip
	code=pin
	pending.clear()
	check()

func forget():
	if pulling: vault.stop()
	pulling=false
	discard_partial()
	if peer: peer.disconnect_from_host()
	peer=null
	address=""
	code=""
	pending.clear()
	config.set_value("feed","address","")
	config.set_value("feed","code","")
	Keep.save(config)
	notice("Host forgotten. Your installed games are still available.")

func check(id:=""):
	if peer: return
	if address=="":
		notice("Choose Wi-Fi to connect to your host first.")
		return
	discard_partial()
	wanted=id
	big=id!="" and vault.needs_base(pending[id])
	incoming.clear()
	size=-1
	next_check=Time.get_ticks_msec()+60000
	deadline=Time.get_ticks_msec()+9000
	peer=StreamPeerTCP.new()
	if peer.connect_to_host(address,PORT)!=OK:
		fail()
		return
	notice("Looking for updates…" if id=="" else "Receiving "+pending[id].title+"…")

func fail():
	discard_partial()
	peer=null
	notice("Host unavailable. Check Wi-Fi and the host address. Offline play is ready.")

func payload(request:String, client:Dictionary)->PackedByteArray:
	var data=PackedByteArray()
	if request.get_slice(" ",0)!=host_code:
		wrong+=1
		if wrong>=5:
			cooldown=Time.get_ticks_msec()+30000
			wrong=0
		return data
	var id=request.get_slice(" ",1)
	if id=="*":
		var rows=[]
		for d in vault.shared(): rows.append(d.header)
		return JSON.stringify(rows).to_utf8_buffer()
	# The big part of a game, by its hash.
	if id.begins_with("base-"):
		for d in vault.shared():
			if vault.two_part(d) and id=="base-"+str(d.extra.sha256): client.source=FileAccess.open(vault.base_path(d),FileAccess.READ)
		return data
	if vault.installed.has(id) and not vault.installed[id].has("beta"):
		var f := FileAccess.open(vault.installed[id].path, FileAccess.READ)
		if f: client.source = f
	return data

# As much as the other side takes. During a game one block a frame is enough.
func hand(c:Dictionary, now:int, until:int)->bool:
	while true:
		if c.offset == c.out.size():
			if not c.has("source") or c.source.get_position() >= c.source.get_length(): return false
			c.out = c.source.get_buffer(mini(BLOCK, c.source.get_length() - c.source.get_position()))
			c.offset = 0
			if c.out.is_empty(): return false
		var sent=c.p.put_partial_data(c.out.slice(c.offset))
		if sent[0]!=OK: return false
		if sent[1]==0: return true
		c.offset += sent[1]
		c.time = now + 30000
		if Time.get_ticks_usec()>=until: return true
	return true

func serve(now:int):
	var until:=0 if get_parent().playing else Time.get_ticks_usec()+4000
	if server.is_connection_available() and clients.size()<6:
		var p=server.take_connection()
		if local(p.get_connected_host()) and now>=cooldown:
			clients.append({"p":p,"time":now+5000,"line":"","out":PackedByteArray(),"offset":0})
	for i in range(clients.size()-1,-1,-1):
		var c=clients[i]
		var p=c.p
		p.poll()
		if now>c.time or p.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
			clients.remove_at(i)
			continue
		if c.out.is_empty():
			var n=p.get_available_bytes()
			if n==0: continue
			if n+c.line.length()>96:
				clients.remove_at(i)
				continue
			c.line+=p.get_utf8_string(n)
			if not c.line.ends_with("\n"): continue
			var body=payload(c.line.strip_edges(), c)
			c.out.resize(4)
			var length: int = c.source.get_length() if c.has("source") else body.size()
			c.out.encode_u32(0, mini(length, HUGE))
			if length >= HUGE:
				c.out.resize(12)
				c.out.encode_u64(4, length)
			c.out.append_array(body)
			c.time=now+30000
		if not hand(c,now,until): clients.remove_at(i)

func received():
	peer=null
	if size == 0:
		notice("Check the pairing code and try again.")
		return
	if wanted!="":
		staged = null
		if not pending.has(wanted):
			discard_partial()
			return
		# Checked on the way in, so nothing has to be read again.
		var d=pending[wanted]
		if digest.finish().hex_encode()!=(d.extra.sha256 if big else d.sha256) or (not big and vault.inspect(TEMP).get("header")!=d.header):
			discard_partial()
			notice("Update rejected. Check the file or retry the transfer.")
			return
		if big:
			if not vault.commit_base(TEMP,d): notice(vault.error)
			else: check(wanted)
			return
		if not vault.commit_staged(TEMP,d):
			notice(vault.error)
			return
		pending.erase(wanted)
		notice(vault.installed[wanted].title+" is ready to play.")
		return
	var rows=JSON.parse_string(incoming.get_string_from_utf8())
	if not rows is Array or rows.size()>120 or rows.is_empty():
		notice("Invalid library response.")
		return
	var offers={}
	for line in rows:
		var d=vault.metadata(line) if line is String else {}
		if d.is_empty():
			if line is String and not vault.signed(line).is_empty(): continue      # for a newer launcher
			notice("This library has a different publisher. Nothing was installed.")
			return
		if vault.newer(d) and not d.id in config.get_value("display","removed",[]): offers[d.id]=d
	pending=offers
	config.set_value("feed","address",address)
	config.set_value("feed","code",code)
	Keep.save(config)
	notice("All installed games are up to date." if pending.is_empty() else "Available builds from "+address+"   •   "+str(pending.size()))

func _process(_dt):
	var now=Time.get_ticks_msec()
	if server.is_listening(): serve(now)
	if not peer:
		if address!="" and now>next_check and not get_parent().playing: check()
		return
	if pulling: return
	peer.poll()
	if peer.get_status() in [StreamPeerTCP.STATUS_NONE,StreamPeerTCP.STATUS_ERROR] or now>deadline:
		fail()
		return
	if peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED: return
	if size==-1:
		peer.put_data((code+" "+("*" if wanted=="" else ("base-"+str(pending[wanted].extra.sha256) if big else wanted))+"\n").to_utf8_buffer())
		size=-2
	if size==-2:
		if peer.get_available_bytes()<4: return
		size=peer.get_u32()
		if size==HUGE: size=-3
	if size==-3:
		if peer.get_available_bytes()<8: return
		size=peer.get_u64()
	if size>=0 and not staged and incoming.is_empty() and written==0:
		if wanted=="" and size>1048576:
			fail()
			return
		if wanted != "" and size > 0:
			if not pending.has(wanted) or size != (int(pending[wanted].extra.size) if big else pending[wanted].size + pending[wanted].header.length() + 1):
				fail()
				return
			if not vault.room(size if big else 2 * size):
				fail()
				notice("Not enough storage to receive this game.")
				return
			staged = FileAccess.open(TEMP, FileAccess.WRITE)
			if not staged:
				fail()
				return
			digest=HashingContext.new()
			digest.start(HashingContext.HASH_SHA256)
			line_left=0 if big else pending[wanted].header.length()+1
			pulling=true
			var good=await vault.apart(pull)
			if good==null: return      # stopped meanwhile
			pulling=false
			if good: received()
			else: fail()
			return
	var count=mini(BLOCK,mini(size-written,peer.get_available_bytes()))
	if count>0:
		var res=peer.get_data(count)
		if res[0]!=OK:
			fail()
			return
		incoming.append_array(res[1])
		written += count
		deadline=now+9000
	if written==size: received()

# A game, on a thread: writing to the disk can take a moment.
func pull()->bool:
	vault.whole=size
	var heard:=Time.get_ticks_msec()
	while written<size and not vault.halt:
		peer.poll()
		var count=mini(4*BLOCK,mini(size-written,peer.get_available_bytes()))
		if count<=0:
			if peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED or Time.get_ticks_msec()-heard>30000: return false
			OS.delay_msec(2)
			continue
		var res=peer.get_data(count)
		if res[0]!=OK or not staged.store_buffer(res[1]): return false
		var skip:=mini(line_left,count)
		line_left-=skip
		if count>skip: digest.update(res[1].slice(skip) if skip else res[1])
		written += count
		vault.seen=written
		heard=Time.get_ticks_msec()
	return written==size
