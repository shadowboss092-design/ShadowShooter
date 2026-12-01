
extends CharacterBody3D
class_name SSPlayer

signal health_changed(value: int)
signal ammo_changed(value: int, reserve: int)
signal eliminated

const WALK_SPEED := 6.2
const RUN_SPEED := 8.2
const JUMP_SPEED := 5.2
const GRAVITY := 16.0
const FIRE_RATE := 0.16
const MAG_SIZE := 30

var health := 100
var ammo := MAG_SIZE
var reserve_ammo := 120

var yaw := 0.0
var pitch := -0.10
var camera_mode := 0

var move_input := Vector2.ZERO
var look_touch_id := -1
var last_touch := Vector2.ZERO

var fire_timer := 0.0
var reload_timer := 0.0

var is_reloading := false
var is_running := false

var main_ref: Node
var camera_pivot: Node3D
var camera: Camera3D
var body_mesh: MeshInstance3D
var weapon_mesh: MeshInstance3D


func _ready() -> void:
    _ensure_input_actions()
    _build_player()
    health_changed.emit(health)
    ammo_changed.emit(ammo, reserve_ammo)


func _ensure_input_actions() -> void:
    var bindings := {
        "move_forward": KEY_W,
        "move_back": KEY_S,
        "move_left": KEY_A,
        "move_right": KEY_D,
        "jump": KEY_SPACE
    }

    for action_name in bindings:
        if not InputMap.has_action(action_name):
            InputMap.add_action(action_name)

        var key_event := InputEventKey.new()
        key_event.physical_keycode = bindings[action_name]
        InputMap.action_add_event(action_name, key_event)


func _build_player() -> void:
    var col := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.38
    cap.height = 1.75
    col.shape = cap
    add_child(col)

    body_mesh = MeshInstance3D.new()
    var body := CapsuleMesh.new()
    body.radius = 0.38
    body.height = 1.75
    body_mesh.mesh = body

    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.10, 0.25, 0.32)
    body_mesh.material_override = mat
    add_child(body_mesh)

    camera_pivot = Node3D.new()
    camera_pivot.position.y = 0.48
    add_child(camera_pivot)

    camera = Camera3D.new()
    camera.current = true
    camera.fov = 78
    camera_pivot.add_child(camera)

    weapon_mesh = MeshInstance3D.new()
    var gun := BoxMesh.new()
    gun.size = Vector3(0.13, 0.13, 0.65)
    weapon_mesh.mesh = gun

    var gun_mat := StandardMaterial3D.new()
    gun_mat.albedo_color = Color(0.08, 0.09, 0.10)
    weapon_mesh.material_override = gun_mat

    camera.add_child(weapon_mesh)
    weapon_mesh.position = Vector3(0.28, -0.22, -0.48)

    _set_camera()


func _physics_process(delta: float) -> void:
    fire_timer = maxf(0.0, fire_timer - delta)

    if is_reloading:
        reload_timer -= delta
        if reload_timer <= 0.0:
            _finish_reload()

    var keys := Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    )

    var input_vec := (keys + move_input).limit_length(1.0)

    var basis_dir := (
        global_transform.basis *
        Vector3(input_vec.x, 0.0, input_vec.y)
    ).normalized()

    var speed := RUN_SPEED if is_running else WALK_SPEED

    if basis_dir.length() > 0.01:
        velocity.x = basis_dir.x * speed
        velocity.z = basis_dir.z * speed
    else:
        velocity.x = move_toward(
            velocity.x, 0.0, WALK_SPEED * 6.0 * delta
        )
        velocity.z = move_toward(
            velocity.z, 0.0, WALK_SPEED * 6.0 * delta
        )

    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = JUMP_SPEED

    rotation.y = yaw
    camera_pivot.rotation.x = pitch

    move_and_slide()


func _input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        _look(event.relative)

    elif event is InputEventMouseButton:
        if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            shoot()

    elif event is InputEventKey:
        if event.pressed:
            if event.keycode == KEY_V:
                toggle_camera()
            elif event.keycode == KEY_R:
                reload_weapon()
            elif event.keycode == KEY_SHIFT:
                is_running = true
        elif event.keycode == KEY_SHIFT:
            is_running = false

    elif event is InputEventScreenTouch:
        var screen_w: float = get_viewport().get_visible_rect().size.x

        if event.pressed and event.position.x > screen_w * 0.43:
            look_touch_id = event.index
            last_touch = event.position

        elif not event.pressed and event.index == look_touch_id:
            look_touch_id = -1

    elif event is InputEventScreenDrag:
        if event.index == look_touch_id:
            var look_delta: Vector2 = event.position - last_touch
            last_touch = event.position
            _look(look_delta)


func _look(delta: Vector2) -> void:
    yaw -= delta.x * 0.0032
    pitch = clampf(
        pitch - delta.y * 0.0030,
        -1.20,
        0.85
    )


func set_move_vector(value: Vector2) -> void:
    move_input = value


func toggle_camera() -> void:
    camera_mode = 1 - camera_mode
    _set_camera()


func _set_camera() -> void:
    if camera == null:
        return

    if camera_mode == 0:
        camera.position = Vector3(0, 1.0, 4.1)
        camera.rotation = Vector3(-0.10, 0, 0)
        body_mesh.visible = true
        weapon_mesh.visible = false
    else:
        camera.position = Vector3(0, 0.48, -0.10)
        camera.rotation = Vector3.ZERO
        body_mesh.visible = false
        weapon_mesh.visible = true


func shoot() -> void:
    if is_reloading or fire_timer > 0.0:
        return

    if ammo <= 0:
        reload_weapon()
        return

    ammo -= 1
    fire_timer = FIRE_RATE
    ammo_changed.emit(ammo, reserve_ammo)

    var origin := camera.global_position
    var endpoint := origin + (
        -camera.global_transform.basis.z * 100.0
    )

    var query := PhysicsRayQueryParameters3D.create(
        origin,
        endpoint
    )

    query.exclude = [get_rid()]

    var hit := get_world_3d().direct_space_state.intersect_ray(query)

    if not hit.is_empty():
        var collider = hit.get("collider")

        if collider is Node and collider.has_method("take_damage"):
            collider.take_damage(34, self)


func reload_weapon() -> void:
    if is_reloading or ammo == MAG_SIZE or reserve_ammo <= 0:
        return

    is_reloading = true
    reload_timer = 1.45


func _finish_reload() -> void:
    var needed := MAG_SIZE - ammo
    var loaded := mini(needed, reserve_ammo)

    ammo += loaded
    reserve_ammo -= loaded

    is_reloading = false
    ammo_changed.emit(ammo, reserve_ammo)


func take_damage(amount: int) -> void:
    health = maxi(0, health - amount)
    health_changed.emit(health)

    if health <= 0:
        eliminated.emit()


func heal_full() -> void:
    health = 100
    health_changed.emit(health)
