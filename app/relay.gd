extends RefCounted
# Hides players' addresses from each other. Both sides talk to a relay (TURN)
# and only ever learn the relay's address. What they say stays encrypted
# between the two of them; the relay cannot read it.
#
# The relay's name and password come signed in the update feed and run out after
# two days (tools/relay.py renews them). Once there is a relay, a connection
# without it is refused instead of made in the open.
const URLS := 6
var settings: ConfigFile
var vault                    # knows the publisher's key
var servers := []            # [{urls, username, credential}]
var until := 0               # unix seconds
var line := ""

func setup(cfg: ConfigFile, v):
	settings = cfg
	vault = v
	accept(str(cfg.get_value("relay", "line", "")))

# From the feed. An empty line says: there is no relay any more.
func accept(signed: String):
	servers = []
	until = 0
	line = ""
	var d := opened(signed)
	if d.get("format") == 1 and d.get("kind") == "relay" and d.get("servers") is Array:
		for s in d.servers:
			if not s is Dictionary or not s.get("urls") is Array or not s.get("username") is String or not s.get("credential") is String or s.username == "": continue
			# The connection library only speaks to relays over UDP.
			var urls: Array = s.urls.filter(func (u): return u is String and u.begins_with("turn:") and not "transport=tcp" in u and u.length() < 200).slice(0, URLS)
			if not urls.is_empty(): servers.append({urls = urls, username = s.username, credential = s.credential})
		if not servers.is_empty():
			until = int(d.get("until", 0))
			line = signed
	if settings and settings.get_value("relay", "line", "") != line:
		settings.set_value("relay", "line", line)
		preload("keep.gd").save(settings)

# What a line says, if it was signed by the publisher.
func opened(signed: String) -> Dictionary:
	if signed == "" or signed.length() > 16384 or signed.count(".") != 1: return {}
	var data := Marshalls.base64_to_raw(signed.get_slice(".", 0))
	var signature := Marshalls.base64_to_raw(signed.get_slice(".", 1))
	if data.is_empty() or signature.is_empty() or not vault.crypto.verify(HashingContext.HASH_SHA256, vault.sha(data), signature, vault.key): return {}
	var d = JSON.parse_string(data.get_string_from_utf8())
	return d if d is Dictionary else {}

func wanted() -> bool: return settings == null or settings.get_value("relay", "hide", true)
func exists() -> bool: return not servers.is_empty()
func fresh() -> bool: return exists() and Time.get_unix_time_from_system() < until - 60
func hides() -> bool: return exists() and wanted()
# There is a relay but its password ran out: wait for the feed.
func hold() -> bool: return hides() and not fresh()

func options(stun: Array) -> Dictionary:
	var ice := []
	if not hides():
		for url in stun: ice.append({"urls": [url]})
	if fresh():
		for s in servers: ice.append({"urls": s.urls.duplicate(), "username": s.username, "credential": s.credential})
	return {} if ice.is_empty() else {"iceServers": ice}

static func through(route: String) -> bool: return " typ relay" in route

# What leaves this device: relay routes only, without the address behind them.
func outgoing(sdp: String) -> String: return clean(sdp) if hides() else sdp
# What comes in: nothing that would make this device knock directly.
func incoming(sdp: String) -> String: return clean(sdp) if hides() else sdp

static func clean(sdp: String) -> String:
	var out := []
	for raw in sdp.split("\n"):
		var row := raw.strip_edges()
		if row == "": continue
		if row.begins_with("a=candidate"):
			if not through(row): continue
			var w := Array(row.split(" "))
			for name in ["raddr", "rport"]:
				var at := w.find(name)
				if at >= 0 and at + 1 < w.size(): w[at + 1] = "0.0.0.0" if name == "raddr" else "0"
			row = " ".join(w)
		elif row.begins_with("c=IN "): row = "c=IN IP4 0.0.0.0"
		elif row.begins_with("a=rtcp:"): row = "a=rtcp:9 IN IP4 0.0.0.0"
		elif row.begins_with("o="):
			var w := row.split(" ")
			if w.size() == 6: row = " ".join([w[0], w[1], w[2], "IN", "IP4", "127.0.0.1"])
		out.append(row)
	return "\r\n".join(out) + "\r\n"

static func routes(sdp: String) -> int: return sdp.count(" typ relay")

func word() -> String:
	if not exists(): return "Connections are direct"
	if not wanted(): return "Off: others can see your IP address"
	return "On: nobody you play sees your IP address" if fresh() else "Waiting for the relay"
