extends MeshInstance3D

# One unpatterned porcelain slab, six broad planes and a narrow polished bevel.
const DEPTH := 0.105
const WIDTH := 1.165
const LENGTH := 0.87

func corner(i: int) -> Vector3:
	var angle := i*PI/3.0
	return Vector3(WIDTH*cos(angle),0,LENGTH*sin(angle))

func _ready() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(0,0),Vector2(0.986,0),Vector2(1,-0.012),Vector2(1,-DEPTH+0.011),Vector2(0.986,-DEPTH)]
	for i in 6:
		for j in range(1,profile.size()):
			var u:Vector2=profile[j-1]
			var v:Vector2=profile[j]
			var a:=corner(i)*u.x+Vector3.UP*u.y
			var b:=corner(i)*v.x+Vector3.UP*v.y
			var c:=corner(i+1)*v.x+Vector3.UP*v.y
			var d:=corner(i+1)*u.x+Vector3.UP*u.y
			st.set_normal((c-a).cross(b-a).normalized())
			for vertex in [a,b,c]:
				st.add_vertex(vertex)
			if j>1:
				for vertex in [a,c,d]:
					st.add_vertex(vertex)
	mesh=st.commit()
