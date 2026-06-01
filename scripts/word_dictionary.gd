class_name WordDictionary
extends RefCounted

const CHAR_POOL: Array[String] = [
	"あ", "い", "う", "え", "お", "か", "き", "く", "け", "こ",
	"さ", "し", "す", "せ", "そ", "た", "ち", "つ", "て", "と",
	"な", "に", "ぬ", "ね", "の", "は", "ひ", "ふ", "へ", "ほ",
	"ま", "み", "む", "め", "も", "や", "ゆ", "よ",
	"ら", "り", "る", "れ", "ろ", "わ", "を", "ん",
]

const START_CHAR_POOL: Array[String] = [
	"あ", "い", "う", "え", "お", "か", "き", "く", "け", "こ",
	"さ", "し", "す", "せ", "そ", "た", "ち", "つ", "て", "と",
]

const WORDS_FILE := "res://data/words.txt"

static var _words: Dictionary = {}
static var _loaded := false


static func reload_from_disk() -> void:
	_words.clear()
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_load_file(WORDS_FILE)
	_loaded = true


static func _load_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.length() < 2 or line.length() > 4:
			continue
		if _is_hiragana_word(line):
			_words[line] = true
	file.close()


static func _is_hiragana_word(text: String) -> bool:
	for i in text.length():
		var code := text.unicode_at(i)
		if code < 0x3041 or code > 0x3093:
			if text[i] != "ー":
				return false
	return true


static func is_word(s: String) -> bool:
	_ensure_loaded()
	return _words.has(s)


static func word_count() -> int:
	_ensure_loaded()
	return _words.size()


static func count_by_length(length: int) -> int:
	_ensure_loaded()
	var n := 0
	for key in _words:
		if String(key).length() == length:
			n += 1
	return n


static func all_words() -> Array[String]:
	_ensure_loaded()
	var result: Array[String] = []
	for key in _words:
		result.append(key)
	result.sort_custom(func(a: String, b: String) -> bool:
		if a.length() == b.length():
			return a < b
		return a.length() < b.length()
	)
	return result


static func words_by_length(length: int) -> Array[String]:
	var result: Array[String] = []
	for word: String in all_words():
		if word.length() == length:
			result.append(word)
	return result
