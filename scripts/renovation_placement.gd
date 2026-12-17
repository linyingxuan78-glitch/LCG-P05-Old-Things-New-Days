extends RefCounted
## DEV149: isolated placement foundation. Fixture grid dimensions are NOT
## measured shop geometry. No scene nodes, navigation, prices or player input.
## Owned acquisition records stay immutable and inventory-only for DEV148.
const Ownership = preload("res://scripts/renovation_ownership.gd")
const Catalog = preload("res://scripts/renovation_catalog.gd")
const KEY: String = "renovation_placement_qa"
const QA_PATH: String = "user://lcg_p05_qa_dev149_placement.json"
const SCHEMA: int = 1
const CALIBRATED_SCHEMA: int = 2
const MAX_CALIBRATED: int = 16
const PLAYER_PLACEMENT_ENABLED: bool = false
const MAX_PLACED: int = 144
# Explicit test-only footprints. Top-left anchor, quarter turns 0..3.
const FOOTPRINTS = {
    "DeskLamp": Vector2i(1, 2),
    "DeskBooks": Vector2i(2, 1),
    "EntryPlantStand": Vector2i(2, 2),
    "EntryPlant": Vector2i(1, 1),
    "ReadingFloorLamp": Vector2i(1, 1),
    "ReadingChair": Vector2i(2, 3),
    "KeepsakeBearDecor": Vector2i(1, 1),
    "BotanicalTablePlant": Vector2i(1, 2)
}
const ZONES = {
    "fixture_floor": {"surface": "Floor", "size": Vector2i(12, 10), "blocked": [Rect2i(4, 0, 3, 10), Rect2i(0, 0, 2, 2)]},
    "fixture_table": {"surface": "Tabletop", "size": Vector2i(6, 4), "blocked": [Rect2i(0, 0, 2, 1)]}
}

static func fail(reason: String) -> Dictionary:
    return {"ok": false, "reason": reason}

static func empty_state() -> Dictionary:
    return {"schema": SCHEMA, "records": []}

static func is_fixture_file(path: String) -> bool:
    return path == QA_PATH or path == QA_PATH + ".pending" or path == QA_PATH + ".bak" or path == QA_PATH + ".draft"

static func player_eligibility() -> Dictionary:
    return fail("player_placement_disabled")

# Rectangles in distinct fixture support planes do not intersect. A
# quarter-turn changes the footprint, not the immutable acquisition data.
static func footprint_for(catalog_id: String, zone_id: String, x: Variant, z: Variant, turn: Variant) -> Dictionary:
    var entry: Dictionary = Catalog.lookup(catalog_id)
    if entry.is_empty() or not FOOTPRINTS.has(catalog_id):
        return fail("unknown_footprint")
    if not ZONES.has(zone_id):
        return fail("unknown_zone")
    var zone: Dictionary = ZONES[zone_id]
    if entry.get("surface") != zone["surface"]:
        return fail("incompatible_surface")
    if not Ownership._integer(x, 0, 12) or not Ownership._integer(z, 0, 10) or not Ownership._integer(turn, 0, 3):
        return fail("invalid_pose")
    var dimensions: Vector2i = FOOTPRINTS[catalog_id]
    if int(turn) % 2 == 1:
        dimensions = Vector2i(dimensions.y, dimensions.x)
    var rect: Rect2i = Rect2i(Vector2i(int(x), int(z)), dimensions)
    var limit: Vector2i = zone["size"]
    if rect.end.x > limit.x or rect.end.y > limit.y:
        return fail("outside_zone")
    for raw in zone["blocked"]:
        var obstacle: Rect2i = raw
        if obstacle.intersects(rect):
            return fail("protected_space")
    return {"ok": true, "rect": rect}

# Only the QA namespace has placement records. Unknown fields, duplicate
# IDs, incompatible surfaces, unowned objects and invalid poses fail closed.
# JSON whole floats normalize to exact integers; no Vector2i is persisted.
static func decode(payload: Dictionary) -> Dictionary:
    if not Ownership._integer(payload.get("version"), 21, 21) or not Ownership._integer(payload.get("day"), 1):
        return fail("invalid_version_or_day")
    var owned: Dictionary = Ownership.decode_live_payload(payload)
    if not bool(owned.get("ok", false)):
        return fail("invalid_ownership")
    if not payload.has(KEY):
        return {"ok": true, "legacy": true, "state": empty_state()}
    if not payload[KEY] is Dictionary:
        return fail("invalid_section")
    var section: Dictionary = payload[KEY]
    if Ownership._integer(section.get("schema"),CALIBRATED_SCHEMA,CALIBRATED_SCHEMA):
        return _decode_calibrated(section,owned["state"])
    if not Ownership._exact_keys(section, ["schema", "records"]) or not Ownership._integer(section.get("schema"), SCHEMA, SCHEMA) or not section.get("records") is Array:
        return fail("invalid_schema")
    if (section["records"] as Array).size() > MAX_PLACED:
        return fail("capacity_exceeded")
    var owners: Dictionary = {}
    for record in owned["state"]["records"]:
        owners[int(record["instance_id"])] = str(record["catalog_id"])
    var seen: Dictionary = {}
    var footprints: Array[Dictionary] = []
    var records: Array[Dictionary] = []
    for raw in section["records"]:
        if not raw is Dictionary:
            return fail("invalid_record")
        var record: Dictionary = raw
        if not Ownership._exact_keys(record, ["instance_id", "zone", "x", "z", "turn"]) or not Ownership._integer(record.get("instance_id"), 1) or not record.get("zone") is String:
            return fail("invalid_record_fields")
        var id: int = int(record["instance_id"])
        if not owners.has(id):
            return fail("unowned_instance")
        if seen.has(id):
            return fail("duplicate_placement")
        var zone_id: String = record["zone"]
        var shape: Dictionary = footprint_for(str(owners[id]), zone_id, record["x"], record["z"], record["turn"])
        if not bool(shape.get("ok", false)):
            return shape
        var rect: Rect2i = shape["rect"]
        for other in footprints:
            var other_rect: Rect2i = other["rect"]
            if other["zone"] == zone_id and other_rect.intersects(rect):
                return fail("occupied_space")
        footprints.append({"zone": zone_id, "rect": rect})
        seen[id] = true
        records.append({"instance_id": id, "zone": zone_id, "x": int(record["x"]), "z": int(record["z"]), "turn": int(record["turn"])})
    return {"ok": true, "legacy": false, "state": {"schema": SCHEMA, "records": records}}

# Pure stage operations. Replacing a pose removes the old footprint from
# the candidate before validation, never from the input. Failed moves leave
# the old pose intact. The existing guarded save writer owns publication.
static func stage_pose(payload: Dictionary, instance_id: Variant, zone_id: String, x: Variant, z: Variant, turn: Variant, qa_enabled: bool) -> Dictionary:
    if not qa_enabled:
        return fail("qa_disabled")
    if not Ownership._integer(instance_id, 1):
        return fail("invalid_instance_id")
    var decoded: Dictionary = decode(payload)
    if not bool(decoded.get("ok", false)):
        return decoded
    var state: Dictionary = decoded["state"]
    if int(state["schema"])!=SCHEMA:
        return fail("wrong_placement_schema")
    var id: int = int(instance_id)
    var pose: Dictionary = {"instance_id": id, "zone": zone_id, "x": x, "z": z, "turn": turn}
    var found: bool = false
    for i in range(state["records"].size()):
        if int(state["records"][i]["instance_id"]) == id:
            state["records"][i] = pose
            found = true
            break
    if not found:
        state["records"].append(pose)
    var staged: Dictionary = payload.duplicate(true)
    staged[KEY] = state
    var checked: Dictionary = decode(staged)
    if not bool(checked.get("ok", false)):
        return checked
    staged[KEY] = checked["state"]
    return {"ok": true, "payload": staged}

static func stage_retract(payload: Dictionary, instance_id: Variant, qa_enabled: bool) -> Dictionary:
    if not qa_enabled:
        return fail("qa_disabled")
    if not Ownership._integer(instance_id, 1):
        return fail("invalid_instance_id")
    var decoded: Dictionary = decode(payload)
    if not bool(decoded.get("ok", false)):
        return decoded
    var state: Dictionary = decoded["state"]
    if int(state["schema"])!=SCHEMA:
        return fail("wrong_placement_schema")
    for i in range(state["records"].size()):
        if int(state["records"][i]["instance_id"]) == int(instance_id):
            state["records"].remove_at(i)
            var staged: Dictionary = payload.duplicate(true)
            staged[KEY] = state
            return {"ok": true, "payload": staged}
    return fail("not_placed")

# Schema 2 stores actual calibrated poses and explicit owned support IDs.
# Structural decoding is not geometry approval; the controller must validate
# current world/route/physics/mesh contact before showing or publishing.
static func calibrated_empty_state() -> Dictionary:
    return {"schema":CALIBRATED_SCHEMA,"records":[]}

static func _coordinate(value: Variant) -> bool:
    return (value is int or value is float) and is_finite(float(value)) and absf(float(value))<=20.0

static func _decode_calibrated(section: Dictionary,owned: Dictionary) -> Dictionary:
    if not Ownership._exact_keys(section,["schema","records"]) or not section.get("records") is Array or section["records"].size()>MAX_CALIBRATED:
        return fail("invalid_calibrated_section")
    var owners: Dictionary={}
    for item in owned["records"]:
        owners[int(item["instance_id"])]=str(item["catalog_id"])
    var placed: Dictionary={}
    var records: Array[Dictionary]=[]
    for raw in section["records"]:
        if not raw is Dictionary or not Ownership._exact_keys(raw,["instance_id","x","z","turn","support_id"]):
            return fail("invalid_calibrated_fields")
        if not Ownership._integer(raw.get("instance_id"),1) or not Ownership._integer(raw.get("support_id"),0) or not Ownership._integer(raw.get("turn"),0,3) or not _coordinate(raw.get("x")) or not _coordinate(raw.get("z")):
            return fail("invalid_calibrated_pose")
        var id: int=int(raw["instance_id"])
        var support: int=int(raw["support_id"])
        if not owners.has(id) or placed.has(id):
            return fail("unowned_or_duplicate_instance")
        var catalog_id: String=owners[id]
        var entry: Dictionary=Catalog.lookup(catalog_id)
        if entry["surface"]=="Floor":
            if support!=0:
                return fail("floor_support_forbidden")
        elif support==0 or not placed.has(support) or placed[support]!="EntryPlantStand":
            return fail("missing_table_support")
        placed[id]=catalog_id
        records.append({"instance_id":id,"x":float(raw["x"]),"z":float(raw["z"]),"turn":int(raw["turn"]),"support_id":support})
    return {"ok":true,"legacy":false,"state":{"schema":CALIBRATED_SCHEMA,"records":records}}

static func calibrated_requests(payload: Dictionary) -> Dictionary:
    var decoded: Dictionary=decode(payload)
    if not bool(decoded.get("ok",false)):
        return decoded
    if int(decoded["state"]["schema"])!=CALIBRATED_SCHEMA:
        return fail("wrong_placement_schema")
    var owners: Dictionary={}
    for item in Ownership.decode_live_payload(payload)["state"]["records"]:
        owners[int(item["instance_id"])]=str(item["catalog_id"])
    var requests: Array=[]
    for item in decoded["state"]["records"]:
        var id: int=item["instance_id"]
        var support: int=item["support_id"]
        requests.append({"key":str(id),"id":owners[id],"centre":Vector2(item["x"],item["z"]),"turn":item["turn"],"support":"" if support==0 else str(support)})
    return {"ok":true,"requests":requests}

static func stage_calibrated(payload: Dictionary,instance_id: int,centre: Vector2,turn: int,support: int,retract: bool,explicit_qa: bool) -> Dictionary:
    if not explicit_qa:
        return fail("qa_disabled")
    if instance_id<=0:
        return fail("invalid_instance_id")
    var decoded: Dictionary=decode(payload)
    if not bool(decoded.get("ok",false)):
        return decoded
    var state: Dictionary=decoded["state"]
    if int(state["schema"])!=CALIBRATED_SCHEMA:
        return fail("wrong_placement_schema")
    var records: Array=state["records"]
    var index: int=-1
    for i in range(records.size()):
        if int(records[i]["instance_id"])==instance_id:
            index=i
        # Explicit policy: no support relocation/removal with dependents.
        if int(records[i]["support_id"])==instance_id:
            return fail("support_has_dependents")
    if retract:
        if index<0:
            return fail("not_placed")
        records.remove_at(index)
    else:
        var record: Dictionary={"instance_id":instance_id,"x":centre.x,"z":centre.y,"turn":turn,"support_id":support}
        if index<0:
            records.append(record)
        else:
            records[index]=record
    var candidate: Dictionary=payload.duplicate(true)
    candidate[KEY]=state
    var checked: Dictionary=decode(candidate)
    if not bool(checked.get("ok",false)):
        return checked
    candidate[KEY]=checked["state"]
    return {"ok":true,"payload":candidate}
