class_name SoccerGame
extends Node

enum ScreenType {MAIN_MENU, TEAM_SELECTION, TOURNAMENT, IN_GAME}

var current_screen : Screen = null
var screen_factory := ScreenFactory.new()

func _init() -> void:
	switch_screen(ScreenType.MAIN_MENU)

# team_selection_screen中切换状态，也是调用这里的函数，根据条件切换到TOURNAMENT或IN_GAME中
func switch_screen(screen: ScreenType, data: ScreenData = ScreenData.new()) -> void:
	if current_screen != null:
		current_screen.queue_free()
	# 找到对应的tscn场景
	current_screen = screen_factory.get_fresh_screen(screen)
	current_screen.setup(self, data)
	current_screen.screen_transition_requested.connect(switch_screen.bind())
	call_deferred("add_child", current_screen)
