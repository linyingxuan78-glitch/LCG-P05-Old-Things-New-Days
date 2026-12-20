extends RefCounted
## TR-16 measured-width row planner. Pure geometry: no inventory, save,
## node, price or random state. Logical cell keys remain caller-owned.
## Current runtime uses fixed-tier planning for five- and six-unit mixed shelves.
## Flexible tier allocation is a bounded developer experiment, NOT commerce capacity.
const USABLE_WIDTH: float=1.72
const MAX_DEPTH: float=0.84
const MIN_LABEL_WIDTH: float=0.34
const SAME_SKU_GAP: float=0.035
const GROUP_GAP: float=0.065
const MAX_RECORDS: int=12
const EPS: float=0.002

static func _fail(reason: String) -> Dictionary:
    return {"ok":false,"reason":reason}

static func _row(records: Array, height: float) -> Dictionary:
    var width: float=0.0
    var previous: int=-1
    var widths: Array[float]=[]
    var gaps: Array[float]=[]
    for item in records:
        var size: Vector3=item["size"]
        if size.y>height+EPS or size.z>MAX_DEPTH+EPS:
            return _fail("tier_clearance")
        var gap: float=0.0 if previous<0 else (SAME_SKU_GAP if previous==int(item["sku"]) else GROUP_GAP)
        var allotted: float=maxf(size.x,MIN_LABEL_WIDTH)
        widths.append(allotted)
        gaps.append(gap)
        width+=allotted+gap
        previous=int(item["sku"])
    if width>USABLE_WIDTH+0.000001:
        return _fail("row_width")
    var centres: Dictionary={}
    var cursor: float=-width*0.5
    for i in range(records.size()):
        cursor+=gaps[i]
        centres[int(records[i]["key"])]=cursor+widths[i]*0.5
        cursor+=widths[i]
    return {"ok":true,"width":width,"centres":centres}

static func plan(records: Array, heights: Vector2, flexible: bool=false) -> Dictionary:
    if records.size()>MAX_RECORDS or not heights.is_finite() or minf(heights.x,heights.y)<=0.0:
        return _fail("invalid_count_or_height")
    var keys: Dictionary={}
    for value in records:
        if not value is Dictionary:
            return _fail("invalid_record")
        var item: Dictionary=value
        if item.size()!=4 or not item.get("key") is int or not item.get("sku") is int or not item.get("tier") is int or not item.get("size") is Vector3:
            return _fail("invalid_record")
        var key: int=item["key"]
        var sku: int=item["sku"]
        var tier: int=item["tier"]
        var size: Vector3=item["size"]
        if key<0 or sku<0 or tier<0 or tier>1 or keys.has(key) or not size.is_finite() or minf(size.x,minf(size.y,size.z))<=0.0:
            return _fail("invalid_record")
        keys[key]=true
    var best: Dictionary={}
    var best_changes: int=MAX_RECORDS+1
    var best_balance: float=INF
    var possibilities: int=(1<<records.size()) if flexible else 1
    for mask in range(possibilities):
        var rows: Array=[[],[]]
        var changes: int=0
        for i in range(records.size()):
            var preferred: int=records[i]["tier"]
            var tier: int=((mask>>i)&1) if flexible else preferred
            if tier!=preferred:
                changes+=1
            rows[tier].append(records[i])
        if changes>best_changes:
            continue
        var upper: Dictionary=_row(rows[0],heights.x)
        var lower: Dictionary=_row(rows[1],heights.y)
        if not bool(upper.get("ok",false)) or not bool(lower.get("ok",false)):
            continue
        var balance: float=absf(float(upper["width"])-float(lower["width"]))
        if changes==best_changes and balance>=best_balance-0.000001:
            continue
        var poses: Dictionary={}
        for tier in range(2):
            var row: Dictionary=upper if tier==0 else lower
            for key in row["centres"]:
                poses[key]={"x":float(row["centres"][key]),"tier":tier}
        best={"ok":true,"poses":poses,"widths":Vector2(float(upper["width"]),float(lower["width"])),"tier_changes":changes}
        best_changes=changes
        best_balance=balance
    return _fail("no_feasible_layout") if best.is_empty() else best
