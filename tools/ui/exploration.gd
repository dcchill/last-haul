extends Control
## Art studies only. These sheets never own input or appear in live screens.
const D := preload("res://scripts/ui/instruments.gd")
const WORD := preload("res://assets/ui/haul.svg")
const ROSE := Color("f29db1")
var study: String

func setup(parent: Node, id: String) -> void:
	study = id
	mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 100

func caption(x:float, y:float, copy:String, px:=23, color:=D.PAPER, display:=false) -> void:
	draw_string(D.FACE if display else D.MONO,Vector2(x,y),copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	var frame := Rect2(Vector2.ZERO,size)
	match study:
		"title":
			draw_rect(Rect2(0,size.y-208,size.x,208),Color("050909e8"))
			var x := size.x-494
			draw_texture_rect(WORD,Rect2(x,size.y-176,446,80),false)
			D.ruler(self,Rect2(x,size.y-60,444,15),D.GOLD)
			for i in 5:
				var b := Rect2(28+i*146,size.y-156,136,116)
				draw_rect(b,D.GOLD if i==0 else Color("263330"))
				caption(b.position.x+12,b.position.y+28,"0%d"%(i+1),16,D.INK if i==0 else D.GOLD)
				caption(b.position.x+12,b.end.y-16,["RESUME","NEW FILE","OPTIONS","CREDITS","EXIT"][i],21,D.INK if i==0 else D.PAPER,true)
		"hud":
			var at := Vector2(size.x*0.5,0)
			D.plate(self,Rect2(at-Vector2(288,30),Vector2(576,110)),Color("101914dd"),D.PAPER,40)
			for i in 10:
				draw_rect(Rect2(at+Vector2(-258+i*13,32),Vector2(10,18)),D.ICE)
			caption(at.x-110,51,"100",28,D.ICE,true)
			caption(at.x-48,48,"NW  N  NE",19)
			D.ruler(self,Rect2(at.x-48,12,98,9),D.GOLD,10)
			caption(at.x+78,50,"FIELD   /   F5",19,D.GOLD)
		"inventory":
			draw_rect(frame,D.INK)
			draw_rect(Rect2(0,0,78,size.y),D.GOLD)
			D.emblem(self,"FIELD",Vector2(17,26),44,D.INK)
			for i in 7:
				caption(22,140+78*i,"%02d"%(i+1),25,D.INK)
			caption(106,62,"CARGO   /   TRANSFER",38,D.GOLD,true)
			for i in 2:
				var x := 110+i*620
				caption(x,118,["01   CARRIED","02   LOCAL STORAGE"][i])
				for j in 50:
					draw_rect(Rect2(x+j%10*58,140+floori(j/10.0)*58,56,56),Color("2b3834"))
				D.bracket(self,Rect2(x-5,134,588,300),D.PAPER)
			caption(112,485,"WORN EQUIPMENT",21,D.ICE)
			for i in 10:
				draw_rect(Rect2(110+i*120,506,112,88),Color("1d2827"))
			var n := 0
			for stack in Profile.loadout.all_stacks_flat():
				var icon := ItemIcons.large(stack.id)
				if icon:
					draw_texture_rect(icon,Rect2(133+n%10*120,512,76,76),false)
				n += 1
				if n==10: break
			draw_rect(Rect2(80,622,1280,178),Color("1d2827"))
			caption(110,694,"01   /   "+ItemDB.display_name(Profile.loadout.all_stacks_flat()[0].id),32,D.PAPER,true)
			caption(110,748,"INSPECT       ROTATE       CLOSE",20,D.GOLD)
		"helix":
			draw_rect(frame,Color("130f1e"))
			var center := Vector2(size.x*0.305,size.y*0.5)
			draw_set_transform(center*0.075,0,Vector2.ONE*0.925)
			for i in 3:
				draw_arc(center,138+i*94,0,TAU,144,Color("71586b"),1.8,true)
			for i in 8:
				var axis := Vector2.RIGHT.rotated(i*TAU/8)
				draw_line(center+axis*118,center+axis*354,ROSE,2)
				for j in 3:
					var mid := center+axis*(138+j*94)
					draw_circle(mid,28,D.INK)
					draw_circle(mid,28,ROSE,false,2,true)
					caption(mid.x-6,mid.y+6,str(j+1),19)
			caption(center.x-60,center.y+12,"HELIX",44,ROSE,true)
			draw_set_transform(Vector2.ZERO)
			var x := size.x*0.62
			draw_rect(Rect2(x,0,size.x-x,size.y),Color("e5e6df"))
			D.emblem(self,"EIDOLON",Vector2(x+44,84),56,D.INK)
			caption(x+44,240,"ADAPTATIONS",42,D.INK,true)
			for i in 8:
				caption(x+44,320+54*i,["Overdrive","Hyperawareness","Reinforcement","Recovery","Cold adaptation","Heat tolerance","Metabolic surge","Heat dissipation"][i],25,D.INK)
		"board":
			draw_rect(frame,Color("0f1515"))
			var k:=minf(size.x/1410.0,size.y/852.0)
			var origin:=(size-Vector2(1410,852)*k)*0.5
			draw_set_transform(origin,0,Vector2.ONE*k)
			draw_texture_rect(WORD,Rect2(52,48,440,78),false)
			caption(554,84,"GRAPHICS   /   MATERIAL AND MOTION",30,D.PAPER,true)
			caption(554,125,"IBM Plex Mono    0 1 2 3 4 5 6 7 8 9    Chakra Petch",21,D.GOLD)
			var names := ["Personal quarters","FIELD OS","Eidolon","HELIX","deCay","Bunker","Garage","Trading post"]
			var notes := ["Focus   /   room tone","Refresh   /   relay","Scan   /   carrier","Pulse   /   tissue","Step   /   modem","Index   /   switch","Orbit   /   detent","Stamp   /   counter"]
			for i in names.size():
				var x := 52+(i%2)*690
				var y := 174+floori(i/2.0)*165
				var color:Color = [D.PAPER,D.GOLD,D.ICE,ROSE,D.accent("deCay"),D.RUST,D.ICE,D.accent("Medical")][i]
				draw_line(Vector2(x,y),Vector2(x+630,y),Color(D.PAPER,0.24),1)
				D.emblem(self,["HAUL","FIELD","EIDOLON","EIDOLON","FIELD","BUILD","BUILD","BUILD"][i],origin+Vector2(x+32,y+36)*k,64*k,color)
				draw_set_transform(origin,0,Vector2.ONE*k)
				caption(x+134,y+60,names[i].to_upper(),32,color,true)
				caption(x+134,y+102,notes[i],21)
				D.ruler(self,Rect2(x+494,y+48,116,26),color,8)
