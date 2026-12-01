class_name SketchEntry
extends Resource
## One journal entry: a landmark, creature or plant that can be sketched.
## Player-facing text is stored as translation keys (i18n/strings.csv).

@export var id: StringName
@export var kind: Journal.Kind = Journal.Kind.LANDMARK
@export var name_key: String
## Scientific name; not translated.
@export var latin_name: String
@export var status_key: String
@export var text_key: String
## Main landmarks are required to finish the map.
@export var is_main := false
## Where the facts on this page come from (required for real species and places).
@export var source_url: String
@export var verified := false


func display_name() -> String:
	return String(TranslationServer.translate(name_key)) if name_key != "" else String(id)
