class_name TradeService
extends RefCounted

static func sell_inventory() -> int:
	var earned := GameState.sell_all()
	SaveManager.save_game()
	return earned
