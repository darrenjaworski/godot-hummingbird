extends SceneTree
## Drops faint halo pixels, crops to the visible sprite and resizes to a width.
func _init():
	var a := OS.get_cmdline_user_args()
	var im := Image.load_from_file(a[0]); im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			if im.get_pixel(x, y).a < 0.1: im.set_pixel(x, y, Color(0,0,0,0))
	var r := im.get_used_rect()
	im = im.get_region(r)
	im.fix_alpha_edges()
	var w := int(a[2])
	im.resize(w, roundi(float(w) * r.size.y / r.size.x), Image.INTERPOLATE_LANCZOS)
	im.save_png(a[1]); print("cropped ", r, " -> ", im.get_size()); quit()
