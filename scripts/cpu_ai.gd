class_name CpuAi
extends RefCounted

const WordDictionary = preload("res://scripts/word_dictionary.gd")


static func find_best_move(grid: Array, grid_size: int, hand: Array[String], turn: int, max_word_len: int) -> Dictionary:
	var empties := _empty_cells(grid, grid_size)
	if empties.is_empty():
		return {"pass": true}

	var best_score := -999999
	var best: Dictionary = {"pass": true}

	for hi in range(hand.size()):
		var ch: String = hand[hi]
		if ch == "":
			continue
		for pos: Vector2i in empties:
			var score := _score_move(grid, grid_size, ch, pos.x, pos.y, turn, max_word_len, hi)
			if score > best_score:
				best_score = score
				best = {"pass": false, "char_index": hi, "x": pos.x, "y": pos.y, "score": score}

	if best_score < 0:
		return {"pass": true}
	return best


static func _empty_cells(grid: Array, grid_size: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in range(grid_size):
		for x in range(grid_size):
			if grid[y][x].char == "":
				result.append(Vector2i(x, y))
	return result


static func _score_move(
	grid: Array, grid_size: int, ch: String, x: int, y: int, turn: int, max_word_len: int, _hand_index: int
) -> int:
	var sim := _duplicate_grid(grid, grid_size)
	sim[y][x]["char"] = ch
	sim[y][x]["owner"] = turn

	var bag := {"flip": 0, "words": [] as Array[String]}
	_collect_words_at(sim, grid_size, x, y, turn, max_word_len, bag)

	var score: int = bag.flip * 12 + bag.words.size() * 8
	for word: String in bag.words:
		score += word.length() * 3
	# 中央寄りボーナス
	var cx := (grid_size - 1) * 0.5
	var cy := cx
	score += int(6.0 - absf(x - cx) - absf(y - cy))
	return score


static func _duplicate_grid(grid: Array, grid_size: int) -> Array:
	var copy: Array = []
	for y in range(grid_size):
		copy.append([])
		for x in range(grid_size):
			var tile: Dictionary = grid[y][x]
			copy[y].append({"char": tile.char, "owner": tile.owner})
	return copy


static func _collect_words_at(
	sim: Array, grid_size: int, px: int, py: int, turn: int, max_word_len: int, bag: Dictionary
) -> void:
	var seen: Dictionary = {}
	_scan_row(sim, grid_size, py, px, turn, max_word_len, seen, bag)
	_scan_col(sim, grid_size, px, py, turn, max_word_len, seen, bag)


static func _scan_row(
	sim: Array, grid_size: int, y: int, must_x: int, turn: int, max_word_len: int,
	seen: Dictionary, bag: Dictionary
) -> void:
	if sim[y][must_x].char == "":
		return
	var start := must_x
	while start > 0 and sim[y][start - 1].char != "":
		start -= 1
	var end := must_x
	while end + 1 < grid_size and sim[y][end + 1].char != "":
		end += 1
	for s in range(start, end + 1):
		var word := ""
		for e in range(s, mini(end, s + max_word_len - 1) + 1):
			word += sim[y][e].char
			if must_x < s or must_x > e:
				continue
			if WordDictionary.is_word(word) and not seen.has(word):
				seen[word] = true
				bag.words.append(word)
				for x in range(s, e + 1):
					if sim[y][x].char != "" and sim[y][x].owner != turn:
						bag.flip += 1


static func _scan_col(
	sim: Array, grid_size: int, x: int, must_y: int, turn: int, max_word_len: int,
	seen: Dictionary, bag: Dictionary
) -> void:
	if sim[must_y][x].char == "":
		return
	var start := must_y
	while start > 0 and sim[start - 1][x].char != "":
		start -= 1
	var end := must_y
	while end + 1 < grid_size and sim[end + 1][x].char != "":
		end += 1
	for s in range(start, end + 1):
		var word := ""
		for e in range(s, mini(end, s + max_word_len - 1) + 1):
			word += sim[e][x].char
			if must_y < s or must_y > e:
				continue
			if WordDictionary.is_word(word) and not seen.has(word):
				seen[word] = true
				bag.words.append(word)
				for y in range(s, e + 1):
					if sim[y][x].char != "" and sim[y][x].owner != turn:
						bag.flip += 1
