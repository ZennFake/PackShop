
extends TextureButton

@export var open_link = ""

func _pressed() -> void:
	
	OS.shell_open(open_link)

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _on_mouse_entered():
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	
func _on_mouse_exited():
	modulate = Color(1.0, 1.0, 1.0, 0.337)
