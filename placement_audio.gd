extends RefCounted
# One entry per tower in the faction's construction menu.
# Each key loads sounds/place_<key>.wav, separate from upgrades.
const FIRST=33
# After the placement banks and the resist cue: the monk's bell from the portal.
const MONK_BELL=40
const FOREST=["archer","mage","golem"]
const CITY=["turret","tesla","bunker"]

static func resist():
	return FIRST+FOREST.size()+CITY.size()

static func bank(city,k):
	assert(k>=0 and k<(CITY if city else FOREST).size())
	return FIRST+(FOREST.size() if city else 0)+k
