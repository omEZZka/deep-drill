extends Node

const CELL := 72
const GRID_W := 13
const GRID_H := 24
const MAX_BAG := 30
const ORES := {
	"stone": {"name": "Камень", "color": Color("687386"), "price": 2, "weight": 1},
	"copper": {"name": "Медь", "color": Color("dc8750"), "price": 8, "weight": 1},
	"crystal": {"name": "Кристалл", "color": Color("63dbd3"), "price": 22, "weight": 2},
	"gold": {"name": "Золото", "color": Color("f0c45b"), "price": 45, "weight": 2}
}
const RECIPES := {
	"Медный бур": {"stone": 5, "copper": 3},
	"Кристальный бур": {"copper": 6, "crystal": 4}
}
