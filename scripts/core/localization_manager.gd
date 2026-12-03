extends Node
## Autoload `Loc`: Gerenciador global de localização (8 idiomas, Inglês `en` como padrão).
## Mantém todos os IDs internos/saves intactos e traduz a UI ao vivo sem dupla tradução.

signal locale_changed(new_locale: String)

const _I18nUI = preload("res://scripts/core/i18n/i18n_ui.gd")
const _I18nTutorial = preload("res://scripts/core/i18n/i18n_tutorial.gd")
const _I18nData = preload("res://scripts/core/i18n/i18n_data.gd")
const _I18nPhrases = preload("res://scripts/core/i18n/i18n_phrases.gd")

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
var _replacements: Array = [] # Array of [src_pt: String, dst: String], sorted longest-first
var _cache: Dictionary = {}
var _sweep_accum: float = 0.0
var _dirty_tree: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_saved_locale()
	if get_tree() != null:
		get_tree().node_added.connect(_on_node_added)
		call_deferred("refresh_all_ui")


func _process(delta: float) -> void:
	_sweep_accum += delta
	if _dirty_tree or _sweep_accum >= 0.14:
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
	_replacements.clear()
	if locale == "pt_BR":
		return
	var idx: int = int(LOCALE_IDX.get(locale, 0))
	var rep_map: Dictionary = {}

	for src_dict in [_I18nUI.ENTRIES, _I18nTutorial.ENTRIES, _I18nData.ENTRIES]:
		for k in src_dict:
			var arr: Array = src_dict[k]
			if idx < arr.size():
				var val := String(arr[idx])
				_exact[String(k)] = val
				# Adiciona entidades curtas/médias de I18nData para tradução composta (ex: "Espada Longa (x2)")
				if src_dict == _I18nData.ENTRIES and String(k).length() >= 4 and String(k).length() <= 38:
					rep_map[String(k)] = val

	for pair in _I18nPhrases.PHRASES:
		var k := String(pair[0])
		var arr: Array = pair[1]
		if idx < arr.size():
			var val := String(arr[idx])
			if not _exact.has(k):
				_exact[k] = val
			rep_map[k] = val

	# Adiciona também rótulos curtos de UI muito frequentes dentro de textos dinâmicos
	for k_ui in ["Cidade", "Taverna", "Santuário", "Mercador", "Ferreiro", "Catedral", "Cemitério", "Mochila", "Equipamentos", "Essências", "Inventário", "Boatos", "Negociar", "Fechar", "Voltar", "Ligado", "Desligado"]:
		if _exact.has(k_ui) and not rep_map.has(k_ui):
			rep_map[k_ui] = String(_exact[k_ui])

	var items: Array = []
	for k in rep_map:
		var ks := String(k)
		var vs := String(rep_map[k])
		if ks != vs:
			items.append([ks, vs])
	items.sort_custom(func(a: Array, b: Array) -> bool:
		return String(a[0]).length() > String(b[0]).length()
	)
	_replacements = items


func t(src: String) -> String:
	if locale == "pt_BR" or src.is_empty():
		return src
	if _cache.has(src):
		return String(_cache[src])
	var res := _translate_uncached(src)
	if _cache.size() < 4096:
		_cache[src] = res
	return res


func _translate_uncached(src: String) -> String:
	if _exact.has(src):
		return String(_exact[src])

	# Tenta correspondência exata ignorando espaços nas pontas
	var trimmed := src.strip_edges()
	if trimmed != src and _exact.has(trimmed):
		var lead_len := src.find(trimmed)
		var lead := src.substr(0, lead_len) if lead_len > 0 else ""
		var trail := src.substr(lead_len + trimmed.length()) if lead_len >= 0 else ""
		return lead + String(_exact[trimmed]) + trail

	# Texto multilinha: traduz linha por linha
	if src.contains("\n"):
		var lines := src.split("\n")
		var out_lines := PackedStringArray()
		for ln in lines:
			out_lines.append(_translate_single_line(ln))
		return "\n".join(out_lines)

	return _translate_single_line(src)


func _translate_single_line(line: String) -> String:
	if line.is_empty():
		return line
	if _exact.has(line):
		return String(_exact[line])
	var trm := line.strip_edges()
	if trm != line and _exact.has(trm):
		var l_idx := line.find(trm)
		var lead := line.substr(0, l_idx) if l_idx > 0 else ""
		var trail := line.substr(l_idx + trm.length()) if l_idx >= 0 else ""
		return lead + String(_exact[trm]) + trail

	# Decomposição por separadores comuns de HUD/rodapé ("  ·  ", " · ", " | ")
	for sep in ["  ·  ", " · ", " | "]:
		if line.contains(sep):
			var parts := line.split(sep)
			var out_parts := PackedStringArray()
			for p in parts:
				out_parts.append(_translate_fragment(p))
			return sep.join(out_parts)

	return _translate_fragment(line)


func _translate_fragment(frag: String) -> String:
	if frag.is_empty():
		return frag
	if _exact.has(frag):
		return String(_exact[frag])
	var trm := frag.strip_edges()
	if trm != frag and _exact.has(trm):
		var l_idx := frag.find(trm)
		var lead := frag.substr(0, l_idx) if l_idx > 0 else ""
		var trail := frag.substr(l_idx + trm.length()) if l_idx >= 0 else ""
		return lead + String(_exact[trm]) + trail

	var out := frag
	for pair in _replacements:
		var k: String = pair[0]
		if out.contains(k):
			out = out.replace(k, String(pair[1]))
	return out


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
		# Novo nó ou texto alterado dinamicamente pelo código do jogo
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
