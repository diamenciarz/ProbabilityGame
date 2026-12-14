class_name RerollBlanksEffect
extends EffectHandler
## EffectData.Kind.REROLL_BLANKS: every Blank waiting on the target hero's
## `group` rerolls now instead of at its reroll time (Riddle the Grate). The
## DICE_ROLLED event carries the card as its source_card.

func kind() -> EffectData.Kind:
	return EffectData.Kind.REROLL_BLANKS

func apply(battle: Battle, e: EffectData, _source: Unit, target: Unit, _ctx: Battle.PlayContext) -> void:
	if target.hero == null or not target.hero.groups.has(e.group):
		return
	if target.hero.group(e.group).waiting.is_empty():
		return
	battle._dice._reroll_blanks(target, e.group, battle._card_in_play)
