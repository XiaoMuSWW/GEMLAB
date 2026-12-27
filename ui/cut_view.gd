@tool
extends RefCounted

# The facet meshes have UV.x = 0 at the edge of a face, positive at the
# centre of its triangle fan. Keep the true crown edges, including the table.
static func build(mesh: Mesh, spar: bool, banded: bool) -> PackedVector2Array:
	var points:=PackedVector2Array()
	if not mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_TEX_UV:
		var ratio:=mesh.get_aabb().size.z/mesh.get_aabb().size.x
		for i in (5 if banded else 3):
			for j in 72:
				for k in [j,j+1]:
					var t: float=k*TAU/72
					var waviness:=0.0 if i==0 or not banded else 0.028*sin(3*t+0.5*i)+0.04*sin(6*t)
					var radius: float=1.0-0.17*i+waviness if banded else [1.0,0.85,0.52][i]
					points.append(Vector2(cos(t)*radius,ratio*sin(t)*radius)+Vector2(-0.05,0.02)*i*float(banded))
		return points
	var arrays:=mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var drawing:=Basis(Vector3.RIGHT,0.53)*Basis(Vector3.UP,0.31) if spar else Basis.IDENTITY
	var extent:=0.0
	var seen:={}
	for j in range(0, indices.size(),3):
		if (drawing*normals[indices[j]]).y<0.001:
			continue
		var edge:=PackedVector2Array()
		for k in 3:
			var i:=indices[j+k]
			if uv[i].x>0.00001:
				continue
			var v:=drawing*vertices[i]
			var xy:=Vector2(v.x,v.z)
			extent=maxf(extent,maxf(absf(v.x),absf(v.z)))
			edge.append(xy)
		if edge.size()==2:
			var key:=Vector2i((edge[0]+edge[1])*1000.0)
			if not seen.has(key):
				points.append_array(edge)
				seen[key]=true
	for i in points.size():
		points[i]/=maxf(0.001,extent)
	return points
