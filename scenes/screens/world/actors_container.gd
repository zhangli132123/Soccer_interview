# 用来实际的管理整个比赛的所有Actor，包括球，球门，球员，火花等（这个是管理的过程，match只是用来抽象结果）
class_name ActorsContainer
extends Node2D

const DURATION_WEIGHT_CACHE := 200
const PLAYER_PREFAB := preload("res://scenes/characters/player.tscn")
const SPARK_PREFAB := preload("res://scenes/spark/spark.tscn")

@export var ball : Ball
@export var goal_home : Goal
@export var goal_away : Goal

# 后两位开球球员的位置
@onready var kickoffs : Node2D = %KickOffs
# 生成前面不参与开球的球员位置
@onready var spawns : Node2D = %Spawns

var is_checking_for_kickoff_readiness := false
# 用来存储主客场的球员
var squad_home : Array[Player] = []
var squad_away : Array[Player] = []
var time_since_last_cache_refresh := Time.get_ticks_msec()

# 在team_reset和impact_received的时候，这个函数也有函数需要执行，所有在_init中订阅对应的信号
func _init() -> void:
	GameEvents.team_reset.connect(on_team_reset.bind())
	GameEvents.impact_received.connect(on_impact_received.bind())

func _ready() -> void:
	squad_home = spawn_players(GameManager.current_match.country_home, goal_home)
	goal_home.initialize(GameManager.current_match.country_home)
	spawns.scale.x = -1
	kickoffs.scale.x = -1
	squad_away = spawn_players(GameManager.current_match.country_away, goal_away)
	goal_away.initialize(GameManager.current_match.country_away)
	setup_control_schemes()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() - time_since_last_cache_refresh > DURATION_WEIGHT_CACHE:
		time_since_last_cache_refresh = Time.get_ticks_msec()
		set_on_duty_weights()
	if is_checking_for_kickoff_readiness:
		check_for_kickoff_readiness()

func spawn_players(country: String, own_goal: Goal) -> Array[Player]:
	# 用来装实例化后的Player
	var player_nodes : Array[Player] = []
	# 使用DataLoader从Json文件读取指定国家对应的球员
	var players := DataLoader.get_squad(country)
	# 【target_goal和own_goal】是相对于每个球员主观的，而【goal_away和goal_home】才是客观的球门
	var target_goal := goal_home if own_goal == goal_away else goal_away
	# Json文件中球员的位置也是按顺序来的，所以这里直接根据索引来初始化球员就行了
	for i in players.size():
		var player_position := spawns.get_child(i).global_position as Vector2
		var player_data := players[i] as PlayerResource
		var kickoff_position := player_position
		if i > 3:
			kickoff_position = kickoffs.get_child(i - 4).global_position as Vector2
		# 这时候的kickoff_position就是初始化生成球员的位置
		var player := spawn_player(player_position, kickoff_position, own_goal, target_goal, player_data, country)
		player_nodes.append(player)
		add_child(player)
	return player_nodes

func spawn_player(player_position: Vector2, kickoff_position: Vector2, own_goal: Goal, target_goal: Goal, player_data: PlayerResource, country: String) -> Player:
	var player : Player = PLAYER_PREFAB.instantiate()
	player.initialize(player_position, kickoff_position, ball, own_goal, target_goal, player_data, country)
	# 所有生成的Player的信号，都被on_player_swap_request给订阅，在Player中信号被激活的时候会传递Player自身为参数，然后调用on_player_swap_request函数
	player.swap_requested.connect(on_player_swap_request.bind())
	return player

# 因为container中有所有的players，所有在这里可以进行对players相对关系的计算
func set_on_duty_weights() -> void:
	for squad in [squad_away, squad_home]:
		var cpu_players : Array[Player] = squad.filter(
			func(p: Player): return p.control_scheme == Player.ControlScheme.CPU and p.role != Player.Role.GOALIE
		)
		cpu_players.sort_custom(func(p1: Player, p2: Player):
			return p1.spawn_position.distance_squared_to(ball.position) < p2.spawn_position.distance_squared_to(ball.position))

		for i in range(cpu_players.size()):
			cpu_players[i].weight_on_duty_steering = 1 - ease(float(i)/10.0, 0.1)
	
func on_player_swap_request(requester: Player) -> void:
	# 先判断激活信号使用该函数的Player是哪个国家的
	var squad := squad_home if requester.country == squad_home[0].country else squad_away
	# 找到该国家中所有的CPU球员
	var cpu_players : Array[Player] = squad.filter(
		func(p: Player): return p.control_scheme == Player.ControlScheme.CPU and p.role != Player.Role.GOALIE
	)
	# 根据球员与球的距离，对CPU球员进行排序
	cpu_players.sort_custom(func(p1: Player, p2: Player):
		return p1.position.distance_squared_to(ball.position) < p2.position.distance_squared_to(ball.position))
	var closest_cpu_to_ball : Player = cpu_players[0]
	# 如果CPU球员与球的距离更近，就交换控制方案
	if closest_cpu_to_ball.position.distance_squared_to(ball.position) < requester.position.distance_squared_to(ball.position):
		# 把对应国家的control_scheme交换(不然会导致球员之间的控制方案不一致)
		var player_control_scheme := requester.control_scheme
		requester.set_control_scheme(Player.ControlScheme.CPU)
		closest_cpu_to_ball.set_control_scheme(player_control_scheme)

func check_for_kickoff_readiness() -> void:
	# 场上的所有球员都到了自己的开球位置，激活kickoff_ready信号
	for squad in [squad_home, squad_away]:
		for player : Player in squad:
			if not player.is_ready_for_kickoff():
				return
	setup_control_schemes()
	is_checking_for_kickoff_readiness = false
	GameEvents.kickoff_ready.emit()

# 在Player初始化的时候全部时CPU，
func setup_control_schemes() -> void:
	reset_control_schemes()
	# 根据不同的游戏模式，设置不同的control_scheme
	var p1_country := GameManager.player_setup[0]
	if GameManager.is_coop():
		var player_squad := squad_home if squad_home[0].country == p1_country else squad_away
		player_squad[4].set_control_scheme(Player.ControlScheme.P1)
		player_squad[5].set_control_scheme(Player.ControlScheme.P2)
	elif GameManager.is_single_player():
		var player_squad := squad_home if squad_home[0].country == p1_country else squad_away
		player_squad[5].set_control_scheme(Player.ControlScheme.P1)
	else: # versus
		var p1_squad := squad_home if squad_home[0].country == p1_country else squad_away
		var p2_squad := squad_home if p1_squad == squad_away else squad_away
		p1_squad[5].set_control_scheme(Player.ControlScheme.P1)
		p2_squad[5].set_control_scheme(Player.ControlScheme.P2)

# 把场上所有球员做成CPU的control_scheme
func reset_control_schemes() -> void:
	for squad in [squad_home, squad_away]:
		for player: Player in squad:
			player.set_control_scheme(Player.ControlScheme.CPU)

# 正在ret的时候，把is_checking_for_kickoff_readiness改为true
func on_team_reset() -> void:
	is_checking_for_kickoff_readiness = true

# 当场上有球员被撞到的时候，生成一个火花效果
func on_impact_received(impact_position: Vector2, _is_high_impact: bool) -> void:
	var spark := SPARK_PREFAB.instantiate()
	spark.position = impact_position
	add_child(spark)
