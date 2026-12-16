extends RefCounted
## DEV148: ownership schema and QA-only transaction staging.
## Production uses only the read-only live decoder. QA-only staging is
## separate; no production purchase, price, placement or accounting.
const Catalog = preload("res://scripts/renovation_catalog.gd")
const QA_KEY: String = "renovation_ownership_qa"
const LIVE_KEY: String = "renovation_ownership"
const SCHEMA: int = 1
const MAX_EXACT_INT: int = 9007199254740991

var _qa_enabled: bool = false
var _busy: bool = false
var _next_token: int = 1
var _quote: Dictionary = {}
var _base: Dictionary = {}

func _init(enable_qa: bool = false) -> void:
    _qa_enabled = enable_qa

static func empty_state() -> Dictionary:
    return {"schema": SCHEMA, "next_id": 1, "records": []}

static func _integer(value: Variant, lower: int, upper: int = MAX_EXACT_INT) -> bool:
    if not (value is int or value is float):
        return false
    var number: float = float(value)
    return is_finite(number) and number >= float(lower) and number <= float(upper) and number == floorf(number)

static func _exact_keys(data: Dictionary, keys: Array) -> bool:
    if data.size() != keys.size():
        return false
    for key in keys:
        if not data.has(key):
            return false
    return true

static func _failure(reason: String) -> Dictionary:
    return {"ok": false, "reason": reason}

# QA and live namespaces are deliberately disjoint. No fixture is
# accepted as a live ownership record and no quote stages against live data.
static func decode_payload(payload: Dictionary) -> Dictionary:
    if payload.has(LIVE_KEY):
        return _failure("live_section_in_qa")
    if not _integer(payload.get("version"), 21, 21):
        return _failure("unsupported_save_version")
    if not _integer(payload.get("day"), 1):
        return _failure("invalid_day")
    if not payload.has(QA_KEY):
        return {"ok": true, "legacy": true, "state": empty_state()}
    return _decode_section(payload[QA_KEY], int(payload["day"]))

# Existing saves without the additive section keep their original
# version/day compatibility. Present sections require v21 and strict day.
static func decode_live_payload(payload: Dictionary) -> Dictionary:
    if payload.has(QA_KEY):
        return _failure("qa_section_in_live")
    if not payload.has(LIVE_KEY):
        return {"ok": true, "legacy": true, "state": empty_state()}
    if not _integer(payload.get("version"), 21, 21):
        return _failure("unsupported_save_version")
    if not _integer(payload.get("day"), 1):
        return _failure("invalid_day")
    return _decode_section(payload[LIVE_KEY], int(payload["day"]))

# Unknown fields are rejected rather than silently discarded. JSON floats
# are accepted only if finite, exact whole safe integers.
static func _decode_section(raw: Variant, saved_day: int) -> Dictionary:
    if not raw is Dictionary:
        return _failure("invalid_section")
    var section: Dictionary = raw
    if not _exact_keys(section, ["schema", "next_id", "records"]) or not _integer(section.get("schema"), SCHEMA, SCHEMA) or not _integer(section.get("next_id"), 1) or not section.get("records") is Array:
        return _failure("invalid_schema")
    var next_id: int = int(section["next_id"])
    var records: Array[Dictionary] = []
    var seen: Dictionary = {}
    for value in section["records"]:
        if not value is Dictionary:
            return _failure("invalid_record")
        var record: Dictionary = value
        if not _exact_keys(record, ["instance_id", "catalog_id", "acquired_day", "cost", "state"]):
            return _failure("invalid_record_fields")
        if not _integer(record.get("instance_id"), 1, next_id - 1):
            return _failure("invalid_instance_id")
        var instance_id: int = int(record["instance_id"])
        if seen.has(instance_id):
            return _failure("duplicate_instance_id")
        if not record.get("catalog_id") is String or Catalog.lookup(str(record["catalog_id"])).is_empty():
            return _failure("unknown_catalog_id")
        if not _integer(record.get("acquired_day"), 1, saved_day) or not _integer(record.get("cost"), 1):
            return _failure("invalid_acquisition")
        # Placed records require the later placement schema/slot validator.
        if record.get("state") != "inventory":
            return _failure("unsupported_location")
        seen[instance_id] = true
        records.append({"instance_id": instance_id, "catalog_id": record["catalog_id"], "acquired_day": int(record["acquired_day"]), "cost": int(record["cost"]), "state": "inventory"})
    return {"ok": true, "legacy": false, "state": {"schema": SCHEMA, "next_id": next_id, "records": records}}

static func count_owned(state: Dictionary, catalog_id: String) -> int:
    var count: int = 0
    for record in state.get("records", []):
        if record is Dictionary and record.get("catalog_id") == catalog_id:
            count += 1
    return count

# The caller supplies an EXPLICIT QA fixture amount; there is no production
# price table. A full snapshot and single-use token prevent stale/double
# confirmation; returned quote dictionaries cannot alter the stored quote.
func begin_qa_quote(payload: Dictionary, catalog_id: String, fixture_cost: Variant) -> Dictionary:
    if not _qa_enabled or _busy:
        return _failure("disabled_or_busy")
    _quote.clear()
    _base.clear()
    var entry: Dictionary = Catalog.lookup(catalog_id)
    if entry.is_empty() or bool(entry.get("purchasable", false)):
        return _failure("not_read_only_catalog_entry")
    var decoded: Dictionary = decode_payload(payload)
    if not bool(decoded.get("ok", false)):
        return _failure("invalid_ownership")
    if not _integer(payload.get("cash"), 0) or not _integer(fixture_cost, 1):
        return _failure("invalid_money")
    if int(fixture_cost) > int(payload["cash"]):
        return _failure("insufficient_funds")
    var state: Dictionary = decoded["state"]
    if int(state["next_id"]) >= MAX_EXACT_INT or _next_token >= MAX_EXACT_INT:
        return _failure("identity_exhausted")
    _base = payload.duplicate(true)
    _quote = {"ok": true, "token": _next_token, "catalog_id": catalog_id, "fixture_cost": int(fixture_cost), "balance_after": int(payload["cash"]) - int(fixture_cost)}
    _next_token += 1
    return _quote.duplicate(true)

func cancel_qa_quote(token: int) -> bool:
    if not _qa_enabled or _busy or _quote.is_empty() or token != int(_quote["token"]):
        return false
    _quote.clear()
    _base.clear()
    return true

# Only the supplied QA publisher performs IO. It must return true ONLY at
# the existing durable .pending publication point (even if promotion fails).
# No modification of the caller's payload, no real shop state mutation.
func confirm_qa_quote(payload: Dictionary, token: int, publisher: Callable) -> Dictionary:
    if not _qa_enabled or _busy or _quote.is_empty() or token != int(_quote["token"]):
        return _failure("disabled_busy_or_stale_token")
    var quote: Dictionary = _quote.duplicate(true)
    var unchanged: bool = payload == _base
    _quote.clear()
    _base.clear()
    if not unchanged or not publisher.is_valid():
        return _failure("stale_snapshot_or_publisher")
    var decoded: Dictionary = decode_payload(payload)
    var entry: Dictionary = Catalog.lookup(str(quote["catalog_id"]))
    if not bool(decoded.get("ok", false)) or entry.is_empty() or bool(entry.get("purchasable", false)):
        return _failure("invalid_ownership_or_catalog")
    if not _integer(payload.get("cash"), 0) or int(payload["cash"]) < int(quote["fixture_cost"]):
        return _failure("insufficient_funds")
    var state: Dictionary = decoded["state"]
    var instance_id: int = int(state["next_id"])
    if instance_id >= MAX_EXACT_INT:
        return _failure("identity_exhausted")
    var staged: Dictionary = payload.duplicate(true)
    staged["cash"] = int(payload["cash"]) - int(quote["fixture_cost"])
    state["records"].append({"instance_id": instance_id, "catalog_id": quote["catalog_id"], "acquired_day": int(payload["day"]), "cost": int(quote["fixture_cost"]), "state": "inventory"})
    state["next_id"] = instance_id + 1
    staged[QA_KEY] = state
    if not bool(decode_payload(staged).get("ok", false)):
        return _failure("invalid_staged_state")
    _busy = true
    var published: Variant = publisher.call(staged.duplicate(true))
    _busy = false
    if not (published is bool and published):
        return _failure("not_published")
    return {"ok": true, "instance_id": instance_id, "payload": staged}
