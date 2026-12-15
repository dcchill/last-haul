extends "res://scripts/world/whiteout/fabrication.gd"
## Loading faces, ducts, gable returns and observation bays on the service ends.
func build() -> void:
	_endworks()
	_annex()
	_skyline()

# End bays seen from the other terraces. Stay above the clear service path
# and keep both bridge penetrations unobstructed.
func _endworks() -> void:
	match code:
		"B01":
			turn(Vector3(w,0,0),90)
			cap(-3.9,6.91,1.3,14.28,3.26,FLUTE,.59)
			for x in [-9,-6,-3,0]:
				box(BASE,x,4.89,.78,2.91,3.87,1.73)
				grille(x,4.88,1.7,2.31,2.74)
				m.tube(DARK,Vector3(x,1.48,.16),Vector3(x,3.04,1.51),.126)
			rail(-4.4,7.09,2.68,12.93)
			restore()
		"C01","C02":
			var side := -1 if code=="C01" else 1
			turn(Vector3(w*side,0,0),side*90)
			cap(0,7.93,1.27,12.35,2.73,BASE,.52)
			for x in [-5.36,5.36]:
				box(FLUTE,x,4.86,.57,.84,7.66,1.11)
				box(FIRE,x,5.61,1.17,.29,5.83,.18)
			box(DARK,0,7.12,1.47,8.66,.71,.23)
			label("RESEARCH    /    "+code,0,7.12,1.62,.42)
			restore()
		"C03","G01","G02","G03":
			turn(Vector3(-w,0,0),-90)
			# Motor-house and insulated roller shutter, under a suspended rail.
			var y := 5.91 if code!="G02" else 5.32
			box(BASE,0,y*.5,.37,9.1,y,.32)
			box(FLUTE,0,y*.46,.64,7.23,y*.83,.23)
			for i in 16:
				t.box(ZINC,Vector3(0,(.086+i*.05)*y,.77),Vector3(7.1,.049,.082))
			for x in [-3.74,3.74]:
				box(DARK,x,y*.5,.91,.46,y,.56)
				box(FIRE,x,1.07,1.21,.38,1.82,.093)
				m.tube(DARK,Vector3(x,y,2.82),Vector3(x,h+.14,.12),.143)
			cap(0,y,.91,10.34,4.11)
			box(FIRE,0,y-.56,1.06,8.21,.57,.46)
			label("FREIGHT   /   "+code,0,y-.56,1.32,.39)
			rail(0,y+.14,2.82,10.03)
			restore()
			if code=="G03":
				for x in [3,9,15]:
					plant(x,h+.42,4.56,4.22,1.94,5.68)
					line(m,ZINC,[Vector3(x,h+1.83,2),Vector3(x,h+1.83,-5),Vector3(x,h,-5)],.39)
				box(DARK,-9.8,h+2.76,d+1,8.61,1.93,.24)
				for x in [-13,-6]:
					box(DARK,x,h+1.16,d+.98,.16,2.89,.16)
					m.tube(ZINC,Vector3(x,h+.47,d-1.56),Vector3(x,h+2.74,d+.91),.112)
				label("DISPATCH", -9.8,h+2.76,d+1.16,.97)
		"E01":
			turn(Vector3(-w,0,0),-90)
			box(BASE,0,5.66,.74,22.48,3.51,1.69)
			ribbon(0,5.68,1.64,21.66,1.01,1.27,true)
			cap(0,7.52,1.21,23.17,3.1,CAST,.73)
			for x in [-9,-4,4,9]:
				box(CAST,x,4.78,.92,.42,3.89,1.89)
			label("SECURITY     /     E01",0,4.5,1.65,.54)
			restore()
		"F01","F02","F03","A02":
			turn(Vector3(-w,0,0),-90)
			var count := 3 if code in ["F01","F02"] else 1
			for i in count:
				var mid := 1.89+i*3.6
				ribbon(0,mid,.37,8.83,1.8,1.33)
				cap(0,mid+1.35,.94,9.31,2.08,"wood_dark",.38)
				for x in [-4.53,-1.49,1.49,4.53]:
					box("wood_dark",x,mid,.39,.17,3.82,.86)
				box("wood",0,mid-1.03,.47,9.17,.23,1.04)
			if code=="F03":
				box("wood_dark",0,4.01,.39,10.38,1.33,.75)
				label("DINING    /    F03",0,4.08,.78,.68)
				for j in 6:
					var a := Vector3(-6+j*.33,3,.69)
					m.tube(ZINC,a,a+Vector3.UP*3.3,.109)
			restore()
			if code in ["F01","F02"]:
				for x in ([-12,10] if code=="F01" else [-10,4]):
					plant(x,h+1.42,-1.64,3.14,2.88,3.57,BASE)
					for dx in [-.76,.38]:
						m.cyl(ZINC,Vector3(x+dx,h+4.78,-1.64),.294,1.41,14)
						m.cyl(DARK,Vector3(x+dx,h+5.51,-1.64),.432,.128,14)
				# Snow stops follow the edge of the pitched roof.
				for side in [-1,1]:
					var slope := .422 if code=="F01" else (.65 if side<0 else .155)
					var height := h+1.02+slope
					for j in ceili(w*.46):
						var x := (j+.5)*2*w/ceili(w*.46)-w
						var p := Vector3(x,height-.48,side*(d+1.64))
						t.box(DARK,p,Vector3(.127,1.03,.179))
					m.tube(ZINC,Vector3(-w,height,side*(d+1.64)),Vector3(w,height,side*(d+1.64)),.061)
			if code=="F03":
				for x in [-13,-5,8,14]:
					box("wood_dark",x,3.38,d+1.31,.28,1.71,2.57)
				plant(6,5.21,-1,7.39,3.6,4.21)
				for x in [3.8,6,8.2]:
					m.cyl(ZINC,Vector3(x,9.31,-1),.491,1.93,14)
					m.cyl(DARK,Vector3(x,10.32,-1),.67,.31,14)
		"F04":
			turn(Vector3(w,0,0),90)
			box("metal_white",0,6.24,1.38,16.23,3.86,2.91)
			ribbon(0,6.12,2.91,14.72,2.39,1.86,true)
			cap(0,8.43,1.8,17.02,4.71,"metal_white",.52)
			box("medical_red",0,4.63,2.91,16.21,.27,.13)
			for x in [-7,-3,3,7]:
				m.tube(SKIN,Vector3(x,1.68,.08),Vector3(x,4.39,2.81),.16)
			restore()
			plant(-8,h+.44,3.3,5.6,4.69,6.39,"metal_white")
			box("medical_red",-8,10.97,6.6,3.06,.85,.08)
			box("medical_red",-8,10.97,6.61,.85,3.06,.08)
			beacon(-8,13,3.12,2.83)
		"G04","H05":
			var x := w if code=="G04" else -w
			turn(Vector3(x,0,0),90*signf(x))
			box(FLUTE,0,h-1.88,.92,d*1.72,4.16,2.12)
			ribbon(0,h-1.81,2,d*1.63,2.51,2.81)
			cap(0,h+.64,1.24,d*1.89,3.38,CAST,.54)
			cap(0,h-3.58,1.42,d*1.88,3.98,BASE,.61)
			rail(0,h-3.51,3.22,d*1.83)
			for px in [-d*.72,0,d*.72]:
				m.tube(DARK,Vector3(px,h-6.38,0),Vector3(px,h-4,2.99),.163)
			restore()
			if code=="G04":
				box(DARK,0,h-1.01,d+.36,21.41,1.73,.61)
				label("SOUTH LINE     /     G04",0,h-1.11,d+.72,1.16)
				cap(0,h+.43,d+1,23.38,3,CAST,.54)
				cap(0,5.45,d+1,23.38,3,CAST,.54)
				rail(0,5.59,d+2.27,22.51,FIRE)
		"H01","H02":
			turn(Vector3(-w,0,0),-90)
			cap(0,h+.56,.99,d*2,2.64,BASE,.59)
			for i in 3:
				var x := (i-1)*d*.63
				box(FLUTE,x,h*.53,.56,d*.59,h*.81,.81)
				grille(x,h*.59,1.04,d*.44,h*.51,17)
				for s in [-1,1]:
					box(CAST,x+s*d*.256,h*.49,.99,.49,h*.93,1.31)
				box(FIRE,x,h*.26,1.03,d*.47,.29,.19)
			restore()
			if code=="H02":
				cap(-3,h+1.56,-d-1,24.68,2.72,BASE,.51)
				for x in [-13.5,-7.13,1,6.19]:
					line(m,ZINC,[Vector3(x,h+1.42,-d-1),Vector3(x,h+3,-d-1),Vector3(x,h+3,-4)],.516)
					flange(t,n,Vector3(x,h+3,-d+.69),Vector3.BACK,.526,8)
					box(FLUTE,x,h-.38,-d-.66,3.66,3.27,1.34)

func _annex() -> void:
	match code:
		"C03":
			# The runway returns over the fabrication end. A parked travelling
			# hoist and its hanging block mark the scale of the test pieces.
			turn(Vector3(w,0,0),90)
			for x in [-11,0,11]:
				box(CAST,x,h*.54,.68,.56,h*.91,.96)
				m.tube(DARK,Vector3(x,h-4.16,.91),Vector3(x,h-.47,4.01),.29)
			for y in [h-.55,h+.59]:
				box(FIRE,0,y,3.68,25.17,.27,.621)
			truss(Vector3(-12.34,h-.53,3.68),Vector3(12.34,h-.53,3.68),1.08,14)
			box(DARK,-4.2,h-1.06,3.68,3.38,1.09,1.64)
			m.cyl(ZINC,Vector3(-4.23,h-.97,4.49),.47,1.67,16,Vector3.RIGHT)
			for x in [-4.72,-3.68]:
				t.tube("rubber",Vector3(x,h-1.09,4.39),Vector3(x,5.49,4.39),.044)
			box(FIRE,-4.2,5.38,4.38,1.46,.82,.52,.093)
			m.cyl(DARK,Vector3(-4.2,4.86,4.38),.31,.34,18,Vector3.BACK)
			for x in [-9,4,9]:
				bulkhead(Vector3(x,h-.65,4.03))
			label("C03    /    TEST HALL",5.47,4.19,.55,.94)
			restore()
		"F03","F04":
			var kitchen := code=="F03"
			turn(Vector3(w if kitchen else -w,0,0),90 if kitchen else -90)
			var top := 5.82 if kitchen else 8.37
			box(FLUTE,0,top-.91,.37,16.42,2.28,.79)
			cap(0,top+.46,.72,17.21,2.29)
			for x in [-5,0,5]:
				grille(x,top-.91,.82,4.12,1.54,8)
				m.tube("metal_grey",Vector3(x,top-1.94,.65),Vector3(x,top-2.72,.65),.231)
			if kitchen:
				for x in [-5,5]:
					line(m,ZINC,[Vector3(x,3.34,.59),Vector3(x,3.34,1.43),Vector3(x,7.6,1.43),Vector3(x,7.6,-1.61),Vector3(x,4.51,-1.61)],.42)
					flange(t,n,Vector3(x,5.37,1.43),Vector3.UP,.42)
				box(BASE,0,2.69,.36,6.87,1.29,.58)
				label("KITCHEN",0,2.67,.68,.73)
			else:
				cap(0,4.67,1.21,16.63,2.88,"metal_white",.61)
				rail(0,4.83,2.47,16.13)
				ribbon(0,2.91,.46,11.93,1.68,1.41,true)
				for x in [-7,0,7]:
					bulkhead(Vector3(x,4.34,2.71),true)
			restore()
		"A02","F05":
			var club := code=="F05"
			var span := 14.76 if club else 10.88
			box("wood_dark",0,h+1.54,0,span,3.31,7.21)
			ribbon(0,h+2.34,3.67,span-.27,1.37,1.6)
			cap(0,h+3.44,0,span+1.7,8.64,BASE,.52)
			if club:
				for x in [-6,6]:
					box(CAST,x,6.68,-1.2,.92,5.39,2.03)
					cap(x,9.53,-1.2,1.33,2.43)
			else:
				cap(-4.2,3.74,d+1,15.12,3.06,"wood_dark",.41)
				box(DARK,-7.71,3.47,d+2.71,6.61,1.19,.37)
				label("EIDOLON",-7.71,3.47,d+2.94,.71)
		"E03","E04","F07","C04":
			if code=="E03":
				cap(-2,h+.54,d+1.93,15.1,4.19,BASE,.62)
				for x in [-5,4]:
					m.tube(DARK,Vector3(x,2,.26+d),Vector3(x,4.06,3.92+d),.126)
				truss(Vector3(-7.33,h+.65,d),Vector3(4,h+.65,d),1.33,7)
				box(FLUTE,-1.61,h+1.27,d+.11,9.82,1.09,.16)
				label("BOREALIS     /     ENTRY",-1.6,h+1.26,d+.23,.62)
			elif code=="E04":
				plant(w*.56,h+.51,0,2.93,3.13,6.91,"metal_white")
				for x in [w*.43,w*.68]:
					m.cyl(ZINC,Vector3(x,h+4.06,1.16),.389,1.47,12)
				box(FIRE,0,4.13,d+.57,2*w+.11,.36,.39)
			elif code=="F07":
				for x in [-3.1,-2.13]:
					m.cyl(DARK,Vector3(x,6.34,.11),.339,3.56,14)
					m.cyl(ZINC,Vector3(x,8.19,.11),.499,.17,14)
				cap(0,3.78,d+2.14,w*2+1,4.32,"wood_dark",.32)
			else:
				plant(-6.19,h+.39,1.7,5.83,4.72,6.42,SKIN)
				for j in 4:
					var p := Vector3(-8.35+j*1.45,h+5.73,2.23)
					m.cyl("metal_white",p,.483,1.54,12)
					m.cyl(DARK,p+Vector3.UP*.74,.574,.24,12)
		"G01","G03":
			turn(Vector3(0,0,-d),180)
			var height := h+1.08 if code=="G03" else h+.14
			box(FLUTE,0,height,.196,15.61,2.1,.51)
			for x in [-6,-2,2,6]:
				box(DARK,x,height-1.39,.33,.14,2.72,.18)
				bulkhead(Vector3(x,height+1.05,.64))
			label("EIDOLON    /    "+code,0,height,.51,1.34)
			restore()
		"H05":
			turn(Vector3(w,0,0),90)
			cap(0,h+.46,1.27,d*2+.39,2.96,CAST,.42)
			for x in [-5.86,-3.19]:
				line(m,SKIN,[Vector3(x,2,.28),Vector3(x,2,1.19),Vector3(x,h+1.74,1.19),Vector3(x,h+1.74,-3.62),Vector3(x,h,-3.62)],.418)
				for y in [3.16,5.41,7.63]:
					flange(t,n,Vector3(x,y,1.19),Vector3.UP,.41,8)
			rail(0,h+.55,2.54,d*2,FIRE)
			restore()

func _skyline() -> void:
	match code:
		"H01":
			# Transverse lifting gantry over the three gates. Its legs take
			# bearing on the outboard concrete piers, clear of the walkways.
			turn(Vector3(w,0,0),90)
			for x in [-11.49,11.49]:
				for z in [-2.46,1.15]:
					box(BASE,x,14.15,z,1.34,3.83,1.49)
					box(FIRE,x,18.72,z,.68,6.12,.78)
					box(DARK,x,16.48,z,.99,.44,1.18)
					m.tube(FIRE,Vector3(x,17.7,z),Vector3(x*.69,21.36,z),.28)
				box(FLUTE,x,21.67,-.67,.94,.62,4.51)
			for z in [-2.46,1.15]:
				box(FIRE,0,21.79,z,26.41,1.34,.529)
				box(DARK,0,21.08,z,26.59,.161,.872)
				cap(0,22.56,z,26.67,.76,DARK,.12)
				for i in 9:
					t.box(DARK,Vector3((i-4)*3.07,21.8,z+.29),Vector3(.089,1.39,.132))
			rail(0,22.69,1.44,26,FIRE)
			box(SKIN,-6.7,22.97,-.66,4.72,1.49,4.52)
			cap(-6.7,23.81,-.66,4.94,4.78)
			label("H01   /   INTAKE",1.51,21.8,1.5,.74)
			for x in [-10,0,10]:
				bulkhead(Vector3(x,21,1.46))
			restore()
		"H02":
			# Offset acoustic screens shelter the manifold on the generator side.
			truss(Vector3(-14,h+5.37,d*.55),Vector3(10,h+5.37,d*.55),1.73,12)
			for x in [-13.62,8.81]:
				plant(x,h+.55,.88,3.2,7.42,5.22,BASE)
				m.tube(ZINC,Vector3(x,h+6.34,2.74),Vector3(x,h+5.49,d*.55),.411)
				bulkhead(Vector3(x,h+7.61,3.62))
			cap(-2.59,h+4.91,d*.55,25.24,2.5,DARK,.49)
			rail(-2.59,h+4.97,d*.55+1.16,25.11,FIRE)
			cap(0,h+.18,d+1.49,2*w,3.23,BASE,.66)
			for x in [-15,-7,7,15]:
				m.tube(DARK,Vector3(x,3.13,d+.2),Vector3(x,h-.38,d+2.97),.238)
			box(SKIN,-7.91,h+.89,d+1.44,13.84,1.46,.43)
			label("STANDBY     /     H02",-7.91,h+.94,d+1.68,.84)
		"H05":
			# Short lookout with rake and clerestory at the reservoir shoulder.
			box(CAST,-3.63,h+2.49,-3.1,7.34,4.29,6.23)
			ribbon(-3.58,h+3.53,.04,7.01,1.63,1.39,true)
			box(FIRE,-3.59,h+2.41,.22,7.32,.27,.19)
			var r := Vector3(0,0,-6)
			m.box(BASE,Vector3(-3.57,h+5.34,-2.53),Vector3(10.44,1.21,9.61),0,r)
			m.box(ICE,Vector3(-3.57,h+6.06,-2.53),Vector3(10.52,.23,9.69),0,r)
			for x in [-7.11,-4,-.21]:
				box(DARK,x,h+3.06,.328,.18,3.93,.51)
			beacon(-6.37,h+6.45,-2.77,4.61)
			rail(-3.56,h+.71,1.73,8.42,FIRE)
			# Continue the watch level around the reservoir end. The bridge
			# sits above the crew entrance and carries the two inspection lamps.
			turn(Vector3(-7.34,h,-3.13),-90)
			ribbon(0,3.61,.13,5.63,1.57,1.28,true)
			cap(0,2.52,.72,6.66,2.11,DARK,.29)
			rail(0,2.62,1.67,6.49)
			for x in [-2.37,2.37]:
				m.tube(ZINC,Vector3(x,.46,0),Vector3(x,2.3,1.58),.139)
			restore()
			truss(Vector3(-7.61,h+.61,1.74),Vector3(6.67,h+.61,1.74),1.26,10)
			for x in [-6.38,-1.66,4.51]:
				m.tube(SKIN,Vector3(x,h+.44,3.11),Vector3(x,6.98,d+2.23),.193)
				box(FIRE,x,h+.42,d+1.48,.43,.331,2.79)
				bulkhead(Vector3(x,h+.22,d+2.94),true)
			box(DARK,-.2,4.32,d+2.45,2.12,.72,.153)
			label("H05",-.2,4.32,d+2.538,.49)
		"E01":
			# Upper watch passage between the sealed shaft and guard tower.
			turn(Vector3(0,0,-3.73),0)
			truss(Vector3(-7,h+1.09,0),Vector3(15,h+1.09,0),2.33,11)
			box(FLUTE,2,h+2.38,-.67,19.7,2.37,1.21)
			cap(2,h+3.71,-.74,21.67,2.47,BASE,.35)
			for x in [-4,3,10]:
				box(CAST,x,h+.78,0,.57,1.22,1.77)
				bulkhead(Vector3(x,h+2.89,.19),true)
			restore()
			box(BASE,16.23,12.94,10.86,4.79,6.76,.49)
			label("E01",16.23,13.87,11.14,1.77)
			box(FIRE,16.23,12.24,11.169,4.84,.24,.101)
		"C01","C02":
			# Sheltered approach and the joint with the original lab shell.
			var clinic := code=="C02"
			var plate := "metal_white" if clinic else SKIN
			var span := 12.48 if clinic else 9.31
			var reach := 4.69 if clinic else 3.58
			turn(Vector3(0,0,d),0)
			cap(0,4.32,reach*.52,span,reach+.32,plate,.53)
			for s in [-1,1]:
				var x: float = s*(span*.5-.32)
				m.tube(plate,Vector3(x,3.19,.09),Vector3(x,4.01,reach*.93),.211)
				box(DARK,x,3.42,reach*.51,.36,.61,reach)
				for j in 3:
					t.box(COLD if powered else ZINC,Vector3(x,3.101,.79+j*1.09),Vector3(.133,.064,.81))
				bulkhead(Vector3(x,3.72,reach+.15),true)
			if clinic:
				box("metal_white",0,3.91,reach+.266,span,.71,.092)
				box("medical_red",0,3.65,reach+.343,span,.082,.071)
				box(DARK,0,3.98,reach+.34,6.79,.49,.083)
				label("HELIX     /     CONTROLLED ENTRY",0,3.97,reach+.391,.298,62)
			restore()
		"G03":
			# Dispatch sightline over the loading end. The shaded glass looks
			# down past the dock canopy and returns around the long elevation.
			box(FLUTE,12.8,h+2.21,5.61,14.61,4.23,9.94)
			cap(12.8,h+4.65,5.61,17.37,12.44,BASE,.58)
			ribbon(12.8,h+2.26,10.68,14.41,2.46)
			turn(Vector3(w,0,5.61),90)
			ribbon(0,h+2.26,.22,9.66,2.42,2.1)
			cap(0,h+.72,.47,10.23,2.41,DARK,.36)
			rail(0,h+.87,1.63,10.14,FIRE)
			restore()
			beacon(15,h+4.64,4.72,6.18)
			# Closed weighbridge office. The spanning beam picks up the
			# dispatch gallery on both existing outer columns.
			truss(Vector3(-w+.53,8.06,d+2.16),Vector3(w-.53,8.06,d+2.16),1.65,19)
			for x in [-w+.61,-3.92,3.92,w-.61]:
				box(FIRE,x,7.1,d+2.15,.51,4.83,.59)
				m.tube(DARK,Vector3(x,7.2,d+2.14),Vector3(x,8.18,d+4.43),.171)
				bulkhead(Vector3(x,7.31,d+2.49))
			cap(10.97,10.66,d+.16,17.67,5.75,BASE,.81)
			rail(11.05,10.74,d+2.81,17.29,FIRE)
			for x in [6.04,11.83,16.63]:
				box(SKIN,x,12.47,d-1.88,.29,3.8,1.06)
				m.tube(ZINC,Vector3(x,10.67,d+1.96),Vector3(x,14.34,d-1.67),.128)
			box(FLUTE,11.08,9.72,d+3.09,14.7,1.11,.16)
			label("G03     /     WEIGHBRIDGE",11.08,9.72,d+3.19,.72)
		"F01":
			# Roofed common drying rooms break the long, repeated valley face.
			for x in [-16,15]:
				box(BASE,x,h+1.18,6.58,3.8,2.67,7.88)
				ribbon(x,h+1.39,10.62,3.52,1.42,1.28)
				cap(x,h+2.62,6.71,4.46,9.44,"wood_dark",.44)
		"F03":
			turn(Vector3(0,0,d),0)
			box("wood_dark",-2,5.09,.28,18.49,2.26,3.56)
			cap(-2,6.41,.58,20.29,4.49,BASE,.39)
			ribbon(-2,5.23,2.08,17.69,1.27,1.71)
			for x in [-10.56,-2,6.54]:
				box("wood_dark",x,4.78,2.28,.18,2.67,.43)
				m.tube("wood_dark",Vector3(x,3.04,.09),Vector3(x,4.16,4.93),.161)
				bulkhead(Vector3(x,4.06,5.19))
			for j in 11:
				var x := -10+j*1.57
				m.tube("wood_dark",Vector3(x,6.14,2.46),Vector3(x,4.38,4.71),.095)
			box("brass",-2,4.34,4.92,18.04,.13,.19)
			restore()
		"F04":
			# Tension rods keep the ambulance apron column-free. Separate
			# the intake hood from the clinic's upper strip of patient windows.
			turn(Vector3(-w*.34,0,d),0)
			for x in [-8.04,-3.37,2.74,7.97]:
				m.tube(DARK,Vector3(x,7.69,.11),Vector3(x,4.33,4.61),.087)
				box(ZINC,x,7.67,.24,.31,.41,.29)
				box("medical_red",x,3.96,4.79,.24,.56,.11)
				bulkhead(Vector3(x,4.12,4.86),true)
			box(DARK,-2.76,3.91,4.79,10.44,.599,.144)
			label("F04     /     MEDICAL TRANSFER",-2.76,3.93,4.88,.384,74)
			for x in [-6.3,-1.2]:
				for j in 6:
					t.box("road_line",Vector3(x,-.101,.52+j*.61),Vector3(.108,.013,.478))
			restore()
			turn(Vector3(1,h,3.61),0)
			box("metal_white",0,1.69,0,11.69,2.68,6.44)
			ribbon(0,1.94,3.31,11.49,1.61,1.26,true)
			cap(0,3.23,.77,13.11,8.16,SKIN,.44)
			box("medical_red",0,1.01,3.29,11.71,.18,.22)
			restore()
