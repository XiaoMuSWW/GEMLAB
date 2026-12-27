# Offline, deterministic, 30 fps. All geometry, light and materials come from Gem Lab.
extends SceneTree
const FPS=30
const OUT="res://promo/work/"
var vp:SubViewport
var lab
var sets:Node3D
var camera:Camera3D
var shots=[]
var panel
var logo:Sprite2D
var bg:ShaderMaterial
var dims=Vector2i(1920,1080)
var time:float
var shot:int

func _initialize():
	run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	var preview=args.is_empty() or args[0]=="test"
	if preview: dims=Vector2i(960,540)
	vp=SubViewport.new()
	vp.size=dims
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.own_world_3d=true
	vp.msaa_3d=Viewport.MSAA_4X
	root.add_child(vp)
	lab=load("res://main.tscn").instantiate()
	vp.add_child(lab)
	lab.set_process(false)
	lab.ui.set_process(false)
	lab.layout()
	sets=Node3D.new()
	vp.add_child(sets)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=10.8
	camera.position.z=25
	sets.add_child(camera)
	var board=MeshInstance3D.new()
	board.mesh=QuadMesh.new()
	board.mesh.size=Vector2(2,2)
	board.extra_cull_margin=100.0
	bg=ShaderMaterial.new()
	bg.shader=Shader.new()
	bg.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 base;
uniform vec3 edge;
uniform float offset;
void vertex(){POSITION=vec4(VERTEX.xy,-0.99999,1.0);}
void fragment(){
 vec2 p=SCREEN_UV;
 float d=distance(p*vec2(1.4,1.),vec2(offset*1.4,0.32));
 float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))))-0.50;
 ALBEDO=mix(base,edge,smoothstep(0.,1.25,d))+grain/310.;
}"""
	bg.render_priority=-120
	board.material_override=bg
	sets.add_child(board)
	for i in 16:
		var m=MeshInstance3D.new()
		sets.add_child(m)
		shots.append(m)
		var entry=lab.ui.entries[i if i<15 else 13]
		m.mesh=entry.mesh
		m.material_override=entry.material.duplicate()
		m.material_override.set_shader_parameter("transmission_view",0.0)
		if i==15:
			m.material_override.set_shader_parameter("sunlight",lab.LIGHTS[3][0])
			m.material_override.set_shader_parameter("light_energy",lab.LIGHTS[3][1])
	panel=Node2D.new()
	panel.scale=Vector2.ONE*dims.x/1920.
	var layer=CanvasLayer.new()
	layer.layer=10
	vp.add_child(layer)
	layer.add_child(panel)
	logo=lab.ui.godot_logo.duplicate()
	panel.add_child(logo)
	logo.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	panel.draw.connect(titles)
	for i in 3:
		stage(0.0)
		await process_frame
		await RenderingServer.frame_post_draw
	var frames=range(960)
	var raw:FileAccess
	if preview:
		frames=[0,17,70,119,125,187,239,268,321,378,453,501,541,585,610,644,679,703,753,812,860,927,959]
	else:
		frames=range(int(args[0]),int(args[1]))
		raw=FileAccess.open(OUT+args[0]+".rgb",FileAccess.WRITE)
	for frame in frames:
		stage(float(frame)/FPS)
		await process_frame
		await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image()
		if preview:
			img.save_png(OUT+"frame%03d.png"%frame)
		else:
			img.convert(Image.FORMAT_RGB8)
			raw.store_buffer(img.get_data())
			if frame%60==0: print("frame ",frame," at ",Time.get_ticks_msec())
	if raw:raw.close()
	quit()

func paint(a:String,b:String,u:float):
	var c=Color(a)
	bg.set_shader_parameter("base",Vector3(c.r,c.g,c.b))
	c=Color(b)
	bg.set_shader_parameter("edge",Vector3(c.r,c.g,c.b))
	bg.set_shader_parameter("offset",u)

func gem(id:int,x:float,y:float,r:float,tilt:float,yaw:float,roll:float,light:float=0):
	var m=shots[id]
	m.visible=true
	m.position=Vector3(x-960,540-y,0)*0.01
	m.rotation_degrees=Vector3(tilt,yaw,roll)
	m.scale=Vector3.ONE*r*0.01
	if shot!=4 and shot!=10:
		var z=r*0.054
		camera.position=m.position+Vector3(0,0,z)
		camera.set_frustum(10.8/z,-Vector2(m.position.x,m.position.y)/z,1.,120.)
	m.material_override.set_shader_parameter("azimuth",light)
	m.material_override.set_shader_parameter("sun_dir",Vector3(-0.67,0.88,0.38).rotated(Vector3.UP,-light).normalized())

func stage(t:float):
	time=t
	shot=0
	for cut in [4,8,10,12,16,20,21,22,23,24,28]:
		if t>=cut: shot+=1
	var live=shot==5
	sets.visible=not live
	lab.get_node("Display").visible=live
	lab.ui.visible=live
	if live: lab.cam.make_current()
	else:
		camera.make_current()
		camera.position=Vector3(0,0,25)
		camera.set_orthogonal(10.8,1.,120.)
	panel.queue_redraw()
	logo.visible=shot==0 or shot==11
	if logo.visible:
		var reveal=smoothstep(0.,0.62,t-28 if shot==11 else t-0.85)
		logo.position=Vector2(170,332)
		logo.scale=Vector2.ONE*84*reveal/logo.texture.get_width()
	for m in shots:m.hide()
	match shot:
		0:
			var k=exp(-2.6*t)
			paint("ffffff","dce5e9",0.26)
			gem(1,1370-385*k,545+50*k,414+785*k+11*t,46+5*t,-28+9*t,-19+2*t,-0.1+0.14*t)
		1:
			var u=t-4
			paint("233d50","070f19",0.66)
			gem(0,480-39*u,553,622+45*u,30+6*u,19-9*u,-14+6*u,-0.20+u*0.17)
		2:
			var u=t-8
			paint("283c59","080f20",0.72)
			gem(5,1520-76*u,556,774-64*u,62+7*u,-15+14*u,8-6*u,-0.22+0.39*u)
		3:
			var u=t-10
			paint("253c4b","07151d",0.72)
			gem(6,1430+54*u,546,678+57*u,70-9*u,6+10*u,-19+6*u,0.15*u)
		4:
			var u=t-12
			paint("fffefa","dce6e8",0.48)
			for i in 2:
				gem(13+2*i,501+918*i,539,321+8*u,49+5*u,-20+8*u,7-3*u,-0.25+u*0.12)
		5:
			var u=t-16
			if lab.index!=11: lab.select(11)
			lab.switch_time=1.0
			lab.rotation_q=Quaternion.from_euler(Vector3(55+3*u,-15+6*u,-16+1.8*u)*PI/180.)
			lab.update_pose()
			var ui=lab.ui
			ui.panel_time=1
			ui.entrance=1
			ui.tab_motion.fill(0.)
			ui.tab_motion[11]=1
			var zoom=u>=1.95
			if zoom!=ui.inspecting:ui.toggle_lens()
			ui.slider_id=-1 if zoom else ui.sliders().size()-1
			lab.appearance.set_shader_parameter("effect_strength",1.-0.98*smoothstep(0.12,0.83,u)+0.98*smoothstep(1.06,1.78,u))
			if zoom: ui.move_lens(ui.center+Vector2(151-275*smoothstep(1.95,4.,u),-23+31*(u-2)))
			ui.queue_redraw()
		6,7,8,9:
			if lab.ui.inspecting:lab.ui.toggle_lens()
			var u=t-floor(t)
			var id=[8,4,12,14][shot-6]
			paint("ffffff","e0e6eb",0.35)
			gem(id,1260+73*u,530,608+45*u,51+14*u,-12+26*u,-20+8*u,-0.12+u*0.45)
		10:
			var u=t-24
			paint("ffffff","dce6ec",0.5)
			for i in 15:
				var e=lab.ui.entries[i]
				var angle=e.初始角度
				var flow=smoothstep(-0.13,0.65,u-(i%5)*0.056-floori(i/5.)*0.1)
				gem(i,323+319*(i%5),300+floori(i/5.)*288+68*(1-flow),maxf(0.001,112*flow*e.展示比例),angle.x+6,angle.y-22+u*10-35*(1-flow),angle.z,-0.2+u*0.14)
		11:
			var u=t-28
			paint("ffffff","d6e3e6",0.27)
			gem(2,1392+36*exp(-u),550,425+83*exp(-u),42+11*(1-exp(-u)),16-16*(1-exp(-u*0.7)),-21+2*u,0.36-0.46*exp(-u))

const SANS=preload("res://fonts/regular.tres")
const BOLD=preload("res://fonts/bold.tres")
const SERIF=preload("res://fonts/Cormorant.ttf")
const TECH=preload("res://fonts/Rajdhani-SemiBold.ttf")
const INK=Color("132739")
const SEA=Color("306379")
const ICE=Color("9ddbe6")
const WHITE=Color("f6faff")

func txt(s:String,x:float,y:float,pt:int,f:Font,col:Color,fade:float=1.,mid:bool=false,track:float=0.):
	if fade<=0: return
	var p=Vector2(x,y+24*(1.-fade))
	var c=Color(col,fade)
	if mid: p.x-=(f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x+track*(s.length()-1))*0.5
	if track==0.:
		panel.draw_string(f,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)
	else:
		for ch in s:
			panel.draw_string(f,p,ch,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)
			p.x+=f.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x+track

func rule(x,y,end,col,k):
	panel.draw_line(Vector2(x,y),Vector2(lerpf(x,end,k),y),col,2,true)

func chart(id:int,at:Vector2,r:float,k:float,col:Color):
	var lines=lab.ui.charts[id]
	for i in range(0,lines.size(),2):
		var f=clampf(k*1.6-i*0.6/lines.size(),0.,1.)
		if f>0:panel.draw_line(at+lines[i]*r,at+lines[i].lerp(lines[i+1],f)*r,col,1.45,true)

func titles():
	var t=time
	match shot:
		0,11:
			var end=shot==11
			var u=t-28 if end else t-0.85
			var a=smoothstep(0.,0.62,u)
			var b=smoothstep(0.16,0.76,u)
			var c=smoothstep(0.42,1.,u)
			chart(0,Vector2(289,332),41,a,SEA)
			txt("GODOT 4",371,346,38,TECH,SEA,a,false,5)
			txt("GEM LAB",119,542,163,SERIF,INK,b)
			rule(132,591,800,Color(SEA,0.48),c)
			txt("宝石光学着色器",132,696,69,BOLD,INK,c,false,7)
			if end:
				txt("15 种材质预设   /   3D 网格适配   /   实时调参",136,782,33,SANS,SEA,smoothstep(0.65,1.4,u))
			else:
				txt("GEMSTONE   SHADER   PACK",136,776,32,TECH,SEA,c,false,5)
		1:
			var u=t-4.
			var a=smoothstep(0.,0.42,u)
			var b=smoothstep(0.16,0.6,u)
			chart(0,Vector2(1460,332),91,smoothstep(0.,1.3,u),Color(ICE,0.76))
			txt("DIAMOND",1372,493,35,TECH,ICE,a,false,7)
			txt("钻石火彩",1362,616,91,BOLD,WHITE,b)
			txt("色散  B–G     0.044",1370,703,40,SANS,WHITE,b)
			var cl=["fb7771","fbb666","fae881","9fdfa7","8ad9f8","9282e6"]
			for i in 6:
				var x=1372+61*i
				rule(x,760,x+52,Color(cl[i]),smoothstep(0.38+0.06*i,0.85+0.06*i,u))
		2,3:
			var star=shot==2
			var u=t-(8 if star else 10)
			var a=smoothstep(-0.15,0.32,u)
			txt("STAR SAPPHIRE" if star else "BLACK OPAL",134,416,36,TECH,ICE,a,false,6)
			txt("星光蓝宝石" if star else "黑欧泊",124,554,100,BOLD,WHITE,a)
			rule(134,617,554,Color(ICE,0.6),a)
			txt("六射星光" if star else "变彩效应",132,713,48,SANS,WHITE,smoothstep(0.02,0.44,u),false,6)
		4:
			var a=smoothstep(12.,12.5,t)
			txt("同一颗变石，两种光源",960,144,61,BOLD,INK,a,true,4)
			panel.draw_line(Vector2(960,255),Vector2(960,820),Color(SEA,0.35*a),1.6,true)
			for i in 2:
				var x=501+918*i
				txt(["自然日光","白炽灯光"][i],x,935,44,BOLD,INK,a,true,3)
				txt(["DAYLIGHT","INCANDESCENT"][i],x,990,29,TECH,SEA,a,true,5)
		5:
			var u=t-16
			var bar=lab.ui.targets.get("bar"+str(lab.ui.slider_id))
			if u<1.92 and bar!=null:
				var pct=lab.appearance.get_shader_parameter("effect_strength")
				var pos=Vector2(bar.position.x+bar.size.x*pct,bar.position.y+16)*lab.ui.unit/panel.scale.x
				var alpha=smoothstep(0.,0.17,u)*(1.-smoothstep(1.74,1.92,u))
				panel.draw_circle(pos,27,Color(SEA,0.13*alpha))
				panel.draw_arc(pos,27,0,TAU,64,Color(SEA,0.7*alpha),2.,true)
		6,7,8,9:
			var e=lab.ui.entries[[8,4,12,14][shot-6]]
			txt(e.英文名,134,429,36,TECH,SEA,1.,false,6)
			txt(e.中文名,123,567,102,BOLD,INK)
			txt(e.特征标题,131,679,50,SANS,SEA,1.,false,4)
		10:
			txt("15 种宝石材质",960,124,61,BOLD,INK,1.,true,3)
			for i in 15:
				txt(lab.ui.entries[i].中文名,323+319*(i%5),450+floori(i/5.)*288,31,SANS,INK,smoothstep(24.34,25.1,t-i*.02),true)
