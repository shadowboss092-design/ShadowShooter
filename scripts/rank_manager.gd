extends Node

signal rank_changed(points: int, tier: String, division: String)

const SAVE_PATH := "user://shadow_rank.cfg"
const TIERS := [
    {"name":"Rookie", "min":0, "step":100, "divisions":3},
    {"name":"Bronze", "min":300, "step":100, "divisions":3},
    {"name":"Silver", "min":600, "step":100, "divisions":3},
    {"name":"Gold", "min":900, "step":125, "divisions":4},
    {"name":"Platinum", "min":1400, "step":150, "divisions":4},
    {"name":"Diamond", "min":2000, "step":200, "divisions":4},
    {"name":"Heroic", "min":2800, "step":0, "divisions":1},
    {"name":"Elite Heroic", "min":3400, "step":0, "divisions":1},
    {"name":"Master", "min":4000, "step":0, "divisions":1}
]
var points := 0
var matches_played := 0
var wins := 0

func _ready() -> void:
    _load_profile()

func _load_profile() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) == OK:
        points = int(cfg.get_value("rank", "points", 0))
        matches_played = int(cfg.get_value("rank", "matches", 0))
        wins = int(cfg.get_value("rank", "wins", 0))

func _save_profile() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("rank", "points", points)
    cfg.set_value("rank", "matches", matches_played)
    cfg.set_value("rank", "wins", wins)
    cfg.save(SAVE_PATH)

func get_rank_data() -> Dictionary:
    var current: Dictionary = TIERS[0]
    var next_min := 300
    for i in range(TIERS.size()):
        var tier: Dictionary = TIERS[i]
        if points >= int(tier.min):
            current = tier
            next_min = int(TIERS[min(i + 1, TIERS.size() - 1)].min)
        else:
            break
    var division := "I"
    if int(current.step) > 0:
        var div_index := int((points - int(current.min)) / int(current.step))
        div_index = clampi(div_index, 0, int(current.divisions) - 1)
        division = ["I", "II", "III", "IV"][div_index]
    var progress := 1.0
    if int(current.step) > 0:
        progress = float(points - int(current.min)) / float(int(current.step))
        progress = clampf(progress - floorf(progress), 0.0, 1.0)
    return {
        "tier": str(current.name),
        "division": division,
        "points": points,
        "next_points": next_min,
        "progress": progress,
        "matches": matches_played,
        "wins": wins
    }

func complete_ranked_match(won: bool, eliminations: int, placement_bonus: int = 0) -> int:
    matches_played += 1
    var change := 0
    if won:
        wins += 1
        change = 35 + mini(eliminations, 10) * 3 + placement_bonus
    else:
        # Performance can soften a loss, but a loss still costs points.
        change = -maxi(8, 24 - mini(eliminations, 5) * 2)
    points = maxi(0, points + change)
    _save_profile()
    var data := get_rank_data()
    rank_changed.emit(points, data.tier, data.division)
    return change

func get_rank_map_text() -> String:
    var data := get_rank_data()
    var lines := PackedStringArray()
    lines.append("YOUR RANK: %s %s" % [data.tier.to_upper(), data.division])
    lines.append("RANK POINTS: %d" % points)
    lines.append("")
    lines.append("RANK PROGRESSION")
    for tier in TIERS:
        var label := str(tier.name)
        if int(tier.step) > 0:
            label += "  •  %d-%d" % [int(tier.min), int(tier.min) + int(tier.step) * int(tier.divisions) - 1]
        else:
            label += "  •  %d+" % int(tier.min)
        if points >= int(tier.min):
            label = "✓ " + label
        else:
            label = "  " + label
        lines.append(label)
    lines.append("")
    lines.append("MATCHES: %d   WINS: %d" % [matches_played, wins])
    lines.append("Win to gain points • Lose to drop points")
    return "\n".join(lines)
