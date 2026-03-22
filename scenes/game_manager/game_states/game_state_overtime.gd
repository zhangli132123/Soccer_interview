class_name GameStateOvertime
extends GameState

# 在进入加时的时候，将进球就跳转到GAMEOVER的时间添加到进球的监听中
func _enter_tree() -> void:
	GameEvents.team_scored.connect(on_team_scored.bind())
	
func on_team_scored(country_scored_on: String) -> void:
	manager.increase_score(country_scored_on)
	transition_state(GameManager.State.GAMEOVER)
