class_name PlayerName
extends RefCounted
## Rules of docs/04 section 4: 3 to 16 characters, letters, digits, space, "-" and "_".

const MIN: int = 3
const MAX: int = 16

static var _forbidden: RegEx = RegEx.create_from_string("[^\\p{L}\\p{N} _-]")
static var _spaces: RegEx = RegEx.create_from_string(" {2,}")


## The closest allowed name. May still be too short.
static func clean(text: String) -> String:
	var kept: String = _spaces.sub(_forbidden.sub(text, "", true), " ", true)
	return kept.strip_edges().left(MAX).strip_edges()


static func is_valid(text: String) -> bool:
	return text.length() >= MIN and clean(text) == text
