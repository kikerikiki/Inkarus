## Extends the [RichTextLabel] by a [member raw_text] property, which
## allows you to enter text with named custom colors like
## [codeblock]
## Hello [color=cimain]world[/color]
## [/codeblock]
## where [code]cimain[/code] is a CI-color or a custom color you have
## added to the [CI] static class for your project.[br]
## The [code]raw_text[/code] will be parsed automatically and is available
## live in the editor as well as at runtime.
@tool
@icon("res://addons/coldrock-theme/assets/icons/sprCIRichTextLabel.png")
class_name CIRichTextLabel
extends RichTextLabel

## Contains the raw (not resolved) bbcode text of the control.[br]
## At designtime you should always set the text to be displayed here,
## and not in the [code]text[/code] property.[br]
## It gets translated through the bbcode interpreter which replaces
## your custom color names with the hex values and it puts the result
## in the [code]text[/code] property for you.
@export_multiline var raw_text: String = "":
	set(v):
		raw_text = tr(v)
		_update_display()

## Automatically open URLs (i.e. meta tags that start with "http") when clicked.
@export var url_auto_open:bool = true:
	set(v):
		if not v and meta_clicked.is_connected(_on_meta_clicked):
			meta_clicked.disconnect(_on_meta_clicked)
		elif v and not meta_clicked.is_connected(_on_meta_clicked):
			meta_clicked.connect(_on_meta_clicked)

func _init() -> void:
	fit_content = true


func _ready() -> void:
	bbcode_enabled = true # That's the whole purpose of this control
	if url_auto_open and not meta_clicked.is_connected(_on_meta_clicked):
		meta_clicked.connect(_on_meta_clicked)
	_update_display()


func _update_display() -> void:
	text = CI._process_bbcode(raw_text)


func _on_meta_clicked(meta:Variant) -> void:
	var url := str(meta)
	if url.begins_with("http"):
		OS.shell_open(url)
