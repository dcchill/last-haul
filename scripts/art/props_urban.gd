@tool
class_name PropsUrban
extends RefCounted
## Prop catalog for the Outbreak Perimeter: homes, streets, offices, retail,
## hospital dressing and grounds. Same conventions as Props: the prop's front
## faces +Z, collision boxes are [center, size, (rot_deg)], `info` carries the
## surface, penetration resistance and shadow flag. Returns false for unknown kinds.

static func draw(kind: String, mk: MeshKit, cols: Array, info: Dictionary) -> bool:
	match kind:
		# ---------------------------------------------------------- residential
		"sofa":
			_sofa(mk, 2.0, "fabric_grey")
			cols.append([Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 0.9)])
			info.surface = "wood"
			info.pen = 6.0
		"sofa_red":
			_sofa(mk, 2.0, "fabric_red")
			cols.append([Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 0.9)])
			info.surface = "wood"
			info.pen = 6.0
		"armchair":
			_sofa(mk, 0.95, "fabric_green")
			cols.append([Vector3(0, 0.4, 0), Vector3(0.95, 0.8, 0.9)])
			info.surface = "wood"
			info.pen = 6.0
		"coffee_table":
			mk.box("wood", Vector3(0, 0.4, 0), Vector3(1.1, 0.05, 0.6), 0.01)
			for x in [-0.48, 0.48]:
				for z in [-0.24, 0.24]:
					mk.box("wood_dark", Vector3(x, 0.19, z), Vector3(0.05, 0.38, 0.05))
			mk.box("paper", Vector3(0.2, 0.43, 0.05), Vector3(0.25, 0.01, 0.32), 0.0, Vector3(0, 20, 0))
			cols.append([Vector3(0, 0.21, 0), Vector3(1.1, 0.42, 0.6)])
			info.surface = "wood"
			info.pen = 4.0
		"tv_stand":
			mk.box("wood_dark", Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 0.45), 0.01)
			mk.box("polymer", Vector3(0, 0.82, -0.05), Vector3(1.1, 0.62, 0.06), 0.01)
			mk.box("screen_off", Vector3(0, 0.82, -0.018), Vector3(1.02, 0.55, 0.005))
			mk.box("polymer", Vector3(0, 0.52, -0.05), Vector3(0.3, 0.04, 0.2))
			cols.append([Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 0.45)])
			info.surface = "wood"
			info.pen = 8.0
		"bed_double":
			_bed(mk, 1.6, "fabric_blue")
			cols.append([Vector3(0, 0.3, 0), Vector3(1.6, 0.6, 2.1)])
			info.surface = "wood"
			info.pen = 8.0
		"bed_single":
			_bed(mk, 1.0, "fabric_green")
			cols.append([Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 2.05)])
			info.surface = "wood"
			info.pen = 8.0
		"wardrobe":
			mk.box("wood", Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 0.6), 0.015)
			mk.box("wood_dark", Vector3(0, 1.0, 0.302), Vector3(0.02, 1.9, 0.01))
			for x in [-0.06, 0.06]:
				mk.box("brass", Vector3(x, 1.05, 0.31), Vector3(0.02, 0.14, 0.02))
			mk.box("wood_dark", Vector3(0, 0.05, 0), Vector3(1.22, 0.1, 0.62))
			cols.append([Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 0.6)])
			info.surface = "wood"
			info.pen = 10.0
		"nightstand":
			mk.box("wood", Vector3(0, 0.29, 0), Vector3(0.46, 0.5, 0.42), 0.012)
			mk.box("wood_dark", Vector3(0, 0.55, 0), Vector3(0.5, 0.03, 0.46), 0.008)
			for i in 2:
				mk.box("wood_dark", Vector3(0, 0.17 + i * 0.22, 0.212), Vector3(0.4, 0.18, 0.006))
				mk.box("brass", Vector3(0, 0.17 + i * 0.22, 0.222), Vector3(0.08, 0.016, 0.016))
			for x in [-0.19, 0.19]:
				for z in [-0.16, 0.16]:
					mk.box("wood_dark", Vector3(x, 0.02, z), Vector3(0.04, 0.04, 0.04))
			cols.append([Vector3(0, 0.28, 0), Vector3(0.48, 0.56, 0.44)])
			info.surface = "wood"
			info.pen = 5.0
		"dresser":
			mk.box("wood", Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 0.5), 0.015)
			for i in 3:
				mk.box("wood_dark", Vector3(0, 0.2 + i * 0.26, 0.252), Vector3(1.1, 0.22, 0.006))
				mk.box("brass", Vector3(0, 0.22 + i * 0.26, 0.26), Vector3(0.16, 0.02, 0.02))
			mk.box("glass_dirty", Vector3(0, 1.35, -0.2), Vector3(0.8, 0.7, 0.02))
			mk.box("wood_dark", Vector3(0, 1.35, -0.22), Vector3(0.86, 0.76, 0.02))
			cols.append([Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 0.5)])
			info.surface = "wood"
			info.pen = 8.0
		"kitchen_counter":
			mk.box("wood", Vector3(0, 0.44, 0), Vector3(2.4, 0.86, 0.62), 0.01)
			mk.box("plastic_grey", Vector3(0, 0.9, 0.01), Vector3(2.44, 0.05, 0.66), 0.01)
			for i in 4:
				mk.box("wood_dark", Vector3(-0.9 + i * 0.6, 0.44, 0.312), Vector3(0.54, 0.72, 0.006))
				mk.box("steel", Vector3(-0.9 + i * 0.6, 0.72, 0.32), Vector3(0.14, 0.02, 0.02))
			mk.box("steel", Vector3(0.5, 0.9, 0.0), Vector3(0.55, 0.06, 0.42))
			mk.tube("chrome", Vector3(0.5, 0.92, -0.25), Vector3(0.5, 1.18, -0.2), 0.015, 0.015, 5)
			mk.box("wood", Vector3(0, 1.75, -0.15), Vector3(2.4, 0.7, 0.32), 0.01)
			cols.append([Vector3(0, 0.46, 0), Vector3(2.44, 0.92, 0.66)])
			info.surface = "wood"
			info.pen = 10.0
		"fridge":
			mk.box("metal_white", Vector3(0, 0.9, 0), Vector3(0.75, 1.8, 0.7), 0.03)
			mk.box("plastic_grey", Vector3(0, 1.2, 0.352), Vector3(0.7, 0.01, 0.006))
			mk.box("chrome", Vector3(0.3, 1.45, 0.37), Vector3(0.03, 0.35, 0.03))
			mk.box("chrome", Vector3(0.3, 0.75, 0.37), Vector3(0.03, 0.35, 0.03))
			mk.box("paper", Vector3(-0.15, 1.5, 0.353), Vector3(0.15, 0.2, 0.004), 0.0, Vector3(0, 0, 6))
			cols.append([Vector3(0, 0.9, 0), Vector3(0.75, 1.8, 0.7)])
			info.pen = 20.0
		"stove":
			mk.box("metal_white", Vector3(0, 0.46, 0), Vector3(0.75, 0.92, 0.65), 0.01)
			mk.box("steel_dark", Vector3(0, 0.925, 0), Vector3(0.7, 0.01, 0.6))
			for x in [-0.17, 0.17]:
				for z in [-0.14, 0.14]:
					mk.cyl("steel", Vector3(x, 0.935, z), 0.09, 0.01, 8)
			mk.box("glass_dirty", Vector3(0, 0.45, 0.328), Vector3(0.55, 0.35, 0.006))
			cols.append([Vector3(0, 0.46, 0), Vector3(0.75, 0.92, 0.65)])
			info.pen = 20.0
		"dining_table":
			mk.box("wood", Vector3(0, 0.74, 0), Vector3(1.6, 0.05, 0.9), 0.01)
			for x in [-0.72, 0.72]:
				for z in [-0.38, 0.38]:
					mk.box("wood_dark", Vector3(x, 0.36, z), Vector3(0.06, 0.72, 0.06))
			for x in [-0.45, 0.45]:
				for side in [-1.0, 1.0]:
					_wood_chair(mk, Vector3(x, 0, side * 0.62), 0.0 if side > 0 else 180.0)
			mk.box("plastic_white", Vector3(0.2, 0.78, 0.1), Vector3(0.22, 0.03, 0.22))
			cols.append([Vector3(0, 0.38, 0), Vector3(1.6, 0.76, 0.9)])
			info.surface = "wood"
			info.pen = 6.0
		"bookshelf":
			mk.box("wood_dark", Vector3(0, 0.95, -0.15), Vector3(1.0, 1.9, 0.04))
			for x in [-0.48, 0.48]:
				mk.box("wood_dark", Vector3(x, 0.95, 0), Vector3(0.04, 1.9, 0.34))
			for i in 5:
				mk.box("wood_dark", Vector3(0, 0.05 + i * 0.44, 0), Vector3(1.0, 0.03, 0.34))
				if i < 4:
					var x0 := -0.42
					var k := 0
					while x0 < 0.38:
						var w := 0.04 + float((k * 7 + i * 3) % 5) * 0.012
						var bh := 0.24 + float((k * 5 + i) % 4) * 0.03
						var mat: String = ["fabric_red", "fabric_blue", "fabric_green", "paper", "fabric_tan"][(k + i) % 5]
						mk.box(mat, Vector3(x0 + w * 0.5, 0.07 + i * 0.44 + bh * 0.5, 0.02), Vector3(w, bh, 0.24))
						x0 += w + 0.005
						k += 1
			cols.append([Vector3(0, 0.95, 0), Vector3(1.0, 1.9, 0.34)])
			info.surface = "wood"
			info.pen = 14.0
		"bathtub":
			mk.box("plastic_white", Vector3(0, 0.28, 0), Vector3(0.8, 0.56, 1.7), 0.06)
			mk.box("tile", Vector3(0, 0.5, 0), Vector3(0.62, 0.08, 1.5), 0.02)
			mk.tube("chrome", Vector3(0, 0.5, -0.82), Vector3(0, 0.75, -0.82), 0.02, 0.015, 5)
			cols.append([Vector3(0, 0.28, 0), Vector3(0.8, 0.56, 1.7)])
			info.pen = 9.0
		"toilet":
			mk.box("plastic_white", Vector3(0, 0.2, 0.05), Vector3(0.38, 0.4, 0.5), 0.06)
			mk.box("plastic_white", Vector3(0, 0.42, 0.08), Vector3(0.4, 0.04, 0.48), 0.02)
			mk.box("plastic_white", Vector3(0, 0.6, -0.22), Vector3(0.42, 0.4, 0.18), 0.03)
			cols.append([Vector3(0, 0.3, 0), Vector3(0.42, 0.6, 0.62)])
			info.pen = 6.0
		"bathroom_cabinet":
			mk.box("plastic_white", Vector3(0, 0.42, 0), Vector3(0.9, 0.84, 0.5), 0.01)
			mk.box("tile", Vector3(0, 0.86, 0.01), Vector3(0.94, 0.04, 0.54))
			mk.box("plastic_white", Vector3(0, 0.88, 0.05), Vector3(0.4, 0.04, 0.3))
			mk.tube("chrome", Vector3(0, 0.9, -0.17), Vector3(0, 1.08, -0.1), 0.012, 0.012, 5)
			mk.box("glass_dirty", Vector3(0, 1.45, -0.23), Vector3(0.7, 0.7, 0.02))
			mk.box("plastic_white", Vector3(0, 1.45, -0.245), Vector3(0.76, 0.76, 0.02))
			mk.box("plastic_grey", Vector3(-0.2, 0.42, 0.252), Vector3(0.38, 0.72, 0.006))
			mk.box("plastic_grey", Vector3(0.2, 0.42, 0.252), Vector3(0.38, 0.72, 0.006))
			cols.append([Vector3(0, 0.44, 0), Vector3(0.94, 0.88, 0.54)])
			info.pen = 6.0
		"washer":
			mk.box("metal_white", Vector3(0, 0.43, 0), Vector3(0.6, 0.86, 0.6), 0.02)
			mk.cyl("glass_dirty", Vector3(0, 0.42, 0.3), 0.2, 0.02, 12, Vector3.BACK)
			mk.cyl("plastic_grey", Vector3(0, 0.42, 0.296), 0.24, 0.02, 12, Vector3.BACK)
			mk.box("plastic_grey", Vector3(0, 0.8, 0.26), Vector3(0.56, 0.1, 0.08))
			cols.append([Vector3(0, 0.43, 0), Vector3(0.6, 0.86, 0.6)])
			info.pen = 18.0
		"workbench":
			mk.box("wood", Vector3(0, 0.9, 0), Vector3(2.0, 0.06, 0.7), 0.01)
			for x in [-0.92, 0.92]:
				for z in [-0.3, 0.3]:
					mk.box("wood_dark", Vector3(x, 0.44, z), Vector3(0.08, 0.88, 0.08))
			mk.box("plywood", Vector3(0, 0.25, 0), Vector3(1.9, 0.03, 0.62))
			mk.box("plywood", Vector3(0, 1.55, -0.33), Vector3(2.0, 1.2, 0.03))
			for i in 6:
				mk.box("steel_dark", Vector3(-0.8 + i * 0.32, 1.5 + (i % 2) * 0.2, -0.3), Vector3(0.04, 0.28, 0.03), 0.0, Vector3(0, 0, (i % 3 - 1) * 20))
			mk.box("metal_red", Vector3(0.6, 0.98, 0.05), Vector3(0.5, 0.12, 0.22), 0.01)
			mk.box("cardboard", Vector3(-0.5, 0.4, 0.05), Vector3(0.5, 0.28, 0.4), 0.01)
			cols.append([Vector3(0, 0.47, 0), Vector3(2.0, 0.94, 0.7)])
			info.surface = "wood"
			info.pen = 12.0
		"gun_safe":
			mk.box("metal_black", Vector3(0, 0.75, 0), Vector3(0.7, 1.5, 0.6), 0.03)
			mk.box("steel_dark", Vector3(0, 0.75, 0.302), Vector3(0.62, 1.42, 0.008))
			mk.cyl("chrome", Vector3(0.12, 0.85, 0.32), 0.07, 0.03, 10, Vector3.BACK)
			for k in 3:
				mk.tube("chrome", Vector3(0.12, 0.85, 0.34), Vector3(0.12 + cos(k * 2.1) * 0.12, 0.85 + sin(k * 2.1) * 0.12, 0.34), 0.008, 0.008, 4)
			cols.append([Vector3(0, 0.75, 0), Vector3(0.7, 1.5, 0.6)])
			info.pen = 9999.0
		"picket_fence":
			for i in 13:
				var x := -1.44 + i * 0.24
				mk.box("paint_white", Vector3(x, 0.5, 0), Vector3(0.09, 1.0, 0.025))
				mk.wedge("paint_white", Vector3(x, 1.03, 0), Vector3(0.09, 0.06, 0.025))
			for y in [0.25, 0.8]:
				mk.box("paint_white", Vector3(0, y, -0.03), Vector3(3.0, 0.07, 0.03))
			cols.append([Vector3(0, 0.5, 0), Vector3(3.0, 1.0, 0.08)])
			info.surface = "wood"
			info.pen = 2.0
			info.shadow = false
		"hedge":
			mk.box("vegetation_dark", Vector3(0, 0.62, 0), Vector3(3.0, 1.25, 0.9), 0.25)
			mk.sphere("vegetation", Vector3(-0.7, 1.15, 0.1), Vector3(0.6, 0.3, 0.45), 0)
			mk.sphere("vegetation", Vector3(0.8, 1.12, -0.1), Vector3(0.55, 0.28, 0.45), 0)
			cols.append([Vector3(0, 0.62, 0), Vector3(3.0, 1.25, 0.9)])
			info.surface = "grass"
			info.pen = 3.0
		"mailbox":
			mk.box("wood", Vector3(0, 0.55, 0), Vector3(0.09, 1.1, 0.09))
			mk.box("metal_black", Vector3(0, 1.18, 0.05), Vector3(0.22, 0.24, 0.48), 0.04)
			mk.box("metal_red", Vector3(0.12, 1.25, 0.1), Vector3(0.02, 0.2, 0.04))
			info.shadow = false
		"shed":
			mk.box("wood", Vector3(0, 1.0, 0), Vector3(2.6, 2.0, 2.0), 0.01)
			mk.box("wood_dark", Vector3(0, 0.95, 1.005), Vector3(1.2, 1.85, 0.02))
			mk.push_at(Vector3(0, 2.0, 0))
			mk.extrude("shingle", PackedVector2Array([Vector2(-1.45, 0), Vector2(1.45, 0), Vector2(0, 0.8)]), 2.3)
			mk.pop()
			cols.append([Vector3(0, 1.2, 0), Vector3(2.6, 2.4, 2.0)])
			info.surface = "wood"
			info.pen = 10.0
		"swing_set":
			for x in [-1.6, 1.6]:
				for z in [-0.7, 0.7]:
					mk.tube("metal_red", Vector3(x, 0, z), Vector3(x, 2.2, 0), 0.04, 0.04, 6)
			mk.tube("metal_red", Vector3(-1.6, 2.2, 0), Vector3(1.6, 2.2, 0), 0.045, 0.045, 6)
			for x in [-0.7, 0.7]:
				mk.tube("steel", Vector3(x - 0.2, 2.2, 0), Vector3(x - 0.2, 0.5, 0.1), 0.008, 0.008, 3)
				mk.tube("steel", Vector3(x + 0.2, 2.2, 0), Vector3(x + 0.2, 0.5, 0.1), 0.008, 0.008, 3)
				mk.box("rubber", Vector3(x, 0.48, 0.1), Vector3(0.5, 0.04, 0.2))
			info.shadow = true
		"trash_bags":
			mk.sphere("polymer", Vector3(0, 0.28, 0), Vector3(0.38, 0.3, 0.34), 1)
			mk.sphere("polymer", Vector3(0.45, 0.22, 0.2), Vector3(0.3, 0.24, 0.3), 0)
			mk.sphere("plastic_blue", Vector3(-0.35, 0.2, 0.3), Vector3(0.28, 0.22, 0.26), 0)
			info.shadow = false
		"lawn_chair":
			mk.box("fabric_blue", Vector3(0, 0.35, 0), Vector3(0.55, 0.04, 0.5), 0.0, Vector3(-8, 0, 0))
			mk.box("fabric_blue", Vector3(0, 0.65, -0.28), Vector3(0.55, 0.6, 0.04), 0.0, Vector3(-18, 0, 0))
			for x in [-0.27, 0.27]:
				mk.tube("metal_galv", Vector3(x, 0, -0.25), Vector3(x, 0.35, 0.25), 0.012, 0.012, 4)
				mk.tube("metal_galv", Vector3(x, 0, 0.25), Vector3(x, 0.35, -0.25), 0.012, 0.012, 4)
			info.shadow = false
		# ---------------------------------------------------------- street
		"streetlight", "streetlight_lit":
			# The lit variant still runs on a backup circuit: a sodium lens (ZonePerimeter.prop_at adds the light).
			mk.tube("metal_grey", Vector3(0, 0, 0), Vector3(0, 7.0, 0), 0.1, 0.07, 8)
			mk.tube("metal_grey", Vector3(0, 6.8, 0), Vector3(0, 7.3, 1.6), 0.05, 0.04, 6)
			mk.box("metal_grey", Vector3(0, 7.25, 1.8), Vector3(0.35, 0.14, 0.7), 0.03)
			mk.box("light_sodium" if kind == "streetlight_lit" else "screen_off", Vector3(0, 7.17, 1.8), Vector3(0.28, 0.01, 0.6))
			mk.cyl("concrete", Vector3(0, 0.1, 0), 0.22, 0.2, 8)
			cols.append([Vector3(0, 3.0, 0), Vector3(0.24, 6.0, 0.24)])
			info.pen = 9999.0
		"traffic_light":
			mk.tube("metal_grey", Vector3(0, 0, 0), Vector3(0, 6.0, 0), 0.12, 0.1, 8)
			mk.tube("metal_grey", Vector3(0, 5.8, 0), Vector3(0, 5.8, 5.5), 0.07, 0.05, 6)
			for z in [2.8, 5.2]:
				mk.box("metal_black", Vector3(0, 5.3, z), Vector3(0.32, 0.95, 0.3), 0.03)
				for k in 3:
					mk.cyl("screen_off" if k != 0 else "light_red", Vector3(0, 5.6 - k * 0.3, z + 0.16), 0.09, 0.02, 8, Vector3.BACK)
			mk.box("metal_black", Vector3(0, 2.6, 0.15), Vector3(0.25, 0.6, 0.2), 0.02)
			cols.append([Vector3(0, 3.0, 0), Vector3(0.28, 6.0, 0.28)])
			info.pen = 9999.0
		"bus_shelter":
			for x in [-1.7, 1.7]:
				for z in [-0.65, 0.65]:
					mk.box("metal_grey", Vector3(x, 1.2, z), Vector3(0.08, 2.4, 0.08))
			mk.box("metal_grey", Vector3(0, 2.45, 0), Vector3(3.7, 0.1, 1.6), 0.02)
			mk.box("glass_dirty", Vector3(0, 1.3, -0.65), Vector3(3.3, 1.9, 0.02))
			mk.box("glass_dirty", Vector3(-1.7, 1.3, 0), Vector3(0.02, 1.9, 1.2))
			mk.box("metal_grey", Vector3(0, 0.45, -0.4), Vector3(2.6, 0.06, 0.4))
			mk.box("paper", Vector3(1.0, 1.4, -0.64), Vector3(0.8, 1.1, 0.01))
			cols.append([Vector3(0, 1.2, -0.65), Vector3(3.5, 2.4, 0.1)])
			cols.append([Vector3(-1.7, 1.2, 0), Vector3(0.1, 2.4, 1.3)])
			info.pen = 1.0
		"bench":
			for i in 3:
				mk.box("wood", Vector3(0, 0.45, -0.18 + i * 0.16), Vector3(1.8, 0.04, 0.13))
			for i in 2:
				mk.box("wood", Vector3(0, 0.62 + i * 0.16, -0.3), Vector3(1.8, 0.12, 0.04), 0.0, Vector3(-10, 0, 0))
			for x in [-0.75, 0.75]:
				mk.box("metal_black", Vector3(x, 0.22, 0), Vector3(0.06, 0.44, 0.5))
				mk.box("metal_black", Vector3(x, 0.6, -0.3), Vector3(0.06, 0.4, 0.05))
			cols.append([Vector3(0, 0.25, 0), Vector3(1.8, 0.5, 0.55)])
			info.surface = "wood"
			info.pen = 4.0
		"hydrant":
			mk.cyl("metal_red", Vector3(0, 0.35, 0), 0.13, 0.7, 10)
			mk.sphere("metal_red", Vector3(0, 0.72, 0), Vector3(0.13, 0.1, 0.13), 0)
			mk.cyl("metal_red", Vector3(0, 0.45, 0), 0.06, 0.4, 8, Vector3.RIGHT)
			mk.cyl("brass", Vector3(0, 0.45, 0.12), 0.06, 0.08, 8, Vector3.BACK)
			cols.append([Vector3(0, 0.4, 0), Vector3(0.36, 0.8, 0.36)])
			info.pen = 9999.0
		"trash_can":
			mk.cyl("metal_galv", Vector3(0, 0.45, 0), 0.28, 0.9, 10)
			mk.cyl("metal_galv", Vector3(0, 0.93, 0), 0.3, 0.05, 10)
			cols.append([Vector3(0, 0.45, 0), Vector3(0.56, 0.9, 0.56)])
			info.pen = 6.0
		"utility_pole":
			mk.tube("wood_dark", Vector3(0, 0, 0), Vector3(0, 9.0, 0), 0.15, 0.11, 7)
			mk.box("wood_dark", Vector3(0, 8.4, 0), Vector3(2.2, 0.12, 0.12))
			for x in [-0.9, -0.3, 0.3, 0.9]:
				mk.cyl("plastic_white", Vector3(x, 8.55, 0), 0.04, 0.16, 6)
			mk.cyl("metal_grey", Vector3(0.3, 7.2, 0.2), 0.25, 0.8, 8)
			cols.append([Vector3(0, 3.0, 0), Vector3(0.3, 6.0, 0.3)])
			info.surface = "wood"
			info.pen = 9999.0
		"traffic_cone":
			mk.tube("plastic_red", Vector3(0, 0.02, 0), Vector3(0, 0.7, 0), 0.16, 0.025, 8)
			mk.box("plastic_red", Vector3(0, 0.02, 0), Vector3(0.4, 0.04, 0.4))
			mk.tube("paint_white", Vector3(0, 0.35, 0), Vector3(0, 0.45, 0), 0.11, 0.09, 8, false)
			info.shadow = false
		"road_barrier":
			for x in [-0.9, 0.9]:
				mk.tube("wood", Vector3(x, 0, -0.35), Vector3(x, 1.05, 0), 0.03, 0.03, 4)
				mk.tube("wood", Vector3(x, 0, 0.35), Vector3(x, 1.05, 0), 0.03, 0.03, 4)
			for y in [0.95, 0.55]:
				mk.box("paint_white", Vector3(0, y, 0), Vector3(2.1, 0.2, 0.03))
				for k in 4:
					mk.box("paint_orange", Vector3(-0.75 + k * 0.5, y, 0.017), Vector3(0.2, 0.2, 0.004), 0.0, Vector3(0, 0, 35))
			cols.append([Vector3(0, 0.6, 0), Vector3(2.1, 1.2, 0.2)])
			info.surface = "wood"
			info.pen = 2.0
		"stop_sign":
			mk.tube("metal_galv", Vector3(0, 0, 0), Vector3(0, 2.5, 0), 0.03, 0.03, 5)
			var oct := PackedVector2Array()
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0
				oct.append(Vector2(cos(a), sin(a)) * 0.38)
			mk.push_at(Vector3(0, 2.45, 0.03))
			mk.extrude("metal_red", oct, 0.02)
			mk.pop()
			info.shadow = false
		"manhole":
			mk.cyl("steel_dark", Vector3(0, 0.005, 0), 0.4, 0.01, 12)
			info.shadow = false
		"police_car":
			Props._car(mk, "police_blue")
			mk.box("paint_white", Vector3(0.87, 0.6, 0), Vector3(0.02, 0.32, 2.2))
			mk.box("paint_white", Vector3(-0.87, 0.6, 0), Vector3(0.02, 0.32, 2.2))
			mk.box("metal_black", Vector3(0, 1.42, -0.1), Vector3(1.2, 0.1, 0.25))
			mk.box("light_red", Vector3(0.35, 1.5, -0.1), Vector3(0.4, 0.08, 0.2))
			mk.box("plastic_blue", Vector3(-0.35, 1.5, -0.1), Vector3(0.4, 0.08, 0.2))
			cols.append([Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.3)])
			info.pen = 30.0
		"car_white":
			Props._car(mk, "metal_white")
			cols.append([Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.3)])
			info.pen = 30.0
		"car_red":
			Props._car(mk, "metal_red")
			cols.append([Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.3)])
			info.pen = 30.0
		"car_green":
			Props._car(mk, "metal_olive")
			cols.append([Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.3)])
			info.pen = 30.0
		"car_burnt":
			Props._car(mk, "char")
			cols.append([Vector3(0, 0.7, 0), Vector3(1.8, 1.4, 4.3)])
			info.pen = 30.0
		"bus":
			mk.box("metal_white", Vector3(0, 1.75, 0), Vector3(2.5, 2.7, 11.0), 0.12)
			mk.box("metal_blue", Vector3(0, 1.0, 0), Vector3(2.52, 0.35, 10.9))
			mk.box("glass_dirty", Vector3(0, 2.15, 0.2), Vector3(2.54, 0.9, 9.2))
			mk.box("glass_dirty", Vector3(0, 1.9, -5.45), Vector3(2.2, 1.5, 0.12))
			mk.box("steel_dark", Vector3(0, 0.45, 0), Vector3(2.3, 0.4, 10.6))
			mk.box("screen_off", Vector3(0, 2.8, -5.48), Vector3(1.6, 0.25, 0.04))
			for z in [-3.6, 3.4]:
				for x in [-1.12, 1.12]:
					mk.cyl("rubber", Vector3(x, 0.5, z), 0.5, 0.3, 10, Vector3.RIGHT)
			mk.box("rust", Vector3(1.26, 1.4, 2.0), Vector3(0.01, 1.0, 2.5))
			cols.append([Vector3(0, 1.55, 0), Vector3(2.5, 3.1, 11.0)])
			info.pen = 9999.0
		# ---------------------------------------------------------- office and retail
		"cubicle":
			mk.box("fabric_grey", Vector3(0, 0.7, -1.18), Vector3(2.4, 1.4, 0.05))
			mk.box("fabric_grey", Vector3(-1.18, 0.7, 0), Vector3(0.05, 1.4, 2.4))
			mk.box("metal_grey", Vector3(0, 1.42, -1.18), Vector3(2.42, 0.04, 0.07))
			mk.box("metal_grey", Vector3(-1.18, 1.42, 0), Vector3(0.07, 0.04, 2.42))
			mk.box("plastic_grey", Vector3(-0.15, 0.73, -0.82), Vector3(2.0, 0.04, 0.68))
			mk.box("plastic_grey", Vector3(-0.82, 0.73, 0.2), Vector3(0.68, 0.04, 1.4))
			mk.box("metal_grey", Vector3(0.6, 0.36, -0.82), Vector3(0.4, 0.7, 0.6), 0.01)
			mk.box("plastic_grey", Vector3(-0.4, 0.75, -1.0), Vector3(0.22, 0.03, 0.16))
			mk.box("plastic_grey", Vector3(-0.4, 0.95, -1.02), Vector3(0.48, 0.32, 0.04), 0.01)
			mk.box("screen_off", Vector3(-0.4, 0.95, -0.998), Vector3(0.42, 0.26, 0.004))
			mk.box("paper", Vector3(0.2, 0.755, -0.8), Vector3(0.3, 0.01, 0.22), 0.0, Vector3(0, 15, 0))
			mk.box("fabric_grey", Vector3(-0.3, 0.46, -0.25), Vector3(0.46, 0.07, 0.44), 0.02)
			mk.box("fabric_grey", Vector3(-0.3, 0.78, -0.03), Vector3(0.44, 0.5, 0.06), 0.02)
			mk.tube("steel_dark", Vector3(-0.3, 0.06, -0.25), Vector3(-0.3, 0.44, -0.25), 0.025, 0.025, 6)
			cols.append([Vector3(0, 0.7, -1.18), Vector3(2.4, 1.4, 0.08)])
			cols.append([Vector3(-1.18, 0.7, 0), Vector3(0.08, 1.4, 2.4)])
			cols.append([Vector3(-0.15, 0.38, -0.82), Vector3(2.0, 0.76, 0.68)])
			info.surface = "wood"
			info.pen = 3.0
		"copier":
			mk.box("plastic_white", Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 0.7), 0.03)
			mk.box("plastic_grey", Vector3(0, 1.05, 0), Vector3(0.9, 0.1, 0.6), 0.02)
			mk.box("screen_off", Vector3(0.3, 1.05, 0.28), Vector3(0.2, 0.08, 0.04))
			mk.box("paper", Vector3(-0.55, 0.85, 0), Vector3(0.12, 0.02, 0.3))
			cols.append([Vector3(0, 0.55, 0), Vector3(1.0, 1.1, 0.7)])
			info.pen = 10.0
		"water_cooler":
			mk.box("plastic_white", Vector3(0, 0.5, 0), Vector3(0.34, 1.0, 0.34), 0.02)
			mk.cyl("glass", Vector3(0, 1.22, 0), 0.15, 0.42, 10)
			mk.box("plastic_blue", Vector3(0, 0.82, 0.17), Vector3(0.06, 0.06, 0.04))
			cols.append([Vector3(0, 0.7, 0), Vector3(0.34, 1.4, 0.34)])
			info.pen = 4.0
		"server_rack":
			mk.box("metal_black", Vector3(0, 1.0, 0), Vector3(0.62, 2.0, 1.0), 0.01)
			for i in 12:
				mk.box("steel_dark", Vector3(0, 0.25 + i * 0.13, 0.502), Vector3(0.54, 0.1, 0.006))
				mk.box("light_green" if i % 3 != 2 else "light_amber", Vector3(0.2, 0.25 + i * 0.13, 0.507), Vector3(0.03, 0.02, 0.004))
			cols.append([Vector3(0, 1.0, 0), Vector3(0.62, 2.0, 1.0)])
			info.pen = 30.0
		"conference_table":
			mk.box("wood_dark", Vector3(0, 0.74, 0), Vector3(4.0, 0.06, 1.4), 0.03)
			for x in [-1.4, 1.4]:
				mk.box("metal_grey", Vector3(x, 0.36, 0), Vector3(0.12, 0.72, 0.8))
			for i in 4:
				for side in [-1.0, 1.0]:
					var x := -1.5 + i * 1.0
					mk.push_at(Vector3(x, 0, side * 1.0), Vector3(0, 0.0 if side > 0 else 180.0, 0))
					mk.box("fabric_grey", Vector3(0, 0.46, 0), Vector3(0.46, 0.07, 0.44), 0.02)
					mk.box("fabric_grey", Vector3(0, 0.78, 0.2), Vector3(0.44, 0.5, 0.06), 0.02)
					mk.tube("steel_dark", Vector3(0, 0.06, 0), Vector3(0, 0.44, 0), 0.025, 0.025, 6)
					mk.pop()
			mk.box("paper", Vector3(0.6, 0.78, 0.2), Vector3(0.3, 0.01, 0.22))
			cols.append([Vector3(0, 0.38, 0), Vector3(4.0, 0.76, 1.4)])
			info.surface = "wood"
			info.pen = 8.0
		"whiteboard":
			mk.box("metal_white", Vector3(0, 1.5, 0), Vector3(2.0, 1.2, 0.03))
			mk.box("plastic_white", Vector3(0, 1.5, 0.02), Vector3(1.9, 1.1, 0.005))
			mk.box("paint_red", Vector3(-0.3, 1.7, 0.024), Vector3(0.9, 0.03, 0.003), 0.0, Vector3(0, 0, -8))
			mk.box("plastic_blue", Vector3(0.2, 1.4, 0.024), Vector3(0.6, 0.03, 0.003), 0.0, Vector3(0, 0, 12))
			mk.box("metal_white", Vector3(0, 0.92, 0.06), Vector3(1.6, 0.03, 0.1))
			info.shadow = false
		"plant_pot":
			mk.tube("plastic_grey", Vector3(0, 0, 0), Vector3(0, 0.5, 0), 0.2, 0.26, 8)
			mk.sphere("vegetation", Vector3(0, 0.9, 0), Vector3(0.4, 0.5, 0.4), 0)
			mk.sphere("vegetation_dark", Vector3(0.15, 1.2, 0.05), Vector3(0.25, 0.3, 0.25), 0)
			cols.append([Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5)])
			info.pen = 4.0
		"reception_desk":
			mk.box("wood", Vector3(0, 0.55, 0), Vector3(3.6, 1.1, 0.5), 0.02)
			mk.box("plastic_grey", Vector3(0, 1.12, 0.05), Vector3(3.7, 0.05, 0.65))
			mk.box("wood", Vector3(0, 0.37, -0.55), Vector3(3.6, 0.04, 0.6))
			for x in [-1.75, 1.75]:
				mk.box("wood", Vector3(x, 0.55, -0.4), Vector3(0.1, 1.1, 0.9))
			mk.box("plastic_grey", Vector3(-0.8, 0.95, -0.5), Vector3(0.48, 0.32, 0.04), 0.01)
			mk.box("screen_off", Vector3(-0.8, 0.95, -0.478), Vector3(0.42, 0.26, 0.004))
			cols.append([Vector3(0, 0.56, 0), Vector3(3.7, 1.12, 0.65)])
			cols.append([Vector3(-1.75, 0.56, -0.45), Vector3(0.12, 1.12, 0.9)])
			cols.append([Vector3(1.75, 0.56, -0.45), Vector3(0.12, 1.12, 0.9)])
			info.surface = "wood"
			info.pen = 10.0
		"store_shelf":
			mk.box("metal_white", Vector3(0, 0.8, 0), Vector3(2.4, 1.6, 0.08))
			mk.box("metal_white", Vector3(0, 0.06, 0), Vector3(2.4, 0.12, 0.9))
			for i in 4:
				var y := 0.2 + i * 0.4
				mk.box("metal_white", Vector3(0, y, 0), Vector3(2.4, 0.03, 0.86))
				for side in [-1.0, 1.0]:
					for k in 5:
						if (k + i + int(side)) % 4 == 0:
							continue
						var mat: String = ["cardboard", "plastic_red", "plastic_blue", "plastic_white", "plastic_yellow", "plastic_green"][(k * 3 + i) % 6]
						mk.box(mat, Vector3(-0.96 + k * 0.48, y + 0.13, side * 0.22), Vector3(0.38, 0.24, 0.3), 0.01)
			cols.append([Vector3(0, 0.8, 0), Vector3(2.4, 1.6, 0.9)])
			info.surface = "wood"
			info.pen = 8.0
		"checkout":
			mk.box("plastic_grey", Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.7), 0.02)
			mk.box("rubber", Vector3(-0.2, 0.91, 0), Vector3(1.2, 0.02, 0.5))
			mk.box("plastic_grey", Vector3(0.65, 1.0, 0), Vector3(0.4, 0.18, 0.35), 0.02)
			mk.box("screen_off", Vector3(0.65, 1.2, -0.1), Vector3(0.28, 0.18, 0.03), 0.0, Vector3(-15, 0, 0))
			cols.append([Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.7)])
			info.pen = 8.0
		"diner_booth":
			mk.box("wood", Vector3(0, 0.74, 0), Vector3(1.2, 0.05, 0.75), 0.02)
			mk.box("steel", Vector3(0, 0.37, 0), Vector3(0.12, 0.74, 0.12))
			for side in [-1.0, 1.0]:
				mk.box("fabric_red", Vector3(0, 0.25, side * 0.75), Vector3(1.3, 0.5, 0.5), 0.04)
				mk.box("fabric_red", Vector3(0, 0.75, side * 0.98), Vector3(1.3, 0.75, 0.15), 0.04)
			mk.box("plastic_white", Vector3(0.3, 0.78, 0), Vector3(0.24, 0.02, 0.24))
			cols.append([Vector3(0, 0.38, 0), Vector3(1.2, 0.76, 0.75)])
			cols.append([Vector3(0, 0.55, -0.85), Vector3(1.3, 1.1, 0.4)])
			cols.append([Vector3(0, 0.55, 0.85), Vector3(1.3, 1.1, 0.4)])
			info.surface = "wood"
			info.pen = 6.0
		"display_case":
			mk.box("wood_dark", Vector3(0, 0.4, 0), Vector3(1.6, 0.8, 0.6), 0.01)
			mk.box("glass", Vector3(0, 0.95, 0), Vector3(1.56, 0.3, 0.56))
			mk.box("chrome", Vector3(-0.4, 0.84, 0.05), Vector3(0.12, 0.04, 0.12))
			mk.box("brass", Vector3(0.2, 0.84, -0.05), Vector3(0.1, 0.03, 0.14))
			mk.box("polymer", Vector3(0.5, 0.86, 0.0), Vector3(0.22, 0.06, 0.12))
			cols.append([Vector3(0, 0.55, 0), Vector3(1.6, 1.1, 0.6)])
			info.surface = "wood"
			info.pen = 6.0
		"cell_bars":
			for i in 16:
				mk.tube("steel", Vector3(-1.45 + i * 0.193, 0, 0), Vector3(-1.45 + i * 0.193, 2.6, 0), 0.02, 0.02, 5)
			for y in [0.1, 1.2, 2.55]:
				mk.box("steel", Vector3(0, y, 0), Vector3(3.0, 0.08, 0.06))
			cols.append([Vector3(0, 1.3, 0), Vector3(3.0, 2.6, 0.08)])
			info.pen = 0.0
			info.shadow = false
		# ---------------------------------------------------------- hospital
		"wheelchair":
			mk.box("fabric_blue", Vector3(0, 0.5, 0), Vector3(0.45, 0.05, 0.45))
			mk.box("fabric_blue", Vector3(0, 0.78, -0.22), Vector3(0.45, 0.5, 0.04))
			for x in [-0.28, 0.28]:
				mk.cyl("rubber", Vector3(x, 0.3, -0.05), 0.3, 0.03, 12, Vector3.RIGHT)
				mk.cyl("steel", Vector3(x, 0.3, -0.05), 0.27, 0.01, 12, Vector3.RIGHT)
				mk.cyl("rubber", Vector3(x * 0.8, 0.08, 0.3), 0.08, 0.03, 8, Vector3.RIGHT)
			info.shadow = true
		"iv_stand":
			mk.tube("steel", Vector3(0, 0.05, 0), Vector3(0, 1.9, 0), 0.015, 0.015, 5)
			for i in 4:
				var a := TAU * i / 4.0
				mk.tube("steel", Vector3(0, 0.05, 0), Vector3(cos(a) * 0.3, 0.03, sin(a) * 0.3), 0.012, 0.012, 4)
			mk.box("glass", Vector3(0.08, 1.75, 0), Vector3(0.1, 0.2, 0.04))
			mk.tube("plastic_white", Vector3(0.08, 1.65, 0), Vector3(0.1, 0.9, 0.2), 0.004, 0.004, 3)
			info.shadow = false
		"nurse_station":
			mk.box("plastic_white", Vector3(0, 0.55, 0), Vector3(3.2, 1.1, 0.5), 0.02)
			mk.box("plastic_white", Vector3(-1.35, 0.55, -1.0), Vector3(0.5, 1.1, 1.6), 0.02)
			mk.box("plastic_blue", Vector3(0, 1.12, 0.05), Vector3(3.3, 0.05, 0.62))
			mk.box("plastic_grey", Vector3(0, 0.73, -0.55), Vector3(2.4, 0.04, 0.6))
			mk.box("plastic_grey", Vector3(0.4, 0.95, -0.6), Vector3(0.48, 0.32, 0.04), 0.01)
			mk.box("screen_off", Vector3(0.4, 0.95, -0.578), Vector3(0.42, 0.26, 0.004))
			mk.box("paper", Vector3(-0.4, 0.76, -0.5), Vector3(0.3, 0.01, 0.24), 0.0, Vector3(0, 22, 0))
			cols.append([Vector3(0, 0.56, 0), Vector3(3.3, 1.12, 0.62)])
			cols.append([Vector3(-1.35, 0.56, -1.0), Vector3(0.5, 1.12, 1.6)])
			info.surface = "wood"
			info.pen = 8.0
		"privacy_curtain":
			mk.tube("steel", Vector3(-1.1, 2.3, 0), Vector3(1.1, 2.3, 0), 0.015, 0.015, 5)
			for i in 8:
				mk.box("fabric_blue" if i % 2 else "canvas", Vector3(-0.96 + i * 0.275, 1.3, (i % 2) * 0.05), Vector3(0.3, 1.8, 0.02))
			info.shadow = false
		"xray_unit":
			mk.box("metal_white", Vector3(0, 0.45, 0), Vector3(0.8, 0.9, 2.0), 0.03)
			mk.box("mattress", Vector3(0, 0.93, 0), Vector3(0.76, 0.06, 1.9), 0.02)
			mk.tube("metal_white", Vector3(-0.6, 0, -0.6), Vector3(-0.6, 2.4, -0.6), 0.1, 0.1, 8)
			mk.tube("metal_white", Vector3(-0.6, 2.2, -0.6), Vector3(0, 2.2, 0), 0.07, 0.07, 8)
			mk.box("metal_white", Vector3(0, 1.95, 0), Vector3(0.5, 0.35, 0.5), 0.04)
			mk.box("warning_yellow", Vector3(0, 1.95, 0.252), Vector3(0.12, 0.12, 0.004))
			cols.append([Vector3(0, 0.48, 0), Vector3(0.8, 0.96, 2.0)])
			cols.append([Vector3(-0.6, 1.2, -0.6), Vector3(0.22, 2.4, 0.22)])
			info.pen = 20.0
		"decon_shower":
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					mk.tube("metal_white", Vector3(x, 0, z), Vector3(x, 2.4, z), 0.03, 0.03, 5)
			mk.box("metal_white", Vector3(0, 2.42, 0), Vector3(2.1, 0.06, 2.1))
			mk.box("tarp", Vector3(-1.0, 1.3, 0), Vector3(0.02, 2.0, 2.0))
			mk.box("tarp", Vector3(1.0, 1.3, 0), Vector3(0.02, 2.0, 2.0))
			mk.cyl("chrome", Vector3(0, 2.3, 0), 0.12, 0.04, 8)
			mk.box("rubber", Vector3(0, 0.02, 0), Vector3(1.9, 0.04, 1.9))
			cols.append([Vector3(-1.0, 1.2, 0), Vector3(0.1, 2.4, 2.0)])
			cols.append([Vector3(1.0, 1.2, 0), Vector3(0.1, 2.4, 2.0)])
			info.pen = 1.0
		"helicopter_wreck":
			mk.box("metal_olive", Vector3(0, 1.3, 0.5), Vector3(2.2, 2.0, 5.0), 0.25)
			mk.sphere("glass_dirty", Vector3(0, 1.3, -2.1), Vector3(1.05, 0.95, 1.2), 1)
			mk.tube("metal_olive", Vector3(0, 1.6, 2.8), Vector3(0, 1.9, 8.5), 0.45, 0.18, 8)
			mk.box("metal_olive", Vector3(0, 2.6, 8.4), Vector3(0.12, 1.6, 0.9), 0.02, Vector3(-15, 0, 0))
			mk.box("char", Vector3(1.11, 1.2, 1.0), Vector3(0.02, 1.4, 2.4))
			mk.cyl("steel_dark", Vector3(0, 2.5, 0.2), 0.25, 0.4, 8)
			mk.box("steel_dark", Vector3(2.5, 2.55, 0.8), Vector3(5.5, 0.06, 0.4), 0.0, Vector3(0, 25, -6))
			mk.box("steel_dark", Vector3(-2.0, 2.45, -0.6), Vector3(4.5, 0.06, 0.4), 0.0, Vector3(0, -40, 10))
			mk.box("steel_dark", Vector3(-1.2, 0.08, 4.5), Vector3(4.0, 0.06, 0.4), 0.0, Vector3(0, 70, 4))
			for x in [-1.1, 1.1]:
				mk.tube("metal_grey", Vector3(x, 0.05, -1.5), Vector3(x, 0.05, 2.0), 0.06, 0.06, 6)
			mk.box("medical_red", Vector3(1.11, 1.6, 0.6), Vector3(0.01, 0.5, 0.15))
			mk.box("medical_red", Vector3(1.11, 1.6, 0.6), Vector3(0.01, 0.15, 0.5))
			cols.append([Vector3(0, 1.3, 0.1), Vector3(2.2, 2.6, 6.0)])
			cols.append([Vector3(0, 1.75, 5.6), Vector3(0.8, 0.8, 5.8)])
			info.pen = 9999.0
		"fuel_tank":
			mk.cyl("metal_white", Vector3(0, 1.3, 0), 1.0, 5.0, 12, Vector3.BACK)
			for z in [-1.8, 1.8]:
				mk.box("concrete", Vector3(0, 0.3, z), Vector3(1.8, 0.6, 0.4))
			mk.box("warning_yellow", Vector3(1.0, 1.3, 0), Vector3(0.02, 0.4, 1.2))
			mk.tube("steel", Vector3(0, 2.3, 1.5), Vector3(0, 2.8, 1.5), 0.08, 0.08, 6)
			cols.append([Vector3(0, 1.15, 0), Vector3(2.0, 2.3, 5.0)])
			info.pen = 9999.0
		"hvac":
			mk.box("metal_grey", Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 1.6), 0.05)
			for i in 2:
				mk.cyl("steel_dark", Vector3(-0.6 + i * 1.2, 1.62, 0), 0.5, 0.06, 12)
				mk.cyl("polymer", Vector3(-0.6 + i * 1.2, 1.6, 0), 0.45, 0.04, 12)
			for i in 10:
				mk.box("steel_dark", Vector3(-1.1 + i * 0.24, 0.8, 0.802), Vector3(0.08, 1.2, 0.01))
			cols.append([Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 1.6)])
			info.pen = 40.0
		"water_tank":
			mk.cyl("wood_dark", Vector3(0, 3.6, 0), 1.6, 3.0, 12)
			mk.tube("roof_felt", Vector3(0, 5.1, 0), Vector3(0, 6.0, 0), 1.7, 0.05, 12)
			for i in 4:
				var a := TAU * (i + 0.5) / 4.0
				mk.tube("steel_dark", Vector3(cos(a) * 1.3, 0, sin(a) * 1.3), Vector3(cos(a) * 1.2, 2.1, sin(a) * 1.2), 0.06, 0.06, 5)
			mk.box("steel_dark", Vector3(0, 2.1, 0), Vector3(2.8, 0.12, 2.8))
			cols.append([Vector3(0, 3.6, 0), Vector3(3.0, 3.0, 3.0)])
			cols.append([Vector3(0, 1.0, 0), Vector3(2.6, 2.0, 2.6)])
			info.surface = "wood"
			info.pen = 9999.0
		"bleachers":
			for i in 4:
				mk.box("metal_galv", Vector3(0, 0.4 + i * 0.4, -0.9 + i * 0.6), Vector3(6.0, 0.06, 0.5))
				mk.box("metal_galv", Vector3(0, 0.2 + i * 0.4, -0.65 + i * 0.6), Vector3(6.0, 0.4 + i * 0.4, 0.04))
			for x in [-2.9, 0.0, 2.9]:
				mk.tube("metal_grey", Vector3(x, 0, -1.2), Vector3(x, 1.7, 1.0), 0.05, 0.05, 5)
				mk.tube("metal_grey", Vector3(x, 0, 1.0), Vector3(x, 1.7, 1.0), 0.05, 0.05, 5)
			for i in 4:
				cols.append([Vector3(0, (0.43 + i * 0.4) * 0.5, -0.9 + i * 0.6), Vector3(6.0, 0.43 + i * 0.4, 0.6)])
			info.pen = 12.0
		"backstop":
			for x in [-4.0, -2.0, 0.0, 2.0, 4.0]:
				var z := absf(x) * absf(x) * 0.12
				mk.tube("metal_galv", Vector3(x, 0, z), Vector3(x, 4.5, z), 0.05, 0.05, 6)
			for i in 4:
				var x0 := -4.0 + i * 2.0
				var z0 := x0 * x0 * 0.12
				var x1 := x0 + 2.0
				var z1 := x1 * x1 * 0.12
				var c := Vector3((x0 + x1) * 0.5, 2.2, (z0 + z1) * 0.5)
				var ln := Vector2(x1 - x0, z1 - z0).length()
				var ang := rad_to_deg(atan2(-(z1 - z0), x1 - x0))
				mk.box("chainlink", c, Vector3(ln, 4.4, 0.01), 0.0, Vector3(0, ang, 0))
				cols.append([c, Vector3(ln, 4.4, 0.12), Vector3(0, ang, 0)])
			info.pen = 0.0
			info.shadow = false
		"flag_pole":
			mk.tube("metal_galv", Vector3(0, 0, 0), Vector3(0, 9.0, 0), 0.08, 0.05, 6)
			mk.box("fabric_blue", Vector3(0, 8.3, 0.8), Vector3(0.02, 0.9, 1.5), 0.0, Vector3(0, 0, 4))
			cols.append([Vector3(0, 3.0, 0), Vector3(0.2, 6.0, 0.2)])
		"gurney_tipped":
			mk.box("metal_grey", Vector3(0, 0.31, 0), Vector3(0.62, 0.05, 1.9), 0.01, Vector3(0, 0, 80))
			mk.box("mattress", Vector3(-0.1, 0.33, 0.1), Vector3(0.58, 0.07, 1.82), 0.02, Vector3(0, 6, 88))
			cols.append([Vector3(0, 0.33, 0), Vector3(0.3, 0.66, 1.9)])
			info.pen = 8.0
		"sign_board":
			mk.box("metal_grey", Vector3(-1.3, 1.25, 0), Vector3(0.08, 2.5, 0.08))
			mk.box("metal_grey", Vector3(1.3, 1.25, 0), Vector3(0.08, 2.5, 0.08))
			mk.box("metal_white", Vector3(0, 2.0, 0), Vector3(2.8, 1.0, 0.05))
			cols.append([Vector3(0, 1.25, 0), Vector3(2.8, 2.5, 0.1)])
			info.pen = 1.0
		_:
			return false
	return true

# ------------------------------------------------------------------ shared shapes

static func _sofa(mk: MeshKit, w: float, mat: String) -> void:
	mk.box(mat, Vector3(0, 0.28, 0.05), Vector3(w - 0.3, 0.22, 0.75), 0.05)
	mk.box(mat, Vector3(0, 0.13, 0), Vector3(w, 0.26, 0.9), 0.04)
	mk.box(mat, Vector3(0, 0.6, -0.36), Vector3(w, 0.62, 0.2), 0.06)
	for x in [-w * 0.5 + 0.1, w * 0.5 - 0.1]:
		mk.box(mat, Vector3(x, 0.38, 0.02), Vector3(0.2, 0.5, 0.86), 0.06)

static func _bed(mk: MeshKit, w: float, blanket: String) -> void:
	mk.box("wood", Vector3(0, 0.2, 0), Vector3(w, 0.25, 2.05), 0.02)
	mk.box("mattress", Vector3(0, 0.42, 0.03), Vector3(w - 0.08, 0.2, 1.95), 0.05)
	mk.box(blanket, Vector3(0, 0.53, 0.35), Vector3(w - 0.04, 0.05, 1.3), 0.02, Vector3(0, 3, 0))
	mk.box("wood_dark", Vector3(0, 0.6, -1.02), Vector3(w + 0.04, 1.2, 0.06), 0.02)
	var n := 2 if w > 1.2 else 1
	for i in n:
		var x := 0.0 if n == 1 else (-0.38 + i * 0.76)
		mk.box("plastic_white", Vector3(x, 0.58, -0.78), Vector3(0.6, 0.12, 0.38), 0.05)

static func _wood_chair(mk: MeshKit, pos: Vector3, rot: float) -> void:
	mk.push_at(pos, Vector3(0, rot, 0))
	mk.box("wood", Vector3(0, 0.45, 0), Vector3(0.42, 0.04, 0.42))
	mk.box("wood", Vector3(0, 0.75, 0.19), Vector3(0.42, 0.55, 0.04))
	for x in [-0.18, 0.18]:
		for z in [-0.18, 0.18]:
			mk.box("wood_dark", Vector3(x, 0.22, z), Vector3(0.04, 0.44, 0.04))
	mk.pop()
