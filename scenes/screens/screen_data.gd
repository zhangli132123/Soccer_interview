class_name ScreenData

var tournament : Tournament = null

static func build() -> ScreenData:
	return ScreenData.new()

# 在进入TOURNAMENT状态时，需要传递Tournament对象
func set_tournament(context_tournament: Tournament) -> ScreenData:
	tournament = context_tournament
	return self
