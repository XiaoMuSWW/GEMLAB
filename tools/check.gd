## Run after importing resources with godot --headless --script tools/check.gd
extends SceneTree

const Fit := preload("res://addons/gemlab/optics/fit.gd")
const CUTS = preload("res://tools/cut_stones.gd").NAMES
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures+=1

func _initialize() -> void:
	verify.call_deferred()

func check_gallery_startup() -> void:
	var scene := preload("res://main.tscn")
	var recovered = scene.instantiate()
	recovered.get_node("Overlay/Gallery").free()
	var placeholder := Node.new()
	placeholder.name = "Gallery"
	recovered.get_node("Overlay").add_child(placeholder)
	root.add_child(recovered)
	check(recovered.ui != null and recovered.shape.size() == CUTS.size(), "Gallery placeholder recovery")
	recovered.turn_page(1)
	check(recovered.index == 5 and recovered.stone.mesh != null, "Paging after recovery")
	recovered.free()

	var empty = scene.instantiate()
	empty.get_node("Overlay/Gallery").标本列表.clear()
	root.add_child(empty)
	empty.turn_page(-1)
	empty.select(0)
	check(empty.shape.is_empty() and not empty.is_processing_input(), "Empty catalog startup")
	empty.free()

func verify() -> void:
	check_gallery_startup()
	var demo = preload("res://main.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	check(demo.ui.entries.size()==CUTS.size(),"Catalog size")
	var planes_by_id:={"diamond":89,"ruby":91,"emerald":70,"calcite":58,"agate":0,"star_sapphire":0,"black_opal":0,"moonstone":0,"tiger_eye":0,"sunstone":0,"lapis":0,"watermelon":65,"ametrine":70,"alexandrite":82,"tanzanite":85,"labradorite":0,"malachite":0,"turquoise":0,"amber":0,"pearl":0}
	var spreads:={"diamond":0.044,"ruby":0.018,"emerald":0.014,"calcite":0.02275,"agate":0,"star_sapphire":0,"black_opal":0,"moonstone":0,"tiger_eye":0,"sunstone":0,"lapis":0,"watermelon":0.017,"ametrine":0.013,"alexandrite":0.015,"tanzanite":0.03,"labradorite":0,"malachite":0,"turquoise":0,"amber":0,"pearl":0}
	var polished_ids:={"labradorite":11,"malachite":12,"turquoise":13,"amber":14,"pearl":15}
	var seen: Dictionary = {}
	for i in demo.ui.entries.size():
		demo.select(i)
		var entry=demo.ui.entries[i]
		var key:String=entry.mesh.resource_path.get_file().get_basename()
		check(key in CUTS and not seen.has(key), "Unknown or duplicate: "+key)
		seen[key]=true
		check(entry.thumbnail!=null and entry.观察提示!="" and entry.中文名!="","Missing specimen info "+key)
		check(entry.material.get_shader_parameter(entry.滑杆参数)>0,"Inactive primary control "+key)
		var sample: MeshInstance3D=load("res://addons/gemlab/examples/"+key+".tscn").instantiate()
		var preset: ShaderMaterial=sample.material_override
		check(sample.mesh==demo.stone.mesh and preset==demo.originals[i],"Disconnected sample")
		check(demo.ui.charts[i].size()>10,"Missing cut drawing")
		var field:String=entry.对照参数
		var edit=demo.appearance
		var before=edit.get_shader_parameter(field)
		demo.comparison(true)
		check(demo.comparing and not demo.appearance.get_shader_parameter(field),"Comparison did not hide "+field)
		check(edit.get_shader_parameter(field)==before,"Edited sample changed during comparison")
		demo.comparison(false)
		check(demo.appearance==edit and demo.stone.material_override==edit,"Material not restored")
		demo.ui.toggle_lens()
		var view: SubViewport=demo.ui.loupe_view
		check(demo.ui.lens.visible and (view.render_target_update_mode==SubViewport.UPDATE_ALWAYS)==(i!=3),"Wrong loupe source")
		demo.ui.toggle_lens()
		check(view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Background loupe still active")
		var count: int=preset.get_shader_parameter("facet_count")
		if key in polished_ids:
			check(preset.get_shader_parameter("phenomenon")==polished_ids[key],"Wrong effect for "+key)
		check(count==planes_by_id[key],"Plane count")
		var planes: PackedVector4Array=preset.get_shader_parameter("facets")
		for j in count:
			var plane:=planes[j]
			var n:=Vector3(plane.x,plane.y,plane.z)
			var maximum := -INF
			for v in sample.mesh.get_faces():
				maximum=maxf(maximum,n.dot(v))
			check(absf(maximum-plane.w)<0.0001, "Plane not supporting "+key+" "+str(j))
		check(is_equal_approx(float(preset.get_shader_parameter("dispersion")),spreads[key]),"Dispersion preset")
		for s in demo.ui.sliders():
			if s[1]!="azimuth":
				var v=demo.appearance.get_shader_parameter(s[1])
				check(v!=null and v>=s[2] and v<=s[3],"Slider range "+s[1])
		demo.appearance.set_shader_parameter("ior",2.61)
		check(preset.get_shader_parameter("ior")!=2.61,"Preset overwritten")
		demo.restore_material()
		check(demo.appearance.get_shader_parameter("ior")==preset.get_shader_parameter("ior"),"Restore")
		for k in 12:
			demo.rotation_q=Quaternion(Vector3.RIGHT,k*PI/6)
			demo.zoom=1.35
			demo.update_pose()
			for v in demo.radius_points:
				if (demo.stone.transform*v).y<demo.plinth.position.y:
					check(false,"Cut through display")
					break
		sample.free()
	var cube:=BoxMesh.new()
	cube.size=Vector3(1,2,3)
	var fit:=Fit.apply(cube,demo.originals[1])
	check(fit.get_shader_parameter("facet_count")==6,"Expected a six-plane hull")
	check(fit.get_shader_parameter("half_size")==cube.size/2,"Half extents")
	check(not fit.get_shader_parameter("edge_uv"),"External mesh UV")
	var smooth:=Fit.apply(SphereMesh.new(),demo.originals[0])
	check(smooth.get_shader_parameter("facet_count")==0,"Expected ellipsoid")
	demo.select(-1)
	check(demo.index==demo.ui.entries.size()-1,"Selection wraparound")
	demo.turn_page(1)
	check(demo.index==0,"Page wraparound")
	demo.turn_page(-1)
	check(demo.index==floori(float(CUTS.size()-1)/demo.ui.PAGE_SIZE)*demo.ui.PAGE_SIZE,"Reverse page wraparound")
	demo.select(4)
	var prior = demo.rotation_q
	demo.press(Vector2(500,300))
	demo.motion(Vector2(555,289),Vector2(55,-11))
	demo.release()
	check(not demo.rotation_q.is_equal_approx(prior),"Pointer rotation")
	var wheel:=InputEventMouseButton.new()
	wheel.pressed=true
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	demo._input(wheel)
	check(demo.zoom>1,"Wheel zoom")
	demo.reset_pose()
	check(is_equal_approx(demo.zoom,1.0) and prior.is_equal_approx(demo.rotation_q),"Pose reset")
	demo.change_zoom(5)
	check(is_equal_approx(demo.zoom,1.35),"Zoom limit")
	demo.reset_pose()
	demo.comparison(true)
	demo.select(0)
	check(not demo.comparing and demo.appearance==demo.presets[0],"Hold leaked into next specimen")
	demo.ui.panel="tune"
	demo.comparison(true)
	check(not demo.comparing,"Comparison overrides calibration mode")
	print("Gem Lab test failures: ",failures)
	quit(1 if failures else 0)
