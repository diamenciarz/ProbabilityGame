extends GutTest
## Painted dusk vignette art for Nights 2 to 5: every night file loads, every
## class has a shot, and each night has a party-together meeting-spot shot.

const CLASS_IDS: Array[StringName] = [
	&"affineur", &"bellringer", &"kitchen_witch", &"lamplighter", &"lockkeeper",
	&"notary_of_the_deep", &"scrap_shepherd", &"stoker", &"the_half_drowned", &"underwriter",
]
const SHOT_SIZE: Vector2 = Vector2(1920, 1080)


func test_nights_two_to_five_load_with_every_class_shot_and_a_together_shot() -> void:
	for n: int in range(2, 6):
		var path: String = DuskVignetteData.path_for(n)
		assert_true(ResourceLoader.exists(path), path)
		var d: DuskVignetteData = load(path) as DuskVignetteData
		assert_not_null(d, "Night %d dusk file loads" % n)
		if d == null:
			continue
		assert_eq(d.night, n)
		assert_false(d.meeting_spot.is_empty(), "Night %d keeps its meeting spot" % n)
		for id: StringName in CLASS_IDS:
			var tex: Texture2D = d.shots.get(id, null)
			assert_not_null(tex, "Night %d shot for %s" % [n, id])
			if tex != null:
				assert_eq(tex.get_size(), SHOT_SIZE, "Night %d %s is 1920x1080" % [n, id])
		assert_eq(d.shots.size(), CLASS_IDS.size(), "Night %d has exactly the ten class shots" % n)
		assert_not_null(d.together_shot, "Night %d together shot" % n)
		if d.together_shot != null:
			assert_eq(d.together_shot.get_size(), SHOT_SIZE, "Night %d together is 1920x1080" % n)
