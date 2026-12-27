@tool
extends Control

const Spec = preload("res://ui/specimen.gd")
const SANS = preload("res://fonts/regular.tres")
const BOLD = preload("res://fonts/bold.tres")
const TECH = preload("res://fonts/Rajdhani-SemiBold.ttf")
const CutView = preload("res://ui/cut_view.gd")
const PAGE_SIZE = 5
const HEADER_Y := 50.0
const LOGO_SIZE := 30.0
@onready var godot_logo: Sprite2D = $GodotLogo

@export_group("图鉴")
## 拖动资源调整顺序。双击目录中的 .tres 即可改文字。
@export var 标本列表: Array[Spec] = []
## 在 2D 编辑器中预览对应编号。运行时从第一颗开始。
@export_range(1,1000) var 预览编号:=1

@export_group("界面文字")
@export var 标题:="宝石"
@export var 光学调节:="光学调节"
@export var 按住对照:="按住对照"
@export var 对照前缀:="已隐去"
@export var 恢复预设:="恢复预设"
@export var 光照名称:=PackedStringArray(["自然日光","阴天漫射","黄昏暖光","白炽灯光"])
@export var 工具提示:=PackedStringArray(["观察镜  L","旋转  Space","复位  R"])
@export var 调节名称:=PackedStringArray(["光照方位","折射率","粗糙度","吸收强度","色散 B–G","火彩增益"])

@export_group("版式")
@export_range(0,32) var 标识间距:=12
@export_range(24,80) var 名称字号:=58
@export_range(16,34) var 特征字号:=26
@export_range(12,24) var 正文字号:=18
@export var 名称偏移:=Vector2.ZERO
@export var 特征偏移:=Vector2.ZERO
@export_range(0.05,2.0) var 浮现秒数:=0.63
@export_group("配色")
@export var ink:=Color("202931")
@export var type_color:=Color("45535e")
@export var faint:=Color("63737f")
@export var rule:=Color("b9c4cc")
@export var white:=Color("f9fbfc")
@export var accent:=Color("396678")

var entries: Array[Spec] = []
var selected_index: int:
	get: return host.index if host else clampi(预览编号-1,0,entries.size()-1)
var current: Spec:
	get: return entries[selected_index]
var preview_timer:=0.0
var host
var panel := ""
var slider_id := -1
var hot := ""
var targets := {}
var unit := 1.0
var w := 1440.0
var h := 810.0
var small := false
var margin := 0.0
var boundary := 0.0
var tray_top := 0.0
var center := Vector2.ZERO
var dial_size := 0.0
var charts: Array[PackedVector2Array]=[]
var lens: TextureRect
var loupe_view: SubViewport
var loupe_camera: Camera3D
var inspecting := false
var scope_at := Vector2.ZERO
var scope_r := 0.0
var entrance := 0.0
var entry_started := 0
var last_frame := 0
var tab_motion: Array[float]=[]
var hover_clock := 0.0
var panel_time := 1.0
var previous_panel := ""
var is_hold := false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	read_catalog()

func read_catalog() -> void:
	entries.clear()
	for entry in 标本列表:
		if entry and entry.usable():
			entries.append(entry)
	tab_motion.resize(entries.size())
	tab_motion.fill(0.0)

func setup(owner_node) -> void:
	host=owner_node
	for entry in entries:
		charts.append(CutView.build(entry.mesh,entry.重影参照线,entry.material.get_shader_parameter("banded")))
	lens=TextureRect.new()
	loupe_view=SubViewport.new()
	loupe_camera=Camera3D.new()
	lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens.show_behind_parent=true
	lens.material=ShaderMaterial.new()
	add_child(lens)
	# A small off-axis view resolves the actual facets at 2.5×. Only its
	# circular field needs to be rendered, with no copy of the HUD.
	add_child(loupe_view)
	loupe_view.world_3d=get_viewport().world_3d
	loupe_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	loupe_view.msaa_3d=Viewport.MSAA_4X
	loupe_view.add_child(loupe_camera)
	lens.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	lens.texture=loupe_view.get_texture()
	lens.material.shader=preload("res://ui/loupe.gdshader")
	lens.visible=false

func arrange() -> void:
	var view:=get_viewport_rect().size if host else size
	small=view.aspect()<1.18
	unit=minf(view.y/810.0,view.x/1310.0) if not small else minf(view.x/674.0,view.y/1090.0)
	w=view.x/unit
	h=view.y/unit
	margin=clampf(w*0.045,36,86)
	godot_logo.visible=not host or not host.focused
	godot_logo.position=Vector2(margin+LOGO_SIZE*0.5,HEADER_Y)*unit
	godot_logo.scale=Vector2.ONE*LOGO_SIZE*unit/godot_logo.texture.get_width()
	boundary=0.53*h if small else 0.0
	tray_top=h-137.0
	center=(host.observation_center if host else Vector2(0.5,0.288 if small else 0.38))*Vector2(w,h)
	if not host: return
	dial_size=minf(w*0.37,h*0.21) if small else minf(h*0.325,w*0.23)
	scope_r=clampf(dial_size*0.415,77,168)
	var screen_scale:=get_viewport().get_final_transform().get_scale().x
	var pixels:=clampi(ceili(scope_r*2.0*unit*screen_scale*1.35),256,750)
	loupe_view.size=Vector2i(pixels,pixels)
	loupe_camera.global_transform=host.cam.global_transform
	move_lens(center)
	queue_redraw()

func move_lens(p: Vector2) -> void:
	var bottom:=h if host.focused else (boundary if small else tray_top)
	scope_at=p.clamp(Vector2(scope_r+5,scope_r+4),Vector2(w-scope_r-5,bottom-scope_r-14))
	lens.position=(scope_at-Vector2.ONE*scope_r)*unit
	lens.size=Vector2.ONE*scope_r*2.0*unit
	var near_height:float=2.0*host.cam.near*tan(deg_to_rad(host.cam.fov*0.5))
	var aperture:=2.0*scope_r/2.5
	var shift:=(scope_at-Vector2(w,h)*0.5)*Vector2(1,-1)
	loupe_camera.set_frustum(aperture*near_height/h,shift*near_height/h,host.cam.near,host.cam.far)
	host.ground.set_shader_parameter("loupe_center",scope_at/Vector2(w,h))
	host.ground.set_shader_parameter("loupe_extent",Vector2(aperture/w,aperture/h))
	queue_redraw()

func toggle_lens() -> void:
	inspecting=not inspecting
	lens.visible=inspecting
	update_lens_source()
	move_lens(center)

func update_lens_source() -> void:
	var refracting:bool=current.重影参照线
	lens.material.set_shader_parameter("use_screen",refracting)
	loupe_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if inspecting and not refracting else SubViewport.UPDATE_DISABLED

func begin_entry() -> void:
	entry_started=Time.get_ticks_msec()
	entrance=0.0
	move_lens(center)

func _process(dt: float) -> void:
	if host==null:
		preview_timer-=dt
		if preview_timer<=0.0:
			preview_timer=0.2
			read_catalog()
			if not entries.is_empty() and size.x>0 and size.y>0:
				arrange()
				entrance=1.0
				tab_motion[selected_index]=1.0
				queue_redraw()
		return
	# Do not stretch a short UI transition into seconds on a slow WebGL frame.
	var now:=Time.get_ticks_msec()
	if last_frame>0:
		dt=maxf(dt,minf((now-last_frame)*0.001,0.5))
	last_frame=now
	if previous_panel!=panel:
		panel_time=0.0
		previous_panel=panel
	var changed:bool=entrance<1.0 or panel_time<1.0 or host.auto_spin or host.dragging
	entrance=clampf((now-entry_started)/maxf(1,1000*浮现秒数),0.0,1.0)
	panel_time=minf(panel_time+dt*4.8,1.0)
	for i in entries.size():
		var goal:=1.0 if i==selected_index else (0.38 if hot==str(i) else 0.0)
		if not is_equal_approx(goal,tab_motion[i]):
			tab_motion[i]=move_toward(tab_motion[i],goal,dt*5.8)
			changed=true
	if hot!="" and hover_clock<0.38:
		hover_clock+=dt
		changed=true
	if changed:
		queue_redraw()

func label(t: String, p: Vector2, pt: int, color:Color=ink, font: Font=SANS, align:=0) -> void:
	if align!=0:
		p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*align*0.5
	if small:
		# Render at higher resolution when the canvas is scaled down on mobile.
		draw_set_transform(p*unit,0,Vector2.ONE*unit*0.5)
		draw_string(font,Vector2.ZERO,t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt*2,color)
		reset_transform()
	else:
		draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

func spaced(t: String,p: Vector2,pt: int,tracking: float,col: Color,font: Font=TECH) -> void:
	for ch in t:
		label(ch,p,pt,col,font)
		p.x+=font.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x+tracking

func line(a: Vector2,b: Vector2,col: Color=rule,stroke:=1.0) -> void:
	draw_line(a,b,col,stroke,true)

func diamond(p: Vector2,r: float,col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),col)

func path(coords: Array,col: Color,stroke: float) -> void:
	var pts:=PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.append(Vector2(coords[i],coords[i+1]))
	draw_polyline(pts,col,stroke,true)

func reset_transform() -> void:
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*unit)

func icon(id: String,p: Vector2,r:=12.0,col:Color=type_color) -> void:
	var k:=r/12.0
	var a:=1.7
	draw_set_transform(p*unit,0.0,Vector2.ONE*unit*k)
	match id:
		"lab":
			draw_colored_polygon(PackedVector2Array([Vector2(-12,-4),Vector2(-6,-11),Vector2(-0.5,-11),Vector2(-6,-4)]),ink)
			draw_colored_polygon(PackedVector2Array([Vector2(-12,-2.5),Vector2(-6,-2.5),Vector2(0,11.5)]),ink)
			draw_colored_polygon(PackedVector2Array([Vector2(12,-2.5),Vector2(6,-2.5),Vector2(0,11.5)]),ink)
			draw_colored_polygon(PackedVector2Array([Vector2(12,-4),Vector2(6,-11),Vector2(0.5,-11),Vector2(6,-4)]),ink)
			diamond(Vector2(0,-3.4),4.55,accent)
		"compare":
			draw_arc(Vector2.ZERO,9,-PI*0.42,PI*0.42,24,col,a,true)
			draw_arc(Vector2.ZERO,9,PI*0.58,PI*1.42,24,col,a,true)
			line(Vector2(0,-12),Vector2(0,12),col,a)
			for i in 3:
				line(Vector2(2,3*i-3),Vector2(7,3*i-3),col,1.25)
		"check": path([-8,0,-2,6,9,-6],col,2.2)
		"lens":
			draw_circle(Vector2(-2,-2),7.2,col,false,a,true)
			draw_arc(Vector2(-2,-2),4.0,3.45,4.86,12,col,1.4,true)
			line(Vector2(3,3),Vector2(10,10),col,2.8)
		"cloud":
			draw_arc(Vector2(-5,2),4.5,PI*0.5,PI*1.55,18,col,a,true)
			draw_arc(Vector2(1,-2),6,PI,TAU,22,col,a,true)
			draw_arc(Vector2(6,2.5),4,-PI*0.5,PI*0.5,16,col,a,true)
			line(Vector2(-5,6.5),Vector2(6,6.5),col,a)
		"dusk":
			draw_arc(Vector2(0,2),6.0,PI,TAU,20,col,a,true)
			path([-11,3,11,3],col,a)
			path([-6,7,7,7],col,a)
			for i in 3:
				var v:=Vector2.from_angle(PI+PI/4*(i+1))
				line(v*7,v*10,col,a)
		"sun":
			draw_circle(Vector2.ZERO,4.6,col,false,a,true)
			for i in 8:
				var v:=Vector2.from_angle(i*PI/4)
				line(v*7.1,v*10.4,col,a)
		"down": path([-6,-3,0,3,6,-3],col,1.9)
		"focus","shrink":
			for i in [-1,1]:
				for j in [-1,1]:
					var m:=9 if id=="focus" else 3
					path([3*i,m*j,9*i,m*j,m*i,m*j,m*i,3*j,m*i,9*j],col,a)
		"tune":
			for i in [-1,0,1]:
				var x:=4 if i==0 else -3
				line(Vector2(-10,i*7),Vector2(x-2.5,i*7),col,a)
				line(Vector2(x+2.5,i*7),Vector2(10,i*7),col,a)
				draw_circle(Vector2(x,i*7),2.4,col,false,a,true)
		"close":
			path([-6,-6,6,6],col,a)
			path([6,-6,-6,6],col,a)
		"reset":
			draw_arc(Vector2.ZERO,8,-2.73,2.63,42,col,a,true)
			path([-8,-10,-8,-2,-1,-3],col,a)
		"spin":
			draw_set_transform(p*unit,-0.18,Vector2(1.0,0.56)*unit*k)
			draw_arc(Vector2.ZERO,10.5,-2.45,3.27,48,col,2.0,true)
			path([-6,-14,-7,-6,-1,-5],col,2)
			draw_set_transform(p*unit,0.0,Vector2.ONE*unit*k)
			draw_circle(Vector2.ZERO,2.35,col,true,-1,true)
		"pause":
			for i in [-1,1]:
				line(Vector2(3*i,-7),Vector2(3*i,7),col,3.1)
		"star":
			for j in 3:
				var ray:=Vector2.from_angle(j*PI/3+PI/6)*11
				line(-ray,ray,col,a)
		"prism":
			path([-11,0,-5,-9,5,-9,11,0,5,9,-5,9,-11,0,11,0,-5,9,-5,-9,11,0],col,1.4)
		"eye":
			path([-12,0,-5,-6,4,-6,12,0,4,6,-5,6,-12,0],col,1.5)
			path([-2,9,2,-9],col,2.6)
		"moon":
			draw_arc(Vector2.ZERO,10,-0.85,3.99,32,col,a,true)
			draw_arc(Vector2(0,-10),7.4,0.4,PI-0.4,24,col,a,true)
		"fleck":
			for p2 in [Vector2(-7,4),Vector2(6,7),Vector2(1,-6)]:
				diamond(p2,3.8,col)
		"zone":
			path([-10,-6,-3,-10,10,-6,10,6,3,10,-10,6,-10,-6],col,a)
			path([-4,8,3,-8],col,a)
		"glow":
			path([-11,5,-3,5,1,-8,5,5,11,5],col,a)
			path([-5,-4,-8,-7],col,a)
			path([6,-4,9,-7],col,a)
		"branch":
			path([-9,8,0,1,5,-10],col,a)
			path([-5,5,-7,-5,-1,0,9,-2,4,6,-3,4],col,1.2)
		"bands":
			for i in [-5,0,5]:
				path([-11,i+4,-6,i+4,-1,i-4,6,i-4,11,i+1],col,a)
		"disp":
			path([-9,8,-1,-8,7,8,-9,8],col,1.35)
			path([-12,-1,-5,-1,2,-2,10,-6],col,1.4)
			path([3,0,11,-1],col,1.25)
			path([4,2,11,4],col,1.25)
		"double":
			path([-11,0,-3,0,6,-7,10,-7],col,a)
			path([-4,0,6,7,10,7],col,a)
			path([-3,-9,-3,9],col,1.15)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*unit)


func sliders() -> Array:
	var rows: Array=[["azimuth",-3.14,3.14,2],["ior",1.05,2.7,3],["roughness",0,0.8,3],["density",0,2.5,2]]
	if current.material.get_shader_parameter("facet_count")>0:
		rows.append(["dispersion",0,0.085,4])
		rows.append(["fire_gain",0,4.0,2])
	for i in rows.size():
		rows[i].push_front(调节名称[i] if i<调节名称.size() else rows[i][0])
	if current.滑杆参数!="dispersion":
		rows.append([current.滑杆名称,current.滑杆参数,current.最小值,current.最大值,current.小数位])
	return rows

func light_label(i: int) -> String:
	return 光照名称[i] if i<光照名称.size() else str(i+1)

func switch_color(id: String, active:=false) -> Color:
	return accent if active else (ink if hot==id else type_color)

func draw_brand() -> void:
	var left:=margin+LOGO_SIZE+标识间距
	icon("lab",Vector2(left+LOGO_SIZE*0.5,HEADER_Y),LOGO_SIZE*0.5)
	spaced(标题,Vector2(left+LOGO_SIZE+14,HEADER_Y+7),20,2.5,ink,BOLD)

func header() -> void:
	var y:=HEADER_Y
	var end:=w-margin
	var focus:=Vector2(end-12,y)
	targets.focus=Rect2(focus-Vector2.ONE*24,Vector2.ONE*48)
	icon("shrink" if host.focused else "focus",focus,14,switch_color("focus"))
	if host.focused: return
	draw_brand()
	var tune:=Vector2(end-165,y)
	targets.tune=Rect2(tune-Vector2(22,25),Vector2(134,50))
	var col:=switch_color("tune",panel=="tune")
	icon("tune",tune,12,col)
	label(光学调节,tune+Vector2(23,7),18,col)
	line(Vector2(end-48,y-11),Vector2(end-48,y+11))
	var light:=Vector2(end-330,y)
	targets.light=Rect2(light-Vector2(22,25),Vector2(161,50))
	col=switch_color("light",panel=="light")
	icon(["sun","cloud","dusk","glow"][host.light_index],light,14,col)
	label(light_label(host.light_index),light+Vector2(23,7),18,col)
	icon("down",light+Vector2(112,0),9,col)

func light_menu() -> void:
	var menu:=Rect2(targets.light.position+Vector2(-6,50-9*(1-panel_time)),Vector2(184,206))
	targets.menu=menu
	draw_rect(Rect2(menu.position+Vector2(0,5),menu.size),Color(ink,0.07))
	draw_rect(menu,white)
	for i in 4:
		var id:="mode"+str(i)
		var row:=Rect2(menu.position+Vector2(6,7+i*48),Vector2(172,48))
		targets[id]=row
		if hot==id: draw_rect(row,Color(accent,0.08))
		var p:=row.position+Vector2(22,24)
		icon(["sun","cloud","dusk","glow"][i],p,13)
		label(light_label(i),p+Vector2(23,7),18,type_color)
		if host.light_index==i: icon("check",p+Vector2(125,0),11,accent)

func fitted(t: String,font: Font,pt: int,limit: float,tracking:=0.0) -> int:
	while pt>10 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x+tracking*(t.length()-1)>limit:
		pt-=1
	return pt

func wrap_note(content: String,width: float,pt: int) -> PackedStringArray:
	var lines:=PackedStringArray()
	for paragraph in content.split("\n"):
		var part:=""
		for ch in paragraph:
			if SANS.get_string_size(part+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width and part!="":
				lines.append(part)
				part=""
			part+=ch
		lines.append(part)
	return lines

func identity(origin: Vector2) -> void:
	var item:=current
	var t:=smoothstep(0,0.69,entrance)
	var p:=origin+Vector2(0,28*(1-t))
	label("%02d"%(selected_index+1),p,21,Color(ink,t),TECH)
	line(p+Vector2(32,-7),p+Vector2(32+58*t,-7),Color(faint,t))
	label("%02d"%entries.size(),p+Vector2(102,0),20,Color(faint,t),TECH)
	var limit:=minf(264,w*0.34) if small else 254.0
	label(item.中文名,p+Vector2(-3,74),fitted(item.中文名,BOLD,名称字号,limit),Color(ink,t),BOLD)
	var gap:=1.6 if item.英文名.length()>12 else 4.5
	spaced(item.英文名,p+Vector2(2,111),fitted(item.英文名,TECH,23,limit,gap),gap,Color(faint,t))
	t=smoothstep(0.17,0.86,entrance)
	var c:=origin+Vector2(22,179+24*(1-t))
	draw_set_transform(c*unit,(1-t)*0.32,Vector2.ONE*unit*22)
	var diagram:=charts[selected_index] if host else CutView.build(item.mesh,item.重影参照线,item.material.get_shader_parameter("banded"))
	draw_multiline(diagram,Color(type_color,0.85*t),1.03/22,true)
	reset_transform()
	label(item.切型,c+Vector2(39,7),fitted(item.切型,SANS,19,limit-62),Color(type_color,t))

func parameter(i: int,p: Vector2,span: float,t: float,primary:=false) -> void:
	var s: Array=sliders()[i]
	var item:=current
	var id:="bar"+str(i)
	var mat:ShaderMaterial=host.presets[selected_index] if host else item.material
	var val:float=host.azimuth if i==0 else mat.get_shader_parameter(s[1])
	var f:=clampf(inverse_lerp(s[2],s[3],val),0,1)
	var digits: int=item.小数位 if primary else s[4]
	var name_text: String=item.滑杆名称 if primary else s[0]
	label(name_text,p,fitted(name_text,SANS,18,span-85),Color(type_color,t))
	label(String.num(val,digits),p+Vector2(span,1),24,Color(ink,t),TECH,2)
	var a:=p+Vector2(0,20)
	var b:=a+Vector2(span,0)
	var at:=a.lerp(b,f)
	line(a,b,Color(rule,t),1.5)
	line(a,at,Color(type_color,t),2.0)
	draw_circle(at,7.0 if hot==id or slider_id==i else 5.0,Color(ink,t),true,-1,true)
	if host and not host.comparing:
		targets[id]=Rect2(a-Vector2(0,16),Vector2(span,34))

func observation(origin: Vector2,span: float) -> void:
	var item:=current
	var t:=smoothstep(0.11,0.77,entrance)
	var p:=origin+Vector2(0,27*(1-t))
	icon(item.图标,p+Vector2(15,-9),16,Color(accent,t))
	label(item.特征标题,p+Vector2(45,0),fitted(item.特征标题,BOLD,特征字号,span-45),Color(ink,t),BOLD)
	var pt:=正文字号+(1 if small else 0)
	var copy:=wrap_note(item.观察提示,span,pt)
	while copy.size()>3 and pt>13:
		pt-=1
		copy=wrap_note(item.观察提示,span,pt)
	var pitch:=minf(pt+11,83.0/maxi(copy.size(),1))
	t=smoothstep(0.2,0.86,entrance)
	p=origin+Vector2(0,24*(1-t))
	for j in copy.size():
		label(copy[j],p+Vector2(0,37+j*pitch),pt,Color(type_color,t))
	t=smoothstep(0.31,1,entrance)
	p=origin+Vector2(0,19*(1-t))
	parameter(4 if item.滑杆参数=="dispersion" else sliders().size()-1,p+Vector2(0,126),span,t,true)
	var at:=p+Vector2(12,198)
	targets.compare=Rect2(at-Vector2(21,24),Vector2(span+12,48))
	if not host: return
	var col:=Color(switch_color("compare",host.comparing),t)
	icon("compare",at,12,col)
	var action:String=对照前缀+item.特征标题 if host.comparing else 按住对照
	label(action,at+Vector2(24,6),fitted(action,SANS,18,span-40 if host.comparing else 87),col)
	if not host.comparing:
		var key:=at+Vector2(122,0)
		draw_rect(Rect2(key-Vector2(12,12),Vector2(24,24)),Color(ink,0.075*t))
		label("C",key+Vector2(0,7),19,col,TECH,1)

func settings(origin: Vector2,span: float) -> void:
	var controls:=sliders()
	var p:=origin+Vector2(0,(1-panel_time)*14.0)
	var width:=span if not small else (span-54)/2
	var rows:=controls.size() if not small else ceili(controls.size()/2.0)
	var step:=53.0
	var title:=current.中文名+"  /  "+光学调节
	label(title,p,fitted(title,BOLD,21,width-24),ink,BOLD)
	var close:=p+Vector2(span-6,-8)
	targets.close=Rect2(close-Vector2.ONE*19,Vector2.ONE*38)
	icon("close",close,13,switch_color("close"))
	for i in controls.size():
		parameter(i,p+Vector2(floori(float(i)/rows)*(width+54),50+step*(i%rows)),width,1.0)
	var at:=p+Vector2(11,52+rows*step)
	var col:=switch_color("restore")
	icon("reset",at,12,col)
	targets.restore=Rect2(at-Vector2(22,21),Vector2(136,42))
	label(恢复预设,at+Vector2(22,7),18,col)

func catalog() -> void:
	var pitch:=minf(w/6.3,146) if small else minf(w/10,144)
	var foot:=h-51.0
	var page:=floori(float(selected_index)/PAGE_SIZE)
	var pages:=ceili(float(entries.size())/PAGE_SIZE)
	var first:=page*PAGE_SIZE
	var count:=mini(PAGE_SIZE,entries.size()-first)
	for i in range(first,first+count):
		var x:=w*0.5+(i-first-(count-1)*0.5)*pitch
		var t:=smoothstep(0,1,tab_motion[i])
		var selected:bool=selected_index==i
		targets[str(i)]=Rect2(x-pitch*0.5,foot-100,pitch,125)
		var width:=minf(78,pitch*0.66)+t*9
		var size_px:=Vector2(width,width*0.833)
		var pos:=Vector2(x,foot-50-8*t)-size_px*0.5
		draw_texture_rect(entries[i].thumbnail,Rect2(pos,size_px),false,Color(1,1,1,0.78+0.22*t))
		label(entries[i].中文名,Vector2(x,foot+5),fitted(entries[i].中文名,BOLD,20 if small else 18,pitch-7),ink if selected else type_color,BOLD if selected else SANS,1)
		if selected:
			var len_px:=23.0*t
			line(Vector2(x-len_px,foot+16),Vector2(x+len_px,foot+16),ink,2.5)
	for d in [-1,1]:
		var id:="prev" if d<0 else "next"
		var p:=Vector2(w*0.5+d*(2.5*pitch+31),foot-41)
		targets[id]=Rect2(p-Vector2(29,42),Vector2(58,84))
		line(p+Vector2(-d*5,-10),p+Vector2(d*5,0),switch_color(id),1.9)
		line(p+Vector2(-d*5,10),p+Vector2(d*5,0),switch_color(id),1.9)

	# Page controls keep the five full-size study thumbnails legible.
	if pages>1:
		var step:=minf(48,(w-70)/pages)
		for j in pages:
			var id:="page"+str(j)
			var p:=Vector2(w*0.5+(j-(pages-1)*0.5)*step,h-14)
			targets[id]=Rect2(p-Vector2(step/2,13),Vector2(step,27))
			var col:=ink if j==page else (type_color if hot==id else rule)
			line(p-Vector2(step*0.35,0),p+Vector2(step*0.35,0),col,3.0)

func toolbar() -> void:
	var y:=tray_top-47 if small else h-77
	for i in 3:
		var id:String=["lens","spin","reset"][i]
		var p:=Vector2(margin+15+i*61,y)
		var active:bool=(i==0 and inspecting) or (i==1 and host.auto_spin)
		targets[id]=Rect2(p-Vector2.ONE*27,Vector2.ONE*54)
		icon("pause" if i==1 and active else id,p,15,switch_color(id,active))
		if active: line(p+Vector2(-10,24),p+Vector2(10,24),accent,2)
		if hot==id and hover_clock>0.25 and not small:
			var hint:String=工具提示[i] if i<工具提示.size() else ""
			label(hint,p+Vector2(0,-31),16,type_color,SANS,1)
	var pos:=Vector2(w-margin-93,y)
	for d in [-1,1]:
		var id:="minus" if d==-1 else "plus"
		var at:=pos+Vector2(d*79,0)
		targets[id]=Rect2(at-Vector2.ONE*26,Vector2.ONE*52)
		line(at-Vector2(9,0),at+Vector2(9,0),switch_color(id),2)
		if d==1: line(at-Vector2(0,9),at+Vector2(0,9),switch_color(id),2)
	label("%.2f×"%host.zoom,pos+Vector2(0,6),22,type_color,TECH,1)
	targets.zoom=Rect2(pos-Vector2(48,23),Vector2(96,46))
	if hot=="zoom" or slider_id==-2:
		line(pos-Vector2(48,-16),pos+Vector2(48,16),rule,1.5)
		draw_circle(pos+Vector2(96*(host.zoom-0.62)/0.73-48,16),4,ink,true,-1,true)

func _draw() -> void:
	if entries.is_empty() or (host and not host.appearance): return
	reset_transform()
	targets.clear()
	if not host or not host.focused:
		var span:=clampf(w*0.201,261,299)
		var pull:=smoothstep(1.0,1.35,host.zoom) if host else 0.0
		var x:=maxf(w*0.052,w*0.5-616)-pull*42
		var y:=h*0.415
		var right:=w-x-span
		if small:
			span=clampf(w*0.46,302,350)
			x=w*0.075
			y=(boundary+tray_top-320)*0.5+22
			right=w-x-span
		if not host:
			draw_rect(Rect2(0,0,w,h),Color("eff1f3"))
			var width:=minf(h*0.67,w*0.68 if small else w*0.4)
			var dim:=Vector2(width,width*0.833)
			draw_texture_rect(current.thumbnail,Rect2(center-dim/2,dim),false)
			draw_brand()
		if panel!="tune" or not small:
			identity(名称偏移+Vector2(x,y-90 if not small else y))
		if panel=="tune":
			if small: settings(Vector2(x,y-48),w-2*x)
			else: settings(Vector2(right,y-204),span)
		else:
			observation(特征偏移+Vector2(right,y+12 if small else y-79),span)
		catalog()
		if not host: return
		toolbar()
	if inspecting:
		draw_circle(scope_at,scope_r,Color(ink,0.65),false,1.6,true)
		var badge:=Rect2(scope_at+Vector2(-34,scope_r-6),Vector2(68,25))
		draw_rect(badge,ink)
		label("2.50×",badge.get_center()+Vector2(0,7),20,white,TECH,1)
	header()
	if panel=="light": light_menu()

func target_at(point: Vector2) -> String:
	var ids:=targets.keys()
	ids.reverse()
	for id in ids:
		var zone:Rect2=targets[id]
		if id.begins_with("bar"):
			zone=zone.grow_individual(9,0,9,0)
		if zone.has_point(point/unit): return id
	return ""

func slide(point: Vector2) -> void:
	var r: Rect2=targets["bar"+str(slider_id)]
	if slider_id>=sliders().size(): return
	var s: Array=sliders()[slider_id]
	var x:=clampf((point.x/unit-r.position.x)/r.size.x,0,1)
	if x<0.009: x=0.0
	if x>0.991: x=1.0
	var v:=lerpf(s[2],s[3],x)
	if slider_id==0:
		host.azimuth=v
		host.update_light()
	else:
		host.appearance.set_shader_parameter(s[1],v)
		if s[1]=="dispersion":
			var ratio: float=0.01059/0.02275 if current.重影参照线 else 1.0
			host.appearance.set_shader_parameter("dispersion_e",v*ratio)
		host.refresh()


func hover(point: Vector2) -> void:
	if host.comparing: slider_id=-1
	if slider_id>=0 and targets.has("bar"+str(slider_id)):
		slide(point)
	elif slider_id==-2 and targets.has("zoom"):
		slide_zoom(point)
	var next:=target_at(point)
	if next=="" and not inspecting and not host.focused and (point/unit-center).length()<dial_size:
		next="field"
	if next!=hot:
		hover_clock=0.0
		hot=next
		queue_redraw()
	if inspecting and hot=="" and slider_id==-1 and not host.dragging and not host.comparing:
		var pos:=point/unit
		if host.focused or (absf(pos.x-center.x)<dial_size*1.23 and pos.y>64 and pos.y<(boundary if small else tray_top)):
			move_lens(pos)
	var cursor:=Input.CURSOR_ARROW
	if host.dragging: cursor=Input.CURSOR_DRAG
	elif hot=="field": cursor=Input.CURSOR_MOVE
	elif hot!="" and hot!="menu": cursor=Input.CURSOR_POINTING_HAND
	elif inspecting: cursor=Input.CURSOR_CROSS
	Input.set_default_cursor_shape(cursor)

func slide_zoom(point: Vector2) -> void:
	var bar:Rect2=targets.zoom
	var t:=clampf((point.x/unit-bar.position.x)/bar.size.x,0,1)
	host.change_zoom(lerpf(0.62,1.35,t))

func click(point: Vector2) -> bool:
	var id:=target_at(point)
	if host.comparing and id.begins_with("bar"): return true
	queue_redraw()
	if panel=="light" and id!="menu" and not id.begins_with("mode") and id!="light":
		panel=""
		if id=="": return true
	if id=="":
		if inspecting:
			move_lens(point/unit)
		return false
	if id.is_valid_int():
		host.select(id.to_int())
	elif id.begins_with("page"):
		host.select(int(id.trim_prefix("page"))*PAGE_SIZE)
	elif id.begins_with("mode"):
		host.light_index=id.right(1).to_int()
		panel=""
		host.update_light()
	elif id.begins_with("bar"):
		slider_id=id.right(1).to_int()
		slide(point)
	else:
		match id:
			"light","tune":
				panel="" if panel==id else id
				host.comparison(false)
			"close": panel=""
			"focus": host.toggle_focus()
			"prev": host.turn_page(-1)
			"next": host.turn_page(1)
			"reset": host.reset_pose()
			"lens": toggle_lens()
			"spin": host.auto_spin=not host.auto_spin
			"restore": host.restore_material()
			"zoom":
				slider_id=-2
				slide_zoom(point)
			"plus": host.change_zoom(host.zoom+0.07)
			"minus": host.change_zoom(host.zoom-0.07)
			"compare":
				is_hold=true
				host.comparison(true)
	return true
