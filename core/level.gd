class_name Level
extends RefCounted

const DIR := "res://levels/"
const START := ">"

var board := Board.new()
var start: Vector2i
var errors: Array[String] = []


static func files() -> Array:
	var found := Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.ends_with(".txt"))
	found.sort()
	return found


static func load_file(file: String) -> Level:
	return parse(FileAccess.get_file_as_string(DIR + file))


static func parse(text: String) -> Level:
	var level := Level.new()
	var kinds := {START: "floor"}
	for kind in Board.TILES:
		kinds[Board.TILES[kind].symbol] = kind
	var rows := text.strip_edges().split("\n")
	var starts := 0
	level.board.size = Vector2i(rows[0].length(), rows.size())
	for y in rows.size():
		if rows[y].length() != level.board.size.x:
			level.errors.append("line %d: expected %d cells" % [y + 1, level.board.size.x])
		for x in rows[y].length():
			var symbol := rows[y][x]
			if symbol not in kinds:
				level.errors.append("line %d: unknown symbol %s" % [y + 1, symbol])
				continue
			level.board.tiles[Vector2i(x, y)] = kinds[symbol]
			if symbol == START:
				level.start = Vector2i(x, y)
				starts += 1
	if starts != 1:
		level.errors.append("expected one %s, found %d" % [START, starts])
	return level
