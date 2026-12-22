class_name Upgrades
## The upgrade list. Effects live in player.gd, next to the rules they bend.

const BANK_SHOT := &"bank_shot"
const RICOCHET := &"ricochet"
const SLIPSTREAM := &"slipstream"
const LONG_NEEDLE := &"long_needle"
const AFTERIMAGE := &"afterimage"
const OVERREACH := &"overreach"
const NECTAR := &"nectar"

const ALL := {
	BANK_SHOT: ["Bank Shot", "Kills after a bounce\nrefund an extra dart,\neven past your limit"],
	RICOCHET: ["Ricochet", "Each bounce makes\nthe dart go farther"],
	SLIPSTREAM: ["Slipstream", "Kills give a short\nburst of speed"],
	LONG_NEEDLE: ["Long Needle", "Darts go farther but\nrecharge more slowly"],
	AFTERIMAGE: ["Afterimage", "Your dart's path stays\ndeadly for a moment"],
	OVERREACH: ["Overreach", "With no darts, spend a\nflower to dart. A kill\ngives it back"],
	NECTAR: ["Nectar", "Restore one flower"],
}


## Random choices that would do something for this player right now.
static func pick(count: int, player: Player) -> Array:
	var ids := ALL.keys().filter(func(id: StringName) -> bool: return is_useful(id, player))
	ids.shuffle()
	return ids.slice(0, count)


static func is_useful(id: StringName, player: Player) -> bool:
	match id:
		NECTAR:
			return player.health < player.max_health
		OVERREACH:
			return player.stacks(id) == 0
	return true
