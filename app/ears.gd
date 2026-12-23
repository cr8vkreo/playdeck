extends Node
# Hears a button before the open game does. The last node in the tree is asked
# first, so this is moved behind the game: Share opens the party and does not
# also restart a bout.
var wants: Callable          # event -> true when it was for the launcher

func _input(e):
	if wants.call(e): get_viewport().set_input_as_handled()
