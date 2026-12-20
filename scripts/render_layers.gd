class_name ArenaRenderLayer
extends Node2D

## 轻量级分层渲染节点：支持独立 z_index 与 CanvasItemMaterial（如 BLEND_MODE_ADD 辉光层）

var draw_callback: Callable

func _draw() -> void:
	if draw_callback.is_valid():
		draw_callback.call(self)
