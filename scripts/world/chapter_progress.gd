extends RefCounted
## Permanent, monotonic chapter progress. Old per-chapter snapshots never
## unlock chapters simply by existing on disk.
const DEFAULT_PATH="user://kingdom_siege_campaign_v21_progress.save"
var save_path:String=DEFAULT_PATH
var highest_completed:=0
var dirty:=false

func load_progress()->void:
	highest_completed=0
	dirty=false
	var file:=FileAccess.open(save_path,FileAccess.READ)
	if file==null:return
	var data:Variant=file.get_var(false)
	file.close()
	if data is Dictionary and int(data.get("version",0))==1:
		highest_completed=clampi(int(data.get("completed",0)),0,10)

func is_unlocked(number:int)->bool:
	return number>=1 and number<=mini(10,highest_completed+1)

func is_completed(number:int)->bool:
	return number>=1 and number<=highest_completed

func mark_completed(number:int)->bool:
	if number<=highest_completed:return false
	# Only a contiguous, currently unlocked chapter can advance the record.
	if number!=highest_completed+1 or number>10:return false
	highest_completed=number
	dirty=true
	persist()
	return true

func merge_completed(completed:int)->void:
	completed=clampi(completed,0,10)
	if completed<=highest_completed:return
	highest_completed=completed
	dirty=true
	persist()

func persist()->bool:
	if not dirty:return true
	var temp:=save_path+".tmp"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	file.store_var({"version":1,"completed":highest_completed})
	file.flush()
	file.close()
	var error:=DirAccess.rename_absolute(temp,save_path)
	if error!=OK:return false
	dirty=false
	return true

func completed_from_checkpoint(data:Dictionary)->int:
	# V19 saves carry the explicit permanent record, including when replaying.
	if data.has("story_progress_completed"):
		return clampi(int(data.story_progress_completed),0,10)
	# A normal pre-V19 Continue checkpoint is grandfathered in. Arbitrary
	# per-chapter files are deliberately not scanned for unlocks.
	if int(data.get("format",0))!=1:return 0
	if not bool(data.get("chapter_one_complete",true)):return 0
	if not bool(data.get("tutorial_done",false)):return 1
	var story:Dictionary=data.get("campaign",{})
	if bool(story.get("epilogue_seen",false)):return 10
	var next:=int(story.get("next_chapter",1))
	if int(story.get("version",1))<2 and next>=6:next=8
	return clampi(next+1,2,9)

func import_continue_checkpoint(path:String)->void:
	if not FileAccess.file_exists(path):return
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:return
	var data:Variant=file.get_var(false)
	file.close()
	if data is Dictionary and int(data.get("format",0))==1 and data.has("story_progress_completed"):
		merge_completed(int(data.story_progress_completed))
