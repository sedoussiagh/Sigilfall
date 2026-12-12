class_name SigilRng
extends RefCounted
## xorshift32, the only source of randomness of a match. Docs/15 section 11.

const MASK: int = 0xFFFFFFFF
const ZERO_SEED: int = 0x9E3779B9

var state: int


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
