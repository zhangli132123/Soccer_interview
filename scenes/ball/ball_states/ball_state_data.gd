class_name BallStateData

# 防止球在刚进入自由状态的时候被其他玩家捕获
var lock_duration : int

static func build() -> BallStateData:
	return BallStateData.new()

func set_lock_duration(duration: int) -> BallStateData:
	lock_duration = duration
	return self
