extends Node
## 音频管理器：预留探索/战斗/夜晚动态配乐与环境音、音效播放接口
## 说明：当前为占位接口，后续 M7 阶段接入免版权管弦乐/钢琴/风声/脚步声资源。

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _current_music_state: String = "explore"

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	add_child(_ambience_player)

func set_music_state(state: String) -> void:
	if _current_music_state == state:
		return
	_current_music_state = state
	# TODO(M7): 根据 "explore" / "combat" / "night" 交叉淡入淡出音频流

func play_sfx(_sfx_name: String, _position: Vector3 = Vector3.ZERO) -> void:
	# TODO(M7): 从音效资源池播放脚步声、挥剑、命中、跳跃等音效
	pass
