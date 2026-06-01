extends Control

const GRID_SIZE = 6
const HAND_SIZE = 5
const TILE_SIZE = 1.0
const CELL_HEIGHT = 0.07
const CELL_TOP_HEIGHT = 0.07
const PIECE_MOCHI_RADIUS = 0.44
const PIECE_MOCHI_HEIGHT = 0.32
const PIECE_LABEL_SIZE = 192
const PIECE_LABEL_PIXEL = 0.0048
const MAX_WORD_LEN = 4
const FLIP_DURATION = 0.38
const PLACE_DURATION = 0.22

# コントラスト重視：明るい緑マス＋くっきり駒
const COLOR_CELL = Color(0.58, 0.78, 0.60)
const COLOR_CELL_ALT = Color(0.46, 0.66, 0.48)
const COLOR_CELL_SOCKET = Color(0.34, 0.48, 0.36)
const COLOR_CELL_HOVER = Color(0.72, 0.90, 0.74)
const COLOR_CELL_HINT = Color(1.0, 0.92, 0.35)
const COLOR_PLAYER1 = Color(0.20, 0.16, 0.28)
const COLOR_PLAYER2 = Color(1.0, 1.0, 0.98)
const COLOR_FRAME = Color(0.38, 0.24, 0.14)
const COLOR_BACKDROP = Color(0.30, 0.20, 0.12)

const CAMERA_POSITION = Vector3(0.0, 11.5, 3.2)
const CAMERA_LOOK_AT = Vector3(0.0, 0.0, 0.0)
const CAMERA_ORTHO_SIZE = 7.2
const VIEW_MARGIN = 16.0
const CENTER_PASSES = 12

const START_CELLS: Array[Vector2i] = [
	Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 2), Vector2i(3, 3),
]
const START_OWNERS: Array[int] = [1, 2, 2, 1]

enum GameMode { PVP, VS_CPU }
const CpuAiScript = preload("res://scripts/cpu_ai.gd")

var game_mode: GameMode = GameMode.PVP
var grid = []
var selected_char = ""
var hand_chars: Array[String] = []
var player_score = 0
var opponent_score = 0
var current_turn = 1
var move_count := 0
var game_over := false
var game_started := false
var is_animating := false
var last_move: Vector2i = Vector2i(-1, -1)
var _piece_font: Font
var _ui_font: Font
var _last_move_marker: MeshInstance3D
var _choice_buttons: Array[Button] = []
var _choice_style_normal: StyleBoxFlat
var _choice_style_hover: StyleBoxFlat
var _choice_style_selected: StyleBoxFlat
var _last_hover: Vector2i = Vector2i(-1, -1)
var _selected_hand_index := -1
var _consecutive_passes := 0

@onready var background: ColorRect = $Background
@onready var viewport_container: SubViewportContainer = $BoardFrame/GameViewportContainer
@onready var game_viewport: SubViewport = $BoardFrame/GameViewportContainer/SubViewport
@onready var board_pivot: Node3D = $BoardFrame/GameViewportContainer/SubViewport/GameWorld/BoardPivot
@onready var camera: Camera3D = $BoardFrame/GameViewportContainer/SubViewport/GameWorld/BoardPivot/Camera3D
@onready var board_root: Node3D = $BoardFrame/GameViewportContainer/SubViewport/GameWorld/BoardPivot/BoardRoot
@onready var game_audio: Node = $GameAudio
@onready var choice1: Button = $RightPanel/Choice1
@onready var choice2: Button = $RightPanel/Choice2
@onready var choice3: Button = $RightPanel/Choice3
@onready var choice4: Button = $RightPanel/Choice4
@onready var choice5: Button = $RightPanel/Choice5
@onready var status_label: Label = $LeftPanel/StatusLabel
@onready var turn_black: Panel = $LeftPanel/TurnBlack
@onready var turn_white: Panel = $LeftPanel/TurnWhite
@onready var score_black_bar: ProgressBar = $LeftPanel/TurnBlack/ScoreBlackBar
@onready var score_white_bar: ProgressBar = $LeftPanel/TurnWhite/ScoreWhiteBar
@onready var score_black_num: Label = $LeftPanel/TurnBlack/ScoreNum
@onready var score_white_num: Label = $LeftPanel/TurnWhite/ScoreNum
@onready var move_label: Label = $LeftPanel/MoveLabel
@onready var word_flash: Label = $LeftPanel/WordFlash
@onready var start_panel: Panel = $UI/StartPanel
@onready var start_button: Button = $UI/StartPanel/StartButton
@onready var pvp_button: Button = $UI/StartPanel/PvpButton
@onready var cpu_button: Button = $UI/StartPanel/CpuButton
@onready var settings_open_button: Button = $UI/StartPanel/SettingsButton
@onready var pass_button: Button = $RightPanel/PassButton
@onready var dict_open_button: Button = $LeftPanel/DictButton
@onready var settings_hud_button: Button = $LeftPanel/SettingsHudButton
@onready var dict_panel: Panel = $UI/DictPanel
@onready var dict_count_label: Label = $UI/DictPanel/DictCountLabel
@onready var dict_text: Label = $UI/DictPanel/DictScroll/DictText
@onready var dict_close_button: Button = $UI/DictPanel/DictCloseButton
@onready var settings_panel: Panel = $UI/SettingsPanel
@onready var sfx_slider: HSlider = $UI/SettingsPanel/SfxSlider
@onready var bgm_slider: HSlider = $UI/SettingsPanel/BgmSlider
@onready var settings_close_button: Button = $UI/SettingsPanel/SettingsCloseButton
@onready var help_open_button: Button = $LeftPanel/HelpButton
@onready var help_panel: Panel = $UI/HelpPanel
@onready var help_close_button: Button = $UI/HelpPanel/CloseButton
@onready var game_over_panel: Panel = $UI/GameOverPanel
@onready var result_label: Label = $UI/GameOverPanel/ResultLabel
@onready var result_detail_label: Label = $UI/GameOverPanel/ResultDetailLabel
@onready var restart_button: Button = $UI/GameOverPanel/RestartButton


func _ready() -> void:
	randomize()
	_piece_font = _load_game_font(true)
	_ui_font = _load_game_font(false)
	_choice_buttons = [choice1, choice2, choice3, choice4, choice5]
	_build_scene_decor()
	_build_board_tiles()

	for i in range(HAND_SIZE):
		_choice_buttons[i].pressed.connect(_on_choice_pressed.bind(i))
	start_button.pressed.connect(_on_start_pressed)
	pvp_button.pressed.connect(_on_pvp_pressed)
	cpu_button.pressed.connect(_on_cpu_pressed)
	settings_open_button.pressed.connect(_open_settings)
	settings_hud_button.pressed.connect(_open_settings)
	settings_close_button.pressed.connect(_close_settings)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	bgm_slider.value_changed.connect(_on_bgm_volume_changed)
	pass_button.pressed.connect(_on_pass_pressed)
	dict_open_button.pressed.connect(_open_dict)
	dict_close_button.pressed.connect(_close_dict)
	restart_button.pressed.connect(_on_restart_pressed)
	help_open_button.pressed.connect(_open_help)
	help_close_button.pressed.connect(_close_help)
	viewport_container.gui_input.connect(_on_viewport_gui_input)

	word_flash.modulate.a = 0.0
	start_panel.visible = true
	_style_hud()
	_setup_audio_sliders()
	WordDictionary.reload_from_disk()
	_set_hand_enabled(false)
	_show_title_state()

	game_viewport.size_changed.connect(_configure_camera)
	get_viewport().size_changed.connect(_configure_camera)
	await get_tree().process_frame
	await get_tree().process_frame
	_configure_camera()


func _on_start_pressed() -> void:
	_begin_match(GameMode.PVP)


func _on_pvp_pressed() -> void:
	game_audio.play(&"ui")
	start_panel.visible = false
	_begin_match(GameMode.PVP)


func _on_cpu_pressed() -> void:
	game_audio.play(&"ui")
	start_panel.visible = false
	_begin_match(GameMode.VS_CPU)


func _begin_match(mode: GameMode) -> void:
	game_mode = mode
	game_started = true
	game_over = false
	start_panel.visible = false
	help_panel.visible = false
	dict_panel.visible = false
	settings_panel.visible = false
	game_over_panel.visible = false
	current_turn = 1
	move_count = 0
	_consecutive_passes = 0
	last_move = Vector2i(-1, -1)
	selected_char = ""
	_selected_hand_index = -1
	_clear_board()
	_initialize_board()
	_deal_hand()
	_update_choices()
	_set_hand_enabled(true)
	_refresh_hud()
	_update_valid_hints()
	_update_last_move_marker()
	_configure_camera()
	if game_mode == GameMode.VS_CPU and current_turn == 2:
		call_deferred("_maybe_cpu_turn")


func _setup_audio_sliders() -> void:
	sfx_slider.value = game_audio.sfx_volume * 100.0
	bgm_slider.value = game_audio.bgm_volume * 100.0


func _on_sfx_volume_changed(value: float) -> void:
	game_audio.set_sfx_volume(value / 100.0)


func _on_bgm_volume_changed(value: float) -> void:
	game_audio.set_bgm_volume(value / 100.0)


func _open_settings() -> void:
	game_audio.play(&"ui")
	settings_panel.visible = true


func _close_settings() -> void:
	game_audio.play(&"ui")
	settings_panel.visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if dict_panel.visible:
			_close_dict()
		elif settings_panel.visible:
			_close_settings()
		elif help_panel.visible:
			_close_help()
		elif game_started and not game_over and not start_panel.visible:
			_open_help()


func _open_dict() -> void:
	game_audio.play(&"ui")
	var words := WordDictionary.all_words()
	var c2 := WordDictionary.count_by_length(2)
	var c3 := WordDictionary.count_by_length(3)
	var c4 := WordDictionary.count_by_length(4)
	dict_count_label.text = "登録語数: %d（2:%d / 3:%d / 4:%d）" % [WordDictionary.word_count(), c2, c3, c4]
	var lines: PackedStringArray = []
	var last_len := 0
	for word: String in words:
		if word.length() != last_len and last_len > 0:
			lines.append("")
		last_len = word.length()
		lines.append(word)
	dict_text.text = " ".join(lines)
	dict_panel.visible = true


func _close_dict() -> void:
	game_audio.play(&"ui")
	dict_panel.visible = false


func _is_cpu_turn() -> bool:
	return game_mode == GameMode.VS_CPU and current_turn == 2


func _is_human_turn() -> bool:
	return not _is_cpu_turn()


func _show_title_state() -> void:
	var n := WordDictionary.word_count()
	status_label.text = "モードを えらんで\n対局スタート!（辞書 %d語）" % n


func _style_hud() -> void:
	background.color = Color(0.06, 0.08, 0.12)

	var black_fill := StyleBoxFlat.new()
	black_fill.bg_color = COLOR_PLAYER1
	black_fill.corner_radius_top_left = 4
	black_fill.corner_radius_top_right = 4
	black_fill.corner_radius_bottom_right = 4
	black_fill.corner_radius_bottom_left = 4
	score_black_bar.add_theme_stylebox_override(&"fill", black_fill)
	var white_fill := StyleBoxFlat.new()
	white_fill.bg_color = COLOR_PLAYER2
	white_fill.corner_radius_top_left = 4
	white_fill.corner_radius_top_right = 4
	white_fill.corner_radius_bottom_right = 4
	white_fill.corner_radius_bottom_left = 4
	score_white_bar.add_theme_stylebox_override(&"fill", white_fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.14, 0.18, 0.95)
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_right = 4
	bg.corner_radius_bottom_left = 4
	score_black_bar.add_theme_stylebox_override(&"background", bg)
	score_white_bar.add_theme_stylebox_override(&"background", bg.duplicate())

	var turn_on := StyleBoxFlat.new()
	turn_on.bg_color = Color(0.18, 0.22, 0.28, 0.95)
	turn_on.border_width_left = 2
	turn_on.border_width_top = 2
	turn_on.border_width_right = 2
	turn_on.border_width_bottom = 2
	turn_on.border_color = Color(0.95, 0.82, 0.35, 1)
	turn_on.corner_radius_top_left = 10
	turn_on.corner_radius_top_right = 10
	turn_on.corner_radius_bottom_right = 10
	turn_on.corner_radius_bottom_left = 10
	var turn_off := StyleBoxFlat.new()
	turn_off.bg_color = Color(0.1, 0.12, 0.16, 0.75)
	turn_off.corner_radius_top_left = 10
	turn_off.corner_radius_top_right = 10
	turn_off.corner_radius_bottom_right = 10
	turn_off.corner_radius_bottom_left = 10
	turn_black.add_theme_stylebox_override(&"panel", turn_off.duplicate())
	turn_white.add_theme_stylebox_override(&"panel", turn_off.duplicate())
	turn_black.set_meta(&"style_on", turn_on)
	turn_black.set_meta(&"style_off", turn_off.duplicate())
	turn_white.set_meta(&"style_on", turn_on.duplicate())
	turn_white.set_meta(&"style_off", turn_off.duplicate())

	var choice_normal := StyleBoxFlat.new()
	choice_normal.bg_color = Color(0.96, 0.91, 0.82)
	choice_normal.border_width_left = 2
	choice_normal.border_width_top = 2
	choice_normal.border_width_right = 2
	choice_normal.border_width_bottom = 2
	choice_normal.border_color = Color(0.72, 0.58, 0.38, 0.95)
	choice_normal.corner_radius_top_left = 20
	choice_normal.corner_radius_top_right = 20
	choice_normal.corner_radius_bottom_right = 20
	choice_normal.corner_radius_bottom_left = 20
	choice_normal.shadow_color = Color(0, 0, 0, 0.2)
	choice_normal.shadow_size = 4
	choice_normal.shadow_offset = Vector2(0, 2)
	var choice_hover := choice_normal.duplicate()
	choice_hover.bg_color = Color(1.0, 0.96, 0.88)
	choice_hover.border_color = Color(0.92, 0.72, 0.38, 1.0)
	var choice_selected := choice_hover.duplicate()
	choice_selected.bg_color = Color(1.0, 0.94, 0.78)
	choice_selected.border_width_left = 3
	choice_selected.border_width_top = 3
	choice_selected.border_width_right = 3
	choice_selected.border_width_bottom = 3
	choice_selected.border_color = Color(0.95, 0.72, 0.2, 1.0)
	_choice_style_normal = choice_normal
	_choice_style_hover = choice_hover
	_choice_style_selected = choice_selected
	const CHOICE_INK := Color(0.12, 0.1, 0.16)
	const CHOICE_INK_DIM := Color(0.38, 0.35, 0.42)
	for btn in _choice_buttons:
		btn.add_theme_font_override(&"font", _ui_font)
		btn.add_theme_font_size_override(&"font_size", 52)
		btn.add_theme_color_override(&"font_color", CHOICE_INK)
		btn.add_theme_color_override(&"font_hover_color", CHOICE_INK)
		btn.add_theme_color_override(&"font_pressed_color", CHOICE_INK)
		btn.add_theme_color_override(&"font_focus_color", CHOICE_INK)
		btn.add_theme_color_override(&"font_disabled_color", CHOICE_INK_DIM)
		btn.add_theme_stylebox_override(&"normal", choice_normal.duplicate())
		btn.add_theme_stylebox_override(&"hover", choice_hover.duplicate())
		btn.add_theme_stylebox_override(&"pressed", choice_hover.duplicate())
		btn.add_theme_stylebox_override(&"disabled", choice_normal.duplicate())
		btn.modulate = Color(1, 1, 1)
		btn.mouse_entered.connect(_on_choice_mouse_entered.bind(btn))
		btn.mouse_exited.connect(_on_choice_mouse_exited.bind(btn))

	_style_action_buttons()


func _style_action_button(btn: Button, font_size: int = 18) -> void:
	btn.add_theme_font_override(&"font", _ui_font)
	btn.add_theme_font_size_override(&"font_size", font_size)
	btn.add_theme_color_override(&"font_color", Color(0.92, 0.88, 0.82))
	btn.add_theme_color_override(&"font_hover_color", Color(1.0, 0.95, 0.88))
	btn.add_theme_color_override(&"font_pressed_color", Color(1.0, 0.92, 0.75))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.18, 0.24, 0.95)
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(0.55, 0.62, 0.72, 0.85)
	normal.corner_radius_top_left = 10
	normal.corner_radius_top_right = 10
	normal.corner_radius_bottom_right = 10
	normal.corner_radius_bottom_left = 10
	var hover := normal.duplicate()
	hover.bg_color = Color(0.20, 0.26, 0.34, 0.98)
	hover.border_color = Color(0.95, 0.82, 0.35, 1.0)
	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", hover)
	btn.add_theme_stylebox_override(&"pressed", hover.duplicate())
	btn.add_theme_stylebox_override(&"disabled", normal.duplicate())


func _style_action_buttons() -> void:
	for btn in [help_open_button, dict_open_button, settings_hud_button, pass_button]:
		_style_action_button(btn)
	_style_action_button(restart_button, 22)
	_style_action_button(pvp_button, 24)
	_style_action_button(cpu_button, 24)
	_style_action_button(settings_open_button, 20)
	for btn in [help_close_button, dict_close_button, settings_close_button]:
		_style_action_button(btn, 20)

	for node in [
		$LeftPanel/TitleLabel, $LeftPanel/SubtitleLabel, $LeftPanel/TurnSection,
		status_label, move_label, word_flash, help_open_button,
		$RightPanel/HandLabel, $RightPanel/HandHint,
		$UI/StartPanel/Title, $UI/StartPanel/Subtitle, start_button,
		$UI/HelpPanel/HelpText, help_close_button,
		result_label, result_detail_label, restart_button,
		$LeftPanel/TurnBlack/Label, $LeftPanel/TurnWhite/Label,
		score_black_num, score_white_num,
	]:
		if node is Label:
			node.add_theme_font_override(&"font", _ui_font)
		elif node is Button:
			node.add_theme_font_override(&"font", _ui_font)


func _load_game_font(bold: bool) -> Font:
	var file_name := "ZenMaruGothic-Bold.ttf" if bold else "ZenMaruGothic-Medium.ttf"
	var path := "res://fonts/" + file_name
	if ResourceLoader.exists(path):
		return load(path)
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray([
		"M PLUS Rounded 1c", "HGP丸ゴシックM", "UD デジタル 教科書体 N", "Yu Gothic UI", "Meiryo",
	])
	return sys


func _make_mochi_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.58
	mat.metallic = 0.04
	mat.rim_enabled = true
	mat.rim = 0.35
	mat.rim_tint = 0.45
	mat.emission_enabled = true
	mat.emission = color.lightened(0.2) * 0.06
	return mat


func _make_wood_material(color: Color, roughness: float = 0.72) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = 0.02
	return mat


func _make_felt_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.98
	mat.metallic = 0.0
	return mat


func _deal_hand() -> void:
	hand_chars = _pick_unique_chars(HAND_SIZE)
	_update_choices()


func _draw_one_char() -> String:
	var pool: Array[String] = []
	for ch in WordDictionary.CHAR_POOL:
		if not hand_chars.has(ch):
			pool.append(ch)
	if pool.is_empty():
		pool = WordDictionary.CHAR_POOL.duplicate()
	return pool[randi() % pool.size()]


func _consume_hand_char(hand_index: int) -> void:
	if hand_index < 0 or hand_index >= HAND_SIZE:
		return
	hand_chars[hand_index] = _draw_one_char()
	_update_choices()


func _on_pass_pressed() -> void:
	if not game_started or game_over or is_animating or not _is_human_turn():
		return
	if selected_char != "":
		status_label.text = "もじを おくか\nパスを やめてね"
		return
	if _empty_cell_count() == 0:
		status_label.text = "空マスが ないよ"
		return
	_do_pass(current_turn)


func _do_pass(turn: int) -> void:
	if is_animating:
		return
	is_animating = true
	game_audio.play(&"pass")
	_consecutive_passes += 1
	move_count += 1
	selected_char = ""
	_clear_choice_highlight()
	var side := "くろ" if turn == 1 else "しろ"
	status_label.text = side + "が パス..."
	await get_tree().create_timer(0.35).timeout
	if _consecutive_passes >= 2 or _empty_cell_count() == 0:
		is_animating = false
		_show_game_over()
		return
	_switch_turn()
	_refresh_hud()
	is_animating = false
	await _maybe_cpu_turn()


func _empty_cell_count() -> int:
	var n := 0
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			if grid[y][x].char == "":
				n += 1
	return n


func _maybe_cpu_turn() -> void:
	if game_over or not _is_cpu_turn() or is_animating:
		return
	_set_hand_enabled(false)
	await get_tree().create_timer(0.55).timeout
	await _cpu_take_turn()


func _cpu_take_turn() -> void:
	if game_over or not _is_cpu_turn():
		_set_hand_enabled(_is_human_turn())
		return
	is_animating = true
	var move: Dictionary = CpuAiScript.find_best_move(grid, GRID_SIZE, hand_chars, 2, MAX_WORD_LEN)
	is_animating = false
	if move.get("pass", false) or _empty_cell_count() == 0:
		await _do_pass(2)
		return
	await _execute_place(move.x, move.y, 2, move.char_index)


func _set_hand_enabled(enabled: bool) -> void:
	var allow := enabled and _is_human_turn() and not game_over
	for btn in _choice_buttons:
		btn.disabled = not allow
	pass_button.disabled = not allow


func _open_help() -> void:
	game_audio.play(&"ui")
	help_panel.visible = true


func _close_help() -> void:
	game_audio.play(&"ui")
	help_panel.visible = false


func _build_scene_decor() -> void:
	var backdrop := MeshInstance3D.new()
	backdrop.name = "Backdrop"
	var plane := PlaneMesh.new()
	plane.size = Vector2(14.0, 14.0)
	backdrop.mesh = plane
	backdrop.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	backdrop.position = Vector3(0.0, -0.10, 0.0)
	backdrop.material_override = _make_felt_material(COLOR_BACKDROP)
	board_root.add_child(backdrop)
	board_root.move_child(backdrop, 0)

	var frame_thickness := 0.22
	var frame_height := 0.14
	var span := GRID_SIZE * TILE_SIZE + 0.38
	_add_frame_bar(Vector3(0.0, 0.0, -span * 0.5), Vector3(span + frame_thickness, frame_height, frame_thickness), true)
	_add_frame_bar(Vector3(0.0, 0.0, span * 0.5), Vector3(span + frame_thickness, frame_height, frame_thickness), true)
	_add_frame_bar(Vector3(-span * 0.5, 0.0, 0.0), Vector3(frame_thickness, frame_height, span), false)
	_add_frame_bar(Vector3(span * 0.5, 0.0, 0.0), Vector3(frame_thickness, frame_height, span), false)

	_last_move_marker = MeshInstance3D.new()
	_last_move_marker.name = "LastMoveMarker"
	var marker_mesh := CylinderMesh.new()
	marker_mesh.top_radius = TILE_SIZE * 0.46
	marker_mesh.bottom_radius = TILE_SIZE * 0.46
	marker_mesh.height = 0.025
	marker_mesh.radial_segments = 24
	_last_move_marker.mesh = marker_mesh
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(1.0, 0.85, 0.2, 0.9)
	marker_mat.emission_enabled = true
	marker_mat.emission = Color(1.0, 0.75, 0.15)
	marker_mat.emission_energy_multiplier = 1.4
	marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_last_move_marker.material_override = marker_mat
	_last_move_marker.visible = false
	board_root.add_child(_last_move_marker)


func _add_frame_bar(pos: Vector3, size: Vector3, _horizontal: bool) -> void:
	var bar := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	bar.mesh = box
	bar.position = pos + Vector3(0.0, -0.01, 0.0)
	bar.material_override = _make_wood_material(COLOR_FRAME, 0.68)
	board_root.add_child(bar)


func _configure_camera() -> void:
	if camera == null or game_viewport == null or board_pivot == null:
		return
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	board_pivot.position = Vector3.ZERO
	camera.position = CAMERA_POSITION
	camera.look_at(board_root.global_position + CAMERA_LOOK_AT, Vector3.UP)
	var corners := _board_corner_points()
	camera.size = _fit_camera_size(corners)
	for _pass in range(CENTER_PASSES):
		_center_board_in_view(corners)


func _board_corner_points() -> Array[Vector3]:
	var half := (GRID_SIZE - 1) * TILE_SIZE * 0.5
	var top_y := PIECE_MOCHI_HEIGHT + 0.14
	return [
		Vector3(-half, 0.0, -half), Vector3(half, 0.0, -half),
		Vector3(-half, 0.0, half), Vector3(half, 0.0, half),
		Vector3(-half, top_y, half), Vector3(half, top_y, -half),
	]


func _project_board_bounds(corners: Array[Vector3]) -> Dictionary:
	var min_pos := Vector2(INF, INF)
	var max_pos := Vector2(-INF, -INF)
	for corner in corners:
		var screen_pos := _world_to_screen(board_root.to_global(corner))
		min_pos.x = min(min_pos.x, screen_pos.x)
		min_pos.y = min(min_pos.y, screen_pos.y)
		max_pos.x = max(max_pos.x, screen_pos.x)
		max_pos.y = max(max_pos.y, screen_pos.y)
	return {"min_pos": min_pos, "max_pos": max_pos}


func _center_board_in_view(_corners: Array[Vector3]) -> void:
	var board_center_world := board_root.global_position
	var screen_pos := camera.unproject_position(board_center_world)
	var viewport_center := Vector2(game_viewport.size) * 0.5
	var delta := viewport_center - screen_pos
	if delta.length() < 0.5:
		return
	var units_per_pixel := camera.size / maxf(float(game_viewport.size.y), 1.0)
	var right := camera.global_transform.basis.x
	var up := camera.global_transform.basis.y
	board_pivot.position += right * delta.x * units_per_pixel
	board_pivot.position -= up * delta.y * units_per_pixel


func _world_to_screen(world_pos: Vector3) -> Vector2:
	return camera.unproject_position(world_pos)


func _fit_camera_size(corners: Array[Vector3]) -> float:
	var vp_size := game_viewport.size
	if vp_size.x <= 0 or vp_size.y <= 0:
		return CAMERA_ORTHO_SIZE
	var camera_size := CAMERA_ORTHO_SIZE
	for _attempt in range(24):
		camera.size = camera_size
		var bounds := _project_board_bounds(corners)
		if bounds.max_pos.x - bounds.min_pos.x <= float(vp_size.x) - VIEW_MARGIN * 2.0 \
				and bounds.max_pos.y - bounds.min_pos.y <= float(vp_size.y) - VIEW_MARGIN * 2.0:
			return camera_size
		camera_size += 0.08
	return camera_size


func _make_piece_font() -> Font:
	return _load_game_font(true)


func _grid_origin() -> Vector3:
	var half := (GRID_SIZE - 1) * 0.5
	return Vector3(-half * TILE_SIZE, 0.0, -half * TILE_SIZE)


func _cell_position(x: int, y: int) -> Vector3:
	return _grid_origin() + Vector3(x * TILE_SIZE, CELL_HEIGHT * 0.5, y * TILE_SIZE)


func _piece_height() -> float:
	return PIECE_MOCHI_HEIGHT + 0.12


func _build_board_tiles() -> void:
	for y in range(GRID_SIZE):
		grid.append([])
		for x in range(GRID_SIZE):
			var tile := _create_tile_node(x, y)
			var piece_data := _create_piece_root()
			tile.add_child(piece_data.root)
			board_root.add_child(tile)
			grid[y].append({
				"area": tile,
				"cell_socket": tile.get_node("CellSocket"),
				"cell_mesh": tile.get_node("CellMesh"),
				"hint_mesh": tile.get_node("HintMesh"),
				"piece": piece_data.root,
				"char_label": piece_data.char,
				"base_mesh": piece_data.base,
				"shadow_mesh": piece_data.shadow,
				"char": "",
				"owner": 0,
			})
			_update_tile_visual(x, y)


func _create_tile_node(x: int, y: int) -> Area3D:
	var area := Area3D.new()
	area.name = "Tile_%d_%d" % [x, y]
	area.position = _cell_position(x, y)
	area.input_ray_pickable = true
	area.monitorable = false
	area.mouse_entered.connect(_on_tile_hover.bind(x, y, true))
	area.mouse_exited.connect(_on_tile_hover.bind(x, y, false))

	var cell_socket := MeshInstance3D.new()
	cell_socket.name = "CellSocket"
	var socket_box := BoxMesh.new()
	socket_box.size = Vector3(TILE_SIZE * 0.99, CELL_HEIGHT * 0.55, TILE_SIZE * 0.99)
	cell_socket.mesh = socket_box
	cell_socket.position = Vector3(0.0, -CELL_TOP_HEIGHT * 0.18, 0.0)
	var socket_mat := _make_wood_material(COLOR_CELL_SOCKET, 0.88)
	cell_socket.material_override = socket_mat
	area.add_child(cell_socket)

	var cell_mesh := MeshInstance3D.new()
	cell_mesh.name = "CellMesh"
	var cell_box := BoxMesh.new()
	cell_box.size = Vector3(TILE_SIZE * 0.94, CELL_TOP_HEIGHT, TILE_SIZE * 0.94)
	cell_mesh.mesh = cell_box
	cell_mesh.position = Vector3(0.0, CELL_TOP_HEIGHT * 0.42, 0.0)
	var cell_material := _make_wood_material(
		COLOR_CELL if (x + y) % 2 == 0 else COLOR_CELL_ALT, 0.78
	)
	cell_material.emission_enabled = true
	cell_material.emission = (COLOR_CELL if (x + y) % 2 == 0 else COLOR_CELL_ALT).lightened(0.15) * 0.08
	cell_mesh.material_override = cell_material
	area.add_child(cell_mesh)

	var hint_mesh := MeshInstance3D.new()
	hint_mesh.name = "HintMesh"
	var hint_cyl := CylinderMesh.new()
	hint_cyl.top_radius = TILE_SIZE * 0.38
	hint_cyl.bottom_radius = TILE_SIZE * 0.38
	hint_cyl.height = 0.018
	hint_cyl.radial_segments = 32
	hint_mesh.mesh = hint_cyl
	hint_mesh.position = Vector3(0.0, CELL_TOP_HEIGHT * 0.72, 0.0)
	var hint_mat := StandardMaterial3D.new()
	hint_mat.albedo_color = Color(1.0, 0.95, 0.45, 0.72)
	hint_mat.emission_enabled = true
	hint_mat.emission = Color(1.0, 0.88, 0.30)
	hint_mat.emission_energy_multiplier = 1.6
	hint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hint_mesh.material_override = hint_mat
	hint_mesh.visible = false
	area.add_child(hint_mesh)

	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = TILE_SIZE * 0.44
	shape.height = maxf(CELL_HEIGHT, _piece_height())
	collision.shape = shape
	collision.position = Vector3(0.0, _piece_height() * 0.5, 0.0)
	area.add_child(collision)
	return area


func _create_piece_root() -> Dictionary:
	var root := Node3D.new()
	root.name = "Piece"

	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow"
	var shadow_cyl := CylinderMesh.new()
	shadow_cyl.top_radius = PIECE_MOCHI_RADIUS * 0.88
	shadow_cyl.bottom_radius = PIECE_MOCHI_RADIUS * 0.88
	shadow_cyl.height = 0.008
	shadow_cyl.radial_segments = 32
	shadow.mesh = shadow_cyl
	shadow.position.y = CELL_TOP_HEIGHT * 0.52
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_color = Color(0.02, 0.02, 0.04, 0.45)
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.roughness = 1.0
	shadow.material_override = shadow_mat
	root.add_child(shadow)

	var base := MeshInstance3D.new()
	base.name = "Base"
	var mochi := SphereMesh.new()
	mochi.radius = PIECE_MOCHI_RADIUS
	mochi.height = PIECE_MOCHI_HEIGHT
	mochi.radial_segments = 36
	mochi.rings = 20
	base.mesh = mochi
	base.position.y = PIECE_MOCHI_HEIGHT * 0.52
	base.material_override = _make_mochi_material(COLOR_PLAYER2)
	root.add_child(base)

	var cap := MeshInstance3D.new()
	cap.name = "Cap"
	var shine := SphereMesh.new()
	shine.radius = 0.11
	shine.height = 0.07
	shine.radial_segments = 16
	shine.rings = 10
	cap.mesh = shine
	cap.position = Vector3(-0.11, PIECE_MOCHI_HEIGHT * 0.72, 0.09)
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.38)
	cap_mat.roughness = 0.15
	cap_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cap.material_override = cap_mat
	root.add_child(cap)

	var char_label := Label3D.new()
	char_label.name = "Char"
	char_label.font = _piece_font
	char_label.font_size = PIECE_LABEL_SIZE
	char_label.pixel_size = PIECE_LABEL_PIXEL
	char_label.text = "あ"
	char_label.outline_size = 28
	char_label.outline_modulate = Color(0.08, 0.06, 0.12, 1.0)
	char_label.modulate = Color(1.0, 1.0, 1.0)
	char_label.position = Vector3(0.0, PIECE_MOCHI_HEIGHT * 0.64, 0.0)
	char_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	char_label.no_depth_test = true
	char_label.render_priority = 12
	root.add_child(char_label)

	root.visible = false
	return {"root": root, "char": char_label, "base": base, "cap": cap, "shadow": shadow}


func _pick_unique_chars(count: int, from_pool: Array[String] = WordDictionary.CHAR_POOL) -> Array[String]:
	var pool: Array[String] = []
	for ch in from_pool:
		pool.append(ch)
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


func _initialize_board() -> void:
	var chars := _pick_unique_chars(4, WordDictionary.START_CHAR_POOL)
	for i in range(4):
		var pos := START_CELLS[i]
		_place_tile(pos.x, pos.y, chars[i], START_OWNERS[i])


func _place_tile(x: int, y: int, character: String, tile_owner: int) -> void:
	var tile = grid[y][x]
	tile.char = character
	tile.owner = tile_owner
	tile.char_label.text = character
	_update_tile_visual(x, y)


func _label_ink(owner_id: int) -> Dictionary:
	if owner_id == 1:
		return {
			"modulate": Color(1.0, 0.98, 0.96),
			"outline": Color(0.12, 0.08, 0.18, 1.0),
			"outline_size": 30,
		}
	return {
		"modulate": Color(0.10, 0.08, 0.16),
		"outline": Color(1.0, 0.98, 0.94, 0.95),
		"outline_size": 26,
	}


func _owner_color(owner_id: int) -> Color:
	match owner_id:
		1: return COLOR_PLAYER1
		2: return COLOR_PLAYER2
		_: return COLOR_CELL


func _apply_piece_color(tile: Dictionary, owner_id: int) -> void:
	var base_color := _owner_color(owner_id)
	var ink := _label_ink(owner_id)

	var base_mat: StandardMaterial3D = tile.base_mesh.material_override
	base_mat.albedo_color = base_color
	base_mat.emission_enabled = true
	base_mat.emission = base_color.lightened(0.18) * 0.12
	base_mat.rim_enabled = true
	base_mat.rim = 0.32 if owner_id == 2 else 0.22
	base_mat.rim_tint = 0.5

	var label: Label3D = tile.char_label
	label.modulate = ink.modulate
	label.outline_modulate = ink.outline
	label.outline_size = ink.outline_size


func _update_tile_visual(x: int, y: int, hover: bool = false) -> void:
	var tile = grid[y][x]
	var has_piece: bool = tile.char != ""
	tile.piece.visible = has_piece
	tile.hint_mesh.visible = false
	if has_piece:
		tile.shadow_mesh.visible = true
	else:
		tile.shadow_mesh.visible = false

	var base := COLOR_CELL if (x + y) % 2 == 0 else COLOR_CELL_ALT
	var cell_material: StandardMaterial3D = tile.cell_mesh.material_override
	if hover and not has_piece and game_started and not game_over:
		cell_material.albedo_color = COLOR_CELL_HOVER
	else:
		cell_material.albedo_color = base

	if not has_piece:
		return
	_apply_piece_color(tile, tile.owner)


func _update_valid_hints() -> void:
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			grid[y][x].hint_mesh.visible = false


func _update_last_move_marker() -> void:
	if last_move.x < 0:
		_last_move_marker.visible = false
		return
	_last_move_marker.visible = true
	_last_move_marker.position = _cell_position(last_move.x, last_move.y) + Vector3(0.0, -0.02, 0.0)


func _on_tile_hover(x: int, y: int, entered: bool) -> void:
	if not game_started or game_over or is_animating or not _is_human_turn() or grid[y][x].char != "":
		return
	_update_tile_visual(x, y, entered)
	var show_ring := entered and selected_char != ""
	grid[y][x].hint_mesh.visible = show_ring


func _update_choices() -> void:
	for i in range(HAND_SIZE):
		_choice_buttons[i].text = hand_chars[i]


func _on_choice_pressed(index: int) -> void:
	if not game_started or game_over or is_animating or not _is_human_turn():
		return
	game_audio.play(&"ui")
	selected_char = hand_chars[index]
	_selected_hand_index = index
	_update_hand_selection_visual()
	_update_valid_hints()
	_refresh_all_cell_visuals()
	_refresh_hud()


func _on_choice_mouse_entered(btn: Button) -> void:
	btn.modulate = Color(1, 1, 1)


func _on_choice_mouse_exited(btn: Button) -> void:
	btn.modulate = Color(1, 1, 1)


func _update_hand_selection_visual() -> void:
	for i in range(HAND_SIZE):
		var btn := _choice_buttons[i]
		btn.modulate = Color(1, 1, 1)
		if i == _selected_hand_index:
			btn.add_theme_stylebox_override(&"normal", _choice_style_selected.duplicate())
		else:
			btn.add_theme_stylebox_override(&"normal", _choice_style_normal.duplicate())


func _refresh_all_cell_visuals() -> void:
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			_update_tile_visual(x, y, false)


func _on_viewport_gui_input(event: InputEvent) -> void:
	if not game_started or game_over or is_animating or not _is_human_turn():
		return
	var local_mouse := viewport_container.get_local_mouse_position()
	if event is InputEventMouseButton \
			and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		var cell := _pick_cell_from_container_mouse(local_mouse)
		if cell.x >= 0:
			viewport_container.accept_event()
			_on_tile_pressed(cell.x, cell.y)
	elif event is InputEventMouseMotion:
		var cell := _pick_cell_from_container_mouse(local_mouse)
		if cell != _last_hover:
			if _last_hover.x >= 0:
				_on_tile_hover(_last_hover.x, _last_hover.y, false)
				grid[_last_hover.y][_last_hover.x].hint_mesh.visible = false
			_last_hover = cell
			if cell.x >= 0:
				_on_tile_hover(cell.x, cell.y, true)


func _container_mouse_to_viewport(mouse: Vector2) -> Vector2:
	var container_size := viewport_container.size
	var vp_size := Vector2(game_viewport.size)
	return Vector2(
		mouse.x / maxf(container_size.x, 1.0) * vp_size.x,
		mouse.y / maxf(container_size.y, 1.0) * vp_size.y
	)


func _pick_cell_from_container_mouse(mouse: Vector2) -> Vector2i:
	if not viewport_container.get_rect().has_point(mouse):
		return Vector2i(-1, -1)
	var sv_mouse := _container_mouse_to_viewport(mouse)
	var hit: Variant = _screen_to_board_plane(sv_mouse)
	if hit == null:
		return Vector2i(-1, -1)
	return _world_local_to_grid(board_root.to_local(hit as Vector3))


func _screen_to_board_plane(sv_mouse: Vector2) -> Variant:
	var from := camera.project_ray_origin(sv_mouse)
	var dir := camera.project_ray_normal(sv_mouse)
	var plane_point := board_root.global_position + Vector3(0.0, CELL_HEIGHT * 0.5, 0.0)
	var denom := dir.dot(Vector3.UP)
	if absf(denom) < 0.0001:
		return null
	var t := (plane_point - from).dot(Vector3.UP) / denom
	if t < 0.0:
		return null
	return from + dir * t


func _world_local_to_grid(local: Vector3) -> Vector2i:
	var origin := _grid_origin()
	var gx := int(round((local.x - origin.x) / TILE_SIZE))
	var gy := int(round((local.z - origin.z) / TILE_SIZE))
	if gx < 0 or gx >= GRID_SIZE or gy < 0 or gy >= GRID_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(gx, gy)


func _on_tile_pressed(x: int, y: int) -> void:
	if not game_started or game_over or is_animating or not _is_human_turn():
		return
	if selected_char == "" or _selected_hand_index < 0:
		status_label.text = "右の手札から\nもじを えらんでね!"
		return
	if grid[y][x].char != "":
		status_label.text = "そのマスは\nうまってるよ"
		return
	await _execute_place(x, y, current_turn, _selected_hand_index)


func _execute_place(x: int, y: int, turn: int, hand_index: int) -> void:
	if grid[y][x].char != "" or is_animating:
		return
	is_animating = true
	var char_to_place := hand_chars[hand_index]
	_place_tile(x, y, char_to_place, turn)
	last_move = Vector2i(x, y)
	move_count += 1
	_consecutive_passes = 0
	selected_char = ""
	_consume_hand_char(hand_index)
	_clear_choice_highlight()
	_update_valid_hints()
	game_audio.play(&"place")
	await _animate_place(x, y)
	_update_last_move_marker()

	var word_result := _check_words_at(x, y, turn)
	if not word_result.words.is_empty():
		await game_audio.play_word()
		_flash_words(word_result.words)
		_pulse_word_cells(word_result.flips)
	await _animate_flips(word_result.flips, turn)
	_show_word_result(word_result.words, turn)

	_count_score()
	_refresh_hud()
	if _is_board_full():
		_show_game_over()
		return

	_switch_turn()
	_set_hand_enabled(_is_human_turn())
	is_animating = false
	await _maybe_cpu_turn()


func _animate_place(x: int, y: int) -> void:
	var piece: Node3D = grid[y][x].piece
	piece.scale = Vector3(0.15, 0.15, 0.15)
	var tween := create_tween()
	tween.tween_property(piece, "scale", Vector3.ONE, PLACE_DURATION).set_trans(Tween.TRANS_BACK)
	await tween.finished


func _flash_words(words: Array[String]) -> void:
	var quoted: PackedStringArray = []
	for word in words:
		quoted.append("「" + word + "」")
	word_flash.text = "✦ " + " ".join(quoted) + " ✦"
	var tween := create_tween()
	tween.tween_property(word_flash, "modulate:a", 1.0, 0.15)
	tween.tween_interval(1.1)
	tween.tween_property(word_flash, "modulate:a", 0.0, 0.4)


func _pulse_word_cells(cells: Array[Vector2i]) -> void:
	for pos in cells:
		var tile = grid[pos.y][pos.x]
		var cell_mat: StandardMaterial3D = tile.cell_mesh.material_override
		var original := cell_mat.albedo_color
		var tween := create_tween()
		tween.tween_property(cell_mat, "albedo_color", Color(0.95, 0.88, 0.35), 0.18)
		tween.tween_property(cell_mat, "albedo_color", original, 0.35)


func _show_word_result(words: Array[String], turn: int) -> void:
	var side := "くろ" if turn == 1 else "しろ"
	if words.is_empty():
		status_label.text = side + "のばん\nざんねん... ことばは できなかった"
		return
	var quoted: PackedStringArray = []
	for word in words:
		quoted.append("「" + word + "」")
	status_label.text = side + "が " + " ".join(quoted) + "\nで 相手を ひっくり返した!"


func _animate_flips(flip_cells: Array[Vector2i], turn: int) -> void:
	if flip_cells.is_empty():
		return

	var pending: Array[Dictionary] = []
	for pos in flip_cells:
		var tile = grid[pos.y][pos.x]
		if tile.char == "":
			continue
		var prev_owner: int = tile.owner
		tile.owner = turn
		if prev_owner != turn:
			pending.append({
				"x": pos.x, "y": pos.y,
				"from_owner": prev_owner,
				"base_mesh": tile.base_mesh,
				"char_label": tile.char_label,
			})

	if pending.is_empty():
		for pos in flip_cells:
			_update_tile_visual(pos.x, pos.y)
		return

	game_audio.play(&"flip")
	var tween := create_tween()
	tween.set_parallel(true)
	for item in pending:
		var piece: Node3D = grid[item.y][item.x].piece
		var base_mat: StandardMaterial3D = item.base_mesh.material_override
		var label: Label3D = item.char_label
		var from_base := _owner_color(item.from_owner)
		var to_base := _owner_color(turn)
		var from_ink: Dictionary = _label_ink(item.from_owner)
		var to_ink: Dictionary = _label_ink(turn)
		var base_y: float = piece.position.y
		tween.tween_method(_tween_piece_color.bind(base_mat, from_base, to_base), 0.0, 1.0, FLIP_DURATION)
		tween.tween_method(_tween_label_modulate.bind(label, from_ink.modulate, to_ink.modulate), 0.0, 1.0, FLIP_DURATION)
		tween.tween_property(piece, "position:y", base_y + 0.14, FLIP_DURATION * 0.35)
		tween.tween_property(piece, "position:y", base_y, FLIP_DURATION * 0.65).set_delay(FLIP_DURATION * 0.35)
	await tween.finished
	for pos in flip_cells:
		_update_tile_visual(pos.x, pos.y)


func _tween_label_modulate(label: Label3D, from_color: Color, to_color: Color, t: float) -> void:
	label.modulate = from_color.lerp(to_color, t)


func _tween_piece_color(mat: StandardMaterial3D, from_color: Color, to_color: Color, t: float) -> void:
	mat.albedo_color = from_color.lerp(to_color, t)


func _switch_turn() -> void:
	current_turn = 3 - current_turn
	_refresh_hud()


func _clear_choice_highlight() -> void:
	_selected_hand_index = -1
	for btn in _choice_buttons:
		btn.modulate = Color(1, 1, 1)
		btn.add_theme_stylebox_override(&"normal", _choice_style_normal.duplicate())


func _check_words_at(px: int, py: int, turn: int) -> Dictionary:
	var words: Array[String] = []
	var seen_words: Dictionary = {}
	var flip_cells: Dictionary = {}
	_scan_row_for_words(py, px, turn, words, seen_words, flip_cells)
	_scan_col_for_words(px, py, turn, words, seen_words, flip_cells)
	var flips: Array[Vector2i] = []
	for key in flip_cells:
		flips.append(flip_cells[key])
	return {"words": words, "flips": flips}


func _scan_row_for_words(y: int, must_x: int, turn: int, words: Array[String], seen_words: Dictionary, flip_cells: Dictionary) -> void:
	if grid[y][must_x].char == "":
		return
	var start := must_x
	while start > 0 and grid[y][start - 1].char != "":
		start -= 1
	var end := must_x
	while end + 1 < GRID_SIZE and grid[y][end + 1].char != "":
		end += 1
	for s in range(start, end + 1):
		var word := ""
		for e in range(s, mini(end, s + MAX_WORD_LEN - 1) + 1):
			word += grid[y][e].char
			if must_x < s or must_x > e:
				continue
			if WordDictionary.is_word(word) and not seen_words.has(word):
				seen_words[word] = true
				words.append(word)
				_queue_row_flip(y, s, e, flip_cells, turn)


func _scan_col_for_words(x: int, must_y: int, turn: int, words: Array[String], seen_words: Dictionary, flip_cells: Dictionary) -> void:
	if grid[must_y][x].char == "":
		return
	var start := must_y
	while start > 0 and grid[start - 1][x].char != "":
		start -= 1
	var end := must_y
	while end + 1 < GRID_SIZE and grid[end + 1][x].char != "":
		end += 1
	for s in range(start, end + 1):
		var word := ""
		for e in range(s, mini(end, s + MAX_WORD_LEN - 1) + 1):
			word += grid[e][x].char
			if must_y < s or must_y > e:
				continue
			if WordDictionary.is_word(word) and not seen_words.has(word):
				seen_words[word] = true
				words.append(word)
				_queue_col_flip(x, s, e, flip_cells, turn)


func _queue_row_flip(y: int, x1: int, x2: int, flip_cells: Dictionary, turn: int) -> void:
	for x in range(x1, x2 + 1):
		if grid[y][x].char != "" and grid[y][x].owner != turn:
			flip_cells["%d,%d" % [x, y]] = Vector2i(x, y)


func _queue_col_flip(x: int, y1: int, y2: int, flip_cells: Dictionary, turn: int) -> void:
	for y in range(y1, y2 + 1):
		if grid[y][x].char != "" and grid[y][x].owner != turn:
			flip_cells["%d,%d" % [x, y]] = Vector2i(x, y)


func _count_score() -> void:
	player_score = 0
	opponent_score = 0
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			match grid[y][x].owner:
				1: player_score += 1
				2: opponent_score += 1


func _refresh_hud() -> void:
	if game_over:
		return
	_count_score()
	var total := maxi(player_score + opponent_score, 1)
	score_black_bar.max_value = total
	score_white_bar.max_value = total
	score_black_bar.value = player_score
	score_white_bar.value = opponent_score
	score_black_num.text = str(player_score)
	score_white_num.text = str(opponent_score)
	move_label.text = "手数: %d" % move_count

	var turn_name := "くろ" if current_turn == 1 else "しろ"
	if game_mode == GameMode.VS_CPU and current_turn == 2:
		turn_name += " (CPU)"
	status_label.text = turn_name + " のばん"
	if selected_char != "":
		status_label.text += "\n「" + selected_char + "」を 置く"
	else:
		status_label.text += "\n右から もじを えらんで"

	turn_black.add_theme_stylebox_override(&"panel", turn_black.get_meta(&"style_on") if current_turn == 1 else turn_black.get_meta(&"style_off"))
	turn_white.add_theme_stylebox_override(&"panel", turn_white.get_meta(&"style_on") if current_turn == 2 else turn_white.get_meta(&"style_off"))


func _is_board_full() -> bool:
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			if grid[y][x].char == "":
				return false
	return true


func _show_game_over() -> void:
	game_over = true
	_set_hand_enabled(false)
	_count_score()
	if player_score > opponent_score:
		result_label.text = "くろ（あなた）の 勝ち!" if game_mode == GameMode.VS_CPU else "くろの 勝ち!"
		game_audio.play(&"win")
	elif opponent_score > player_score:
		result_label.text = "しろ（CPU）の 勝ち..." if game_mode == GameMode.VS_CPU else "しろの 勝ち!"
		game_audio.play(&"lose")
	else:
		result_label.text = "ひきわけ!"
		game_audio.play(&"win")
	result_detail_label.text = "くろ: %d  しろ: %d  |  %d手" % [player_score, opponent_score, move_count]
	status_label.text = "おつかれさま!\nもう一度 あそぶ?"
	game_over_panel.visible = true


func _clear_board() -> void:
	for y in range(GRID_SIZE):
		for x in range(GRID_SIZE):
			var tile = grid[y][x]
			tile.char = ""
			tile.owner = 0
			tile.piece.visible = false
			tile.piece.scale = Vector3.ONE
			tile.piece.position = Vector3.ZERO
			tile.hint_mesh.visible = false
			_update_tile_visual(x, y)


func _on_restart_pressed() -> void:
	game_audio.play(&"ui")
	game_over_panel.visible = false
	help_panel.visible = false
	dict_panel.visible = false
	settings_panel.visible = false
	_begin_match(game_mode)
