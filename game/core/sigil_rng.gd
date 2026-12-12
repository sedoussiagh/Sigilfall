class_name SigilRng
extends RefCounted
## xorshift32, the only source of randomness of a match. Docs/15 section 11.

## REAL draws numbers. The others draw nothing: for previews, which must not reveal the future, and for bots.
enum Luck { REAL, LOW, AVERAGE, HIGH, CRITICAL }

const MASK: int = 0xFFFFFFFF
const ZERO_SEED: int = 0x9E3779B9

var state: int
var luck: Luck = Luck.REAL


func _init(match_seed: int) -> void:
	state = match_seed & MASK
	if state == 0:
		state = ZERO_SEED


func next() -> int:
	state ^= (state << 13) & MASK
	state ^= state >> 17
	state ^= (state << 5) & MASK
	return state


## 0 to n - 1.
func roll(n: int) -> int:
	return next() % n


## Both ends included.
func between(low: int, high: int) -> int:
	match luck:
		Luck.REAL: return low + roll(high - low + 1)
		Luck.LOW: return low
		Luck.AVERAGE: return (low + high) / 2
	return high


## True `percent` times out of 100.
func chance(percent: int) -> bool:
	if luck != Luck.REAL:
		return luck == Luck.CRITICAL and percent > 0
	return roll(100) < percent


func duplicate_rng() -> SigilRng:
	var copy: SigilRng = SigilRng.new(state)
	copy.luck = luck
	return copy
