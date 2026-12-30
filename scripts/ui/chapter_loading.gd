extends CanvasLayer
## This screen lives on the SceneTree root, not in the kingdom that is reloaded.
const NUMBERS=["I","II","III","IV","V","VI","VII","VIII","IX","X"]
const TITLES=["The Lost Princess","Build the Kingdom","The Goblin Threat","Secrets of the Forest","Mountain of Iron","The Last Dragon","The Broken Alliance","The Traitor's Shadow","The Final Siege","The United Kingdoms"]
@onready var backdrop:TextureRect=$Root/Backdrop
@onready var heading:Label=$Root/Contents/Details/Heading
@onready var chapter_title:Label=$Root/Contents/Details/ChapterTitle
@onready var status:Label=$Root/Contents/Details/Status

func setup(chapter:int,continuing:bool=false)->void:
	var index:=clampi(chapter-1,0,9)
	backdrop.texture=load("res://assets/cinematic/chapters/backgrounds/chapter_%02d.png"%(index+1))
	heading.text="Loading checkpoint" if continuing else "Loading Chapter "+NUMBERS[index]
	chapter_title.text="KINGDOM SIEGE" if continuing else TITLES[index]
	status.text="Preparing your saved kingdom…" if continuing else "Preparing the kingdom…"

func _input(_event:InputEvent)->void:
	# No button, Escape, or gameplay input passes through during the transition.
	get_viewport().set_input_as_handled()

func finish()->void:
	set_process_input(false)
	$Root.hide()
	queue_free()
