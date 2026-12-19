extends RefCounted
## QA-only measured merchandise transaction ledger, independent of player
## stock, cash, supplier rules and schema 21. A staged actual-model layout
## must succeed before any new immutable revision is published.
const Trial = preload("res://scripts/retail_asset_trial.gd")
const PREFIX: String="user://lcg_p05_qa_measured_retail_"
const MAX_REVISION: int=16
const BUY: Array[int]=[12,8]
const SALE: Array[int]=[18,12]

var state: Dictionary={}
var stage: Node3D=null
var shop: Node=null
var slot: int=-1

static func _path(revision: int) -> String:
    return PREFIX+str(revision)+".json"

static func _number(value: Variant, low: int, high: int) -> bool:
    return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and float(value)>=low and float(value)<=high

static func decode(raw: Variant) -> Dictionary:
    if not raw is Dictionary or raw.size()!=5 or not _number(raw.get("schema"),1,1) or not _number(raw.get("revision"),0,MAX_REVISION) or not _number(raw.get("cash"),0,999999) or not _number(raw.get("next_id"),0,999999) or not raw.get("units") is Array:
        return {}
    var units: Array=[]
    var seen: Dictionary={}
    var next_id: int=int(raw["next_id"])
    if raw["units"].size()>12:
        return {}
    for item in raw["units"]:
        if not item is Dictionary or item.size()!=2 or not _number(item.get("id"),0,999999) or not _number(item.get("kind"),0,1):
            return {}
        var id: int=int(item["id"])
        if id>=next_id or seen.has(id):
            return {}
        seen[id]=true
        units.append({"id":id,"kind":int(item["kind"])})
    return {"schema":1,"revision":int(raw["revision"]),"cash":int(raw["cash"]),"next_id":next_id,"units":units}

# A syntactically valid record is not necessarily a valid transaction.
# Verify exact append/remove identity and one price movement per revision.
static func valid_transition(before: Dictionary, after: Dictionary) -> bool:
    if decode(before)!=before or decode(after)!=after:
        return false
    if int(after["revision"])!=int(before["revision"])+1:
        return false
    var old_units: Array=before["units"]
    var new_units: Array=after["units"]
    if new_units.size()==old_units.size()+1:
        var added: Dictionary=new_units[-1]
        var expected: Array=old_units.duplicate(true)
        expected.append({"id":int(before["next_id"]),"kind":int(added["kind"])})
        return new_units==expected and int(after["next_id"])==int(before["next_id"])+1 and int(after["cash"])==int(before["cash"])-BUY[int(added["kind"])]
    if new_units.size()==old_units.size()-1:
        if int(after["next_id"])!=int(before["next_id"]):
            return false
        for i in range(old_units.size()):
            var expected: Array=old_units.duplicate(true)
            var removed: Dictionary=expected.pop_at(i)
            if expected==new_units and int(after["cash"])==int(before["cash"])+SALE[int(removed["kind"])]:
                return true
    return false

static func _opening_record() -> Dictionary:
    var units: Array=[]
    for id in range(7):
        units.append({"id":id,"kind":0 if id<4 else 1})
    return {"schema":1,"revision":0,"cash":100,"next_id":7,"units":units}

static func latest() -> Dictionary:
    var result: Dictionary={}
    var gap: bool=false
    for revision in range(MAX_REVISION+1):
        var path: String=_path(revision)
        if not FileAccess.file_exists(path):
            gap=true
            continue
        if gap:
            return {}
        var decoded: Dictionary=decode(JSON.parse_string(FileAccess.get_file_as_string(path)))
        if decoded.is_empty() or int(decoded["revision"])!=revision:
            return {}
        if revision==0:
            if decoded!=_opening_record():
                return {}
        elif not valid_transition(result,decoded):
            return {}
        result=decoded
    return result

static func _has_history() -> bool:
    for revision in range(MAX_REVISION+1):
        if FileAccess.file_exists(_path(revision)):
            return true
    return false

static func clean_qa(target: Node) -> bool:
    if not is_instance_valid(target) or not bool(target.get("qa_mode")) or target.is_processing() or target.is_physics_processing():
        return false
    for revision in range(MAX_REVISION+1):
        for suffix in ["",".draft"]:
            var path: String=_path(revision)+suffix
            if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path))!=OK:
                return false
    return true

func _allowed() -> bool:
    if not is_instance_valid(shop) or not bool(shop.get("qa_mode")) or shop.is_processing() or shop.is_physics_processing():
        return false
    var shelves: Array=shop.get("shelves")
    return slot>=0 and slot<shelves.size() and int(shop.call("_shelf_inventory_count",slot))==0

func _publish(candidate: Dictionary, fail_before_publish: bool) -> bool:
    if not _allowed() or decode(candidate)!=candidate:
        return false
    var revision: int=candidate["revision"]
    var previous: Dictionary=latest()
    if revision==0:
        if _has_history() or not state.is_empty() or candidate!=_opening_record():
            return false
    elif previous.is_empty() or previous!=state or not valid_transition(state,candidate):
        return false
    var path: String=_path(revision)
    var draft: String=path+".draft"
    if FileAccess.file_exists(path):
        return false
    var file: FileAccess=FileAccess.open(draft,FileAccess.WRITE)
    if file==null:
        return false
    file.store_string(JSON.stringify(candidate))
    file.flush()
    file.close()
    if decode(JSON.parse_string(FileAccess.get_file_as_string(draft)))!=candidate or fail_before_publish:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(draft))
        return false
    # New revision path must not already exist; old revisions stay readable.
    # A draft is never a committed recovery candidate.
    var code: int=DirAccess.rename_absolute(ProjectSettings.globalize_path(draft),ProjectSettings.globalize_path(path))
    if code!=OK:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(draft))
        return false
    return true

func _swap(candidate: Dictionary, prepared: Dictionary) -> void:
    if is_instance_valid(stage):
        stage.free()
    stage=prepared["stage"]
    var fixture: Node3D=(shop.get("shelves") as Array)[slot]
    fixture.add_child(stage)
    state=candidate.duplicate(true)

func _stage_commit(candidate: Dictionary, fail_before_publish: bool=false) -> Dictionary:
    if not _allowed() or decode(candidate)!=candidate:
        return {"ok":false,"reason":"invalid_session"}
    var prepared: Dictionary=Trial.build(shop,slot,candidate["units"],false)
    if not bool(prepared.get("ok",false)):
        return prepared
    if not _publish(candidate,fail_before_publish):
        (prepared["stage"] as Node3D).free()
        return {"ok":false,"reason":"publication_failed"}
    _swap(candidate,prepared)
    return {"ok":true,"units":state["units"].size(),"revision":state["revision"],"cash":state["cash"],"metrics":prepared["metrics"]}

func begin(target: Node, shelf: int) -> Dictionary:
    if not state.is_empty() or is_instance_valid(stage):
        return {"ok":false,"reason":"active_session"}
    shop=target
    slot=shelf
    if not _allowed() or _has_history():
        return {"ok":false,"reason":"session_unavailable"}
    var fixture: Node3D=(shop.get("shelves") as Array)[slot]
    if fixture.has_node(Trial.STAGE_NAME):
        return {"ok":false,"reason":"fixture_in_use"}
    # Developer fixture endowment, not player inventory or cash.
    return _stage_commit(_opening_record())

func buy(kind: int, fail_before_publish: bool=false) -> Dictionary:
    if not _allowed() or state.is_empty() or not is_instance_valid(stage) or kind not in [0,1] or int(state["cash"])<BUY[kind]:
        return {"ok":false,"reason":"purchase_blocked"}
    var candidate: Dictionary=state.duplicate(true)
    candidate["revision"]=int(candidate["revision"])+1
    candidate["cash"]=int(candidate["cash"])-BUY[kind]
    candidate["units"].append({"id":int(candidate["next_id"]),"kind":kind})
    candidate["next_id"]=int(candidate["next_id"])+1
    return _stage_commit(candidate,fail_before_publish)

func sell(id: int, fail_before_publish: bool=false) -> Dictionary:
    if not _allowed() or state.is_empty() or not is_instance_valid(stage):
        return {"ok":false,"reason":"sale_blocked"}
    var candidate: Dictionary=state.duplicate(true)
    for index in range(candidate["units"].size()):
        var item: Dictionary=candidate["units"][index]
        if int(item["id"])==id:
            candidate["units"].remove_at(index)
            candidate["revision"]=int(candidate["revision"])+1
            candidate["cash"]=int(candidate["cash"])+SALE[int(item["kind"])]
            return _stage_commit(candidate,fail_before_publish)
    return {"ok":false,"reason":"unknown_unit"}

func restore(target: Node, shelf: int) -> Dictionary:
    if not state.is_empty() or is_instance_valid(stage):
        return {"ok":false,"reason":"active_session"}
    shop=target
    slot=shelf
    if not _allowed():
        return {"ok":false,"reason":"session_unavailable"}
    var fixture: Node3D=(shop.get("shelves") as Array)[slot]
    if fixture.has_node(Trial.STAGE_NAME):
        return {"ok":false,"reason":"fixture_in_use"}
    var candidate: Dictionary=latest()
    if candidate.is_empty():
        return {"ok":false,"reason":"invalid_history"}
    var prepared: Dictionary=Trial.build(shop,slot,candidate["units"],false)
    if not bool(prepared.get("ok",false)):
        return prepared
    _swap(candidate,prepared)
    return {"ok":true,"units":state["units"].size(),"cash":state["cash"],"metrics":prepared["metrics"]}

func close() -> void:
    if is_instance_valid(stage):
        stage.free()
    stage=null
    state={}
    shop=null
    slot=-1
