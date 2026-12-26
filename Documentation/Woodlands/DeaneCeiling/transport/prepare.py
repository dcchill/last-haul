"""Create temporary scripts in the imported project. Run at repository root."""
from pathlib import Path
here=Path(__file__).resolve().parent
out=Path(".godot/transport")
out.mkdir(exist_ok=True,parents=True)
survey=Path("tools/environment/regional.gd")
def scene(name,text):
    p=out/(name+".gd")
    p.write_text(text)
    p.with_suffix(".tscn").write_text(survey.with_suffix(".tscn").read_text().replace(str(survey),str(p)))
scene("chart",(here/"chart").read_text())
(out/"transport.gd").write_text((here/"transport").read_text())
s=survey.read_text()
a=s.index('\t\tawait _frame(key,"clear",hour,0.)')
b=s.index('\nfunc _place(',a)
s=s[:a]+'''		if key!="market_in": continue
		get_viewport().disable_3d=false
		grade._sky_time=24.
		air.cover=0.
		air.elapsed=24.
		raid.zone.light_for_hour(hour)
		grade.snap()
		var site: Node3D = raid.zone.district.city.buildings.main_1801.host
		var lab=load("res://.godot/transport/transport.gd").new()
		lab.install(site)
		var eye=cam.global_transform
		var rid=get_viewport().get_viewport_rid()
		var trace=FileAccess.open(folder+"/samples.csv",FileAccess.WRITE)
		trace.store_line("pose,mode,block,frame,us,gpu,cpu,calls,bytes,cells")
		for pose in ["entry","aisle","return"]:
			cam.global_transform=eye
			if pose!="entry":
				cam.global_position=site.to_global(Vector3(.75,1.61,-3.35))
				cam.look_at(site.to_global(Vector3(1.1,.25,-5.65) if pose=="aisle" else Vector3(1.1,1.55,-.15)))
			for j in 12: await RenderingServer.frame_post_draw
			print("POSE ",pose," ",cam.global_transform," ",cam.fov," ",grade.env.tonemap_exposure)
			for mode in ["base","visibility","bounce","spec","local","joint"]:
				lab.apply(mode,grade.env)
				for j in 5: await RenderingServer.frame_post_draw
				var im=get_viewport().get_texture().get_image()
				im.save_png(folder+"/"+pose+"_"+mode+".png")
				print("CAPTURE ",pose," ",mode," ",im.get_size())
			if pose=="entry":
				var block=0
				for mode in ["base","local","joint","joint","base","local","local","joint","base"]:
					lab.apply(mode,grade.env)
					for j in 6: await RenderingServer.frame_post_draw
					var t=Time.get_ticks_usec()
					for j in 16:
						await RenderingServer.frame_post_draw
						var now=Time.get_ticks_usec()
						trace.store_csv_line(PackedStringArray([pose,mode,block,j,now-t,RenderingServer.viewport_get_measured_render_time_gpu(rid),RenderingServer.viewport_get_measured_render_time_cpu(rid),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),raid.zone.district.city._cells.stats().resident]))
						t=now
					trace.flush()
					block+=1
			lab.apply("base",grade.env)
		var path=FileAccess.open("res://Documentation/Woodlands/DeaneCeiling/A.csv",FileAccess.READ)
		path.get_line()
		var frames=[]
		while not path.eof_reached():
			var record=path.get_csv_line()
			var tick=int(record[0])
			if tick>=450 and tick<=756: frames.append(record)
		for mode in ["base","joint","local"]:
			lab.apply(mode,grade.env)
			for row in frames:
				cam.global_position=Vector3(float(row[1]),float(row[2])+1.64,float(row[3]))
				cam.rotation=Vector3(0.,float(row[4]),0.)
				for j in (10 if row==frames[0] else 2): await RenderingServer.frame_post_draw
				var im=get_viewport().get_texture().get_image()
				im.resize(1440,810,Image.INTERPOLATE_BILINEAR)
				im.save_jpg(folder+"/"+mode+"_"+row[0]+".jpg",.96)
			print("REPLAY ",mode," ",frames.size())
		lab.apply("base",grade.env)
		get_tree().quit()
		return
	get_tree().quit(3)
''' + s[b:]
scene("pilot",s.replace('Vector2i(1920,1080)','Vector2i(2560,1440)').replace('raid.setup(cond)','get_viewport().disable_3d=true\n\traid.setup(cond)'))

# First timing sequence, before the local normalization experiment.
import sys
if 'initial' in sys.argv:
    p=out/'pilot.gd'
    text=p.read_text().replace('["base","visibility","bounce","spec","local","joint"]','["base","visibility","bounce","spec"]')
    text=text.replace('["base","local","joint","joint","base","local","local","joint","base"]','["base","bounce","spec","spec","base","bounce","bounce","spec","base"]')
    p.write_text(text[:text.index('		var path=FileAccess.open("res://Documentation')]+text[text.index('		get_tree().quit()\n		return',text.index('		var path=FileAccess.open("res://Documentation')):])
