## Rebuild the flat-shaded stone meshes and their matching optical hulls.
## godot --headless --script tools/cut_stones.gd
extends SceneTree

const Fit := preload("res://addons/gemlab/optics/fit.gd")
const NAMES := ["diamond","ruby","emerald","calcite","agate","star_sapphire","black_opal","moonstone","tiger_eye","sunstone","lapis","watermelon","ametrine","alexandrite","tanzanite","labradorite","malachite","turquoise","amber","pearl"]
var planes: Array[Plane] = []

func _initialize() -> void:
	var filters:=OS.get_cmdline_user_args()
	for id in NAMES.size():
		if filters and NAMES[id] not in filters: continue
		var stretch:=Vector3.ONE
		planes.clear()
		var mesh: ArrayMesh
		match id:
			0:
				brilliant(8, 34.5, 40.8)
			1:
				brilliant(10, 39, 42)
				stretch = Vector3(1.07,1,0.82)
			2:
				steps()
			3:
				octagonal_window()
			4:
				mesh = cabochon()
			5: mesh=cabochon(Vector3(1,0.76,0.94),1)
			6: mesh=cabochon(Vector3(1.05,0.57,0.78),2)
			7: mesh=cabochon(Vector3(1.02,0.65,0.81),3)
			8: mesh=cabochon(Vector3(1.09,0.62,0.73),4)
			9: mesh=cabochon(Vector3(1,0.63,0.84),5)
			10: mesh=cabochon(Vector3(1,0.45,0.9),6)
			11:
				radiant()
			12:
				steps()
				stretch=Vector3(1.05,1,0.82)
			13:
				brilliant(9,37,41)
				stretch=Vector3(1.04,0.95,0.8)
			14:
				trigonal()
			15: mesh=cabochon(Vector3(1.02,0.51,0.8),5)
			16: mesh=cabochon(Vector3(1.045,0.54,0.76))
			17: mesh=cabochon(Vector3(0.83,0.52,0.94),2)
			18: mesh=cabochon(Vector3(1.06,0.69,0.72))
			19: mesh=cabochon(Vector3.ONE*0.9,0,0.9)
		if not planes.is_empty():
			mesh=polyhedron(stretch)
		var path: String = "res://addons/gemlab/materials/" + NAMES[id] + ".tres"
		var mat := Fit.apply(mesh, load(path), not planes.is_empty())
		if not planes.is_empty():
			var exact := PackedVector4Array()
			for plane in planes:
				var n := plane.normal
				n /= stretch
				var h := plane.d / n.length()
				n = n.normalized()
				# Corner planes that do not reach the pavilion are redundant.
				var maximum := -INF
				for v in mesh.get_faces():
					maximum = maxf(maximum,n.dot(v))
				if absf(maximum-h) < 0.0001:
					exact.append(Vector4(n.x,n.y,n.z,h))
			assert(exact.size() <= Fit.LIMIT)
			mat.set_shader_parameter("facet_count", exact.size())
			exact.resize(Fit.LIMIT)
			mat.set_shader_parameter("facets", exact)
		print(NAMES[id], " | ", mesh.get_faces().size() / 3, " triangles | ", mat.get_shader_parameter("facet_count"), " internal planes")
		if not planes.is_empty() and mat.get_shader_parameter("facet_count") < 4:
			quit(1)
			return
		var err := ResourceSaver.save(mesh, "res://addons/gemlab/meshes/" + NAMES[id] + ".res")
		assert(err == OK)
		err = ResourceSaver.save(mat, path)
		assert(err == OK)
	quit()

func ring(count: int, offset: float, slope: float, radius: float, y: float, top := true) -> void:
	var t := deg_to_rad(slope)
	var v := cos(t) if top else -cos(t)
	for i in count:
		var angle := (float(i) + offset) * TAU / count
		planes.append(Plane(Vector3(cos(angle)*sin(t), v, sin(angle)*sin(t)), radius * sin(t) + y * v))

func brilliant(k: int, crown: float, pavilion: float) -> void:
	var h := 0.036
	var table := 0.56
	var height := h + tan(deg_to_rad(crown)) * (1.0 - table)
	planes.append(Plane(Vector3.UP, height))
	ring(k * 4 if k == 8 else k * 2, 0.5, 90, cos(PI / (k * 4 if k == 8 else k * 2)), 0)
	ring(k, 0, crown, 1.0, h)
	ring(k, 0.5, crown - 13.5, table * cos(PI/k), height)
	ring(k * 2, 0.5, crown + 5.6, cos(PI/(k*2)), h)
	ring(k, 0, pavilion, 1.0, -h, false)
	ring(k * 2, 0.5, pavilion + 1.6, cos(PI/(k*2)), -h, false)

func steps() -> void:
	planes.append(Plane(Vector3.UP, 0.30))
	planes.append(Plane(Vector3.DOWN, 0.68))
	for i in 8:
		var a := i * PI / 4
		var radial := Vector3(cos(a), 0, sin(a))
		var r := 0.78 if i == 2 or i == 6 else (1.05 if i % 2 == 0 else 1.105)
		planes.append(Plane(radial, r))
		for pair in [[65,0.025],[43,0.088],[25,0.183],[-62,-0.025],[-52,-0.072],[-43,-0.137],[-35,-0.215],[-28,-0.304]]:
			var slope := tan(deg_to_rad(pair[0]))
			var normal := (radial + Vector3.UP/slope).normalized()
			planes.append(Plane(normal, normal.dot(radial*r + Vector3.UP*pair[1])))

func octagonal_window() -> void:
	# Two parallel windows keep both images of the sight visible through the centre.
	planes.append(Plane(Vector3.UP,0.29))
	planes.append(Plane(Vector3.DOWN,0.45))
	ring(8,0.5,90,0.92,0)
	ring(8,0.5,64,0.92,0.032)
	ring(8,0.5,43,0.88,0.114)
	ring(8,0.5,26,0.77,0.217)
	ring(8,0.5,60,0.92,-0.032,false)
	ring(8,0.5,47,0.81,-0.223,false)
	ring(8,0.5,36,0.71,-0.33,false)

func radiant() -> void:
	# Clipped corners, step crown and a fan of pavilion facets around a short keel.
	var length := 1.10
	var width := 0.665
	planes.append(Plane(Vector3.UP,0.264))
	for i in 8:
		var a := i*PI/4
		var radial := Vector3(cos(a),0,sin(a))
		var r := length*absf(radial.x)+width*absf(radial.z)
		if i%2: r -= 0.165
		planes.append(Plane(radial,r))
		for cut in [Vector2(57,0.033),Vector2(36,0.077),Vector2(22,0.134),Vector2(-55,-0.033)]:
			var n := (radial+Vector3.UP/tan(deg_to_rad(cut.x))).normalized()
			planes.append(Plane(n,n.dot(radial*r+Vector3.UP*cut.y)))
	# Start just inside the girdle, then converge on a short virtual keel.
	for i in 16:
		var a := i*TAU/16
		var radial := Vector3(cos(a),0,sin(a))
		var keel := 0.10*absf(radial.x)
		var x := absf(radial.x)
		var z := absf(radial.z)
		var edge := length*x+width*z-0.165*sqrt(2.0)*minf(x,z)-keel
		var depth := 0.78
		var n := (radial-Vector3.UP*(edge+0.015)/(depth-0.033)).normalized()
		planes.append(Plane(n,n.dot(radial*keel+Vector3.DOWN*depth)))
	for i in 12:
		var a := (i+0.5)*TAU/12
		var n := Vector3(cos(a)*0.46,-1.0,sin(a)*0.75).normalized()
		planes.append(Plane(n,-n.y*0.665))

func polyhedron(stretch: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in planes.size():
		var p := planes[i]
		var verts: Array[Vector3] = []
		for j in planes.size():
			if i == j:
				continue
			for k in range(j+1, planes.size()):
				if i == k:
					continue
				var hit = p.intersect_3(planes[j], planes[k])
				if hit == null:
					continue
				var ok := true
				for side in planes:
					if side.distance_to(hit) > 0.00001:
						ok = false
						break
				if ok:
					var v: Vector3 = hit * stretch
					for prev in verts:
						if prev.distance_to(v) < 0.0001:
							ok = false
					if ok:
						verts.append(v)
		if verts.size() < 3:
			continue
		var mid := Vector3.ZERO
		for v in verts:
			mid += v
		mid /= verts.size()
		var n := (p.normal / stretch).normalized()
		var u := (verts[0] - mid).normalized()
		var w := u.cross(n)
		verts.sort_custom(func(a,b): return atan2(w.dot(a-mid),u.dot(a-mid)) < atan2(w.dot(b-mid),u.dot(b-mid)))
		for j in verts.size():
			var a := verts[j-1]
			var b := verts[j]
			st.set_normal(n)
			st.set_uv(Vector2(0, 0))
			st.add_vertex(a)
			st.add_vertex(b)
			st.set_uv(Vector2((b-a).normalized().cross(mid-a).length(),0))
			st.add_vertex(mid)
	st.index()
	return st.commit()

func trigonal() -> void:
	planes.append(Plane(Vector3.UP,0.32))
	planes.append(Plane(Vector3.DOWN,0.8))
	for i in 18:
		var angle:=TAU*i/18
		var radial:=Vector3(cos(angle),0,sin(angle))
		var radius:=0.92+0.109*sin(3*angle)
		planes.append(Plane(radial,radius))
		var cuts:=[Vector2(50,0.03),Vector2(27,0.15),Vector2(-47,-0.04),Vector2(-33,-0.23)]
		for cut in cuts:
			var n:Vector3=(radial+Vector3.UP/tan(deg_to_rad(cut.x))).normalized()
			planes.append(Plane(n,n.dot(radial*radius+Vector3.UP*cut.y)))

func cabochon(axes:=Vector3(1.04,0.53,0.815),effect:=0,base_depth:=0.315) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 41:
		var t := j * PI / 40
		for i in 80:
			var a := i * TAU / 80
			var pos := Vector3(cos(a)*sin(t),cos(t),sin(a)*sin(t))
			var size:=Vector3(axes.x,axes.y if pos.y>0 else base_depth,axes.z)
			var normal:Vector3=pos/size
			if effect==2:
				pos.x*=1.0+0.21*pos.z
				normal.z-=0.21*pos.x*normal.x
				normal.x/=1.0+0.21*pos.z
			if effect==5:
				for dim in [0,2]:
					var value:=pos[dim]
					pos[dim]=signf(value)*pow(absf(value),0.68)
					normal[dim]*=pow(absf(value),0.32)/0.68
			st.set_normal(normal.normalized())
			st.add_vertex(pos*size)
			if j < 40:
				var k := j * 80 + i
				var l := j * 80 + (i+1)%80
				for index in [k,k+80,l,l,k+80,l+80]:
					st.add_index(index)
	return st.commit()
