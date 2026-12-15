extends Control
## Small-scale layout studies. No live controls or save state.
const D := preload("res://scripts/ui/instruments.gd")
const CLOTH := preload("res://assets/ui/press/cloth.png")
const XR := preload("res://assets/ui/press/scan.png")
const TYPE := preload("res://assets/ui/haul.svg")
const A := Color("efad54")
const W := Color("e2ded0")
const K := Color("101212")
const S := Color("d5899b")
const DIM := Color("939c8d")
const PAGES := [
	["Launch","Field","Inventory"],["HELIX","Dossier","Outcome"],
	["Trader","Construction","Garage"],["Personnel","Market","HUD"],
	["Navigation","Medical","Settings"],["Archive","Hardware","Signals"]
]
var page := 0

func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	for i in PAGES.size():
		page=i
		queue_redraw()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("sheet%d.jpg"%i),0.94)
	get_tree().quit()

func type_at(p:Vector2,s:String,f:=14,col:=W) -> void:
	draw_string(D.FACE if f>=14 else D.MONO,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,f,col)

func lines(x:int,y:int,w:int,n:=4,col:=DIM) -> void:
	for i in n:
		var p := Vector2(x,y+i*10)
		draw_line(p,p+Vector2(w*((i*3+2)%5*0.09+0.6),0),col,2)

func kit(x:int,y:int,cols:int,rows:int,step:=18) -> void:
	for i in cols*rows:
		var p := Vector2(x+(i%cols)*step,y+floori(i/float(cols))*step)
		draw_line(p,p+Vector2(step-3,0),DIM)
		draw_line(p,p+Vector2(0,step-3),Color(DIM,0.45))
		if i%5==0:
			draw_texture_rect(ItemIcons.large("med_bandage"),Rect2(p,Vector2(step,step)),false)

func art(x:int,y:int,h:int,col:=W) -> void:
	draw_texture_rect(XR,Rect2(x,y,h*0.66,h),false,col)

func rose(p:Vector2,r:int,c:Color) -> void:
	for i in 3:
		draw_arc(p,r-i*9,-2.7,1.4+i*0.5,48,Color(c,0.6),1.2,true)
	for i in 40:
		var dir := Vector2.from_angle(-2.7+i*0.12)
		draw_line(p+dir*r,p+dir*(r+(9 if i%5==0 else 3)),c)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("363633"))
	for row in 3:
		for j in 3:
			draw_set_transform(Vector2(j*426+5,row*240+5))
			draw_texture_rect(CLOTH,Rect2(0,0,416,230),false)
			var id:String = PAGES[page][row]
			type_at(Vector2(12,18),["A","B","C"][j]+"   "+id.to_upper(),11,A)
			sketch(id,j)

func sketch(id:String,j:int) -> void:
	var x:int = [22,146,262][j]
	match id:
		"Launch":
			draw_texture_rect(TYPE,[Rect2(20,54,320,58),Rect2(38,63,122,24),Rect2(140,147,258,48)][j],false)
			if j==1:
				rose(Vector2(277,97),58,A)
			for i in 5:
				type_at(Vector2(20+i*80,207) if j==0 else Vector2(40,116+i*19) if j==1 else Vector2(20,64+i*26),["Resume","Begin","Settings","Credits","Exit"][i],17 if i==0 else 13,A if i==0 else W)
		"Field":
			var pos := Vector2(x+46,105)
			if j==1:
				rose(pos,59,A)
			else:
				D.emblem(self,"FIELD",Vector2(x,60),88,A)
				draw_set_transform(Vector2(j*426+5,245))
			for i in 12:
				var p := Vector2(162+i%2*114,49+27*floori(i/2.0)) if j==0 else pos+Vector2.from_angle(i*PI/6)*Vector2(156,84) if j==1 else Vector2(18+i%3*76,52+floori(i/3.0)*43)
				draw_circle(p,6 if j!=2 else 12,W)
				lines(p.x+14,p.y,62 if j==0 else 42,1)
			type_at(Vector2(18,218),"HOME    INVENTORY   MAP    MEDICAL",11)
		"Inventory":
			if j==0:
				art(6,50,158)
				kit(134,46,5,8)
				kit(242,46,5,8)
				lines(347,53,65,10)
			elif j==1:
				kit(22,44,12,6,21)
				kit(22,181,12,1,21)
				art(284,34,154)
			else:
				kit(16,40,6,7,21)
				art(150,52,160)
				kit(272,40,6,7,21)
		"HELIX","Medical","Personnel":
			art(x,20,202,S if id=="HELIX" else W)
			var a := 175 if j==0 else 19
			type_at(Vector2(a,61),id.to_upper(),26,S if id=="HELIX" else W)
			if id=="HELIX":
				for k in 8:
					var q := Vector2(a+floori(k/4.0)*110,86+k%4*32)
					for t in 3:
						draw_circle(q+Vector2(t*23,0),7,S)
					draw_line(q,Vector2(x+68,45+k*16),Color(S,0.3))
			else:
				lines(a,92,111,5)
				type_at(Vector2(a,183),"01  /  08" if id=="Personnel" else "100 %",34,A)
			if j==1:
				lines(301,42,96,9)
		"Dossier","Navigation","Outcome":
			var ctl := Vector2(x+52,119)
			rose(ctl,67,A)
			var a := 202 if j==0 else 16
			var label := "EXTRACTED" if id=="Outcome" else "EVERGLADES"
			type_at(Vector2(a,73 if j!=1 else 181),label,32 if j!=1 else 49,A)
			lines(a,94 if j!=1 else 39,164 if j!=1 else 94,7)
			type_at(Vector2(a,205),"06:52    /    01",16)
			if j==1: lines(290,39,100,6)
		"Trader","Market","Archive":
			var color := D.ICE if id=="Archive" else A
			var label := {"Trader":"MEDICAL","Market":"deCay","Archive":"EIDOLON"}[id] as String
			if j==0:
				draw_colored_polygon(PackedVector2Array([Vector2(0,26),Vector2(151,26),Vector2(109,230),Vector2(0,230)]),color)
				type_at(Vector2(11,77),label,23,K)
				D.emblem(self,"BUILD",Vector2(15,101),61,K)
				draw_set_transform(Vector2(5,5+240*PAGES[page].find(id)))
				lines(172,46,190,15)
			elif j==1:
				type_at(Vector2(39,88),label,56,color)
				lines(31,117,178,8)
				lines(224,117,164,8)
				rose(Vector2(344,64),32,color)
			else:
				type_at(Vector2(22,66),label,24)
				kit(22,80,4,3,42)
				lines(232,35,148,16)
		"Garage","Construction","Hardware":
			var main := Vector2(x+62,114)
			rose(main,66,D.ICE)
			draw_texture_rect(ItemIcons.large("med_bandage"),Rect2(main-Vector2(66,66),Vector2(132,132)),false)
			if j==0: lines(196,55,176,14)
			elif j==1:
				lines(22,55,98,14)
				lines(310,55,92,14)
			else: kit(14,44,5,4,42)
		"HUD":
			var h := [31,201,179][j] as int
			rose(Vector2(208,118),28,Color(W,0.26))
			type_at(Vector2(168,35),"W    NW    N",12)
			type_at(Vector2(x,h)," + 100",16,W)
			lines(x,h+6,77,1)
		"Settings","Signals":
			type_at(Vector2(x,70),"SYSTEM" if id=="Settings" else "NETWORK",30,D.ICE)
			if j!=1: lines(x,98,112,4)
			lines(196 if j==0 else 31,97 if j==1 else 42,322 if j==1 else 178,9 if j==1 else 16)
