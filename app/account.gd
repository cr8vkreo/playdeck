extends Node
# An account, for those who want one: an email and a password that can be set
# anew, so a name, friends, trophies and saves survive a lost computer and
# follow to the next one. Everything works without it.
#
# The service is a Supabase project of the publisher's (tools/accounts). Its
# address and public key come signed in the update feed; with none there, no
# account page exists. Passwords go to the service over TLS and are written
# down nowhere. What is kept here is a ticket that signs this device in again.
signal changed
signal named(who: String)     # the account has this name now
signal arrived(same: bool)    # saves came in; same: we are still the same person
const Bundle = preload("bundle.gd")
const FILE := "user://account.cfg"
const EVERY := 60000          # look for something to send
const LOOK := 600000          # look for something new from elsewhere
const QUIET := "The account service does not answer. Your things stay safe here; try again later."
var server := {}              # {url, key}
var vault
var settings: ConfigFile
var busy_now := func (): return false   # a game or party runs: change nothing under it

var stage := "start"          # start, new, code, in, forgot, pass, pick, drop
var purpose := ""             # what the code is for: "signup" or "recovery"
var word := ""                # what the page has to say
var good := true              # and whether it is good news
var busy := false
var typed := {name = "", email = ""}   # a password never waits here
var was_in := false           # signed in before the code for a new password came
var choice := {}              # the save in the account, when both sides changed

var id := ""
var email := ""
var name_ := ""
var refresh_ := ""
var pass_ := ""
var pass_until := 0
var version := 0              # the newest save we know
var sent := ""                # what ours looked like then
var synced_at := 0            # unix seconds
var syncing := false
var renewing := false
signal renewed
var next_send := 0
var next_look := 0
var claimed := ""             # the last name we asked for

func setup(cfg: ConfigFile, v):
	settings = cfg
	vault = v
	accept(str(cfg.get_value("accounts", "line", "")))
	var f := ConfigFile.new()
	if f.load(FILE) != OK: return
	id = str(f.get_value("account", "id", ""))
	email = str(f.get_value("account", "email", ""))
	name_ = str(f.get_value("account", "name", ""))
	refresh_ = str(f.get_value("account", "ticket", ""))
	version = int(f.get_value("account", "version", 0))
	sent = str(f.get_value("account", "sent", ""))
	synced_at = int(f.get_value("account", "at", 0))
	if refresh_ != "": stage = "in"
	next_look = Time.get_ticks_msec() + 3000

# From the feed. An empty line says: there are no accounts any more.
func accept(signed: String):
	var d := opened(signed)
	server = {}
	if d.get("format") == 1.0 and d.get("kind") == "accounts" and d.get("url") is String and d.get("key") is String:
		if RegEx.create_from_string("^https://[a-z0-9]{10,40}\\.supabase\\.co$").search(d.url): server = {url = d.url, key = d.key}
	var line := signed if exists() else ""
	if settings and settings.get_value("accounts", "line", "") != line:
		settings.set_value("accounts", "line", line)
		preload("keep.gd").save(settings)

func opened(signed: String) -> Dictionary:
	if signed == "" or signed.length() > 8192 or signed.count(".") != 1: return {}
	var data := Marshalls.base64_to_raw(signed.get_slice(".", 0))
	var signature := Marshalls.base64_to_raw(signed.get_slice(".", 1))
	if data.is_empty() or signature.is_empty() or not vault.crypto.verify(HashingContext.HASH_SHA256, vault.sha(data), signature, vault.key): return {}
	var d = JSON.parse_string(data.get_string_from_utf8())
	return d if d is Dictionary else {}

func exists() -> bool: return not server.is_empty()
func inside() -> bool: return refresh_ != ""

# Written straight, not with keep.gd: this must work after a restore, too.
func save():
	if refresh_ == "" and id == "":
		if FileAccess.file_exists(FILE): DirAccess.remove_absolute(FILE)
		return
	var f := ConfigFile.new()
	for x in [["id", id], ["email", email], ["name", name_], ["ticket", refresh_], ["version", version], ["sent", sent], ["at", synced_at]]: f.set_value("account", x[0], x[1])
	if f.save(FILE + ".new") != OK: return
	if OS.get_name() in ["Linux", "macOS"]: FileAccess.set_unix_permissions(FILE + ".new", 384)
	if FileAccess.file_exists(FILE): DirAccess.remove_absolute(FILE)
	DirAccess.rename_absolute(FILE + ".new", FILE)

func forget():
	id = ""
	email = ""
	name_ = ""
	claimed = ""
	refresh_ = ""
	pass_ = ""
	version = 0
	sent = ""
	synced_at = 0
	choice = {}
	save()

func say(text: String, fine := true):
	word = text
	good = fine
	changed.emit()

func turn(to: String, text := "", fine := true):
	stage = to
	say(text, fine)

# ---- Talking to the service ------------------------------------------------

# {code, data, why}: code 0 means nobody answered.
func ask(method: int, path: String, body = null, own := false) -> Dictionary:
	if not exists(): return {code = 0, data = null, why = ""}
	if own and not await renew(): return {code = 401 if refresh_ == "" else 0, data = null, why = ""}
	var headers := PackedStringArray(["apikey: " + server.key, "Content-Type: application/json"])
	if own: headers.append("Authorization: Bearer " + pass_)
	var http := HTTPRequest.new()
	http.timeout = 20.0
	http.body_size_limit = 4 * 1024 * 1024
	http.max_redirects = 0
	add_child(http)
	if http.request(server.url + path, headers, method, JSON.stringify(body) if body != null else "") != OK:
		http.queue_free()
		return {code = 0, data = null, why = ""}
	var got: Array = await http.request_completed
	http.queue_free()
	if got[0] != HTTPRequest.RESULT_SUCCESS: return {code = 0, data = null, why = ""}
	var data = JSON.parse_string(got[3].get_string_from_utf8()) if got[3].size() else null
	return {code = got[1], data = data, why = str(data.get("error_code", data.get("code", ""))) if data is Dictionary else ""}

static func fine(r: Dictionary) -> bool: return r.code >= 200 and r.code < 300

func session(d, keep := true) -> bool:
	if not d is Dictionary or not d.get("access_token") is String or not d.get("refresh_token") is String or not d.get("user") is Dictionary: return false
	var who := str(d.user.get("id", ""))
	if who != id:
		version = 0
		sent = ""
		name_ = ""
	id = who
	email = str(d.user.get("email", ""))
	pass_ = d.access_token
	pass_until = int(Time.get_unix_time_from_system()) + int(d.get("expires_in", 3600))
	refresh_ = d.refresh_token
	if keep: save()
	return true

func renew() -> bool:
	if pass_ != "" and Time.get_unix_time_from_system() < pass_until - 60: return true
	if refresh_ == "": return false
	if renewing:
		await renewed
		return pass_ != ""
	renewing = true
	pass_ = ""
	var r := await ask(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {refresh_token = refresh_})
	if fine(r): session(r.data)
	elif r.code in [400, 401, 403, 404]:
		# Signed out from elsewhere: a new password, or the account is gone.
		var was := email
		refresh_ = ""
		save()
		typed.email = was
		turn("start", "This device was signed out. Sign in again to go on.", false)
	renewing = false
	renewed.emit()
	return pass_ != ""

static func reason(r: Dictionary) -> String:
	if r.code == 0 or r.code >= 500: return QUIET
	match r.why:
		"invalid_credentials": return "That email and password do not belong together."
		"weak_password": return "Pick a longer or less common password."
		"same_password": return "That is your old password. Pick a new one."
		"email_address_invalid", "validation_failed": return "That does not look like an email address."
		"otp_expired": return "That code is wrong or too old."
		"signup_disabled", "email_provider_disabled": return "New accounts are closed right now."
		"email_address_not_authorized": return "Emails are not set up yet, so accounts cannot be opened. Tell whoever makes these games."
		"over_email_send_rate_limit", "over_request_rate_limit": return "Too many tries. Wait a minute, then try again."
		"user_banned": return "This account is closed."
	if r.code == 429: return "Too many tries. Wait a minute, then try again."
	return "That did not work. Try again."

static func looks_like_email(s: String) -> bool:
	return s.length() <= 200 and RegEx.create_from_string("^[^\\s@]+@[^\\s@]+\\.[^\\s@]{2,}$").search(s) != null

static func good_name(s: String) -> bool:
	return RegEx.create_from_string("\\A[A-Za-z0-9][A-Za-z0-9 ._-]{0,16}[A-Za-z0-9]\\z").search(s) != null

# ---- What the page does ----------------------------------------------------
# One thing at a time: the buttons are off while it runs.

func begin() -> bool:
	if busy: return false
	busy = true
	say("One moment…")
	return true

func done(to: String, text := "", ok := true):
	busy = false
	turn(to, text, ok)

func sign_up(who: String, mail: String, password: String):
	who = who.strip_edges()
	mail = mail.strip_edges().to_lower()
	typed = {name = who, email = mail}
	if not good_name(who): return say("A name has 2 to 18 letters, numbers, spaces, dots or dashes.", false)
	if not looks_like_email(mail): return say("That does not look like an email address.", false)
	if password.length() < 8: return say("The password needs at least 8 characters.", false)
	if not begin(): return
	var r := await ask(HTTPClient.METHOD_POST, "/rest/v1/rpc/name_state", {wanted = who})
	if not fine(r): return done(stage, QUIET, false)
	if r.data == "taken": return done(stage, "Somebody has that name already. Pick another one.", false)
	r = await ask(HTTPClient.METHOD_POST, "/auth/v1/signup", {email = mail, password = password})
	if not fine(r): return done(stage, reason(r), false)
	if session(r.data): return await welcome()      # a project that asks for no proof of the email
	purpose = "signup"
	done("code", "We sent a code to %s." % mail)

func sign_in(mail: String, password: String):
	mail = mail.strip_edges().to_lower()
	typed.email = mail
	if not looks_like_email(mail): return say("That does not look like an email address.", false)
	if password == "": return say("Type your password.", false)
	if not begin(): return
	var r := await ask(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password", {email = mail, password = password})
	if r.why == "email_not_confirmed":
		await ask(HTTPClient.METHOD_POST, "/auth/v1/resend", {type = "signup", email = mail})
		purpose = "signup"
		return done("code", "This email still needs its code. We sent a new one to %s." % mail)
	if not fine(r) or not session(r.data): return done(stage, reason(r), false)
	await welcome()

func forgot(mail: String):
	mail = mail.strip_edges().to_lower()
	typed.email = mail
	if not looks_like_email(mail): return say("That does not look like an email address.", false)
	if not begin(): return
	var r := await ask(HTTPClient.METHOD_POST, "/auth/v1/recover", {email = mail})
	if not fine(r): return done(stage, reason(r), false)
	purpose = "recovery"
	done("code", "If %s has an account, a code is on its way there." % mail)

func again():
	if not begin(): return
	var r := await ask(HTTPClient.METHOD_POST, "/auth/v1/resend", {type = "signup", email = typed.email}) if purpose == "signup" else await ask(HTTPClient.METHOD_POST, "/auth/v1/recover", {email = typed.email})
	done("code", "A new code is on its way. Only the newest one works." if fine(r) else reason(r), fine(r))

func give_code(text: String):
	var digits := ""
	for c in text:
		if c >= "0" and c <= "9": digits += c
	if digits.length() < 6: return say("The code has at least 6 numbers.", false)
	if not begin(): return
	was_in = inside()
	var r := await ask(HTTPClient.METHOD_POST, "/auth/v1/verify", {type = purpose, email = typed.email, token = digits.left(10)})
	# With a forgotten password nothing is kept until there is a new one.
	if not fine(r) or not session(r.data, purpose == "signup"): return done("code", reason(r), false)
	if purpose == "recovery": return done("pass", "Pick your new password.")
	await welcome()

func new_password(password: String, twice: String):
	if password.length() < 8: return say("The password needs at least 8 characters.", false)
	if password != twice: return say("Those two are not the same.", false)
	if not begin(): return
	var r := await ask(HTTPClient.METHOD_PUT, "/auth/v1/user", {password = password}, true)
	if not fine(r): return done("pass", reason(r), false)
	save()
	# Whoever was signed in with the old one is not any more.
	await ask(HTTPClient.METHOD_POST, "/auth/v1/logout?scope=others", {}, true)
	await welcome("Your new password works. Other devices were signed out.")

func back():
	if busy: return
	if stage == "pass" and not was_in: forget()
	turn("in" if inside() else "start")

# The page was left. A half-made sign-up waits; everything else starts over.
func left():
	if busy or stage == "pick" or stage == "code" and not inside(): return
	back()

func sign_out():
	if not begin(): return
	await ask(HTTPClient.METHOD_POST, "/auth/v1/logout?scope=local", {}, true)
	typed.email = email
	forget()
	done("start", "Signed out. Everything on this device stays as it is.")

func delete(password: String):
	if password == "": return say("Type your password to delete the account.", false)
	if not begin(): return
	var r := await ask(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password", {email = email, password = password})
	if not fine(r) or not session(r.data): return done("drop", reason(r), false)
	r = await ask(HTTPClient.METHOD_POST, "/rest/v1/rpc/delete_account", {}, true)
	if not fine(r): return done("drop", reason(r), false)
	forget()
	typed = {name = "", email = ""}
	done("start", "The account is deleted, with everything in it. What is on this device stays.")

# Signed in just now.
func welcome(text := "You are signed in."):
	stage = "in"
	var known := version > 0
	var row := await ask(HTTPClient.METHOD_GET, "/rest/v1/profiles?select=name", null, true)
	if fine(row) and row.data is Array and not row.data.is_empty(): name_ = str(row.data[0].get("name", ""))
	claimed = name_
	if name_ == "":
		var r := await claim(typed.name if good_name(typed.name) else str(settings.get_value("friends", "name", "")))
		if r != "free": text += " Your name was taken in the meantime, so pick another one."
	save()
	busy = false
	say(text)
	await sync(not known)

# The name belongs to the account: nobody else can have it.
func claim(wanted: String) -> String:
	if not good_name(wanted): return "bad"
	var r := await ask(HTTPClient.METHOD_POST, "/rest/v1/rpc/claim_name", {wanted = wanted}, true)
	if not fine(r) or not r.data is String: return ""
	claimed = wanted
	if r.data == "free":
		name_ = wanted
		save()
		named.emit(wanted)
	return r.data

func rename(wanted: String):
	wanted = wanted.strip_edges()
	if not good_name(wanted): return say("A name has 2 to 18 letters, numbers, spaces, dots or dashes.", false)
	if not begin(): return
	var r := await claim(wanted)
	done("in", {"free": "Your name is %s, and nobody else can take it." % wanted, "taken": "Somebody has that name already."}.get(r, QUIET), r == "free")

# ---- The save --------------------------------------------------------------

func soon(): next_send = mini(next_send, Time.get_ticks_msec() + 2000)

func _process(_dt):
	if not inside() or not exists() or stage != "in" or busy or syncing or busy_now.call(): return
	var now := Time.get_ticks_msec()
	if now >= next_look: sync()
	elif now >= next_send:
		next_send = now + EVERY
		if Bundle.print_of(settings) != sent: sync()

func device() -> String:
	return {"Linux": "Linux computer", "macOS": "Mac", "Windows": "Windows computer", "Android": "Android device"}.get(OS.get_name(), OS.get_name())

# Compares both sides and moves whichever is newer. If both changed, it asks.
func sync(first := false):
	if syncing or not inside() or not exists(): return
	syncing = true
	next_look = Time.get_ticks_msec() + LOOK
	next_send = Time.get_ticks_msec() + EVERY
	var r := await ask(HTTPClient.METHOD_GET, "/rest/v1/saves?select=version,device,at", null, true)
	if fine(r) and r.data is Array:
		var there: Dictionary = r.data[0] if not r.data.is_empty() and r.data[0] is Dictionary else {}
		var n := int(there.get("version", 0))
		var mine := Bundle.print_of(settings)
		if n == 0: await send(0)
		elif n == version:
			if mine != sent: await send(n)
		elif (not first and mine == sent) or Bundle.empty(settings): await fetch()
		else:
			choice = {version = n, device = str(there.get("device", "")).left(40), at = str(there.get("at", "")).left(16).replace("T", " ")}
			turn("pick")
	syncing = false
	changed.emit()

func send(base: int):
	var body := Bundle.make(settings)
	var mine := Bundle.print_of(settings)
	if body.to_utf8_buffer().size() > Bundle.LARGEST: return say("Your saves are too large for the account. A backup file still works.", false)
	var r := await ask(HTTPClient.METHOD_POST, "/rest/v1/rpc/put_save", {base = base, made_on = device(), body = body}, true)
	if not fine(r) or not (r.data is float or r.data is int): return
	if int(r.data) > 0:
		version = int(r.data)
		sent = mine
		synced_at = int(Time.get_unix_time_from_system())
		save()
	else: next_look = 0          # somebody was faster: look again

func fetch() -> bool:
	var r := await ask(HTTPClient.METHOD_GET, "/rest/v1/saves?select=version,data", null, true)
	if not fine(r) or not r.data is Array or r.data.is_empty() or not r.data[0] is Dictionary: return false
	if busy_now.call():
		next_look = Time.get_ticks_msec() + 5000
		return false
	var b := Bundle.read(r.data[0].get("data"))
	var was: String = settings.get_value("friends", "secret", "")
	var why := Bundle.take(b, settings)
	if why != "":
		say(why, false)
		return false
	version = int(r.data[0].get("version", 0))
	sent = Bundle.print_of(settings)
	synced_at = int(Time.get_unix_time_from_system())
	save()
	arrived.emit(was == settings.get_value("friends", "secret", ""))
	return true

# Both sides had changed: which one goes on?
func pick(from_account: bool):
	if choice.is_empty() or syncing or not begin(): return
	syncing = true
	var n: int = choice.version
	choice = {}
	if from_account:
		var ok := await fetch()
		done("in", "Your things from the account are here." if ok else word if not good else QUIET, ok)
	else:
		version = 0
		await send(n)
		done("in", "Your account has what is on this device now." if version > 0 else QUIET, version > 0)
	syncing = false

# On the way out: a moment to send the last changes.
func last_call():
	if not inside() or not exists() or stage != "in" or busy or syncing or Bundle.print_of(settings) == sent: return
	await sync()

func line() -> String:
	if stage == "pick": return "Pick which save to keep"
	if not inside(): return "Save your progress online"
	return email

func when() -> String:
	if syncing: return "Saving…"
	if synced_at == 0: return "Not saved yet"
	var ago := int(Time.get_unix_time_from_system()) - synced_at
	if ago < 90: return "Saved just now"
	if ago < 5400: return "Saved %d minutes ago" % (ago / 60)
	if ago < 129600: return "Saved %d hours ago" % maxi(1, ago / 3600)
	return "Saved %d days ago" % (ago / 86400)
