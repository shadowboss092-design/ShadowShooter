extends Node3D
class_name SSRemotePlayer

var target_position := Vector3.ZERO
var target_yaw := 0.0
var target_pitch := 0.0
var camera_pivot: Node3D

func _ready() -> void:
    var mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.75
    mesh.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.15, 0.62, 0.76)
    mesh.material_override = mat
    add_child(mesh)
    camera_pivot = Node3D.new()
    camera_pivot.position.y = 1.1
    add_child(camera_pivot)
    var label := Label3D.new()
    label.text = "PLAYER"
    label.position.y = 1.35
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(label)

func set_network_state(pos: Vector3, yaw: float, pitch: float) -> void:
    target_position = pos
    target_yaw = yaw
    target_pitch = pitch

func _process(delta: float) -> void:
    global_position = global_position.lerp(target_position, minf(1.0, delta * 12.0))
    rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 12.0))
    camera_pivot.rotation.x = lerpf(camera_pivot.rotation.x, target_pitch, minf(1.0, delta * 12.0))
