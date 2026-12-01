extends Node

signal connection_status(message: String)
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal lobby_updated(peer_ids: Array)

const PORT := 24560
const MAX_CLIENTS := 8
var connected := false
var is_host := false
var local_peer_id := 1
var peer_ids: Array[int] = []

func host_game(port: int = PORT) -> Error:
    close_connection()
    var peer := ENetMultiplayerPeer.new()
    var err := peer.create_server(port, MAX_CLIENTS)
    if err != OK:
        connection_status.emit("Could not host. Check port availability.")
        return err
    multiplayer.multiplayer_peer = peer
    is_host = true
    connected = true
    local_peer_id = 1
    peer_ids = [1]
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    connection_status.emit("Room hosted on UDP port %d" % port)
    lobby_updated.emit(peer_ids)
    return OK

func join_game(address: String, port: int = PORT) -> Error:
    close_connection()
    var peer := ENetMultiplayerPeer.new()
    var err := peer.create_client(address.strip_edges(), port)
    if err != OK:
        connection_status.emit("Could not start connection.")
        return err
    multiplayer.multiplayer_peer = peer
    is_host = false
    connected = false
    multiplayer.connected_to_server.connect(_on_connected)
    multiplayer.connection_failed.connect(_on_connection_failed)
    multiplayer.server_disconnected.connect(_on_server_disconnected)
    connection_status.emit("Connecting to %s..." % address)
    return OK

func close_connection() -> void:
    if multiplayer.multiplayer_peer != null:
        multiplayer.multiplayer_peer.close()
    multiplayer.multiplayer_peer = null
    connected = false
    is_host = false
    peer_ids.clear()

func _on_connected() -> void:
    connected = true
    local_peer_id = multiplayer.get_unique_id()
    connection_status.emit("Connected. Your player ID: %d" % local_peer_id)
    request_spawn.rpc_id(1, local_peer_id)

func _on_connection_failed() -> void:
    connection_status.emit("Connection failed. Check server IP, port and firewall.")

func _on_server_disconnected() -> void:
    connection_status.emit("Disconnected from host.")
    close_connection()

func _on_peer_connected(id: int) -> void:
    if not peer_ids.has(id):
        peer_ids.append(id)
    peer_joined.emit(id)
    lobby_updated.emit(peer_ids)
    # Tell the new peer about all players already in the room.
    for existing_id in peer_ids:
        spawn_remote.rpc_id(id, existing_id)

func _on_peer_disconnected(id: int) -> void:
    peer_ids.erase(id)
    remove_remote.rpc(id)
    peer_left.emit(id)
    lobby_updated.emit(peer_ids)

@rpc("any_peer", "reliable")
func request_spawn(peer_id: int) -> void:
    if not multiplayer.is_server():
        return
    var sender := multiplayer.get_remote_sender_id()
    if sender != peer_id:
        return
    if not peer_ids.has(peer_id):
        peer_ids.append(peer_id)
    spawn_remote.rpc(peer_id)
    lobby_updated.emit(peer_ids)

@rpc("authority", "call_remote", "reliable")
func spawn_remote(peer_id: int) -> void:
    var scene := get_tree().current_scene
    if scene and scene.has_method("network_spawn_player"):
        scene.network_spawn_player(peer_id)

@rpc("authority", "call_local", "reliable")
func remove_remote(peer_id: int) -> void:
    var scene := get_tree().current_scene
    if scene and scene.has_method("network_remove_player"):
        scene.network_remove_player(peer_id)

@rpc("any_peer", "unreliable")
func send_player_state(peer_id: int, pos: Vector3, rot_y: float, cam_pitch: float) -> void:
    if not multiplayer.is_server():
        return
    if multiplayer.get_remote_sender_id() != peer_id:
        return
    relay_player_state.rpc(peer_id, pos, rot_y, cam_pitch)

@rpc("authority", "call_remote", "unreliable")
func relay_player_state(peer_id: int, pos: Vector3, rot_y: float, cam_pitch: float) -> void:
    var scene := get_tree().current_scene
    if scene and scene.has_method("network_update_player"):
        scene.network_update_player(peer_id, pos, rot_y, cam_pitch)

func publish_local_state(pos: Vector3, rot_y: float, cam_pitch: float) -> void:
    if connected and not is_host:
        send_player_state.rpc_id(1, local_peer_id, pos, rot_y, cam_pitch)
    elif connected and is_host:
        relay_player_state.rpc(local_peer_id, pos, rot_y, cam_pitch)
