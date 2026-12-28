extends Control

@onready var title_label: Label = $Center/Panel/VBox/TitleLabel
@onready var desc_label: Label = $Center/Panel/VBox/DescLabel


func setup(screen_title: String, description: String) -> void:
	title_label.text = screen_title
	desc_label.text = description
