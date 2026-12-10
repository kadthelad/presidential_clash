extends Panel

func _on_timer_timeout():
	if modulate.a == 0 : modulate.a = 1
	else : modulate.a = 0
