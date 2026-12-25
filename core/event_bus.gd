extends Node

signal ore_mined(ore_id: String, amount: int)
signal coins_changed(coins: int)
signal inventory_changed
signal depth_changed(depth: int)
signal mode_changed(mode: String)
signal drill_changed
signal toast(message: String)
signal block_broken(cell: Vector2i, ore_id: String, crit: bool)
signal floating_text(world_pos: Vector2, text: String, color: Color)
signal screen_shake(amount: float)
signal request_teleport
signal pickup_collected(ore_id: String, amount: int)
signal chest_opened(world_pos: Vector2)
signal save_requested
