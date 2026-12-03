class_name GameLauncher
extends Node
## Launches the active Cataclysm installation (new game or resume last world)
## and monitors the spawned game process until it exits.


## Emitted after the game process has been spawned.
signal game_started
## Emitted after the monitored game process has exited.
signal game_exited

var _running_pid: int = -1
var _killed: bool = false

@onready var _poll_timer: Timer = $PollTimer


## Returns the name of the last played world if lastworld.json is valid and the world directory
## still exists in the save directory, or an empty string otherwise.
func get_last_world() -> String:
	var lastworld := Paths.config.path_join("lastworld.json")
	if not FileAccess.file_exists(lastworld):
		return ""
	var info: Variant = Helpers.load_json_file(lastworld)
	if not (info is Dictionary):
		return ""
	var raw_name: Variant = info.get("world_name")
	if not (raw_name is String):
		return ""
	var world_name := raw_name as String
	if world_name.is_empty():
		return ""
	if not DirAccess.dir_exists_absolute(Paths.savegames.path_join(world_name)):
		return ""
	return world_name


## Spawns the active game executable with [code]--userdir[/code] (and optional [code]--world[/code]),
## returning true if the process was started.
func launch(world: String = "") -> bool:
	var params := ["--userdir", Paths.userdata + "/"]
	if not world.is_empty():
		params.append_array(["--world", world])
	
	var exe_path := ""
	match OS.get_name():
		"Linux":
			exe_path = Paths.game_dir.path_join("cataclysm-launcher")
		"Windows":
			var matches := FS.list_dir(Paths.game_dir, false, "(?i).*cataclysm.*\\.exe$")
			Status.post(str(matches), Enums.MSG_DEBUG)
			if not matches.is_empty():
				exe_path = Paths.game_dir.path_join(matches[0])
				params.append_array(["--basepath", Paths.game_dir + "/"])
		_:
			return false
	
	var pid := -1
	if not exe_path.is_empty() and FileAccess.file_exists(exe_path):
		pid = OS.create_process(exe_path, params, false)
	
	if pid == -1:
		Status.post(tr("msg_game_launch_failed") % _get_active_game_info(), Enums.MSG_ERROR)
		Status.post("Executable: %s | Args: %s" % [exe_path if not exe_path.is_empty() else "(not found)", params], Enums.MSG_DEBUG)
		return false
	
	_running_pid = pid
	_killed = false
	_poll_timer.start()
	Status.post(tr("msg_game_launched") % _get_active_game_info())
	game_started.emit()
	return true


## Forcefully terminates the running game process, returning true if the kill request succeeded.
func kill() -> bool:
	if _running_pid == -1:
		return false
	if not OS.is_process_running(_running_pid):
		_on_poll_timer_timeout()
		return false
	var err := OS.kill(_running_pid)
	if err != OK:
		Status.post(tr("msg_game_kill_failed") % err, Enums.MSG_ERROR)
		return false
	_killed = true
	return true


func _get_active_game_info() -> Array[String]:
	var game := Settings.read("game") as String
	var game_title := GameRegistry.get_title(game)
	var active_install := Settings.read("active_install_" + game) as String
	return [game_title, active_install]


func _on_poll_timer_timeout() -> void:
	if OS.is_process_running(_running_pid):
		return
	
	var exit_code := OS.get_process_exit_code(_running_pid)
	_running_pid = -1
	_poll_timer.stop()
	
	if _killed:
		Status.post(tr("msg_game_killed"))
	elif exit_code == 0:
		Status.post(tr("msg_game_exited"))
	else:
		Status.post(tr("msg_game_exited_error") % exit_code, Enums.MSG_WARN)
	
	game_exited.emit()
