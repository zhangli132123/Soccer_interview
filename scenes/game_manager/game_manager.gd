extends Node

# 产生碰撞后，游戏暂停的时间
const DURATION_IMPACT_PAUSE := 100
# 单局游戏的总时长是多少
const DURATION_GAME_SEC := 2 * 60

# 完整游戏的状态
enum State {IN_PLAY, SCORED, RESET, KICKOFF, OVERTIME, GAMEOVER}

# 专门用来存储当前比赛的数据
var current_match : Match = null
var current_state : GameState = null
var player_setup : Array[String] = ["FRANCE", ""]
var state_factory := GameStateFactory.new()
var time_left : float
var time_since_paused := Time.get_ticks_msec()

# 将该节点的运行方式，调整为：无论怎么样都运行
func _init() -> void:
	process_mode = ProcessMode.PROCESS_MODE_ALWAYS

func _ready() -> void:
	GameEvents.impact_received.connect(on_impact_received.bind())

func _process(_delta: float) -> void:
	if get_tree().paused and Time.get_ticks_msec() - time_since_paused > DURATION_IMPACT_PAUSE:
		get_tree().paused = false

func start_game() -> void:
	time_left = DURATION_GAME_SEC
	switch_state(State.RESET)

# 用来切换游戏状态，通过GameStateData来传入用来初始化状态的数据
func switch_state(state: State, data: GameStateData = GameStateData.new()) -> void:
	if current_state != null:
		current_state.queue_free()
	current_state = state_factory.get_fresh_state(state)
	current_state.setup(self, data)
	current_state.state_transition_requested.connect(switch_state.bind())
	current_state.name = "GameStateMachine: " + str(state)
	call_deferred("add_child", current_state)

# 是否是合作模式，如果选择的国家一样就是合作模式
func is_coop() -> bool:
	return player_setup[0] == player_setup[1]

# 返回是否是单人模式
func is_single_player() -> bool:
	return player_setup[1].is_empty()

# 返回是否单局游戏超时
func is_time_up() -> bool:
	return time_left <= 0

# 返回当前比赛的胜者国家
func get_winner_country() -> String:
	assert(not current_match.is_tied())
	return current_match.winner

# 输入国家名称，为该国家添加分数
func increase_score(country_scored_on: String) -> void:
	current_match.increase_score(country_scored_on)
	GameEvents.score_changed.emit()

# 碰撞后会有游戏的暂停
func on_impact_received(_impact_position: Vector2, is_high_impact: bool) -> void:
	if is_high_impact:
		time_since_paused = Time.get_ticks_msec()
		get_tree().paused = true
