# 在切换状态时，用来传递数据的类（只传递了得分的国家）
class_name GameStateData

var country_scored_on : String

static func build() -> GameStateData:
	return GameStateData.new()

func set_country_scored_on(country: String) -> GameStateData:
	country_scored_on = country
	return self
