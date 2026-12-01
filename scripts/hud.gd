extends CanvasLayer
class_name SSHUD

signal move_changed(value: Vector2)
signal fire_pressed
signal reload_pressed
signal jump_pressed
signal camera_pressed
signal pause_pressed
signal start_mode(mode: String)
signal host_online
signal join_online(address: String)

var health_label: Label
var ammo_label: Label
var info_label: Label
var menu_layer: Control
var joystick: VirtualJoystick

func _ready() -> void:
    _build_menu()

func show_game_ui() -> void:
    menu_layer.visible = false
    _build_game_hud()

func show_menu() -> void:
    menu_layer.visible = true

func _build_menu() -> void:
    menu_layer = Control.new()
    menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(menu_layer)
    var bg := ColorRect.new()
    bg.color = Color(0.025, 0.04, 0.06, 0.96)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(bg)
    var title := Label.new()
    title.text = "SHADOW SHOOTER"
    title.add_theme_font_size_override("font_size", 54)
    title.add_theme_color_override("font_color", Color(0.20, 0.82, 0.92))
    title.position = Vector2(70, 70)
    menu_layer.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "MOBILE COMBAT  •  OFFLINE V1"
    subtitle.add_theme_font_size_override("font_size", 18)
    subtitle.position = Vector2(76, 140)
    menu_layer.add_child(subtitle)
    _menu_button("TEAM DEATHMATCH", Vector2(80, 235), "TDM")
    _menu_button("TRAINING GROUND", Vector2(80, 325), "TRAINING")
    _menu_button("SURVIVAL MODE", Vector2(80, 415), "SURVIVAL")
    _menu_button("RANKED TDM", Vector2(80, 505), "RANKED_TDM")
    _menu_button("RANKED SURVIVAL", Vector2(80, 595), "RANKED_SURVIVAL")
    _menu_button("RANK MAP / PROFILE", Vector2(470, 505), "RANK_MAP")
    _menu_button("HOST ONLINE ROOM", Vector2(470, 235), "HOST_ONLINE")
    _menu_button("JOIN ONLINE ROOM", Vector2(470, 325), "JOIN_ONLINE")
    var address_input := LineEdit.new()
    address_input.name = "ServerAddress"
    address_input.placeholder_text = "Host IP address"
    address_input.text = "127.0.0.1"
    address_input.position = Vector2(470, 415)
    address_input.size = Vector2(330, 55)
    menu_layer.add_child(address_input)
    var join_button := Button.new()
    join_button.text = "CONNECT TO IP"
    join_button.position = Vector2(470, 485)
    join_button.size = Vector2(330, 60)
    join_button.pressed.connect(func(): join_online.emit(address_input.text))
    menu_layer.add_child(join_button)
    var note := Label.new()
    note.text = "Choose a mode to deploy"
    note.position = Vector2(80, 535)
    note.add_theme_font_size_override("font_size", 17)
    menu_layer.add_child(note)

func _menu_button(label_text: String, pos: Vector2, mode: String) -> void:
    var b := Button.new()
    b.text = label_text
    b.position = pos
    b.size = Vector2(330, 66)
    b.add_theme_font_size_override("font_size", 22)
    b.pressed.connect(func():
        if mode == "HOST_ONLINE":
            host_online.emit()
        elif mode == "JOIN_ONLINE":
            join_online.emit("127.0.0.1")
        elif mode == "RANK_MAP":
            show_rank_map()
        else:
            start_mode.emit(mode)
    )
    menu_layer.add_child(b)

func _build_game_hud() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)

    health_label = Label.new()
    health_label.position = Vector2(28, 20)
    health_label.add_theme_font_size_override("font_size", 23)
    health_label.text = "HP 100"
    root.add_child(health_label)

    ammo_label = Label.new()
    ammo_label.position = Vector2(1030, 635)
    ammo_label.add_theme_font_size_override("font_size", 24)
    ammo_label.text = "30 / 120"
    root.add_child(ammo_label)

    info_label = Label.new()
    info_label.position = Vector2(28, 58)
    info_label.add_theme_font_size_override("font_size", 17)
    info_label.text = "TRAINING"
    root.add_child(info_label)

    var cross := Label.new()
    cross.text = "+"
    cross.add_theme_font_size_override("font_size", 34)
    cross.set_anchors_preset(Control.PRESET_CENTER)
    cross.position = Vector2(-10, -24)
    root.add_child(cross)

    joystick = VirtualJoystick.new()
    joystick.position = Vector2(45, 490)
    root.add_child(joystick)
    joystick.value_changed.connect(func(v): move_changed.emit(v))

    _button(root, "FIRE", Vector2(-175, -145), Vector2(125, 90), Vector2(1, 1), func(): fire_pressed.emit())
    _button(root, "RELOAD", Vector2(-310, -75), Vector2(105, 58), Vector2(1, 1), func(): reload_pressed.emit())
    _button(root, "JUMP", Vector2(-310, -145), Vector2(105, 58), Vector2(1, 1), func(): jump_pressed.emit())
    _button(root, "TPP / FPP", Vector2(-175, -245), Vector2(125, 58), Vector2(1, 1), func(): camera_pressed.emit())
    _button(root, "Ⅱ", Vector2(-92, 20), Vector2(64, 56), Vector2(1, 0), func(): pause_pressed.emit())

func _button(parent: Control, text_value: String, pos: Vector2, sz: Vector2, anchor: Vector2, callback: Callable) -> void:
    var b := Button.new()
    b.text = text_value
    b.position = pos
    b.size = sz
    b.anchor_left = anchor.x
    b.anchor_right = anchor.x
    b.anchor_top = anchor.y
    b.anchor_bottom = anchor.y
    b.add_theme_font_size_override("font_size", 18)
    b.pressed.connect(callback)
    parent.add_child(b)

func update_health(value: int) -> void:
    if is_instance_valid(health_label):
        health_label.text = "HP %d" % value

func update_ammo(value: int, reserve: int) -> void:
    if is_instance_valid(ammo_label):
        ammo_label.text = "%d / %d" % [value, reserve]

func update_info(value: String) -> void:
    if is_instance_valid(info_label):
        info_label.text = value

func show_pause() -> void:
    var panel := AcceptDialog.new()
    panel.title = "PAUSED"
    panel.dialog_text = "Game paused. Press OK to continue."
    add_child(panel)
    panel.confirmed.connect(func(): panel.queue_free())
    panel.popup_centered()

func show_network_status(message: String) -> void:
    var label := Label.new()
    label.text = message
    label.position = Vector2(470, 565)
    label.add_theme_font_size_override("font_size", 16)
    menu_layer.add_child(label)


func show_rank_map() -> void:
    var dialog := AcceptDialog.new()
    dialog.title = "SHADOW RANK SYSTEM"
    dialog.dialog_text = RankManager.get_rank_map_text()
    dialog.ok_button_text = "CLOSE"
    add_child(dialog)
    dialog.confirmed.connect(func(): dialog.queue_free())
    dialog.popup_centered(Vector2i(560, 620))

func show_rank_result(change: int, won: bool) -> void:
    var dialog := AcceptDialog.new()
    dialog.title = "RANKED MATCH RESULT"
    var sign := "+" if change >= 0 else ""
    dialog.dialog_text = "%s\n%s%d RANK POINTS\n\n%s" % [
        "VICTORY" if won else "DEFEAT",
        sign,
        change,
        RankManager.get_rank_map_text()
    ]
    add_child(dialog)
    dialog.confirmed.connect(func(): dialog.queue_free())
    dialog.popup_centered(Vector2i(560, 620))
