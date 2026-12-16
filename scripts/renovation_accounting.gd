extends RefCounted
## DEV148 acquisition-only accounting. Pure calculations, no disk or shop
## mutation. No player price, policy defaults, purchase activation or placement.
const Ownership = preload("res://scripts/renovation_ownership.gd")
const Guard = preload("res://scripts/renovation_purchase_guard.gd")

static func summarize(payload: Dictionary) -> Dictionary:
    # Legacy saves without the optional section retain their original shape.
    # A reporting day is required even when there are no acquisitions.
    if not Ownership._integer(payload.get("day"), 1):
        return Guard.fail("invalid_reporting_day")
    var decoded: Dictionary = Ownership.decode_live_payload(payload)
    if not bool(decoded.get("ok", false)):
        return Guard.fail("invalid_live_ownership")
    var current_day: int = int(payload["day"])
    var lifetime: int = 0
    var today: int = 0
    var by_day: Dictionary = {}
    for record in decoded["state"]["records"]:
        var cost: int = int(record["cost"])
        var acquired_day: int = int(record["acquired_day"])
        var prior: int = int(by_day.get(acquired_day, 0))
        # Check before adding; preserve the JSON exact-integer contract.
        if lifetime > Ownership.MAX_EXACT_INT - cost or prior > Ownership.MAX_EXACT_INT - cost:
            return Guard.fail("acquisition_total_overflow")
        lifetime += cost
        by_day[acquired_day] = prior + cost
        if acquired_day == current_day:
            today += cost
    return {"ok": true, "day": current_day, "daily_outflow": today, "lifetime_outflow": lifetime, "by_day": by_day}

# Explicit fixture policy only. No defaults, no persistent budget fields.
# Re-evaluate from the current payload and the explicit current policy at
# confirmation; this function is not a transaction authorization or token.
static func evaluate_qa(payload: Dictionary, fixture_cost: Variant, policy: Dictionary, qa_enabled: bool) -> Dictionary:
    if not qa_enabled:
        return Guard.fail("qa_disabled")
    if not Ownership._exact_keys(policy, ["daily_cap", "cash_floor"]) or not Ownership._integer(policy.get("daily_cap"), 0) or not Ownership._integer(policy.get("cash_floor"), 0):
        return Guard.fail("invalid_qa_policy")
    if not Ownership._integer(payload.get("cash"), 0) or not Ownership._integer(fixture_cost, 1):
        return Guard.fail("invalid_fixture_amount")
    var totals: Dictionary = summarize(payload)
    if not bool(totals.get("ok", false)):
        return totals
    var cost: int = int(fixture_cost)
    var cash: int = int(payload["cash"])
    var cap: int = int(policy["daily_cap"])
    var cash_floor: int = int(policy["cash_floor"])
    var spent: int = int(totals["daily_outflow"])
    var lifetime: int = int(totals["lifetime_outflow"])
    if cost > cash:
        return Guard.fail("insufficient_funds")
    if cash - cost < cash_floor:
        return Guard.fail("operating_cash_floor")
    if spent > cap or cost > cap - spent:
        return Guard.fail("daily_cap_exceeded")
    if lifetime > Ownership.MAX_EXACT_INT - cost:
        return Guard.fail("acquisition_total_overflow")
    return {"ok": true, "balance_after": cash - cost, "daily_outflow_after": spent + cost, "lifetime_outflow_after": lifetime + cost, "daily_budget_remaining": cap - spent - cost}

# Independent QA staging adapter. Existing ownership staging remains the
# single authority for identity and cash debit. The caller must still
# enforce the actual quote token, current snapshot and durable publication.
static func stage_qa(payload: Dictionary, catalog_id: String, fixture_cost: Variant, policy: Dictionary, qa_enabled: bool) -> Dictionary:
    var budget: Dictionary = evaluate_qa(payload, fixture_cost, policy, qa_enabled)
    if not bool(budget.get("ok", false)):
        return budget
    var staged: Dictionary = Guard.prepare_qa(payload, catalog_id, fixture_cost)
    if not bool(staged.get("ok", false)):
        return staged
    var totals: Dictionary = summarize(staged["payload"])
    if not bool(totals.get("ok", false)):
        return totals
    if int(staged["balance_after"]) != int(budget["balance_after"]) or int(totals["daily_outflow"]) != int(budget["daily_outflow_after"]) or int(totals["lifetime_outflow"]) != int(budget["lifetime_outflow_after"]):
        return Guard.fail("accounting_mismatch")
    staged["accounting"] = totals
    return staged

# Read-only financial projection; preserve historic cash_change.
static func _project_record(totals: Dictionary, record: Dictionary) -> Dictionary:
    if not bool(totals.get("ok", false)):
        return Guard.fail(str(totals.get("reason", "invalid_accounting")))
    if not Ownership._integer(record.get("day"), 1, int(totals["day"])):
        return Guard.fail("invalid_record_day")
    for field in ["revenue", "outlays", "bonus"]:
        if not Ownership._integer(record.get(field), 0):
            return Guard.fail("invalid_operating_record")
    if not Ownership._integer(record.get("cash_change"), -Ownership.MAX_EXACT_INT):
        return Guard.fail("invalid_operating_movement")
    var operating: int = int(record["cash_change"])
    if int(record["revenue"]) - int(record["outlays"]) + int(record["bonus"]) != operating:
        return Guard.fail("inconsistent_operating_record")
    var acquired: int = int(totals["by_day"].get(int(record["day"]), 0))
    if operating < -Ownership.MAX_EXACT_INT + acquired:
        return Guard.fail("total_cash_movement_overflow")
    return {"ok": true, "day": int(record["day"]), "operating_cash_change": operating, "decoration_outflow": acquired, "total_cash_change": operating - acquired}

static func project_day(payload: Dictionary, record: Dictionary) -> Dictionary:
    return _project_record(summarize(payload), record)

# View copies only, never new saved fields. Invalid data stays unavailable.
static func project_history(payload: Dictionary, history: Array) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var totals: Dictionary = summarize(payload)
    for raw in history:
        if not raw is Dictionary:
            continue
        var record: Dictionary = raw
        var projected: Dictionary = _project_record(totals, record)
        var row: Dictionary = {"day": record.get("day") if Ownership._integer(record.get("day"), 1) else null, "revenue": record.get("revenue") if Ownership._integer(record.get("revenue"), 0) else null, "cash_change": record.get("cash_change") if Ownership._integer(record.get("cash_change"), -Ownership.MAX_EXACT_INT) else null, "decoration_outflow": null, "total_cash_change": null}
        if bool(projected.get("ok", false)):
            row["decoration_outflow"] = projected["decoration_outflow"]
            row["total_cash_change"] = projected["total_cash_change"]
        result.append(row)
    return result
