extends Node
## Autoload `Loc`: Gerenciador global de localização (8 idiomas, Inglês `en` como padrão).
## Carrega dicionários completos em `res://data/i18n/<locale>.json` com suporte automático a
## templates dinâmicos (`%d`, `%s`, `%.1f`, `%%`) via RegEx compilada, mantendo IDs internos e saves intactos.

signal locale_changed(new_locale: String)

const _I18nUI = preload("res://scripts/core/i18n/i18n_ui.gd")
const _I18nTutorial = preload("res://scripts/core/i18n/i18n_tutorial.gd")
const _I18nData = preload("res://scripts/core/i18n/i18n_data.gd")

const CONFIG_PATH := "user://config.cfg"
const DEFAULT_LOCALE := "en"

const LOCALES: Array[String] = ["en", "pt_BR", "es", "fr", "de", "ja", "zh_CN", "ru"]
const LOCALE_IDX := {
	"en": 0,
	"es": 1,
	"fr": 2,
	"de": 3,
	"ja": 4,
	"zh_CN": 5,
	"ru": 6,
}
const LOCALE_NAMES := {
	"en": "English",
	"pt_BR": "Português (BR)",
	"es": "Español",
	"fr": "Français",
	"de": "Deutsch",
	"ja": "日本語",
	"zh_CN": "简体中文",
	"ru": "Русский",
}

var locale: String = DEFAULT_LOCALE
var _generation: int = 0
var _exact: Dictionary = {}
var _templates: Array = [] # Array of compiled template Dictionaries, sorted longest literal first
var _cache: Dictionary = {}
var _sweep_accum: float = 0.0
var _dirty_tree: bool = false
var _spec_regex: RegEx = null
var _paren_regex: RegEx = null
var _prefix_regex: RegEx = null
var _stack_regex: RegEx = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_spec_regex = RegEx.new()
	_spec_regex.compile("%(?:[+-]?\\d*(?:\\.\\d+)?[sdf]|%)")
	_paren_regex = RegEx.new()
	_paren_regex.compile("^(.+?)\\s*\\(([^()]+)\\)$")
	_prefix_regex = RegEx.new()
	_prefix_regex.compile("^(\\s*(?:\\[(?: |✓|✔|x|X|\\*)\\]|•|✦|★|▶)\\s+)(.+)$")
	_stack_regex = RegEx.new()
	_stack_regex.compile("^(.+?)\\s+(x\\d+)$")
	load_saved_locale()
	if get_tree() != null:
		get_tree().node_added.connect(_on_node_added)
		call_deferred("refresh_all_ui")


func _process(delta: float) -> void:
	_sweep_accum += delta
	if _dirty_tree or _sweep_accum >= 0.12:
		_dirty_tree = false
		_sweep_accum = 0.0
		refresh_all_ui()


func _on_node_added(node: Node) -> void:
	if node is Control:
		_dirty_tree = true


func load_saved_locale() -> void:
	var chosen := DEFAULT_LOCALE
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		var saved := String(cfg.get_value("idioma", "locale", DEFAULT_LOCALE))
		if saved in LOCALES:
			chosen = saved
	set_locale(chosen, false)


func set_locale(code: String, save_cfg: bool = true) -> void:
	var target := code if (code in LOCALES) else DEFAULT_LOCALE
	locale = target
	_generation += 1
	_cache.clear()
	_rebuild_tables()
	TranslationServer.set_locale(locale)
	if save_cfg:
		_save_locale_to_config(locale)
	locale_changed.emit(locale)
	refresh_all_ui()


func get_locale_name(code: String = "") -> String:
	var k := locale if code.is_empty() else code
	return String(LOCALE_NAMES.get(k, "English"))


func _save_locale_to_config(code: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	cfg.set_value("idioma", "locale", code)
	cfg.save(CONFIG_PATH)


func _rebuild_tables() -> void:
	_exact.clear()
	_templates.clear()
	if locale == "pt_BR":
		return
	var idx: int = int(LOCALE_IDX.get(locale, 0))
	var merged: Dictionary = {}

	# 1. Base estática de fallback (I18nUI / I18nTutorial / I18nData)
	for src_dict in [_I18nUI.ENTRIES, _I18nTutorial.ENTRIES, _I18nData.ENTRIES]:
		for k in src_dict:
			var arr: Array = src_dict[k]
			if idx < arr.size():
				merged[String(k)] = String(arr[idx])

	# 2. Dicionário completo do idioma em res://data/i18n/<locale>.json (prioridade máxima)
	var json_path := "res://data/i18n/%s.json" % locale
	if FileAccess.file_exists(json_path):
		var raw := FileAccess.get_file_as_string(json_path)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			var d: Dictionary = parsed
			for k in d:
				var ks := String(k)
				var vs := String(d[k])
				if not ks.is_empty() and not vs.is_empty():
					merged[ks] = vs

	# 3. Separar entradas exatas vs templates com especificadores (%d, %s, %.1f, etc.)
	for k in merged:
		var ks := String(k)
		var vs := String(merged[k])
		if _has_dynamic_specifier(ks):
			var tmpl := _compile_template(ks, vs)
			if not tmpl.is_empty():
				_templates.append(tmpl)
		else:
			var clean_k := ks.replace("%%", "%")
			var clean_v := vs.replace("%%", "%")
			_exact[clean_k] = clean_v
			if clean_k != ks:
				_exact[ks] = vs

	# Ordena templates do mais específico (maior texto fixo) ao menos específico
	_templates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["score"]) > int(b["score"])
	)


func _has_dynamic_specifier(s: String) -> bool:
	if not s.contains("%"):
		return false
	if _spec_regex == null:
		return false
	for m in _spec_regex.search_all(s):
		if m.get_string() != "%%":
			return true
	return false


func _escape_regex(lit: String) -> String:
	var specials := "\\.^$|?*+()[]{}"
	var out := ""
	for i in lit.length():
		var ch := lit.substr(i, 1)
		if specials.contains(ch):
			out += "\\"
		out += ch
	return out


func _compile_template(src_tmpl: String, dst_tmpl: String) -> Dictionary:
	var src_matches := _spec_regex.search_all(src_tmpl)
	var dst_matches := _spec_regex.search_all(dst_tmpl)

	# Extrai especificadores reais (ignorando %%) de origem e destino
	var src_specs: Array[Dictionary] = []
	for m in src_matches:
		var tok := m.get_string()
		if tok != "%%":
			src_specs.append({"start": m.get_start(), "end": m.get_end(), "tok": tok})

	var dst_specs: Array[Dictionary] = []
	for m in dst_matches:
		var tok := m.get_string()
		if tok != "%%":
			dst_specs.append({"start": m.get_start(), "end": m.get_end(), "tok": tok})

	if src_specs.is_empty() or src_specs.size() != dst_specs.size():
		return {}

	# Constrói regex a partir de src_tmpl + encontra o maior trecho literal (anchor) para pré-filtro O(1)
	var pattern := "^"
	var pos := 0
	var anchor := ""
	var lit_total := 0
	var spec_types: Array[String] = []

	for sp in src_specs:
		var st: int = int(sp["start"])
		var en: int = int(sp["end"])
		var tok: String = String(sp["tok"])
		var lit := src_tmpl.substr(pos, st - pos).replace("%%", "%")
		lit_total += lit.length()
		if lit.length() > anchor.length():
			anchor = lit
		pattern += _escape_regex(lit)
		var kind := tok.substr(tok.length() - 1, 1)
		spec_types.append(kind)
		if kind == "d":
			pattern += "([+-]?\\d+)"
		elif kind == "f":
			pattern += "([+-]?\\d+(?:\\.\\d+)?)"
		else:
			pattern += "(.*?)"
		pos = en

	var tail := src_tmpl.substr(pos).replace("%%", "%")
	lit_total += tail.length()
	if tail.length() > anchor.length():
		anchor = tail
	pattern += _escape_regex(tail) + "$"

	# Rejeita templates genéricos demais sem texto fixo suficiente (ex: "%s %s")
	if lit_total < 2:
		return {}

	var rx := RegEx.new()
	if rx.compile(pattern) != OK:
		return {}

	# Pré-divide dst_tmpl em partes literais entre especificadores
	var dst_parts: Array[String] = []
	var dpos := 0
	for sp in dst_specs:
		var st: int = int(sp["start"])
		var en: int = int(sp["end"])
		dst_parts.append(dst_tmpl.substr(dpos, st - dpos).replace("%%", "%"))
		dpos = en
	dst_parts.append(dst_tmpl.substr(dpos).replace("%%", "%"))

	return {
		"regex": rx,
		"anchor": anchor,
		"spec_types": spec_types,
		"dst_parts": dst_parts,
		"score": lit_total * 10 - src_specs.size(),
	}


func t(src: String) -> String:
	if locale == "pt_BR" or src.is_empty():
		return src
	if _cache.has(src):
		return String(_cache[src])
	var res := _translate_uncached(src, 0)
	if _cache.size() < 8192:
		_cache[src] = res
	return res


func _translate_uncached(src: String, depth: int) -> String:
	if depth > 6 or src.is_empty():
		return src
	# 1. Exato (inteiro ou com espaços preservados)
	var hit := _match_exact_or_template(src, depth)
	if hit != src:
		return hit

	# 2. Texto multilinha: traduz linha a linha
	if src.contains("\n"):
		var lines := src.split("\n")
		var out_lines := PackedStringArray()
		for ln in lines:
			out_lines.append(_translate_single_line(ln, depth))
		return "\n".join(out_lines)

	return _translate_single_line(src, depth)


func _translate_single_line(line: String, depth: int) -> String:
	if line.is_empty() or depth > 6:
		return line
	var hit := _match_exact_or_template(line, depth)
	if hit != line:
		return hit

	# 3. Decomposição por separadores estruturais de HUD (" — " externo primeiro, depois " | ", "  ·  ", " · ")
	for sep in [" — ", " | ", "  ·  ", " · "]:
		if line.contains(sep):
			var parts := line.split(sep)
			var changed := false
			var out_parts := PackedStringArray()
			for p in parts:
				var tp := _translate_single_line(p, depth + 1)
				if tp != p:
					changed = true
				out_parts.append(tp)
			if changed:
				return sep.join(out_parts)

	# 4. Prefixo de checkbox/marcador: "[ ] Espada Longa", "[✓] Item", "• Item"
	if _prefix_regex != null:
		var prm := _prefix_regex.search(line)
		if prm != null:
			var pref := prm.get_string(1)
			var rest := prm.get_string(2)
			var t_rest := _translate_single_line(rest, depth + 1)
			if t_rest != rest:
				return pref + t_rest

	# 5. Sufixo de pilha: "Adaga Enferrujada x2", "Ração Militar (Média · Fresca) x2"
	if _stack_regex != null:
		var stm := _stack_regex.search(line)
		if stm != null:
			var base_txt := stm.get_string(1)
			var qty_txt := stm.get_string(2)
			var t_base := _translate_single_line(base_txt, depth + 1)
			if t_base != base_txt:
				return "%s %s" % [t_base, qty_txt]

	# 6. Padrão universal "Nome (detalhe)" — ex: "Patrulheiro (0/5)", "Ração Militar (Média · Fresca)"
	if _paren_regex != null and line.ends_with(")"):
		var pm := _paren_regex.search(line)
		if pm != null:
			var left := pm.get_string(1)
			var inner := pm.get_string(2)
			var t_left := _translate_single_line(left, depth + 1)
			var t_inner := _translate_single_line(inner, depth + 1)
			if t_left != left or t_inner != inner:
				return "%s (%s)" % [t_left, t_inner]

	return line


func _match_exact_or_template(text: String, depth: int) -> String:
	if text.is_empty():
		return text
	if _exact.has(text):
		return String(_exact[text])

	var trimmed := text.strip_edges()
	var lead := ""
	var trail := ""
	if trimmed != text and not trimmed.is_empty():
		var l_idx := text.find(trimmed)
		if l_idx > 0:
			lead = text.substr(0, l_idx)
		if l_idx >= 0:
			trail = text.substr(l_idx + trimmed.length())
		if _exact.has(trimmed):
			return lead + String(_exact[trimmed]) + trail

	var target := trimmed if not trimmed.is_empty() else text
	for tmpl in _templates:
		var anc: String = tmpl["anchor"]
		if not anc.is_empty() and not target.contains(anc):
			continue
		var rx: RegEx = tmpl["regex"]
		var m := rx.search(target)
		if m == null:
			continue
		var dst_parts: Array = tmpl["dst_parts"]
		var spec_types: Array = tmpl["spec_types"]
		var built := String(dst_parts[0])
		for i in spec_types.size():
			var cap := m.get_string(i + 1)
			if String(spec_types[i]) == "s" and not cap.is_empty() and depth < 6:
				cap = _translate_uncached(cap, depth + 1)
			built += cap + String(dst_parts[i + 1])
		return lead + built + trail

	return text


func refresh_all_ui() -> void:
	if get_tree() == null or get_tree().root == null:
		return
	translate_tree(get_tree().root)


func translate_tree(root: Node) -> void:
	if root == null:
		return
	_translate_node(root)
	for child in root.get_children():
		translate_tree(child)


func _translate_node(node: Node) -> void:
	if not (node is Control):
		return
	var ctrl: Control = node as Control
	if bool(ctrl.get_meta("_loc_skip", false)):
		return

	if ctrl is Label:
		var lbl: Label = ctrl as Label
		_sync_text_property(lbl, "text", lbl.text)
	elif ctrl is RichTextLabel:
		var rtl: RichTextLabel = ctrl as RichTextLabel
		_sync_text_property(rtl, "text", rtl.text)
	elif ctrl is OptionButton:
		var opt: OptionButton = ctrl as OptionButton
		_sync_option_items(opt)
	elif ctrl is Button:
		var btn: Button = ctrl as Button
		_sync_text_property(btn, "text", btn.text)

	if not ctrl.tooltip_text.is_empty() or ctrl.has_meta("_loc_tip_src"):
		_sync_tooltip(ctrl)


func _sync_text_property(ctrl: Control, prop: String, cur: String) -> void:
	var has_out := ctrl.has_meta("_loc_last_out")
	var last_out := String(ctrl.get_meta("_loc_last_out", ""))
	var last_gen := int(ctrl.get_meta("_loc_gen", -1))

	if has_out and cur == last_out:
		if last_gen == _generation:
			return
		var src := String(ctrl.get_meta("_loc_src", cur))
		var translated := t(src)
		ctrl.set_meta("_loc_last_out", translated)
		ctrl.set_meta("_loc_gen", _generation)
		if cur != translated:
			ctrl.set(prop, translated)
	else:
		ctrl.set_meta("_loc_src", cur)
		var translated := t(cur)
		ctrl.set_meta("_loc_last_out", translated)
		ctrl.set_meta("_loc_gen", _generation)
		if cur != translated:
			ctrl.set(prop, translated)


func _sync_tooltip(ctrl: Control) -> void:
	var cur := ctrl.tooltip_text
	var has_out := ctrl.has_meta("_loc_tip_out")
	var last_out := String(ctrl.get_meta("_loc_tip_out", ""))
	var last_gen := int(ctrl.get_meta("_loc_tip_gen", -1))

	if has_out and cur == last_out:
		if last_gen == _generation:
			return
		var src := String(ctrl.get_meta("_loc_tip_src", cur))
		var translated := t(src)
		ctrl.set_meta("_loc_tip_out", translated)
		ctrl.set_meta("_loc_tip_gen", _generation)
		if cur != translated:
			ctrl.tooltip_text = translated
	else:
		ctrl.set_meta("_loc_tip_src", cur)
		var translated := t(cur)
		ctrl.set_meta("_loc_tip_out", translated)
		ctrl.set_meta("_loc_tip_gen", _generation)
		if cur != translated:
			ctrl.tooltip_text = translated


func _sync_option_items(opt: OptionButton) -> void:
	var last_gen := int(opt.get_meta("_loc_opt_gen", -1))
	if last_gen == _generation and opt.has_meta("_loc_opt_srcs"):
		return
	var srcs: Array = opt.get_meta("_loc_opt_srcs", [])
	if srcs.size() != opt.item_count:
		srcs = []
		for i in opt.item_count:
			srcs.append(opt.get_item_text(i))
		opt.set_meta("_loc_opt_srcs", srcs)
	for i in opt.item_count:
		var translated := t(String(srcs[i]))
		if opt.get_item_text(i) != translated:
			opt.set_item_text(i, translated)
	opt.set_meta("_loc_opt_gen", _generation)


func configure_language_selector(opt: OptionButton) -> void:
	## Configura um OptionButton sincronizado com os 8 idiomas (sem traduzir os nomes nativos).
	opt.set_meta("_loc_skip", true)
	opt.clear()
	var sel_idx := 0
	for i in LOCALES.size():
		var code := LOCALES[i]
		opt.add_item(String(LOCALE_NAMES[code]), i)
		if code == locale:
			sel_idx = i
	opt.select(sel_idx)
	if not bool(opt.get_meta("_loc_selector_wired", false)):
		opt.set_meta("_loc_selector_wired", true)
		var cb_sel := func(index: int) -> void:
			if index >= 0 and index < LOCALES.size():
				set_locale(LOCALES[index], true)
		opt.item_selected.connect(cb_sel)
		var cb_sync := func(new_locale: String) -> void:
			if opt == null or not is_instance_valid(opt):
				return
			var idx := LOCALES.find(new_locale)
			if idx >= 0 and opt.selected != idx:
				opt.select(idx)
		locale_changed.connect(cb_sync)
		opt.tree_exiting.connect(func() -> void:
			if locale_changed.is_connected(cb_sync):
				locale_changed.disconnect(cb_sync)
		)
