class_name Puzzles
extends RefCounted

# Pure puzzle logic. The UI renders a puzzle from its data and calls check()
# with the player's answer. No nodes here.

static func check(kind: String, data: Dictionary, answer) -> bool:
	match kind:
		"keypad":
			return str(answer) == str(data.get("code", ""))
		"order":
			var want: Array = data.get("order", [])
			if answer is Array and answer.size() == want.size():
				for i in want.size():
					if str(answer[i]) != str(want[i]):
						return false
				return true
			return false
		"connect":
			var pairs: Array = data.get("pairs", [])
			if answer is Array and answer.size() == pairs.size():
				for i in pairs.size():
					if int(answer[i]) != int(pairs[i]):
						return false
				return true
			return false
		"dial":
			var target: float = float(data.get("target", 0.0))
			var tol: float = float(data.get("tol", 0.25))
			return absf(float(answer) - target) <= tol
		"toggle":
			var pattern: Array = data.get("pattern", [])
			if answer is Array and answer.size() == pattern.size():
				for i in pattern.size():
					if int(answer[i]) != int(pattern[i]):
						return false
				return true
			return false
		"text":
			var accept: Array = data.get("accept", [])
			var s := str(answer).strip_edges().to_lower()
			for a in accept:
				if s == str(a).to_lower():
					return true
			return false
		"note":
			return true
	return false

static func display_title(kind: String, data: Dictionary) -> String:
	match kind:
		"keypad":
			return str(data.get("title", "KEYPAD"))
		"order":
			return str(data.get("title", "ORDER"))
		"connect":
			return str(data.get("title", "PANEL"))
		"dial":
			return str(data.get("title", "TUNER"))
		"toggle":
			return str(data.get("title", "SWITCHES"))
		"text":
			return str(data.get("title", "SAY IT"))
		"note":
			return str(data.get("title", "READ"))
	return "PUZZLE"
