extends ZoneOutdoor
## Local lighting rig for the isolated lot. Use normal ZoneGrade room changes.
func light_site() -> void:
	if DisplayServer.get_name() == "headless":
		return
	area_ambience_enabled = true
	atmosphere = Regional.new(Regional.COVE,conditions)
	_environment()
	if "puas-capture" in OS.get_cmdline_user_args():
		get_node("DayCycle").set_process(false)

