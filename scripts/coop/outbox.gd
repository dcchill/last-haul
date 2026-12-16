extends RefCounted
## A bounded delivery cache. Lookup requires the existing connection secret,
## platform identity and raid nonce. No player profile or raw token on disk.
const LIMIT := 48
var rows := {}
var file := ""

func open(path: String) -> bool:
	var next := ProjectSettings.globalize_path(path)+".outcomes"
	if file==next:
		return true
	rows.clear()
	if FileAccess.file_exists(next):
		var obj = JSON.parse_string(FileAccess.get_file_as_string(next))
		if not obj is Dictionary or not obj.get("data") is String or obj.data.sha256_text()!=obj.get("sum"):
			return false
		var saved = JSON.parse_string(obj.data)
		if not saved is Dictionary or saved.get("version")!=1 or not saved.get("rows") is Dictionary:
			return false
		rows = saved.rows
	file = next
	return true

func _key(raid: String, account: String, token: String) -> String:
	return (raid+"/"+account+"/"+token).sha256_text()

func get_receipt(raid: String, account: String, token: String) -> Dictionary:
	return rows.get(_key(raid,account,token),{}).duplicate(true)

func remember(account: String, token: String, packet: Dictionary) -> bool:
	var key := _key(packet.raid,account,token)
	if rows.has(key):
		return false
	while rows.size()>=LIMIT:
		rows.erase(rows.keys()[0])
	rows[key] = packet.duplicate(true)
	return _save()

func confirm(raid: String, slot: String) -> bool:
	var dirty := false
	for row in rows.values():
		if row.raid==raid and slot not in row.proofs:
			row.proofs.append(slot)
			dirty = true
	return not dirty or _save()

func _save() -> bool:
	var output := FileAccess.open(file+".tmp",FileAccess.WRITE)
	if not output:
		return false
	var data := JSON.stringify({"version":1,"rows":rows},"",false,true)
	output.store_string(JSON.stringify({"data":data,"sum":data.sha256_text()}))
	output.flush()
	var ok := output.get_error()==OK
	output.close()
	return ok and DirAccess.rename_absolute(file+".tmp",file)==OK
