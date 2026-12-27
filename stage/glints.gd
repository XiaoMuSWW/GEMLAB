extends Node3D
const LENS := preload("res://stage/glint.gdshader")
var highlights: Array[MeshInstance3D]=[]

func _ready() -> void:
	for i in 2:
		var sprite:=MeshInstance3D.new()
		add_child(sprite)
		sprite.mesh=QuadMesh.new()
		var mat:=ShaderMaterial.new()
		mat.shader=LENS
		mat.render_priority=10
		sprite.material_override=mat
		highlights.append(sprite)

func align(stone: MeshInstance3D, camera: Camera3D, points: PackedVector3Array, enabled: bool, sun: Vector3, energy: float) -> void:
	for glow in highlights: glow.visible=enabled
	if not enabled or not visible:
		return
	# Catch the sun and the opposing window at two actual mesh vertices.
	var view:=(camera.global_position-stone.global_position).normalized()
	var glancing:=(sun - view*view.dot(sun)).normalized()
	var orientation:=stone.basis.orthonormalized()
	var polish:float=stone.material_override.get_shader_parameter("roughness")
	var gain:=energy*maxf(0.0,1.0-3.0*polish)
	for i in 2:
		var point:=Vector3.ZERO
		var score:=-1.0
		var target:=(glancing*(1.0 if i==0 else -1.0)+view*0.87).normalized()
		var local_target:=orientation.inverse()*target
		for p in points:
			if p.length_squared()<0.46:
				continue
			var d:=local_target.dot(p.normalized())
			if d>score:
				score=d
				point=p
		var sprite:=highlights[i]
		var amplitude:=smoothstep(0.89,0.999,score)
		var power:float=amplitude*gain*(1.0 if i==0 else 0.7)
		sprite.global_position=stone.to_global(point)
		sprite.basis=camera.basis.scaled(Vector3.ONE*(0.38+power*0.53)*stone.scale.x)
		sprite.material_override.set_shader_parameter("intensity",power)
		sprite.material_override.set_shader_parameter("angle",0.18+0.25*sun.x+0.065*i)
