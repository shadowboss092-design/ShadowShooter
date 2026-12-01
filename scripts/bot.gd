extends CharacterBody3D
class_name SSBot

signal defeated(bot: Node, by_player: bool)

var target: Node3D
var health := 100
var move_speed := 2.8
var attack_range := 13.0
var attack_timer := 0.0
var alive := true
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.randomize()
    _build_bot()

func _build_bot() -> void:
    var col := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.38
    cap.height = 1.7
    col.shape = cap
    add_child(col)
    var mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.7
    mesh.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.48, 0.16, 0.13)
    mesh.material_override = mat
    add_child(mesh)

func _physics_process(delta: float) -> void:
    if not alive or not is_instance_valid(target):
        return
    attack_timer = maxf(0.0, attack_timer - delta)
    var to_target := target.global_position - global_position
    to_target.y = 0
    var distance := to_target.length()
    if distance > 7.0:
        var dir := to_target.normalized()
        velocity.x = dir.x * move_speed
        velocity.z = dir.z * move_speed
        look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z))
    else:
        velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
    if not is_on_floor():
        velocity.y -= 16.0 * delta
    move_and_slide()
    if distance <= attack_range and attack_timer <= 0.0:
        attack_timer = rng.randf_range(1.0, 1.8)
        if target.has_method("take_damage"):
            target.take_damage(rng.randi_range(5, 10))

func take_damage(amount: int, source: Node = null) -> void:
    if not alive:
        return
    health -= amount
    if health <= 0:
        alive = false
        defeated.emit(self, source is SSPlayer)
        queue_free()
