extends GutTest

var book: GuAtlas
var village: VillageWalk


func before_each() -> void:
	book = GuAtlas.new()
	village = VillageWalk.new()
	assert_true(book.build(village.world.places))


func test_all_plates_and_ranks() -> void:
	assert_eq(book.entries.size(),360)
	var counts: Array[int] = [44,39,34,47,37,49,48,26,15,19,2]
	for rank: int in counts.size():
		assert_eq(book.lookup(rank).size(),counts[rank])
	var ids: Dictionary = {}
	var regions: Dictionary = {}
	var images: Dictionary = {}
	for card: Dictionary in book.entries:
		assert_false(ids.has(card.id))
		ids[card.id] = true
		if not images.has(card.source):
			images[card.source] = load(card.source)
			regions[card.source] = []
		var texture: Texture2D = images[card.source]
		assert_not_null(texture)
		if card.plate==0:
			continue
		assert_true(Rect2(Vector2.ZERO,texture.get_size()).encloses(card.region))
		for prior: Rect2 in regions[card.source]:
			if prior.intersects(card.region):
				fail_test(card.id)
		regions[card.source].append(card.region)
	assert_eq(images.size(),16)


func test_cross_rank_lookup_retains_duplicate_pictures() -> void:
	var matches: Array[Dictionary] = book.lookup(1," 至尊仙胎 ")
	assert_eq(matches.size(),2)
	assert_eq(matches[0].rank,9)
	assert_eq(matches[1].rank,10)
	assert_ne(matches[0].source,matches[1].source)
	var rank6: Array[Dictionary] = book.lookup(6)
	assert_eq(rank6[0].title,"春秋蝉")
	assert_eq(rank6[3].title,"定仙游")
	assert_eq(rank6[37].title,"冰心")
	assert_eq(rank6[38].title,"拔山蛊")
	assert_eq(book.lookup(8,"岁如流水")[0].rank,8)
	assert_eq(book.lookup(7,"毅力")[0].rank,7)
	assert_eq(book.lookup(0,"自我蛊")[0].rank,0)
	assert_eq(book.lookup(2,"冰刃蛊")[0].rank,2)
	assert_eq(book.lookup(1,"春秋蝉").size(),1)
	assert_eq(book.lookup(1,"天元宝皇莲").size(),2)
	assert_eq(book.lookup(1,"第二空窍蛊").size(),2)
	assert_eq(book.lookup(1,"酒虫").size(),4)
	assert_true(book.lookup(1,"不存在的蛊").is_empty())
	assert_eq(book.lookup(7," ")[9].title,"小")


func test_clues_follow_walk_without_changing_save() -> void:
	var initial: Dictionary = village.snapshot()
	assert_eq(book.clue("酒虫",0).place,"inn")
	assert_eq(book.clue("酒虫",5).place,"grove")
	assert_eq(book.clue("酒虫",6).place,"grotto")
	assert_eq(book.clue("酒虫",7).place,"inn")
	assert_eq(book.clue("月光蛊",8).place,"yard")
	assert_true(book.clue("智慧蛊",8).is_empty())
	assert_eq(village.snapshot(),initial)
