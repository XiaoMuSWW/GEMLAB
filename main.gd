extends Node2D

const LIGHTS := [
	[Vector3(1.0,0.94,0.83),1.0,0.0],
	[Vector3(0.91,0.97,1.06),0.67,-0.75],
	[Vector3(1.10,0.82,0.57),1.05,0.86],
	[Vector3(1.16,0.76,0.38),0.91,0.0]
]
@onready var stone: MeshInstance3D = $Display/Stone
@onready var plinth: MeshInstance3D = $Display/Plinth
@onready var sun: DirectionalLight3D = $Display/Sun
@onready var cam: Camera3D = $Display/Camera
@onready var ground: ShaderMaterial = $Display/Daylight.mesh.material
@onready var stage: ShaderMaterial = plinth.material_override
const GalleryUI := preload("res://ui/gallery.gd")
var ui: GalleryUI
const Spec=preload("res://ui/specimen.gd")
var specimen: Spec:
	get: return ui.entries[index]

var index := 0
var light_index := 0
var azimuth := 0.0
var auto_spin := false
var focused := false
var zoom := 1.0
var rotation_q := Quaternion.IDENTITY
var appearance: ShaderMaterial
var originals: Array[ShaderMaterial] = []
var presets: Array[ShaderMaterial] = []
var shape: Array[Mesh] = []
var dragging := false
var finger := -1
var radius_points := PackedVector3Array()
var switch_time := 1.0
var orbit := 0.0
var observation_center := Vector2.ZERO
var comparing := false

func resolve_gallery() -> GalleryUI:
	var node := get_node_or_null("Overlay/Gallery")
	if node is GalleryUI:
		return node
	# A broken exported subscene can arrive as a plain placeholder Node.
	# Resolve the original external scene independently of that instance.
	var scene := ResourceLoader.load("res://ui/Gallery.tscn", "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if scene == null or not scene.can_instantiate():
		return null
	var replacement := scene.instantiate()
	if not replacement is GalleryUI:
		if replacement: replacement.free()
		return null
	if node:
		$Overlay.remove_child(node)
		node.queue_free()
	replacement.name = "Gallery"
	$Overlay.add_child(replacement)
	return replacement

func _ready() -> void:
	ui = resolve_gallery()
	if ui == null or ui.entries.is_empty():
		set_process(false)
		set_process_input(false)
		var notice := Label.new()
		notice.text = "界面加载失败，请重新导出网页。" if ui == null else "标本列表为空，请检查 Gallery 中的网格、材质和缩略图。"
		notice.add_theme_font_override("font", preload("res://fonts/regular.tres"))
		notice.add_theme_color_override("font_color", Color("202931"))
		notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		$Overlay.add_child(notice)
		notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	for entry in ui.entries:
		originals.append(entry.material)
		presets.append(entry.material.duplicate())
		shape.append(entry.mesh)
	get_viewport().size_changed.connect(layout)
	ui.setup(self)
	select(0)
	layout()

func layout() -> void:
	var size := get_viewport_rect().size
	var aspect := size.x / size.y
	var tall := aspect < 1.18
	var vspan := maxf(3.31,5.56/aspect) if not focused else maxf(2.84,3.08/aspect)
	if tall and not focused:
		vspan = maxf(5.88,2.95/aspect)
	var aim := Vector2(0.5-0.019*clampf((1.79-aspect)/0.24,0,1),0.38)
	if tall:
		aim = Vector2(0.5,0.288)
	if focused:
		aim = Vector2(0.5,0.5)
	observation_center=aim
	var depth := vspan/(2*tan(deg_to_rad(cam.fov)*0.5))
	var right := (0.5-aim.x)*vspan*aspect
	var up := (aim.y-0.5)*vspan
	cam.position = cam.basis*Vector3(right,up,depth)
	plinth.visible=not focused
	ground.set_shader_parameter("pedestal",not focused)
	var footprint:=PackedVector2Array()
	for i in 6:
		var base:Vector3=plinth.position+plinth.corner(i)*0.986+Vector3.DOWN*plinth.DEPTH
		footprint.append(cam.unproject_position(base)/size)
	ground.set_shader_parameter("footprint",footprint)
	ground.set_shader_parameter("viewport_ratio",Vector2(aspect,1.0))
	ground.set_shader_parameter("sight",aim)
	ground.set_shader_parameter("world_scale",Vector2(vspan*aspect,vspan))
	update_pose()
	ui.arrange()
	glints()

func turn_page(direction: int) -> void:
	if shape.is_empty(): return
	var page:=floori(float(index)/ui.PAGE_SIZE)+direction
	select(posmod(page,ceili(float(shape.size())/ui.PAGE_SIZE))*ui.PAGE_SIZE)

func select(id: int) -> void:
	if shape.is_empty(): return
	comparison(false)
	ui.slider_id = -1
	index = posmod(id,shape.size())
	stone.mesh = shape[index]
	ui.update_lens_source()
	ui.begin_entry()
	appearance = presets[index]
	stone.material_override = appearance
	stage.set_shader_parameter("cast_color",Vector3(specimen.反光颜色.r,specimen.反光颜色.g,specimen.反光颜色.b))
	ground.set_shader_parameter("gauge",specimen.重影参照线)
	stage.set_shader_parameter("transmission",specimen.透光强度)
	radius_points.clear()
	for v in stone.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if not specimen.启用闪光 or not radius_points.has(v):
			radius_points.append(v)
	reset_pose()
	update_light()
	switch_time = 0.0

func update_light() -> void:
	var mode: Array = LIGHTS[light_index]
	var angle: float = mode[2]+azimuth
	var dir := Vector3(-0.67,0.88,0.38).rotated(Vector3.UP,-angle).normalized()
	var tint: Vector3 = mode[0]
	sun.light_color = Color(tint.x,tint.y,tint.z)
	sun.light_energy = mode[1]
	sun.look_at(-dir,Vector3.UP)
	for mat in [appearance,stage]:
		mat.set_shader_parameter("azimuth",angle)
	appearance.set_shader_parameter("sun_dir",dir)
	appearance.set_shader_parameter("sunlight",tint)
	appearance.set_shader_parameter("light_energy",mode[1])
	refresh()

func glints() -> void:
	$Display/Glints.align(stone,cam,radius_points,specimen.启用闪光,sun.basis.z,sun.light_energy)

func refresh() -> void:
	glints()
	ui.queue_redraw()

# Compare one characteristic at a time without altering a user's edited preset.
func comparison(active: bool) -> void:
	if active==comparing or (active and ui.panel=="tune"):
		return
	comparing=active
	appearance=presets[index]
	if active:
		appearance=appearance.duplicate()
		appearance.set_shader_parameter(specimen.对照参数,false if specimen.对照参数=="show_bands" else 0.0)
	stone.material_override=appearance
	update_light()

func change_zoom(value: float) -> void:
	zoom=clampf(value,0.62,1.35)
	update_pose()
	ui.queue_redraw()

func restore_material() -> void:
	presets[index] = originals[index].duplicate()
	appearance = presets[index]
	stone.material_override = appearance
	azimuth = 0
	update_light()

func reset_pose() -> void:
	rotation_q=Quaternion.from_euler(specimen.初始角度*PI/180.0)

	orbit=0
	zoom=1.0
	update_pose()
	ui.queue_redraw()

func update_pose() -> void:
	var size: float = specimen.展示比例*zoom*(1.0-0.08*pow(1.0-switch_time,3))
	var settle:=Quaternion(Vector3.UP,-0.21*pow(1.0-switch_time,3.0))
	var basis := Basis(settle*rotation_q).scaled(Vector3.ONE*size)
	var bottom := 0.0
	for point in radius_points:
		bottom=minf(bottom,(basis*point).y)
	var y := maxf(-0.97-bottom,specimen.悬浮高度)
	stone.transform = Transform3D(basis,Vector3(0,0.0 if focused else y,0))
	glints()

func _process(dt: float) -> void:
	if switch_time < 1.0:
		switch_time=clampf((Time.get_ticks_msec()-ui.entry_started)/310.0,0.0,1.0)
		update_pose()
	if auto_spin and not dragging and not comparing:
		var angle := minf(dt,0.14)*0.26
		orbit+=angle
		rotation_q = (Quaternion(Vector3.UP,angle)*rotation_q).normalized()

		update_pose()

func toggle_focus() -> void:
	comparison(false)
	ui.slider_id = -1
	focused = not focused
	ui.panel = ""
	layout()

func press(p: Vector2) -> void:
	if not ui.click(p):
		dragging=not ui.inspecting

func release() -> void:
	if ui.is_hold:
		ui.is_hold=false
		comparison(false)
	dragging=false
	ui.slider_id=-1
	ui.queue_redraw()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not shape.is_empty():
		finger=-1
		release()
		comparison(false)

func motion(pos: Vector2, delta: Vector2) -> void:
	ui.hover(pos)
	if dragging:
		if auto_spin:
			auto_spin=false
			ui.queue_redraw()
		var d := delta * (4.6 / minf(get_viewport_rect().size.x,get_viewport_rect().size.y))
		var turn := Quaternion(Vector3.UP,d.x)*Quaternion(Vector3.RIGHT,d.y)
		rotation_q=(turn*rotation_q).normalized()

		orbit+=d.x
		update_pose()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo and event.keycode==KEY_C:
		comparison(event.pressed)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT: select(index-1)
			KEY_RIGHT: select(index+1)
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				var next_id:int=floori(float(index)/ui.PAGE_SIZE)*ui.PAGE_SIZE+event.keycode-KEY_1
				if next_id<shape.size(): select(next_id)
			KEY_PAGEUP, KEY_PAGEDOWN:
				turn_page(1 if event.keycode==KEY_PAGEDOWN else -1)
			KEY_SPACE:
				auto_spin=not auto_spin
				ui.queue_redraw()
			KEY_R: reset_pose()
			KEY_F: toggle_focus()
			KEY_L: ui.toggle_lens()
			KEY_ESCAPE:
				if ui.panel != "":
					ui.slider_id=-1
					ui.panel=""
					ui.queue_redraw()
				elif ui.inspecting: ui.toggle_lens()
				elif focused: toggle_focus()
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed: press(event.position)
			else: release()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			change_zoom(zoom+(0.07 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -0.07))
	if event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		motion(event.position,event.relative)
	if event is InputEventMagnifyGesture:
		change_zoom(zoom*event.factor)
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1:
			finger=event.index
			press(event.position)
		elif not event.pressed and finger==event.index:
			release()
			finger=-1
	if event is InputEventScreenDrag and event.index==finger:
		motion(event.position,event.relative)
