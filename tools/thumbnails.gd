## Regenerate the catalog previews with Godot's Compatibility renderer.
extends SceneTree

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	root.size = Vector2i(384,320)
	root.content_scale_size = Vector2i.ZERO
	root.transparent_bg = true
	root.msaa_3d = Viewport.MSAA_4X
	var c := Camera3D.new()
	root.add_child(c)
	c.position.z = 5.0
	c.fov = 21.5
	var m := MeshInstance3D.new()
	root.add_child(m)
	var filters:=OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at("res://catalog"):
		if file.get_extension()!="tres": continue
		var id:=file.get_basename()
		if filters and id not in filters: continue
		var entry=load("res://catalog/"+file)
		m.mesh=entry.mesh
		m.material_override=entry.material.duplicate()
		m.material_override.set_shader_parameter("transmission_view",0.0)
		m.rotation_degrees=entry.初始角度+Vector3(7,0,0)
		m.scale=Vector3.ONE*entry.展示比例*0.92
		m.position.y=0.04
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var snapshot := root.get_texture().get_image()
		snapshot.save_png("res://ui/" + id + ".png")
	quit()
