# 专门用来生成总游戏状态的工厂类
class_name GameStateFactory

var states : Dictionary

# 工厂类的Dictionary都是在factory中定义的
func _init() -> void:
	# 将enum名称，和对应的类进行绑定，通过get_fresh_state方法根据enum名称来生成对应的类实例
	states = {
		GameManager.State.GAMEOVER: GameStateGameOver,
		GameManager.State.IN_PLAY: GameStateInPlay,
		GameManager.State.KICKOFF: GameStateKickoff,
		GameManager.State.OVERTIME: GameStateOvertime,
		GameManager.State.RESET: GameStateReset,
		GameManager.State.SCORED: GameStateScored,
	}

func get_fresh_state(state: GameManager.State) -> GameState:
	assert(states.has(state), "state does not exist")
	return states.get(state).new()
