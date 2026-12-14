extends GutTest
## Card art painted by tools/art/gen_cards_f.py for the Underwriter,
## Half-Drowned and Notary cards added with their full decks.

const ART_DIR: String = "res://assets/ui/hud/cards/art"
## The ids gen_cards_f.py paints, in its CARDS order.
const IDS: Array[StringName] = [
	&"futures_contract", &"margin_call", &"write_off", &"call_the_coin", &"claim_denied", &"collateral", &"payout",
	&"borrowed_breath", &"hold_your_breath", &"brackish_bite", &"ink_cloud", &"cough_up_brine", &"remember_her", &"hands_from_below",
	&"postdated_clause", &"power_of_attorney",
]


func test_every_id_is_a_card_with_art_of_the_right_size() -> void:
	assert_eq(IDS.size(), 16)
	for card_id: StringName in IDS:
		assert_true(ResourceLoader.exists("res://data/cards/%s.tres" % card_id), "%s is in data/cards" % card_id)
		var tex: Texture2D = AssetLookup.card_art(card_id)
		assert_not_null(tex, "art for %s" % card_id)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(512, 360), "%s art size" % card_id)
