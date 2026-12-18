extends SceneTree
## Compact review sheets. Keep the 1920x1080 originals for inspection.
func _initialize() -> void:
	for id in OS.get_cmdline_user_args():
		var dir := "res://temp/peds/"+id+"/"
		var views := ["approach","near"]
		if id=="woodlands":
			views.append("interior")
		var sheet := Image.create_empty(1280,views.size()*360,false,Image.FORMAT_RGB8)
		for i in views.size():
			for j in 2:
				var frame := Image.load_from_file(dir+["before_","high_"][j]+views[i]+".jpg")
				frame.resize(640,360,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(frame,Rect2i(0,0,640,360),Vector2i(640*j,360*i))
		sheet.save_jpg(dir+"review.jpg",.94)
	quit()
