extends "res://tests/test_case.gd"

const TINY := """
#######
#.....#
#...>.#
#######
"""


func test_parse_reads_the_tiles_and_the_start() -> void:
	var level := Level.parse(TINY)
	assert_eq(level.errors, [])
	assert_eq(level.board.size, Vector2i(7, 4))
	assert_eq(level.start, Vector2i(4, 2))
	assert_true(level.board.is_solid(Vector2i(6, 1)))
	assert_true(not level.board.is_solid(Vector2i(1, 1)))
	assert_true(not level.board.is_solid(level.start))


func test_an_unknown_symbol_is_an_error_on_its_line() -> void:
	var level := Level.parse(TINY.replace(".>", "?>"))
	assert_eq(level.errors, ["line 3: unknown symbol ?"])


func test_a_short_row_is_an_error_on_its_line() -> void:
	var level := Level.parse(TINY.replace("#.....#", "#....#"))
	assert_eq(level.errors, ["line 2: expected 7 cells"])


func test_a_level_needs_exactly_one_start() -> void:
	assert_eq(Level.parse(TINY.replace(">", ".")).errors, ["expected one >, found 0"])
	assert_eq(Level.parse(TINY.replace("..>", ">.>")).errors, ["expected one >, found 2"])


func test_every_tile_kind_has_its_own_symbol() -> void:
	var symbols := {}
	for kind in Board.TILES:
		symbols[Board.TILES[kind].symbol] = kind
	assert_eq(symbols.size(), Board.TILES.size())
	assert_true(Level.START not in symbols)


func test_a_session_starts_on_the_level() -> void:
	var session := Session.from_level(Level.parse(TINY))
	assert_eq(session.dragon.body[0], Vector2i(4, 2))
	assert_eq(session.dragon.body[3], Vector2i(1, 2))
	assert_true(not session.board.is_solid(session.firefly))
	assert_true(session.firefly not in session.dragon.body)


func test_every_level_file_loads_with_a_valid_start() -> void:
	var files := Level.files()
	assert_true(files.size() >= 3)
	for file in files:
		var level := Level.load_file(file)
		assert_eq(level.errors, [])
		var session := Session.from_level(level)
		for cell in session.dragon.body:
			assert_true(not session.board.is_solid(cell))
		session.turn(Vector2i.RIGHT)
		session.tick()
		assert_true(not session.over)


func test_every_open_cell_can_be_reached_from_the_start() -> void:
	for file in Level.files():
		var level := Level.load_file(file)
		var reached := {level.start: true}
		var todo := [level.start]
		while not todo.is_empty():
			var cell: Vector2i = todo.pop_back()
			for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next: Vector2i = cell + step
				if not level.board.is_solid(next) and next not in reached:
					reached[next] = true
					todo.append(next)
		for cell in level.board.tiles:
			assert_true(level.board.is_solid(cell) or cell in reached)
