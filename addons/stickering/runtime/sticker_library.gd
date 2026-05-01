@tool
class_name StickerLibrary
extends Resource
## A named collection of [Sticker] resources.

@export var stickers: Array[Sticker] = []


func find(id: StringName) -> Sticker:
	for s in stickers:
		if s and s.id == id:
			return s
	return null


func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for s in stickers:
		if s and s.id != &"":
			out.append(s.id)
	return out
