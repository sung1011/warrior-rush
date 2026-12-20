class_name DestructibleEntity
extends RefCounted

## 走廊可破坏场景物件（木桶 / 火盆），被大风车或大跳震碎掉落怒气或回血

enum Kind {
	BARREL,
	BRAZIER,
}

var kind: Kind
var pos: Vector2
var radius: float = 18.0
var broken: bool = false

func _init(p_kind: Kind, p_pos: Vector2) -> void:
	kind = p_kind
	pos = p_pos
