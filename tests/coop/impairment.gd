extends RefCounted
## Deterministic inbound post-ENet impairment on transient traffic only.
## The two endpoints each add half the requested nominal RTT.
const RTT := [0,50,100,150,200,350]
const LOSS := [0,1,3,5]
var pending := []
var rng := RandomNumberGenerator.new()
var began := -1
var received := 0
var lost := 0
var delayed := 0
var high := 0
var cases := {}
var burst := false
var max_age := 0
var _last := 0
var _window := 0
var _quota := 0

func _init(host: bool) -> void:
	rng.seed = 28291 if host else 55634

func intercept(id: int, msg: Dictionary, deliver: Callable) -> void:
	if msg.op not in ["input","frame","visible"]:
		deliver.call(id,msg)
		return
	var now := Time.get_ticks_msec()
	if began < 0:
		began = now
	var age := now-began
	max_age = age
	var index := mini(age/1000,23)
	cases[index] = true
	received += 1
	var blocked := age>=24000 and age<24800
	if blocked:
		burst = true
	if now>_window:
		_window = now+1000
		_quota = 14500
	_quota -= JSON.stringify(msg).length()
	if blocked or _quota<0 or rng.randf()*100.0<LOSS[index%4] or pending.size()>=128:
		lost += 1
		return
	var delay := maxi(0,int(RTT[index/4])/2 + rng.randi_range(-21,21))
	if delay>0:
		delayed += 1
	pending.append([now+delay,id,msg,deliver])
	high = maxi(high,pending.size())

func drain() -> void:
	var now := Time.get_ticks_msec()
	for packet in pending.duplicate():
		if packet[0] <= now:
			pending.erase(packet)
			packet[3].call(packet[1],packet[2])

func report() -> Dictionary:
	return {"received":received,"lost":lost,"delayed":delayed,"peak_queue":high,"cases":cases.size(),"burst":burst}
