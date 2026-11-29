extends Node

func _ready() -> void:
	print("DynaMix client foundation")

	# Application arguments follow `--` and are read separately from engine arguments.
	# Production networking and the Luau GDExtension are intentionally not implemented here.
	var launch_url := ""
	var args := OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for index in range(args.size()):
		var arg := args[index]
		if arg == "--dynamix-url" and index + 1 < args.size():
			launch_url = args[index + 1]
			break
		if arg.to_lower().begins_with("dynamix://"):
			launch_url = arg
			break

	var label := Label.new()
	label.text = "DynaMix\n" + (launch_url if launch_url else "No launch URI")
	label.position = Vector2(32, 32)
	add_child(label)
	print("Launch URI: ", launch_url if launch_url else "No launch URI")
