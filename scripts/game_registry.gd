class_name GameRegistry
extends RefCounted
## Central registry of supported Cataclysm games loaded from res://data/games.json.

const _GAMES_PATH := "res://data/games.json"

static var _games: Array[Dictionary] = []
static var _loaded := false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	
	var f := FileAccess.open(_GAMES_PATH, FileAccess.READ)
	if f == null:
		push_error("Failed to open %s (error %d)" % [_GAMES_PATH, FileAccess.get_open_error()])
		return
	
	var json := JSON.new()
	var err := json.parse(f.get_as_text())
	f.close()
	if err != OK or not (json.data is Array):
		push_error("Failed to parse %s: %s" % [_GAMES_PATH, json.get_error_message()])
		return
	
	for entry in json.data:
		if entry is Dictionary and "id" in entry:
			_games.append(entry)


## Returns game definition dictionaries in display order, optionally excluding extra forks.
static func get_games(include_extras: bool = true) -> Array[Dictionary]:
	_ensure_loaded()
	if include_extras:
		return _games
	var visible: Array[Dictionary] = []
	for game in _games:
		if not (game.get("is_extra", false) as bool):
			visible.append(game)
	return visible


## Returns true if the given game ID is marked as an extra fork.
static func is_extra(game_id: String) -> bool:
	return get_game(game_id).get("is_extra", false) as bool


## Returns the ordered list of all supported game IDs (e.g. "dda", "bn").
static func get_ids() -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for game in _games:
		ids.append(game["id"] as String)
	return ids


## Returns true if the given game ID exists in the registry.
static func has_game(game_id: String) -> bool:
	return index_of(game_id) >= 0


## Returns the metadata dictionary for a game ID, or an empty dictionary if not found.
static func get_game(game_id: String) -> Dictionary:
	_ensure_loaded()
	for game in _games:
		if game["id"] == game_id:
			return game
	return {}


## Returns the 0-based index of a game ID in the registry, or -1 if not found.
static func index_of(game_id: String) -> int:
	_ensure_loaded()
	for i in _games.size():
		if _games[i]["id"] == game_id:
			return i
	return -1


## Returns the full display title for a game ID.
static func get_title(game_id: String) -> String:
	var game := get_game(game_id)
	return game.get("title", "{BUG!!}") as String


## Returns the translation key for a game's description text.
static func get_desc_key(game_id: String) -> String:
	var game := get_game(game_id)
	return game.get("desc_key", "") as String


## Returns the translation key for a game's "fetching releases" status message.
static func get_fetch_msg_key(game_id: String) -> String:
	var game := get_game(game_id)
	return game.get("fetch_msg_key", "") as String


## Returns all stable and experimental release keys across every registered game.
static func get_all_release_keys() -> Array[String]:
	var keys: Array[String] = []
	for game_id in get_ids():
		keys.append(game_id + "-stable")
		keys.append(game_id + "-experimental")
	return keys
