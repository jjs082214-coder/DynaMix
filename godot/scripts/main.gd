extends Node

func _ready() -> void:
	print("DynaMix client foundation")

	# Native launch arguments are parsed as: --dynamix-url <URI>
	# Production networking and the Luau GDExtension are intentionally not implemented here.
	var launch_url := ""
	for arg in OS.get_cmdline_args():
		if arg.begins_with("dynamix://"):
			launch_url = arg
			break

	var label := Label.new()
	label.text = "DynaMix\n" + (launch_url if launch_url else "No launch URI")
	label.position = Vector2(32, 32)
	add_child(label)
