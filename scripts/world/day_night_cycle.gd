extends Node
## One world tint per shared canvas. HUD layers remain unaffected.
const CYCLE_SECONDS := 240.0
const EXPEDITION_NIGHT_SECONDS := 165.0 # Stable midnight palette.
const EXPEDITION_MORNING_SECONDS := 0.0 # Start the next day at 06:00.
const DAY := Color.WHITE
const SUNSET := Color(1.0,0.77,0.53)
const NIGHT := Color(0.38,0.48,0.76)
const DAWN := Color(0.94,0.68,0.64)
var elapsed := 0.0
var darkness := 0.0
var phase_name := "Day"
var canvas: CanvasModulate
var tick := 0.0

func _ready() -> void:
	canvas=CanvasModulate.new()
	canvas.name="WorldDaylight"
	add_child(canvas)
	set_elapsed(elapsed)

func advance(delta: float) -> bool:
	elapsed=fposmod(elapsed+delta,CYCLE_SECONDS)
	tick+=delta
	if tick<0.05: return false
	tick=0.0
	refresh()
	return true

# Expedition-only clock: advance more slowly within the actual night
# window. Very long battles wrap within night rather than showing dawn.
func advance_night(delta: float) -> bool:
	elapsed=150.0+fposmod(elapsed-150.0+delta*0.15,60.0)
	tick+=delta
	if tick<0.05:return false
	tick=0.0
	refresh()
	return true

func set_elapsed(seconds: float) -> void:
	elapsed=fposmod(seconds,CYCLE_SECONDS)
	refresh()

func refresh() -> void:
	var tint:=DAY
	if elapsed<120.0:
		phase_name="Day"
		darkness=0.0
	elif elapsed<150.0:
		phase_name="Dusk"
		var t:=smoothstep(120.0,150.0,elapsed)
		tint=DAY.lerp(SUNSET,smoothstep(0.0,0.48,t)).lerp(NIGHT,smoothstep(0.48,1.0,t))
		darkness=t
	elif elapsed<210.0:
		phase_name="Night"
		tint=NIGHT
		darkness=1.0
	else:
		phase_name="Dawn"
		var t:=smoothstep(210.0,240.0,elapsed)
		tint=NIGHT.lerp(DAWN,smoothstep(0.0,0.48,t)).lerp(DAY,smoothstep(0.48,1.0,t))
		darkness=1.0-t
	if is_instance_valid(canvas): canvas.color=tint

func clock_text() -> String:
	var minutes:=int(360.0+elapsed/CYCLE_SECONDS*1440.0)%1440
	return "%s  %02d:%02d" % [phase_name,minutes/60,minutes%60]
