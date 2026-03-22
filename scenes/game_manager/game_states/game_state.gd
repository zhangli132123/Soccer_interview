# 所有的全局游戏状态都继承于这个类
class_name GameState
extends Node

signal state_transition_requested(new_state: GameManager.State, data: GameStateData)

var manager : GameManager = null
var state_data : GameStateData = null

# GameManager类的manager是一直全局存在的，切换的过程就是新生成对应的状态，然后将manager又重新绑定到新状态上
func setup(context_manager: GameManager, context_data: GameStateData) -> void:
	manager = context_manager
	state_data = context_data

func transition_state(new_state: GameManager.State, data: GameStateData = GameStateData.new()) -> void:
	state_transition_requested.emit(new_state, data)
