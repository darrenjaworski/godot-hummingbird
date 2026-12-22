class_name Upgrades
## The upgrade list. Effects live in player.gd, next to the rules they bend.

const BANK_SHOT := &"bank_shot"
const RICOCHET := &"ricochet"
const SLIPSTREAM := &"slipstream"

const ALL := {
	BANK_SHOT: ["Bank Shot", "Kills after a bounce\nrefund an extra dart,\neven past your limit"],
	RICOCHET: ["Ricochet", "Each bounce makes\nthe dart go farther"],
	SLIPSTREAM: ["Slipstream", "Kills give a short\nburst of speed"],
}


static func pick(count: int) -> Array:
	var ids := ALL.keys()
	ids.shuffle()
	return ids.slice(0, count)
