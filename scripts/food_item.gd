extends Node2D

var item_name: String = ""
var price: int = 0

func setup(new_name: String, new_texture: Texture2D, new_price: int = 10) -> void:
	item_name = new_name
	price = new_price
	$Sprite2D.texture = new_texture
	$PriceLabel.text = "₱" + str(price)
