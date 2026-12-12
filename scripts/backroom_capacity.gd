extends RefCounted
## TR-15 capacity contract. Live shop uses the base tier until expansion integration.
## A level is a zero-based save value; the UI may display Level 1..3.
## No scene creation, purchase, save mutation, or implicit capacity grant here.

const BASE_CAPACITY: int = 24
const CELLS_PER_RACK: int = 12
const MAX_LEVEL: int = 2
const MAX_CAPACITY: int = BASE_CAPACITY + CELLS_PER_RACK * MAX_LEVEL
const LEVEL_KEY: String = "backroom_upgrade_level"
# Provisional tuning only. Do not enable player purchases until full QA and
# playtesting validate this policy against the existing shop economy.
const PROPOSED_UPGRADE_FEES = [45, 85]
const PROPOSED_UPGRADE_SALES = [8, 20]

static func _bounded_integer(value: Variant, low: int, high: int) -> bool:
    if not (value is int or value is float):
        return false
    var number: float = float(value)
    return is_finite(number) and number == floorf(number) and number >= float(low) and number <= float(high)

static func capacity_for_level(level: Variant) -> int:
    if not _bounded_integer(level, 0, MAX_LEVEL):
        return -1
    return BASE_CAPACITY + CELLS_PER_RACK * int(level)

static func rack_count_for_level(level: Variant) -> int:
    var capacity: int = capacity_for_level(level)
    if capacity < 0:
        return -1
    return floori(float(capacity) / float(CELLS_PER_RACK))

static func free_cells(level: Variant, used: Variant) -> int:
    var capacity: int = capacity_for_level(level)
    if capacity < 0 or not _bounded_integer(used, 0, capacity):
        return -1
    return capacity - int(used)

static func can_accept(level: Variant, used: Variant, quantity: Variant = 1) -> bool:
    var remaining: int = free_cells(level, used)
    return remaining >= 0 and _bounded_integer(quantity, 1, remaining)

static func physical_capacity_matches(level: Variant, active_cells: Variant) -> bool:
    var capacity: int = capacity_for_level(level)
    return capacity >= 0 and _bounded_integer(active_cells, capacity, capacity)

## Validate incoming data independently of current shop state. Never clamp
## invalid levels, delete stock, rewrite the input or treat bad saves as empty.
## Successful result owns a fresh Array[int] (no alias to the source payload).
static func decode_reserve(payload: Dictionary, sku_count: int) -> Dictionary:
    if sku_count <= 0:
        return {"ok":false,"error":"invalid_sku_count"}
    var raw_level: Variant = payload.get(LEVEL_KEY, 0)
    var capacity: int = capacity_for_level(raw_level)
    if capacity < 0:
        return {"ok":false,"error":"invalid_level"}
    var level: int = int(raw_level)
    var quantities: Array[int] = []
    if not payload.has("backroom_stock"):
        if level != 0:
            return {"ok":false,"error":"missing_expanded_reserve"}
        quantities.resize(sku_count)
        quantities.fill(0)
        return {"ok":true,"level":level,"capacity":capacity,"used":0,"stock":quantities}
    var raw: Variant = payload["backroom_stock"]
    if not raw is Array or raw.size() != sku_count:
        return {"ok":false,"error":"invalid_reserve_shape"}
    var used: int = 0
    for value in raw:
        if not _bounded_integer(value, 0, capacity):
            return {"ok":false,"error":"invalid_reserve_quantity"}
        used += int(value)
        if used > capacity:
            return {"ok":false,"error":"reserve_overflow"}
        quantities.append(int(value))
    return {"ok":true,"level":level,"capacity":capacity,"used":used,"stock":quantities}

# Prepare a purchase candidate only after the proposed physical tier is ready.
# The caller owns scene staging, save commit and publishing live state.
# Never mutate the current snapshot or spend money in this function.
static func prepare_upgrade(snapshot: Dictionary, sku_count: int, target: Variant, fee: Variant, staged_cells: Variant) -> Dictionary:
    var current: Dictionary = decode_reserve(snapshot,sku_count)
    if not bool(current.get("ok",false)):
        return {"ok":false,"error":"invalid_current_reserve"}
    var level: int = int(current["level"])
    if level >= MAX_LEVEL:
        return {"ok":false,"error":"maximum_level"}
    if not _bounded_integer(target,level+1,level+1):
        return {"ok":false,"error":"invalid_target"}
    if not physical_capacity_matches(target,staged_cells):
        return {"ok":false,"error":"physical_capacity_mismatch"}
    const MONEY_LIMIT: int = 2147483647
    var wallet: Variant = snapshot.get("cash")
    var outlay: Variant = snapshot.get("day_cost")
    if not _bounded_integer(fee,1,MONEY_LIMIT) or not _bounded_integer(wallet,0,MONEY_LIMIT) or not _bounded_integer(outlay,0,MONEY_LIMIT):
        return {"ok":false,"error":"invalid_finances"}
    if int(wallet) < int(fee):
        return {"ok":false,"error":"insufficient_cash"}
    if int(outlay) > MONEY_LIMIT-int(fee):
        return {"ok":false,"error":"outlay_overflow"}
    var candidate: Dictionary = snapshot.duplicate(true)
    candidate[LEVEL_KEY] = int(target)
    candidate["backroom_stock"] = current["stock"]
    candidate["cash"] = int(wallet)-int(fee)
    candidate["day_cost"] = int(outlay)+int(fee)
    # Expansion is a business expense, not wholesale merchandise.
    # All other ledgers, appearance and condition records stay unchanged.
    var checked: Dictionary = decode_reserve(candidate,sku_count)
    if not bool(checked.get("ok",false)):
        return {"ok":false,"error":"invalid_candidate"}
    return {"ok":true,"payload":candidate,"capacity":int(checked["capacity"]),"fee":int(fee)}


# Read-only quote for the next sequential expansion. The quoted capacity is
# a design target, not proof that the real scene has been constructed.
# No purchase, save write or live inventory mutation occurs here.
static func quote_next_upgrade(snapshot: Dictionary, sku_count: int) -> Dictionary:
    var current: Dictionary = decode_reserve(snapshot,sku_count)
    if not bool(current.get("ok",false)):
        return {"available":false,"reason":"invalid_current_reserve"}
    var level: int = int(current["level"])
    if level >= MAX_LEVEL:
        return {"available":false,"reason":"maximum_level"}
    var target: int = level+1
    var fee: int = PROPOSED_UPGRADE_FEES[level]
    var required_sales: int = PROPOSED_UPGRADE_SALES[level]
    var target_capacity: int = capacity_for_level(target)
    var quote: Dictionary = {"available":false,"reason":"","target":target,"capacity":target_capacity,"fee":fee,"required_sales":required_sales}
    var sales: Variant = snapshot.get("total_sales")
    if not _bounded_integer(sales,0,2147483647):
        quote["reason"]="invalid_sales"
        return quote
    quote["sales_remaining"]=maxi(0,required_sales-int(sales))
    if int(sales)<required_sales:
        quote["reason"]="sales_locked"
        return quote
    # Validate affordability/accounting without granting any physical space.
    # The actual purchase must still verify constructed scene cells.
    var candidate: Dictionary = prepare_upgrade(snapshot,sku_count,target,fee,target_capacity)
    if not bool(candidate.get("ok",false)):
        quote["reason"]=str(candidate.get("error","invalid_candidate"))
        return quote
    quote["available"]=true
    quote["cash_after"]=int(candidate["payload"]["cash"])
    return quote
