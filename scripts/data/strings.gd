extends Node

signal language_changed(lang_code: String)

const _StringsDict := preload("res://scripts/data/strings_dict.gd")

const TRANSLATIONS := [
	"res://assets/data/strings.en.translation",
	"res://assets/data/strings.zh.translation",
]

const SUPPORTED_LOCALES := ["en", "id", "zh"]
const EN_LOCALE := "en"
const ZH_LOCALE := "zh"

var ascii_fallback := true
var current_language: String = "en"

func _ready() -> void:
	reload()

func reload() -> void:
	for path in TRANSLATIONS:
		if not ResourceLoader.exists(path):
			continue
		var translation: Translation = load(path)
		if translation != null:
			TranslationServer.add_translation(translation)
	apply_locale()

func apply_locale() -> void:
	var save: Node = get_node_or_null("/root/SaveGame")
	var saved_lang: String = current_language
	if save != null:
		saved_lang = str(save.call("get_setting", "language", "en"))
	if not SUPPORTED_LOCALES.has(saved_lang):
		saved_lang = EN_LOCALE
	current_language = saved_lang
	ascii_fallback = (current_language != ZH_LOCALE)
	TranslationServer.set_locale(current_language)

func set_language(code: String) -> void:
	var target: String = code if SUPPORTED_LOCALES.has(code) else EN_LOCALE
	var changed: bool = (target != current_language)
	current_language = target
	ascii_fallback = (current_language != ZH_LOCALE)
	var save: Node = get_node_or_null("/root/SaveGame")
	if save != null:
		save.call("set_setting", "language", target)
	TranslationServer.set_locale(current_language)
	if changed:
		language_changed.emit(current_language)

func get_language() -> String:
	return current_language

func set_ascii_fallback(enabled: bool) -> void:
	ascii_fallback = enabled
	set_language(EN_LOCALE if enabled else ZH_LOCALE)

func has(key: String) -> bool:
	if _StringsDict.lookup(current_language, key) != "":
		return true
	if _StringsDict.lookup(EN_LOCALE, key) != "":
		return true
	return TranslationServer.translate(key) != key

func t(key: String, fallback: String = "", args: Array = []) -> String:
	var value: String = _StringsDict.lookup(current_language, key)
	if value == "":
		value = _StringsDict.lookup(EN_LOCALE, key)
	if value == "":
		var ts_val: String = TranslationServer.translate(key)
		if ts_val != "" and ts_val != key:
			value = ts_val
	if value == "":
		value = fallback if fallback != "" else key
	if not args.is_empty():
		return _StringsDict.format_text(value, args)
	return value

func text(key: String, fallback: String = "") -> String:
	return t(key, fallback)
