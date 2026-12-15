extends Control
## The eight local counters. Ownership, stock and settlement all remain in Trading.
const Design := preload("res://scripts/ui/instruments.gd")
const COLORS := {"Materials":"dfad69","ArmsDealer":"c9cfa0","RandomGoods":"d2a6dd","FoodWest":"e6b668","FoodEast":"afd49c","ApparelArmor":"a4becd","Gunsmith":"df9463","Medical":"94d4c7"}
var shop:String
var accent:Color

func setup(id:String) -> void:
	shop=id
	accent=Color(COLORS.get(shop,"dfad69"))
	custom_minimum_size.y=122
	mouse_filter=MOUSE_FILTER_IGNORE

const ORDER := ["Medical","FoodEast","FoodWest","ApparelArmor","RandomGoods","Materials","Gunsmith","ArmsDealer"]
const MARKS := preload("res://assets/ui/press/counters.svg")

func _draw() -> void:
	if size.x<430:
		return
	var id:=ORDER.find(shop)
	var title:=String(Trading.SHOPS[shop])
	var tally:=str(Trading.stock(shop).size())+" STOCK LINES"
	var plate:=Rect2((id%4)*256,floori(id/4.0)*256,256,256)
	var solid:bool=shop in ["Materials","ApparelArmor","ArmsDealer"]
	var food:bool=shop in ["FoodEast","FoodWest"]
	var offset:=198.0 if solid else 151.0
	var ink:=Color("16191a")
	if solid:
		draw_colored_polygon(PackedVector2Array([Vector2(0,10),Vector2(169,10),Vector2(126,120),Vector2(0,120)]),accent)
		for i in 3:
			var p:=Vector2(137+9*i,119)
			draw_line(p,p+Vector2(43,-108),accent,5,true)
	elif food:
		for i in 3:
			var y:=89+i*8
			var edge:=PackedVector2Array()
			for x in range(150,int(size.x)-240,4):
				edge.append(Vector2(x,y+sin(x*0.055)*2.2))
			draw_polyline(edge,Color(accent,0.55),2,true)
	elif shop=="Medical":
		draw_line(Vector2(151,84),Vector2(625,84),accent,2)
		draw_polyline(PackedVector2Array([Vector2(625,84),Vector2(641,66),Vector2(652,104),Vector2(665,42),Vector2(680,84),Vector2(743,84)]),accent,2,true)
	elif shop=="Gunsmith":
		Design.ruler(self,Rect2(155,96,size.x-404,18),accent,10)
	else:
		var stamp:=Vector2(75,65)
		draw_arc(stamp,59,0.3,TAU-0.37,90,accent,2,true)
		draw_arc(stamp,55,PI*0.5,PI*1.6,64,accent,1,true)
	draw_texture_rect_region(MARKS,Rect2(24,15,98,98),plate,ink if solid else accent)
	draw_string(Design.FACE,Vector2(offset,74 if food else 79),title if food else title.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,53 if food else 59,accent)
	draw_string(Design.MONO,Vector2(size.x-256,59),"LOCAL COUNTER",HORIZONTAL_ALIGNMENT_RIGHT,227,15,Design.PAPER)
	draw_string(Design.MONO,Vector2(size.x-256,87),tally,HORIZONTAL_ALIGNMENT_RIGHT,227,18,accent)
