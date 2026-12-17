extends RefCounted
## The chain advances on returning with a physical record. Recovered entries
## remain in the archive. Only the next dispatch gets a new physical copy.
const CASES := [
	["wo_departures","Cold Reception","G04","Ticketing","Find the last cable manifest at the ticket window."],
	["wo_register","Personnel Records","F01","Twin 03","Follow the handwritten bunk number into staff housing."],
	["wo_dam","Residual Current","H01","Maintenance","Recover the turbine shift report from maintenance."],
	["wo_evidence","Frozen Evidence","C02","Sample intake","West wants the paper trail. Recover the duplicate custody receipt at sample intake."],
	["wo_board","Executive Privilege","A01","Boardroom","Find the directors’ vote in the boardroom."],
	["wo_return","Thermal Signature","D01","Shift desk","Recover the shift sheet from the heat exchange."],
	["wo_containment","Unfinished Business","E01","Operations","Find the operations log left by the duty officer."],
	["wo_cycle","Still Thinking","B3-06","Compute G01","Compare the unattended service record with the last human shift."],
	["wo_observer","Silent Observer","B3-03","Network watch","Recover the last operator's outbound traffic audit."],
	["wo_cost","The Cost of Progress","A01","Continuity","Find the dissenting inspector's submission to continuity planning."]
]
var raid: Raid
var next := -1
var note: RecordNote

func prepare(zone: Zone) -> void:
	raid = zone.get_parent() as Raid
	for i in CASES.size():
		var task: Array = CASES[i]
		if Profile.has_discovery(task[0]):
			zone.discovery_notes[task[0]] = "%s   /   %s" % [task[2],RecordNote.RECORDS[task[0]].title]
			continue
		next = i
		note = _place(zone,task)
		break
	# Guest clients build their own active assignment. The authority also
	# needs its trigger for remote focus rays, even at a different chapter.
	if Coop.authority() and Coop.phase=="loading":
		var placed := [note.record_id] if note else []
		for plan in Coop.plans.values():
			var id: String = plan.get("dispatch","")
			if id=="" or id in placed:
				continue
			for task in CASES:
				if task[0]==id:
					var guest_note := _place(zone,task)
					if guest_note:
						guest_note.hide()
						placed.append(id)
					break

func _place(zone: Zone,task: Array) -> RecordNote:
	for door in zone.bulkheads:
		if door.get_parent().name==task[2] and door.label==task[3]:
			# Inside the room, alongside the latch, clear of the swept leaf.
			var t: Transform3D = door.transform*Transform3D(Basis(Vector3.UP,0.0 if door.inside>0 else PI),
				Vector3(door.width+.85,1.46,door.inside*.155))
			var parent: Node3D = door.get_parent()
			zone.record_at(parent,t,task[0],"board")
			return parent.get_child(-1) as RecordNote
	push_error("Missing dispatch board in "+task[2]+" "+task[3])
	return null

func visible_assignments() -> Array:
	var visible := []
	for i in CASES.size():
		var task: Array = CASES[i]
		var stored := Profile.has_discovery(task[0])
		var read: bool = raid and task[0] in raid.pending_discoveries
		if not stored and i!=next:
			continue
		var progress: String = "Recovered" if stored else ("Extract with this record" if read else task[4])
		visible.push_front({"id":task[0],"title":task[1],"location":task[2],
			"description":"Borealis   /   "+str(task[2])+"   /   "+str(task[3]),
			"state":"Filed" if stored else "Open","objectives":[{"progress":progress}],"actions":[] if stored else ["track"]})
	return visible
