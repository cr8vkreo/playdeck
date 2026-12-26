extends RefCounted
# Station's two-seat room and direct ENet carry the same small, ordered messages.
signal message(data: Dictionary)
signal state(note: String)
signal gone(note: String)
const PORT := 28176
const PROTOCOL := "light1"
var room: Object
var peer: ENetMultiplayerPeer
var side := 0
var connected := false
var hosting := false
var at := 0
var target := 0
var addresses := PackedStringArray()

func detach():
	if is_instance_valid(room):
		if room.heard.is_connected(receive): room.heard.disconnect(receive)
		if room.arrived.is_connected(arrival): room.arrived.disconnect(arrival)
	room = null
	if peer: peer.close()
	peer = null
	connected = false
	hosting = false
	target = 0

func station(r: Object):
	detach()
	room = r
	if room:
		side = room.side
		room.heard.connect(receive)
		room.arrived.connect(arrival)
		if room.same_game(): arrival()

func arrival():
	connected = true
	state.emit("Connected")
	send({k="hello"})

func direct(address: String) -> bool:
	detach()
	hosting = address == ""
	side = 0 if hosting else 1
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT,1) if hosting else peer.create_client(address,PORT)
	if err != OK:
		detach()
		state.emit("Could not open connection. Check the host address or port.")
		return false
	if hosting: addresses = IP.get_local_addresses()
	peer.peer_connected.connect(added)
	peer.peer_disconnected.connect(lost)
	at = Time.get_ticks_msec()
	return true

func added(id: int):
	target = id
	arrival()

func lost(id: int):
	if id == target:
		connected = false
		target = -1

func send(d: Dictionary):
	if not connected: return
	d.v = PROTOCOL
	if room:
		room.tell(d)
	elif peer and target > 0:
		peer.set_target_peer(target)
		peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
		peer.put_packet(JSON.stringify(d,"",false,false).to_utf8_buffer())

func receive(d: Dictionary):
	if d.is_empty() and room:
		connected = false
		gone.emit("Other player left")
	elif d.get("v") == PROTOCOL and connected:
		message.emit(d)

func poll():
	if not peer: return
	peer.poll()
	if not peer: return
	if target == -1:
		detach()
		gone.emit("Connection lost")
		return
	if not hosting and not connected and (Time.get_ticks_msec()-at > 11000 or peer.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED):
		detach()
		gone.emit("Could not reach host")
		return
	for j in mini(48,peer.get_available_packet_count()):
		if not peer: break
		var id := peer.get_packet_peer()
		var packet := peer.get_packet()
		if id != target or packet.size() > 1520: continue
		var parsed = JSON.parse_string(packet.get_string_from_utf8())
		if parsed is Dictionary: receive(parsed)
		if not connected:
			detach()
			return
