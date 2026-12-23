extends RefCounted
## One writable session per local profile. A non-empty directory is published
## atomically. Stale takeover renames the exact old token, so only one waiter wins.
var directory := ""
var token := ""

static func writer_alive(pid: int) -> bool:
	if pid == OS.get_process_id():
		return true
	# Godot on Linux only tracks child processes. Independent game sessions
	# are peers. Refuse takeover when the process directory is unavailable.
	if OS.get_name() == "Linux":
		return not DirAccess.dir_exists_absolute("/proc/self") or DirAccess.dir_exists_absolute("/proc/%d" % pid)
	return OS.is_process_running(pid)

func acquire(path: String) -> bool:
	var target := ProjectSettings.globalize_path(path)+".playing"
	if target==directory:
		return FileAccess.file_exists(directory+"/"+token)
	release()
	var candidate := "%d-%s" % [OS.get_process_id(),Crypto.new().generate_random_bytes(12).hex_encode()]
	if DirAccess.dir_exists_absolute(target):
		var entries := DirAccess.get_files_at(target)
		if entries.size()!=1:
			return false
		var old := entries[0]
		var pid := old.get_slice("-",0).to_int()
		if pid<=0 or writer_alive(pid) or DirAccess.rename_absolute(target+"/"+old,target+"/"+candidate)!=OK:
			return false
	else:
		var tmp := target+"-"+candidate
		if DirAccess.make_dir_absolute(tmp)!=OK:
			return false
		var file := FileAccess.open(tmp+"/"+candidate,FileAccess.WRITE)
		if not file:
			DirAccess.remove_absolute(tmp)
			return false
		file.close()
		if DirAccess.rename_absolute(tmp,target)!=OK:
			DirAccess.remove_absolute(tmp+"/"+candidate)
			DirAccess.remove_absolute(tmp)
			return false
	directory = target
	token = candidate
	return true

func release() -> void:
	if directory!="" and DirAccess.remove_absolute(directory+"/"+token)==OK:
		DirAccess.remove_absolute(directory)
	directory = ""
	token = ""
