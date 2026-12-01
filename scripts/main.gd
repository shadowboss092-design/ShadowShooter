extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const BOT_SCRIPT = preload("res://scripts/bot.gd")
const HUD_SCRIPT = preload("res://scripts/hud.gd")
const REMOTE_SCRIPT = preload("res://scripts/remote_player.gd")

var player: SSPlayer
var hud: SSHUD
var bots: Array[Node] = []
var current_mode := "MENU"
var score := 0
var wave := 1
var match_time := 0.0
var match_active := false
var arena_root: Node3D
var remote_players: Dictionary = {}
var network_status_label: Label
var ranked_match := false
var ranked_survival := false
var ranked_time_left := 180.0
var ranked_finished := false

func _ready() -> void:
    _setup_environment()
    hud = HUD_SCRIPT.new()
    add_child(hud)
    hud.start_mode.connect(start_mode)
    hud.host_online.connect(_host_online)
    hud.join_online.connect(_join_online)
    Network.connection_status.connect(_on_network_status)
    Network.peer_joined.connect(_on_peer_joined)
    Network.peer_left.connect(_on_peer_left)
    hud.move_changed.connect(_on_move_changed)
    hud.fire_pressed.connect(_on_fire)
    hud.reload_pressed.connect(_on_reload)
    hud.jump_pressed.connect(_on_jump)
    hud.camera_pressed.connect(_on_camera)
    hud.pause_pressed.connect(_on_pause)

func _host_online() -> void:
    var err: Error = Network.host_game()
    if err == OK:
        hud.show_network_status("Room hosted. Share your public IP; UDP port 24560 must be reachable.")
        start_mode("TDM")
        hud.update_info("ONLINE HOST ROOM  •  Waiting for players")
        _spawn_network_remotes_for_existing()

func _join_online(address: String) -> void:
    var err: Error = Network.join_game(address)
    if err == OK:
        hud.show_network_status("Connecting to %s:24560" % address)
        start_mode("TDM")
        hud.update_info("ONLINE CLIENT  •  Connecting...")

func _on_network_status(message: String) -> void:
    if is_instance_valid(hud):
        hud.show_network_status(message)

func _on_peer_joined(peer_id: int) -> void:
    network_spawn_player(peer_id)

func _on_peer_left(peer_id: int) -> void:
    network_remove_player(peer_id)

func _spawn_network_remotes_for_existing() -> void:
    for peer_id in Network.peer_ids:
        if peer_id != Network.local_peer_id:
            network_spawn_player(peer_id)

func network_spawn_player(peer_id: int) -> void:
    if peer_id == multiplayer.get_unique_id() or remote_players.has(peer_id):
        return
    if not is_instance_valid(arena_root):
        return
    var remote = REMOTE_SCRIPT.new()
    remote.name = "RemotePlayer_%d" % peer_id
    remote.position = Vector3(0, 1, 0)
    arena_root.add_child(remote)
    remote_players[peer_id] = remote

func network_remove_player(peer_id: int) -> void:
    if remote_players.has(peer_id):
        remote_players[peer_id].queue_free()
        remote_players.erase(peer_id)

func network_update_player(peer_id: int, pos: Vector3, rot_y: float, cam_pitch: float) -> void:
    if not remote_players.has(peer_id):
        network_spawn_player(peer_id)
    if remote_players.has(peer_id):
        remote_players[peer_id].set_network_state(pos, rot_y, cam_pitch)

func _setup_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.025, 0.035, 0.05)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.62, 0.68, 0.78)
    env.ambient_light_energy = 0.75
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -28, 0)
    sun.light_energy = 1.2
    add_child(sun)

func start_mode(mode: String) -> void:
    _clear_match()
    current_mode = mode
    score = 0
    wave = 1
    match_time = 0
    ranked_match = (mode == "RANKED_TDM" or mode == "RANKED_SURVIVAL")
    ranked_survival = (mode == "RANKED_SURVIVAL")
    ranked_time_left = 180.0
    ranked_finished = false
    match_active = true
    _build_arena()
    _spawn_player()
    hud.show_game_ui()
    if mode == "TRAINING":
        _spawn_training_targets()
        hud.update_info("TRAINING GROUND  •  TARGETS: 8")
    elif mode == "TDM" or mode == "RANKED_TDM":
        if not Network.session_requested:
            _spawn_bots(5)
        if ranked_match:
            hud.update_info("RANKED TDM  •  10 ELIMS TO WIN  •  03:00")
        else:
            hud.update_info("TEAM DEATHMATCH  •  SCORE: 0")
    elif mode == "RANKED_SURVIVAL":
        _spawn_bots(4)
        hud.update_info("RANKED SURVIVAL  •  WAVE 1")
    else:
        _spawn_bots(4)
        hud.update_info("SURVIVAL  •  WAVE 1")
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
    if not match_active:
        return
    match_time += delta
    if ranked_match and not ranked_finished and not ranked_survival:
        ranked_time_left -= delta
        if ranked_time_left <= 0.0:
            _finish_ranked_match(score >= 10)
        else:
            hud.update_info("RANKED TDM  •  ELIMS: %d / 10  •  %02d:%02d" % [score, int(ranked_time_left) / 60, int(ranked_time_left) % 60])
        if score >= 10:
            _finish_ranked_match(true)
    if is_instance_valid(player) and Network.connected:
        Network.publish_local_state(player.global_position, player.rotation.y, player.pitch)
    if (current_mode == "SURVIVAL" or current_mode == "RANKED_SURVIVAL") and bots.is_empty():
        wave += 1
        _spawn_bots(3 + wave)
        hud.update_info("%s  •  WAVE %d" % ["RANKED SURVIVAL" if ranked_survival else "SURVIVAL", wave])
    elif current_mode == "TDM":
        hud.update_info("TEAM DEATHMATCH  •  ELIMS: %d" % score)
    elif current_mode == "RANKED_TDM" and not ranked_finished:
        pass

func _build_arena() -> void:
    arena_root = Node3D.new()
    arena_root.name = "Arena"
    add_child(arena_root)
    _box("Ground", Vector3(0, -0.3, 0), Vector3(54, 0.6, 54), Color(0.16, 0.19, 0.19))
    # Perimeter walls
    _box("NorthWall", Vector3(0, 2, -27), Vector3(54, 4, 1), Color(0.20, 0.24, 0.27))
    _box("SouthWall", Vector3(0, 2, 27), Vector3(54, 4, 1), Color(0.20, 0.24, 0.27))
    _box("EastWall", Vector3(27, 2, 0), Vector3(1, 4, 54), Color(0.20, 0.24, 0.27))
    _box("WestWall", Vector3(-27, 2, 0), Vector3(1, 4, 54), Color(0.20, 0.24, 0.27))
    for i in range(12):
        var x := -18.0 + float(i % 4) * 12.0
        var z := -15.0 + float(i / 4) * 14.0
        _box("Cover_%d" % i, Vector3(x, 0.8, z), Vector3(3.0, 1.6, 2.0), Color(0.25, 0.29, 0.31))
    # Visual accent pillars
    for x in [-12.0, 12.0]:
        _box("Pillar_%s" % str(x), Vector3(x, 2.2, 0), Vector3(1.0, 4.4, 1.0), Color(0.12, 0.35, 0.40))

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh := MeshInstance3D.new()
    var shape_mesh := BoxMesh.new()
    shape_mesh.size = size
    mesh.mesh = shape_mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mesh.material_override = mat
    body.add_child(mesh)
    var col := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    col.shape = shape
    body.add_child(col)
    arena_root.add_child(body)

func _spawn_player() -> void:
    player = PLAYER_SCRIPT.new()
    player.position = Vector3(0, 1.2, 18)
    player.main_ref = self
    arena_root.add_child(player)
    player.health_changed.connect(hud.update_health)
    player.ammo_changed.connect(hud.update_ammo)
    player.eliminated.connect(_player_eliminated)

func _spawn_bots(amount: int) -> void:
    for i in range(amount):
        var bot: SSBot = BOT_SCRIPT.new()
        var angle := TAU * float(i) / float(maxi(1, amount))
        bot.position = Vector3(cos(angle) * 15.0, 1.0, sin(angle) * 15.0 - 4.0)
        bot.target = player
        bot.defeated.connect(_on_bot_defeated)
        arena_root.add_child(bot)
        bots.append(bot)

func _spawn_training_targets() -> void:
    for i in range(8):
        var target := StaticBody3D.new()
        target.position = Vector3(-17.5 + float(i) * 5.0, 1.0, -16.0)
        # Stationary damageable target; its own script is attached below.
        target.set_meta("training_target", true)
        var col := CollisionShape3D.new()
        var cap := CapsuleShape3D.new()
        cap.radius = 0.48
        cap.height = 1.8
        col.shape = cap
        target.add_child(col)
        var mesh := MeshInstance3D.new()
        var cm := CapsuleMesh.new()
        cm.radius = 0.48
        cm.height = 1.8
        mesh.mesh = cm
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.78, 0.27, 0.15)
        mesh.material_override = mat
        target.add_child(mesh)
        target.set_script(load("res://scripts/target.gd"))
        target.connect("defeated", Callable(self, "_on_target_hit"))
        arena_root.add_child(target)

func _on_target_hit(target: Node) -> void:
    score += 1
    hud.update_info("TRAINING GROUND  •  HITS: %d / 8" % score)

func _on_bot_defeated(bot: Node, by_player: bool) -> void:
    bots.erase(bot)
    if by_player:
        score += 1
    if (current_mode == "TDM" or current_mode == "RANKED_TDM") and bots.is_empty() and not ranked_finished:
        _spawn_bots(5)
    if ranked_match and not ranked_finished and not ranked_survival and score >= 10:
        _finish_ranked_match(true)
    if ranked_survival and not ranked_finished and wave >= 10:
        _finish_ranked_survival()

func _finish_ranked_match(won: bool) -> void:
    if ranked_finished:
        return
    ranked_finished = true
    match_active = false
    var change := RankManager.complete_ranked_match(won, score)
    hud.show_rank_result(change, won)

func _finish_ranked_survival() -> void:
    if ranked_finished:
        return
    ranked_finished = true
    match_active = false
    var change := RankManager.complete_ranked_match(true, score + wave, mini(wave * 2, 20))
    hud.show_rank_result(change, true)

func _on_move_changed(value: Vector2) -> void:
    if is_instance_valid(player):
        player.set_move_vector(value)

func _on_fire() -> void:
    if is_instance_valid(player):
        player.shoot()

func _on_reload() -> void:
    if is_instance_valid(player):
        player.reload_weapon()

func _on_jump() -> void:
    if is_instance_valid(player) and player.is_on_floor():
        player.velocity.y = player.JUMP_SPEED

func _on_camera() -> void:
    if is_instance_valid(player):
        player.toggle_camera()

func _on_pause() -> void:
    get_tree().paused = true
    var dialog := ConfirmationDialog.new()
    dialog.title = "PAUSED"
    dialog.dialog_text = "Return to main menu?"
    dialog.ok_button_text = "Main Menu"
    dialog.cancel_button_text = "Resume"
    add_child(dialog)
    dialog.confirmed.connect(func():
        get_tree().paused = false
        _clear_match()
        hud.show_menu()
        dialog.queue_free()
    )
    dialog.canceled.connect(func():
        get_tree().paused = false
        dialog.queue_free()
    )
    dialog.popup_centered()

func _player_eliminated() -> void:
    match_active = false
    if ranked_match and not ranked_finished:
        ranked_finished = true
        var change := RankManager.complete_ranked_match(false, score + wave, mini(wave * 2, 20))
        hud.show_rank_result(change, false)
    get_tree().paused = true
    var dialog := AcceptDialog.new()
    dialog.title = "MISSION FAILED"
    dialog.dialog_text = "You were eliminated. Return to the main menu."
    add_child(dialog)
    dialog.confirmed.connect(func():
        get_tree().paused = false
        _clear_match()
        hud.show_menu()
        dialog.queue_free()
    )
    dialog.popup_centered()

func _clear_match() -> void:
    match_active = false
    bots.clear()
    if is_instance_valid(arena_root):
        arena_root.queue_free()
        arena_root = null
    remote_players.clear()
    player = null
