extends RefCounted

const SUPABASE_URL: String = "https://peueggwkfyxcknqprovu.supabase.co"
const SUPABASE_KEY: String = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBldWVnZ3drZnl4Y2tucXByb3Z1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc4NzgyNzQsImV4cCI6MjA5MzQ1NDI3NH0.CleUppT1Kuw2PWEU0szVXtlvy7UBJLO0eW-xtNDRp2g"
const TABLE: String    = "leaderboard"
const META_TABLE: String = "leaderboard_meta"
const FETCH_LIMIT: int = 10

static func is_configured() -> bool:
	return SUPABASE_URL.begins_with("https://") and SUPABASE_KEY.length() > 20

static func _headers() -> PackedStringArray:
	return [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + SUPABASE_KEY,
	]

# Fetches top entries. Reset is managed server-side via pg_cron.
# callback(entries: Array[Dictionary]) — each dict has player_name, char_icon, rooms
static func fetch(node: Node, callback: Callable) -> void:
	if not is_configured():
		callback.call([])
		return

	var url: String = "%s/rest/v1/%s?select=player_name,char_icon,rooms&order=rooms.desc&limit=%d" % [
		SUPABASE_URL, TABLE, FETCH_LIMIT
	]
	var http: HTTPRequest = HTTPRequest.new()
	node.add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if code != 200:
			callback.call([])
			return
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		callback.call(parsed if parsed is Array else [])
	)
	http.request(url, _headers())

# Fetches next_reset from leaderboard_meta.
# callback(unix_timestamp: int) — 0 if unavailable
static func fetch_next_reset(node: Node, callback: Callable) -> void:
	if not is_configured():
		callback.call(0)
		return

	var url: String = "%s/rest/v1/%s?select=next_reset&id=eq.1" % [SUPABASE_URL, META_TABLE]
	var http: HTTPRequest = HTTPRequest.new()
	node.add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if code != 200:
			callback.call(0)
			return
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Array and not parsed.is_empty():
			var ts_str: String = parsed[0].get("next_reset", "")
			var ts: Dictionary = Time.get_datetime_dict_from_datetime_string(ts_str.substr(0, 19), false)
			callback.call(int(Time.get_unix_time_from_datetime_dict(ts)))
		else:
			callback.call(0)
	)
	http.request(url, _headers())

# Submits a new entry. callback(ok: bool) is optional.
static func submit(node: Node, player_name: String, char_icon: String, rooms: int, callback: Callable = Callable()) -> void:
	if not is_configured():
		if callback.is_valid():
			callback.call(false)
		return

	var body: String = JSON.stringify({
		"player_name": player_name,
		"char_icon": char_icon,
		"rooms": rooms,
	})
	var http: HTTPRequest = HTTPRequest.new()
	node.add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _hdrs: PackedStringArray, _body: PackedByteArray) -> void:
		http.queue_free()
		if callback.is_valid():
			callback.call(code in [200, 201])
	)
	var post_headers: PackedStringArray = _headers()
	post_headers.append("Content-Type: application/json")
	post_headers.append("Prefer: return=minimal")
	http.request("%s/rest/v1/%s" % [SUPABASE_URL, TABLE], post_headers, HTTPClient.METHOD_POST, body)
