extends StaticBody3D
class_name SSTarget

signal defeated(target: Node)

var health := 34

func take_damage(amount: int, source: Node = null) -> void:
    health -= amount
    if health <= 0:
        defeated.emit(self)
        queue_free()
