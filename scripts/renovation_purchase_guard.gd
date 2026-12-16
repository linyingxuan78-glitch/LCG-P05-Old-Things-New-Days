extends RefCounted
## DEV148: deliberately closed production eligibility and pure QA staging.
## No production price table, currency conversion, purchase UI or placement.
const Catalog = preload("res://scripts/renovation_catalog.gd")
const Ownership = preload("res://scripts/renovation_ownership.gd")
const PLAYER_PURCHASES_ENABLED: bool = false
const QA_PATH: String = "user://lcg_p05_qa_dev148_purchase_bridge.json"

static func fail(reason: String) -> Dictionary:
    return {"ok": false, "reason": reason}

static func player_eligibility(catalog_id: String) -> Dictionary:
    if Catalog.lookup(catalog_id).is_empty():
        return fail("unknown_catalog_id")
    # This release has no approved pricing or player grant mechanism.
    return fail("player_purchases_disabled")

static func prepare_qa(payload: Dictionary, catalog_id: String, fixture_cost: Variant) -> Dictionary:
    var entry: Dictionary = Catalog.lookup(catalog_id)
    if entry.is_empty() or bool(entry.get("purchasable", false)):
        return fail("not_read_only_catalog_entry")
    if not Ownership._integer(payload.get("version"), 21, 21) or not Ownership._integer(payload.get("day"), 1):
        return fail("invalid_version_or_day")
    var decoded: Dictionary = Ownership.decode_live_payload(payload)
    if not bool(decoded.get("ok", false)):
        return fail("invalid_live_ownership")
    if not Ownership._integer(payload.get("cash"), 0) or not Ownership._integer(fixture_cost, 1):
        return fail("invalid_fixture_amount")
    var cost: int = int(fixture_cost)
    if cost > int(payload["cash"]):
        return fail("insufficient_funds")
    var state: Dictionary = decoded["state"]
    var instance_id: int = int(state["next_id"])
    if instance_id >= Ownership.MAX_EXACT_INT:
        return fail("identity_exhausted")
    var staged: Dictionary = payload.duplicate(true)
    staged["cash"] = int(payload["cash"]) - cost
    state["records"].append({"instance_id": instance_id, "catalog_id": catalog_id, "acquired_day": int(payload["day"]), "cost": cost, "state": "inventory"})
    state["next_id"] = instance_id + 1
    staged[Ownership.LIVE_KEY] = state
    if not bool(Ownership.decode_live_payload(staged).get("ok", false)):
        return fail("invalid_staged_ownership")
    return {"ok": true, "instance_id": instance_id, "balance_after": staged["cash"], "payload": staged}
