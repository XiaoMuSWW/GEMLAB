## Fit the internal ray model to a new Mesh. Works in the editor and at runtime.
extends RefCounted

const LIMIT := 96

static func apply(mesh: Mesh, preset: ShaderMaterial, engraved_edges := false) -> ShaderMaterial:
	var result := preset.duplicate() as ShaderMaterial
	var box := mesh.get_aabb()
	var half := (box.size * 0.5).max(Vector3.ONE * 0.0001)
	var faces := mesh.get_faces()
	var support := PackedVector4Array()
	var epsilon := half.length() * 0.0001
	var center := Vector3.ZERO
	for v in faces:
		center += v
	center /= maxi(1, faces.size())
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var n := (faces[i + 1] - a).cross(faces[i + 2] - a).normalized()
		if n.length_squared() < 0.99:
			continue
		if n.dot(center - a) > 0:
			n = -n
		var p := Vector4(n.x, n.y, n.z, n.dot(a))
		var seen := false
		for old in support:
			if absf(old.w - p.w) < epsilon and Vector3(old.x, old.y, old.z).distance_squared_to(n) < 1e-7:
				seen = true
				break
		if not seen:
			support.append(p)
		if support.size() > LIMIT:
			break
	# Concave or heavily tessellated meshes use an ellipsoid proxy.
	var valid := support.size() >= 4 and support.size() <= LIMIT
	if valid:
		for p in support:
			var n := Vector3(p.x, p.y, p.z)
			for v in faces:
				if v.dot(n) > p.w + epsilon:
					valid = false
					break
	result.set_shader_parameter("bounds_center", box.get_center())
	result.set_shader_parameter("half_size", half)
	result.set_shader_parameter("facet_count", support.size() if valid else 0)
	support.resize(LIMIT)
	result.set_shader_parameter("facets", support)
	result.set_shader_parameter("edge_uv", engraved_edges)
	return result
