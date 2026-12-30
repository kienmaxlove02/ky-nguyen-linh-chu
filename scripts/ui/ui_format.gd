class_name UiFormat
extends RefCounted

## Định dạng số thống nhất cho toàn bộ giao diện (12,5K / 1,2M theo chuẩn Việt Nam).


static func compact_number(value: int) -> String:
	var neg: bool = value < 0
	var n: int = absi(value)
	var out: String = ""
	if n >= 1_000_000_000:
		out = _format_decimal_vi(float(n) / 1_000_000_000.0) + "B"
	elif n >= 1_000_000:
		out = _format_decimal_vi(float(n) / 1_000_000.0) + "M"
	elif n >= 10_000:
		out = _format_decimal_vi(float(n) / 1_000.0) + "K"
	elif n >= 1_000:
		out = _format_thousands_dot(n)
	else:
		out = str(n)
	return ("-" + out) if neg else out


static func compact_signed(delta: int) -> String:
	if delta > 0:
		return "+" + compact_number(delta)
	return compact_number(delta)


static func compact_short(value: int) -> String:
	var neg: bool = value < 0
	var n: int = absi(value)
	var out: String = ""
	if n >= 1_000_000_000:
		out = _format_decimal_vi(float(n) / 1_000_000_000.0) + "B"
	elif n >= 1_000_000:
		out = _format_decimal_vi(float(n) / 1_000_000.0) + "M"
	elif n >= 1_000:
		out = _format_decimal_vi(float(n) / 1_000.0) + "K"
	else:
		out = str(n)
	return ("-" + out) if neg else out


static func _format_decimal_vi(val: float) -> String:
	var rounded: float = snappedf(val, 0.1)
	var whole: int = int(floor(rounded))
	var tenths: int = int(round((rounded - float(whole)) * 10.0))
	if tenths >= 10:
		whole += 1
		tenths = 0
	if tenths == 0:
		return str(whole)
	return "%d,%d" % [whole, tenths]


static func _format_thousands_dot(n: int) -> String:
	var s: String = str(n)
	var out: String = ""
	var count: int = 0
	for i: int in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = s[i] + out
		count += 1
	return out
