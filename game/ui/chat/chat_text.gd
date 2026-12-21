class_name ChatText
extends RefCounted
## A chat line as it may be sent and shown: no control characters, spaces collapsed, at most MAX letters.
## The relay checks the same (relay/worker.mjs, SAY).

const MAX: int = 120
## How long a bubble stays over the hero, in seconds: longer for a longer line.
const BUBBLE_MIN: float = 4.0
const BUBBLE_PER_LETTER: float = 0.06

static var _hidden: RegEx = RegEx.create_from_string("[\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}]")
static var _spaces: RegEx = RegEx.create_from_string("\\s+")


## "" if nothing is left to say.
static func clean(text: String) -> String:
	var kept: String = _spaces.sub(_hidden.sub(text, " ", true), " ", true).strip_edges()
	return kept.left(MAX).strip_edges()


static func bubble_seconds(text: String) -> float:
	return BUBBLE_MIN + text.length() * BUBBLE_PER_LETTER
