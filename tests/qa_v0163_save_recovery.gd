extends SceneTree
## Godot 4 native-only isolated save test. NEVER reads/writes the real game save.
const TEMP_PATH: String = "user://lcg_p05_qa_v0163_isolated_save.json"
const Ownership = preload("res://scripts/renovation_ownership.gd")
const PurchaseGuard = preload("res://scripts/renovation_purchase_guard.gd")
const Accounting = preload("res://scripts/renovation_accounting.gd")
const Placement = preload("res://scripts/renovation_placement.gd")
const Geometry = preload("res://scripts/renovation_geometry.gd")
const PlacementPreview = preload("res://scripts/renovation_placement_preview.gd")
const CalibratedLayout = preload("res://scripts/renovation_calibrated_layout.gd")
const DecorCatalog = preload("res://scripts/renovation_catalog.gd")
const RetailAdaptive = preload("res://scripts/retail_adaptive_layout.gd")
const RetailAssetTrial = preload("res://scripts/retail_asset_trial.gd")
const MeasuredSession = preload("res://scripts/retail_measured_session.gd")
const OWNERSHIP_PATH: String = "user://lcg_p05_qa_dev148_ownership_fixture.json"
const LIVE_COMPAT_PATH: String = "user://lcg_p05_qa_dev148_live_compat.json"

func _initialize() -> void:
    call_deferred("_run")

func _clean() -> void:
    for path in [TEMP_PATH, TEMP_PATH + ".bak", TEMP_PATH + ".pending", TEMP_PATH + ".draft"]:
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _expect(condition: bool, label: String, failures: Array[String]) -> void:
    if not condition:
        failures.append(label)

# One 21-day campaign, with a closed-day save/restore at day 14.
# Deterministic checkout fixtures use production buy, stock, sale and report paths.
func _continuous_campaign(shop: Node, problems: Array[String]) -> void:
    _clean()
    var generator: RandomNumberGenerator = shop.get("rng") as RandomNumberGenerator
    generator.seed = 53121
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("relaxed_mode",true)
    shop.set("spoken_ui",false)
    shop.set("reduced_motion",true)
    shop.call("_apply_accessibility")
    var sorter: Control = shop.get("secondhand_events") as Control
    var report: Control = shop.get("report_ui") as Control
    var expected_cash: int = 80
    var expected_sales: int = 0
    var expected_revenue: int = 0
    var expected_wholesale: int = 0
    var expected_rewards: int = 0
    var incidents: int = 0
    var case_ids: Array[String] = ["textile_surplus","appliance_check","private_keepsake","missing_price","mixed_donation","blocked_aisle","furniture_repair"]
    for d in range(1,22):
        if int(shop.get("day")) != d:
            problems.append("Campaign incorrect day " + str(d))
            return
        var count: int = 2 if d == 1 else (4 if d == 21 else 1)
        var revenue: int = 0
        var outlays: int = 0
        shop.call("_toggle_desk")
        if d % 3 == 0:
            var state: Dictionary = sorter.call("export_state")
            _expect(state["active_id"] == case_ids[int(d/3)-1] and not state["handled"], "Campaign incident schedule mismatch", problems)
            sorter.call("open")
            if not bool(sorter.call("is_open")):
                problems.append("Campaign incident failed to open")
                return
            var choice: int = 0 if d in [9,12,18] else 1
            sorter.call("_choose",choice)
            var decided: Dictionary = sorter.call("export_state")
            _expect(bool(decided["handled"]), "Campaign incident not handled", problems)
            sorter.call("_choose",choice)
            _expect(decided == sorter.call("export_state"), "Campaign duplicate incident choice", problems)
            sorter.call("_close")
            incidents += 1
            if d == 18:
                outlays += 1
                expected_cash -= 1
        for i in range(count):
            var cost: int = int(shop.call("_supplier_cost",0))
            var price: int = int((shop.get("prices") as Array)[0])
            shop.call("_buy_product",0)
            if int(shop.get("carrying")) != 0:
                problems.append("Campaign purchase failed")
                return
            shop.call("_stock_from_desk",0)
            if int((shop.get("stock") as Array)[0]) != 1 or int(shop.get("carrying")) != -1:
                problems.append("Campaign stock failed")
                return
            outlays += cost
            expected_wholesale += cost
            expected_cash -= cost
            shop.call("_toggle_desk")
            shop.call("_spawn_customer")
            if not is_instance_valid(shop.get("customer")):
                problems.append("Campaign shopper spawn failed")
                return
            shop.set("customer_target",0)
            shop.set("customer_budget",999)
            shop.set("customer_agreed_price",-1)
            shop.call("_complete_sale")
            expected_sales += 1
            expected_cash += price
            revenue += price
            expected_revenue += price
            _expect(int(shop.get("total_sales")) == expected_sales and int((shop.get("stock") as Array)[0]) == 0,"Campaign checkout mismatch",problems)
            shop.call("_dismiss_customer")
            shop.call("_toggle_desk")
        shop.call("_open_ledger")
        (shop.get("ledger_trend_button") as Button).pressed.emit()
        (shop.get("ledger_day_button") as Button).pressed.emit()
        var overview: Dictionary = shop.call("_day_overview_snapshot")
        _expect(int(overview["day"]) == d and int(overview["sales"]) == count,"Campaign ledger stale",problems)
        shop.call("_close_ledger")
        shop.call("_toggle_desk")
        var bonus: int = 8+mini(d,10)*2 if count >= mini(4,d+1) else 0
        expected_cash += bonus
        expected_rewards += bonus
        shop.set("qa_force_save_failure",d == 7)
        shop.call("_finish_day")
        var history: Array = shop.get("daily_history")
        if history.is_empty() or not report.visible:
            problems.append("Campaign report missing")
            return
        var row: Dictionary = history.back()
        _expect(int(row["day"]) == d and int(row["sales"]) == count and int(row["visitors"]) == count,"Campaign day counts mismatch",problems)
        _expect(int(row["revenue"]) == revenue and int(row["outlays"]) == outlays and int(row["bonus"]) == bonus and int(row["cash_change"]) == revenue-outlays+bonus,"Campaign daily accounts mismatch",problems)
        _expect(history.size() == mini(d,14) and int(history[0]["day"]) == maxi(1,d-13),"Campaign history retention mismatch",problems)
        # Incident charges count toward day cost but not wholesale.
        _expect(int(shop.get("cash")) == expected_cash and int(shop.get("total_revenue")) == expected_revenue and int(shop.get("total_wholesale")) == expected_wholesale and int(shop.get("total_goal_rewards")) == expected_rewards,"Campaign cumulative accounts mismatch",problems)
        var closed: Dictionary = shop.call("_build_save_payload")
        shop.call("_finish_day")
        _expect(closed == shop.call("_build_save_payload"),"Campaign repeated settlement",problems)
        if d == 7:
            shop.call("_close_report")
            _expect(report.visible and int(shop.get("day")) == 7 and bool(shop.get("report_save_pending")),"Campaign failed save did not block closing",problems)
            shop.set("qa_force_save_failure",false)
        if d % 7 == 0:
            _expect(bool(shop.call("_write_save_safely",TEMP_PATH,closed)),"Campaign checkpoint write failed",problems)
            var loaded: Dictionary = shop.call("_read_save_data",TEMP_PATH)
            _expect(int(loaded.get("day",-1)) == d and int(loaded.get("total_sales",-1)) == expected_sales,"Campaign checkpoint read mismatch",problems)
            if d == 14:
                shop.call("_reset_model")
                if not bool(shop.call("_apply_save_payload",loaded)):
                    problems.append("Campaign restore failed")
                    return
                shop.call("_recreate_shelf_views")
                shop.call("_enter_game")
                _expect(int(shop.get("day")) == 15 and int(shop.get("cash")) == expected_cash and int(shop.get("total_sales")) == expected_sales,"Campaign closed day did not resume exactly once",problems)
                for key in ["stock","prices","customer_visit_counts","customer_purchase_counts","customer_last_purchase","customer_last_purchase_helped","customer_favourite_categories","discovered_keepsakes"]:
                    _expect(shop.get(key) == closed[key],"Campaign lost " + key,problems)
                _expect(int(sorter.get("backroom_boxes")) == int(closed["secondhand_events"]["boxes"]) and int(sorter.get("goodwill")) == int(closed["secondhand_events"]["goodwill"]),"Campaign lost event state",problems)
                _expect((shop.get("daily_history") as Array).size() == 14,"Campaign lost history",problems)
                shop.call("_toggle_desk")
                await process_frame
                shop.call("_toggle_desk")
                continue
        if d == 21:
            shop.set("qa_force_save_failure",true)
            shop.call("_close_report")
            _expect(report.visible and int(shop.get("day")) == 22 and bool(shop.get("report_next_day_pending")),"Campaign next-day save failure not retained",problems)
            var next_day: Dictionary = shop.call("_build_save_payload")
            shop.call("_close_report")
            _expect(int(shop.get("day")) == 22 and int(shop.get("cash")) == expected_cash and (shop.get("daily_history") as Array) == next_day["daily_history"],"Campaign rollover repeated",problems)
            shop.set("qa_force_save_failure",false)
        await process_frame
        shop.call("_close_report")
        _expect(not report.visible and int(shop.get("day")) == d+1,"Campaign report continuation failed",problems)
    var visits: int = 0
    var purchases: int = 0
    for v in shop.get("customer_visit_counts"):
        visits += int(v)
    for p in shop.get("customer_purchase_counts"):
        purchases += int(p)
    _expect(expected_sales == 25 and visits == 25 and purchases == 25 and int(shop.get("total_visitors")) == 25,"Campaign shopper memory mismatch",problems)
    _expect(incidents == 7 and expected_rewards == 38 and int(shop.get("day")) == 22,"Campaign workload incomplete",problems)
    _expect(int(shop.get("day_sales")) == 0 and int(shop.get("day_revenue")) == 0 and int(shop.get("day_cost")) == 0,"Campaign counters did not reset",problems)
    _expect(int(shop.get("cash")) == expected_cash and (shop.get("daily_history") as Array).size() == 14 and (shop.get("notice_history") as Array).size() <= 50,"Campaign final totals or bounded histories mismatch",problems)
    _clean()
    print("CONTINUOUS CAMPAIGN: 21 days, 25 transactions, 7 incidents, 3 checkpoints, 1 restore, 2 save retry paths exercised")

# Purchase remains QA-only. Valid expanded saves can be read independently
# of purchase permission. Real disk round-trips use only isolated QA paths.
func _expanded_reserve_roundtrip(shop: Node, problems: Array[String]) -> void:
    _clean()
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("cash",100)
    shop.set("qa_enable_backroom_upgrades",true)
    var reserve: Array = shop.get("backroom_stock")
    reserve[0]=22
    reserve[16]=2
    shop.set("textile_reserve_variants",{"16":[1,9]})
    shop.set("condition_reserve",{"16":[7,11]})
    shop.call("_refresh_backroom_room")
    var before: Dictionary = shop.call("_build_save_payload")
    _expect(not bool(shop.call("_qa_purchase_backroom_upgrade",2,65)),"purchase skipped first tier",problems)
    _expect(not bool(shop.call("_qa_purchase_backroom_upgrade",1,101)),"unaffordable expansion purchased",problems)
    shop.set("qa_force_save_failure",true)
    _expect(not bool(shop.call("_qa_purchase_backroom_upgrade",1,35)),"failed save committed first upgrade",problems)
    _expect(before==shop.call("_build_save_payload") and (shop.get("backroom_slots") as Array).size()==24,"failed first upgrade did not restore state",problems)
    shop.set("qa_force_save_failure",false)
    _expect(bool(shop.call("_qa_purchase_backroom_upgrade",1,35)),"first expansion failed",problems)
    _expect(int(shop.get("cash"))==65 and int(shop.get("day_cost"))==35 and int(shop.get("backroom_persisted_level"))==1,"first upgrade accounting",problems)
    _expect(not bool(shop.call("_qa_purchase_backroom_upgrade",1,35)),"repeat expansion purchase",problems)
    reserve[0]=34
    shop.call("_refresh_backroom_room")
    var tier_one: Dictionary = shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    _expect(not bool(shop.call("_qa_purchase_backroom_upgrade",2,65)),"failed save committed second upgrade",problems)
    _expect(tier_one==shop.call("_build_save_payload") and (shop.get("backroom_slots") as Array).size()==36,"failed second upgrade did not restore state",problems)
    shop.set("qa_force_save_failure",false)
    _expect(bool(shop.call("_qa_purchase_backroom_upgrade",2,65)),"second expansion failed",problems)
    _expect(int(shop.get("cash"))==0 and int(shop.get("day_cost"))==100 and int(shop.get("backroom_persisted_level"))==2,"second upgrade accounting",problems)
    reserve[0]=46
    shop.call("_refresh_backroom_room")
    var expanded: Dictionary = shop.call("_build_save_payload")
    _expect(bool(shop.call("_write_save_safely",TEMP_PATH,expanded)),"expanded isolated disk write failed",problems)
    shop.call("_new_game")
    shop.set("qa_enable_backroom_upgrades",false)
    var loaded: Dictionary = shop.call("_read_save_data",TEMP_PATH)
    _expect(bool(shop.call("_apply_save_payload",loaded)),"expanded isolated disk restore failed with purchase gate closed",problems)
    _expect(int(shop.call("_backroom_total"))==48 and (shop.get("backroom_slots") as Array).size()==48 and int(shop.get("backroom_persisted_level"))==2,"expanded disk restore capacity mismatch",problems)
    for key in ["cash","day_cost","total_wholesale","backroom_stock","condition_reserve","textile_reserve_variants"]:
        _expect(shop.call("_build_save_payload").get(key)==expanded.get(key),"expanded disk restore lost "+key,problems)
    var invalid: Dictionary = expanded.duplicate(true)
    invalid["backroom_stock"][0]=47
    var restored: Dictionary = shop.call("_build_save_payload")
    _expect(not bool(shop.call("_apply_save_payload",invalid)) and restored==shop.call("_build_save_payload"),"overflow save mutated expanded shop",problems)
    var player: CharacterBody3D = shop.get("player")
    player.position=Vector3(8.0,0.12,-11.95)
    player.velocity=Vector3(1,0,1)
    _expect(bool(shop.call("_apply_save_payload",before)),"legacy tier replacement failed",problems)
    _expect(int(shop.call("_backroom_total"))==24 and (shop.get("backroom_slots") as Array).size()==24,"base reload lost capacity",problems)
    _expect(player.position.is_equal_approx(Vector3(0,0.12,5.2)) and player.velocity==Vector3.ZERO,"base reload stranded player in removed annex",problems)
    _expect(bool(shop.call("_apply_save_payload",expanded)),"second expanded restore failed",problems)
    player.position=Vector3(8.0,0.12,-11.95)
    shop.call("_new_game")
    _expect(int(shop.call("_backroom_total"))==0 and (shop.get("backroom_slots") as Array).size()==24 and int(shop.get("backroom_persisted_level"))==0,"new game from expanded save did not reset base tier",problems)
    shop.set("qa_enable_backroom_upgrades",false)
    _clean()

# Exercise the actual warehouse transaction and disk writer together.
# A fault before publication must roll back; one after publication must not.
func _durable_expansion_transaction(shop: Node, problems: Array[String]) -> void:
    _clean()
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("cash",200)
    shop.set("total_sales",20)
    shop.set("qa_enable_backroom_upgrades",true)
    var reserve: Array = shop.get("backroom_stock")
    reserve[0]=22
    reserve[16]=2
    shop.set("textile_reserve_variants",{"16":[1,9]})
    shop.set("condition_reserve",{"16":[7,11]})
    shop.call("_refresh_backroom_room")
    var before: Dictionary = shop.call("_build_save_payload")
    _expect(bool(shop.call("_write_save_safely",TEMP_PATH,before)),"durable transaction baseline save failed",problems)
    shop.set("qa_isolated_save_path",TEMP_PATH)
    shop.set("qa_save_fault_stage","before_publish")
    _expect(not bool(shop.call("_qa_purchase_backroom_upgrade",1,45)),"unpublished transaction reported success",problems)
    _expect(before==shop.call("_build_save_payload") and (shop.get("backroom_slots") as Array).size()==24,"pre-publication failure did not roll back",problems)
    _expect(FileAccess.file_exists(TEMP_PATH+".draft") and not FileAccess.file_exists(TEMP_PATH+".pending"),"failed transaction was published or draft fixture missing",problems)
    var recovered: Dictionary = shop.call("_select_valid_save_data",TEMP_PATH)
    _expect(recovered.get("cash")==200 and recovered.get("backroom_upgrade_level")==0,"recovery selected unpublished purchase",problems)
    shop.set("qa_save_fault_stage","promote")
    _expect(bool(shop.call("_qa_purchase_backroom_upgrade",1,45)),"published transaction incorrectly reported failure",problems)
    var first: Dictionary = shop.call("_build_save_payload")
    _expect(first.get("cash")==155 and first.get("day_cost")==45 and first.get("backroom_upgrade_level")==1 and (shop.get("backroom_slots") as Array).size()==36,"published purchase incorrectly rolled back",problems)
    recovered=shop.call("_select_valid_save_data",TEMP_PATH)
    _expect(FileAccess.file_exists(TEMP_PATH+".pending") and recovered.get("cash")==155 and recovered.get("backroom_upgrade_level")==1,"published purchase not recoverable",problems)
    var pending_bytes: String = FileAccess.get_file_as_string(TEMP_PATH+".pending")
    _expect(not bool(shop.call("_qa_purchase_backroom_upgrade",2,85)),"second transaction bypassed blocked prior publication",problems)
    _expect(first==shop.call("_build_save_payload") and (shop.get("backroom_slots") as Array).size()==36,"blocked second transaction lost first expansion",problems)
    _expect(FileAccess.get_file_as_string(TEMP_PATH+".pending")==pending_bytes,"prior committed pending save was overwritten",problems)
    shop.set("qa_save_fault_stage","")
    _expect(bool(shop.call("_qa_purchase_backroom_upgrade",2,85)),"second upgrade retry failed",problems)
    var final_state: Dictionary = shop.call("_build_save_payload")
    _expect(final_state.get("cash")==70 and final_state.get("day_cost")==130 and final_state.get("backroom_upgrade_level")==2 and final_state.get("total_wholesale")==before.get("total_wholesale"),"durable expansion accounting mismatch",problems)
    recovered=shop.call("_select_valid_save_data",TEMP_PATH)
    _expect(recovered.get("cash")==70 and recovered.get("backroom_upgrade_level")==2 and not FileAccess.file_exists(TEMP_PATH+".pending"),"successful retry did not finalize save",problems)
    shop.set("qa_isolated_save_path","")
    shop.call("_new_game")
    shop.set("qa_enable_backroom_upgrades",false)
    _expect(bool(shop.call("_apply_save_payload",recovered)),"durable purchase save could not reload",problems)
    _expect((shop.get("backroom_slots") as Array).size()==48 and int(shop.call("_backroom_total"))==24,"durable purchase reload capacity or inventory lost",problems)
    for key in ["cash","day_cost","total_wholesale","backroom_stock","condition_reserve","textile_reserve_variants"]:
        _expect(shop.call("_build_save_payload").get(key)==final_state.get(key),"durable purchase reload lost "+key,problems)
    shop.call("_new_game")
    _clean()

# Run the enabled player rules and button path while QA still protects real
# saves/settings. The isolated writer is identical to normal save publication.
func _player_warehouse_purchase_roundtrip(shop: Node, problems: Array[String]) -> void:
    _clean()
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("qa_enable_backroom_upgrades",false)
    shop.set("qa_use_player_backroom_rules",true)
    shop.set("qa_isolated_save_path",TEMP_PATH)
    shop.set("cash",200)
    shop.set("total_sales",7)
    var reserve: Array = shop.get("backroom_stock")
    reserve[0]=22
    reserve[16]=2
    shop.set("textile_reserve_variants",{"16":[1,9]})
    shop.set("condition_reserve",{"16":[7,11]})
    shop.call("_refresh_backroom_room")
    shop.call("_toggle_desk")
    var backroom: Button = shop.get("desk_backroom_button")
    var tiers: Button = shop.get("desk_advanced_button")
    var purchase: Button = shop.get("desk_upgrade_button")
    var legend: Label = shop.get("desk_price_legend")
    backroom.pressed.emit()
    tiers.pressed.emit()
    _expect(bool(shop.call("_backroom_upgrade_permission")),"player purchase activation is not enabled",problems)
    _expect(purchase.disabled and legend.text=="TIERS: 24 / 36 / 48\nNEXT $45 | 8 SALES","player sales gate or quote incorrect",problems)
    var locked: Dictionary = shop.call("_build_save_payload")
    purchase.pressed.emit()
    _expect(not bool(shop.call("_commit_backroom_upgrade",1,45)) and locked==shop.call("_build_save_payload"),"player sales gate bypassed",problems)
    shop.set("total_sales",8)
    shop.set("cash",44)
    shop.call("_refresh_ui")
    _expect(purchase.disabled and purchase.tooltip_text.contains("$1"),"player affordability gate incorrect",problems)
    shop.set("cash",200)
    shop.call("_refresh_ui")
    var before: Dictionary = shop.call("_build_save_payload")
    _expect(not purchase.disabled and purchase.text=="UPGRADE $45","player upgrade button incorrect",problems)
    _expect(not bool(shop.call("_qa_purchase_backroom_upgrade",1,1)) and not bool(shop.call("_commit_backroom_upgrade",1,1)),"player rules accepted injected fee",problems)
    _expect(not bool(shop.call("_commit_confirmed_backroom_upgrade")),"player accepted unconfirmed expansion",problems)
    purchase.pressed.emit()
    _expect(purchase.text=="CONFIRM $45" and before==shop.call("_build_save_payload") and not FileAccess.file_exists(TEMP_PATH),"first player confirmation saved or charged early",problems)
    purchase.pressed.emit()
    _expect(int(shop.get("cash"))==155 and (shop.get("backroom_slots") as Array).size()==36 and purchase.disabled,"first player expansion or next sales gate incorrect",problems)
    var first_saved: Dictionary = shop.call("_select_valid_save_data",TEMP_PATH)
    _expect(first_saved.get("cash")==155 and first_saved.get("backroom_upgrade_level")==1,"first player expansion not saved",problems)
    shop.set("total_sales",20)
    shop.call("_refresh_ui")
    _expect(not purchase.disabled and purchase.text=="UPGRADE $85","second player expansion not available",problems)
    purchase.pressed.emit()
    purchase.pressed.emit()
    var final_state: Dictionary = shop.call("_build_save_payload")
    _expect(final_state.get("cash")==70 and final_state.get("day_cost")==130 and final_state.get("backroom_upgrade_level")==2 and purchase.disabled,"player second expansion accounting incorrect",problems)
    var recovered: Dictionary = shop.call("_select_valid_save_data",TEMP_PATH)
    _expect(recovered.get("cash")==70 and recovered.get("backroom_upgrade_level")==2,"player second expansion not saved",problems)
    shop.set("qa_isolated_save_path","")
    shop.set("qa_use_player_backroom_rules",false)
    shop.call("_new_game")
    _expect(bool(shop.call("_apply_save_payload",recovered)),"player warehouse save failed to reload",problems)
    _expect((shop.get("backroom_slots") as Array).size()==48 and int(shop.call("_backroom_total"))==24,"player reload capacity/inventory mismatch",problems)
    for key in ["cash","day_cost","total_wholesale","backroom_stock","condition_reserve","textile_reserve_variants"]:
        _expect(shop.call("_build_save_payload").get(key)==final_state.get(key),"player warehouse reload lost "+key,problems)
    shop.call("_new_game")
    _clean()
    print("PLAYER WAREHOUSE QA: sales and funds, confirmed upgrades, isolated disk and reload")

# DEV148: isolated ownership transaction fixture, never loaded into the
# actual shop. Use the original writer/recovery contract, not fake IO.
func _clean_ownership_fixture() -> void:
    for suffix in ["", ".bak", ".pending", ".draft"]:
        var path: String = OWNERSHIP_PATH + suffix
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _publish_ownership_fixture(staged: Dictionary, shop: Node) -> bool:
    if not bool(shop.get("qa_mode")) or shop.get("qa_isolated_save_path") != OWNERSHIP_PATH or bool(shop.get("qa_force_save_failure")):
        return false
    if not staged.has(Ownership.QA_KEY) or not bool(Ownership.decode_payload(staged).get("ok", false)) or not bool(shop.call("_valid_save_core", staged)):
        return false
    # Never let the core-only reader promote a malformed ownership fixture.
    if FileAccess.file_exists(OWNERSHIP_PATH + ".pending"):
        var pending: Dictionary = shop.call("_read_save_data", OWNERSHIP_PATH + ".pending")
        if not bool(Ownership.decode_payload(pending).get("ok", false)):
            return false
    return bool(shop.call("_write_save_safely", OWNERSHIP_PATH, staged))

func _ownership_core_fields(payload: Dictionary) -> Dictionary:
    var copy: Dictionary = payload.duplicate(true)
    copy.erase("cash")
    copy.erase(Ownership.QA_KEY)
    return copy

func _ownership_fixture(shop: Node, problems: Array[String]) -> void:
    _clean_ownership_fixture()
    var previous_path: String = str(shop.get("qa_isolated_save_path"))
    var previous_fault: String = str(shop.get("qa_save_fault_stage"))
    var previous_recovered: bool = bool(shop.get("recovered_save"))
    var live: Dictionary = shop.call("_build_save_payload")
    var legacy: Dictionary = live.duplicate(true)
    legacy["cash"] = 100 # QA-only fixture budget; not a gameplay price/balance rule.
    var baseline: Dictionary = legacy.duplicate(true)
    var decoded: Dictionary = Ownership.decode_payload(legacy)
    _expect(bool(decoded.get("ok", false)) and bool(decoded.get("legacy", false)) and decoded.get("state") == Ownership.empty_state(), "DEV148 legacy v21 must decode empty ownership", problems)
    _expect(legacy == baseline and not legacy.has(Ownership.QA_KEY), "DEV148 legacy decoder mutated save", problems)
    var independent: Dictionary = Ownership.empty_state()
    independent["records"].append({"fixture": true})
    _expect((Ownership.empty_state()["records"] as Array).is_empty(), "DEV148 empty states alias", problems)
    var disabled = Ownership.new()
    _expect(not bool(disabled.begin_qa_quote(legacy, "DeskLamp", 15).get("ok", false)), "DEV148 default purchase gate open", problems)
    var txn = Ownership.new(true)
    for invalid_cost in [0, -1, 2.5, true, "5", 101]:
        _expect(not bool(txn.begin_qa_quote(legacy, "DeskLamp", invalid_cost).get("ok", false)), "DEV148 invalid or unaffordable fixture price accepted", problems)
    _expect(not bool(txn.begin_qa_quote(legacy, "UnknownId", 15).get("ok", false)), "DEV148 unknown catalog quote accepted", problems)
    shop.set("qa_isolated_save_path", OWNERSHIP_PATH)
    shop.set("qa_save_fault_stage", "")
    var publisher: Callable = Callable(self, "_publish_ownership_fixture").bind(shop)
    _expect(bool(shop.call("_write_save_safely", OWNERSHIP_PATH, legacy)), "DEV148 legacy fixture disk baseline failed", problems)
    var first_bytes: String = FileAccess.get_file_as_string(OWNERSHIP_PATH)
    var quote: Dictionary = txn.begin_qa_quote(legacy, "DeskLamp", 15)
    var token: int = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)) and quote.get("balance_after") == 85, "DEV148 fixture quote incorrect", problems)
    _expect(txn.cancel_qa_quote(token) and not bool(txn.confirm_qa_quote(legacy, token, publisher).get("ok", false)), "DEV148 canceled quote committed", problems)
    quote = txn.begin_qa_quote(legacy, "DeskLamp", 15)
    var stale: Dictionary = legacy.duplicate(true)
    stale["cash"] = 99
    _expect(not bool(txn.confirm_qa_quote(stale, int(quote.get("token", -1)), publisher).get("ok", false)), "DEV148 stale snapshot committed", problems)
    _expect(FileAccess.get_file_as_string(OWNERSHIP_PATH) == first_bytes and not FileAccess.file_exists(OWNERSHIP_PATH + ".pending"), "DEV148 canceled/stale quote changed disk", problems)
    shop.set("qa_save_fault_stage", "before_publish")
    quote = txn.begin_qa_quote(legacy, "DeskLamp", 15)
    _expect(not bool(txn.confirm_qa_quote(legacy, int(quote.get("token", -1)), publisher).get("ok", false)), "DEV148 unpublished transaction reported success", problems)
    _expect(legacy == baseline and FileAccess.file_exists(OWNERSHIP_PATH + ".draft") and not FileAccess.file_exists(OWNERSHIP_PATH + ".pending"), "DEV148 prepublication rollback failed", problems)
    var recovered: Dictionary = shop.call("_select_valid_save_data", OWNERSHIP_PATH)
    _expect(int(recovered.get("cash", -1)) == 100 and bool(Ownership.decode_payload(recovered).get("legacy", false)), "DEV148 recovered unpublished ownership", problems)
    shop.set("qa_save_fault_stage", "promote")
    quote = txn.begin_qa_quote(legacy, "DeskLamp", 15)
    token = int(quote.get("token", -1))
    quote["fixture_cost"] = 1 # Returned copy must not change the stored quote.
    var committed: Dictionary = txn.confirm_qa_quote(legacy, token, publisher)
    _expect(bool(committed.get("ok", false)) and int(committed.get("instance_id", -1)) == 1, "DEV148 published pending purchase not successful", problems)
    var first: Dictionary = committed.get("payload", {})
    var first_state: Dictionary = Ownership.decode_payload(first).get("state", {})
    _expect(int(first.get("cash", -1)) == 85 and Ownership.count_owned(first_state, "DeskLamp") == 1 and int(first_state.get("next_id", -1)) == 2, "DEV148 committed funds/identity mismatch", problems)
    _expect(legacy == baseline and _ownership_core_fields(first) == _ownership_core_fields(legacy), "DEV148 staging changed original or business counters", problems)
    var pending_bytes: String = FileAccess.get_file_as_string(OWNERSHIP_PATH + ".pending")
    recovered = shop.call("_select_valid_save_data", OWNERSHIP_PATH)
    _expect(FileAccess.file_exists(OWNERSHIP_PATH + ".pending") and int(recovered.get("cash", -1)) == 85 and Ownership.decode_payload(recovered).get("state") == first_state, "DEV148 committed pending ownership not recoverable", problems)
    _expect(not bool(txn.confirm_qa_quote(legacy, token, publisher).get("ok", false)), "DEV148 repeated token committed", problems)
    quote = txn.begin_qa_quote(first, "DeskLamp", 20)
    _expect(not bool(txn.confirm_qa_quote(first, int(quote.get("token", -1)), publisher).get("ok", false)), "DEV148 blocked pending promotion accepted second purchase", problems)
    _expect(FileAccess.get_file_as_string(OWNERSHIP_PATH + ".pending") == pending_bytes and int(first.get("cash", -1)) == 85, "DEV148 prior published pending was lost", problems)
    shop.set("qa_save_fault_stage", "")
    quote = txn.begin_qa_quote(first, "DeskLamp", 20)
    committed = txn.confirm_qa_quote(first, int(quote.get("token", -1)), publisher)
    _expect(bool(committed.get("ok", false)) and int(committed.get("instance_id", -1)) == 2, "DEV148 retry or second distinct instance failed", problems)
    var second: Dictionary = committed.get("payload", {})
    var second_state: Dictionary = Ownership.decode_payload(second).get("state", {})
    _expect(int(second.get("cash", -1)) == 65 and Ownership.count_owned(second_state, "DeskLamp") == 2 and int(second_state.get("next_id", -1)) == 3, "DEV148 second funds/ownership mismatch", problems)
    _expect(_ownership_core_fields(second) == _ownership_core_fields(legacy) and _ownership_core_fields(first) == _ownership_core_fields(legacy), "DEV148 decoration purchase touched existing business keys", problems)
    recovered = shop.call("_select_valid_save_data", OWNERSHIP_PATH)
    _expect(int(recovered.get("cash", -1)) == 65 and Ownership.decode_payload(recovered).get("state") == second_state and not FileAccess.file_exists(OWNERSHIP_PATH + ".pending"), "DEV148 promoted save did not roundtrip", problems)
    var restarted = Ownership.new(true)
    var restart_quote: Dictionary = restarted.begin_qa_quote(recovered, "DeskBooks", 10)
    _expect(bool(restart_quote.get("ok", false)) and restart_quote.get("balance_after") == 55, "DEV148 new coordinator cannot read recovered ownership", problems)
    restarted.cancel_qa_quote(int(restart_quote.get("token", -1)))
    var saved_bytes: String = FileAccess.get_file_as_string(OWNERSHIP_PATH)
    if not second_state.is_empty() and (second_state.get("records", []) as Array).size() == 2:
        var invalid_cases: Array[Dictionary] = []
        var malformed: Dictionary = second.duplicate(true)
        malformed[Ownership.QA_KEY] = null
        invalid_cases.append(malformed)
        malformed = second.duplicate(true)
        malformed["version"] = 22
        invalid_cases.append(malformed)
        for field in ["schema", "next_id"]:
            malformed = second.duplicate(true)
            malformed[Ownership.QA_KEY][field] = 2 if field == "schema" else 1
            invalid_cases.append(malformed)
        for pair in [["catalog_id", "Unknown"], ["instance_id", 2], ["instance_id", 1.5], ["cost", -1], ["cost", true], ["acquired_day", int(legacy["day"]) + 1], ["state", "placed"]]:
            malformed = second.duplicate(true)
            malformed[Ownership.QA_KEY]["records"][0][pair[0]] = pair[1]
            invalid_cases.append(malformed)
        malformed = second.duplicate(true)
        malformed[Ownership.QA_KEY]["records"][0]["unexpected"] = 1
        invalid_cases.append(malformed)
        for invalid in invalid_cases:
            _expect(not bool(Ownership.decode_payload(invalid).get("ok", false)) and not _publish_ownership_fixture(invalid, shop), "DEV148 malformed ownership accepted/published", problems)
    else:
        problems.append("DEV148 invalid fixture test unavailable because prior transactions failed")
    _expect(FileAccess.get_file_as_string(OWNERSHIP_PATH) == saved_bytes, "DEV148 rejected payload changed persisted state", problems)
    _expect(live == shop.call("_build_save_payload") and (shop.get("stock") as Array).size() == 27 and not (shop.call("_build_save_payload") as Dictionary).has(Ownership.QA_KEY), "DEV148 QA fixture leaked into live shop", problems)
    shop.set("qa_save_fault_stage", previous_fault)
    shop.set("qa_isolated_save_path", previous_path)
    shop.set("recovered_save", previous_recovered)
    _clean_ownership_fixture()
    for suffix in ["", ".bak", ".pending", ".draft"]:
        _expect(not FileAccess.file_exists(OWNERSHIP_PATH + suffix), "DEV148 ownership test file left behind", problems)
    print("DEV148 OWNERSHIP FOUNDATION QA: legacy empty state, strict validation, QA-only quote, cancel/stale/replay, prepublication failure, committed pending, blocked promotion and retry, unique instances, original shop isolation")

# Real loader/serializer compatibility; only synthetic fixture records.
# Nothing grants these items through the live catalogue.
func _clean_live_compat() -> void:
    for suffix in ["", ".bak", ".pending", ".draft"]:
        var path: String = LIVE_COMPAT_PATH + suffix
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _put_raw_compat(path: String, payload: Dictionary) -> bool:
    # Only these explicit isolated fixture files may be written. The purchase
    # bridge uses a separate QA save, so allow its backup only.
    if not path in [LIVE_COMPAT_PATH, LIVE_COMPAT_PATH + ".pending", LIVE_COMPAT_PATH + ".bak", PurchaseGuard.QA_PATH + ".bak"]:
        return false
    var handle: FileAccess = FileAccess.open(path, FileAccess.WRITE)
    if handle == null:
        return false
    handle.store_string(JSON.stringify(payload))
    handle.flush()
    var ok: bool = handle.get_error() == OK
    handle.close()
    return ok

func _live_ownership_compat(shop: Node, problems: Array[String]) -> void:
    _clean_live_compat()
    var previous_path: String = str(shop.get("qa_isolated_save_path"))
    var previous_fault: String = str(shop.get("qa_save_fault_stage"))
    shop.set("qa_isolated_save_path", "")
    shop.set("qa_save_fault_stage", "")
    shop.call("_new_game")
    var legacy: Dictionary = shop.call("_build_save_payload")
    _expect(not legacy.has(Ownership.LIVE_KEY) and not legacy.has(Ownership.QA_KEY), "DEV148 new game unexpectedly grants or serializes ownership", problems)
    var very_old: Dictionary = legacy.duplicate(true)
    very_old.erase("version")
    very_old.erase("day")
    _expect(bool(shop.call("_valid_save_core", very_old)) and bool(Ownership.decode_live_payload(very_old).get("legacy", false)), "DEV148 pre-version legacy compatibility lost", problems)
    var fixture: Dictionary = legacy.duplicate(true)
    fixture[Ownership.LIVE_KEY] = {"schema": 1, "next_id": 3, "records": [{"instance_id": 1, "catalog_id": "DeskLamp", "acquired_day": 1, "cost": 15, "state": "inventory"}, {"instance_id": 2, "catalog_id": "DeskLamp", "acquired_day": 1, "cost": 20, "state": "inventory"}]}
    var expected_state: Dictionary = Ownership.decode_live_payload(fixture).get("state", {})
    _expect(not expected_state.is_empty() and bool(shop.call("_apply_save_payload", fixture)), "DEV148 valid live ownership fixture rejected", problems)
    var live: Dictionary = shop.call("_build_save_payload")
    _expect(live.get(Ownership.LIVE_KEY) == expected_state and Ownership.count_owned(expected_state, "DeskLamp") == 2, "DEV148 live ownership identity lost", problems)
    for key in ["cash", "stock", "prices", "backroom_stock", "total_sales", "total_wholesale", "total_revenue", "interior_wall_index", "interior_floor_index", "interior_accessory_index", "tutorial_active"]:
        _expect(live.get(key) == legacy.get(key), "DEV148 ownership load mutated existing field " + key, problems)
    var copied: Dictionary = shop.call("_build_save_payload")
    if copied.has(Ownership.LIVE_KEY):
        copied[Ownership.LIVE_KEY]["records"].clear()
    _expect((shop.call("_build_save_payload") as Dictionary).get(Ownership.LIVE_KEY) == expected_state, "DEV148 save output aliases ownership state", problems)
    fixture[Ownership.LIVE_KEY]["records"].clear()
    _expect((shop.call("_build_save_payload") as Dictionary).get(Ownership.LIVE_KEY) == expected_state, "DEV148 loaded input aliases ownership state", problems)
    _expect(bool(shop.call("_write_save_safely", LIVE_COMPAT_PATH, live)), "DEV148 live fixture write failed", problems)
    var recovered: Dictionary = shop.call("_select_valid_save_data", LIVE_COMPAT_PATH)
    _expect(bool(shop.call("_reset_model")) and bool(shop.call("_apply_save_payload", recovered)), "DEV148 live fixture reload failed", problems)
    var loaded: Dictionary = shop.call("_build_save_payload")
    _expect(loaded.get(Ownership.LIVE_KEY) == expected_state, "DEV148 persisted ownership not recovered", problems)
    var invalid_cases: Array[Dictionary] = []
    for pair in [["schema", 2], ["next_id", 2], ["records", null]]:
        var invalid: Dictionary = live.duplicate(true)
        invalid[Ownership.LIVE_KEY][pair[0]] = pair[1]
        invalid_cases.append(invalid)
    for pair in [["instance_id", 2], ["catalog_id", "Unknown"], ["cost", 1.5], ["acquired_day", 2], ["state", "placed"]]:
        var invalid: Dictionary = live.duplicate(true)
        invalid[Ownership.LIVE_KEY]["records"][0][pair[0]] = pair[1]
        invalid_cases.append(invalid)
    var future: Dictionary = live.duplicate(true)
    future["version"] = 22
    invalid_cases.append(future)
    var mixed: Dictionary = live.duplicate(true)
    mixed[Ownership.QA_KEY] = Ownership.empty_state()
    invalid_cases.append(mixed)
    var qa_only: Dictionary = legacy.duplicate(true)
    qa_only[Ownership.QA_KEY] = Ownership.empty_state()
    invalid_cases.append(qa_only)
    for invalid in invalid_cases:
        _expect(not bool(shop.call("_apply_save_payload", invalid)) and loaded == shop.call("_build_save_payload"), "DEV148 invalid live ownership mutated game", problems)
    var coordinator = Ownership.new(true)
    _expect(not bool(coordinator.begin_qa_quote(live, "DeskLamp", 1).get("ok", false)), "DEV148 QA quote accepted live ownership payload", problems)
    # A recognizable future section must block fallback to older valid saves.
    _expect(bool(shop.call("_write_save_safely", LIVE_COMPAT_PATH, loaded)), "DEV148 compatibility backup write failed", problems)
    var original_bytes: String = FileAccess.get_file_as_string(LIVE_COMPAT_PATH)
    _expect(_put_raw_compat(LIVE_COMPAT_PATH + ".pending", future), "DEV148 future pending fixture write failed", problems)
    var protected_bytes: String = FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".pending")
    _expect((shop.call("_select_valid_save_data", LIVE_COMPAT_PATH) as Dictionary).is_empty(), "DEV148 incompatible pending fell back silently", problems)
    _expect(not bool(shop.call("_write_save_safely", LIVE_COMPAT_PATH, legacy)), "DEV148 incompatible pending overwritten", problems)
    _expect(FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".pending") == protected_bytes and FileAccess.get_file_as_string(LIVE_COMPAT_PATH) == original_bytes, "DEV148 protected pending or primary changed", problems)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(LIVE_COMPAT_PATH + ".pending"))
    _expect(_put_raw_compat(LIVE_COMPAT_PATH, future), "DEV148 future primary fixture write failed", problems)
    protected_bytes = FileAccess.get_file_as_string(LIVE_COMPAT_PATH)
    _expect((shop.call("_select_valid_save_data", LIVE_COMPAT_PATH) as Dictionary).is_empty() and not bool(shop.call("_write_save_safely", LIVE_COMPAT_PATH, legacy)), "DEV148 future primary fallback/overwrite", problems)
    _expect(FileAccess.get_file_as_string(LIVE_COMPAT_PATH) == protected_bytes, "DEV148 incompatible primary not preserved", problems)
    _clean_live_compat()
    _expect(_put_raw_compat(LIVE_COMPAT_PATH + ".bak", future), "DEV148 future backup fixture write failed", problems)
    protected_bytes = FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".bak")
    _expect(not bool(shop.call("_write_save_safely", LIVE_COMPAT_PATH, legacy)) and FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".bak") == protected_bytes, "DEV148 only incompatible backup overwritten", problems)
    # A readable primary does not authorize erasing a future-format backup.
    _expect(_put_raw_compat(LIVE_COMPAT_PATH, loaded), "DEV148 valid primary/future backup fixture failed", problems)
    original_bytes = FileAccess.get_file_as_string(LIVE_COMPAT_PATH)
    _expect(not (shop.call("_select_valid_save_data", LIVE_COMPAT_PATH) as Dictionary).is_empty(), "DEV148 readable primary blocked by backup", problems)
    _expect(not bool(shop.call("_write_save_safely", LIVE_COMPAT_PATH, legacy)), "DEV148 writer allowed incompatible backup rotation", problems)
    _expect(FileAccess.get_file_as_string(LIVE_COMPAT_PATH) == original_bytes and FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".bak") == protected_bytes and not FileAccess.file_exists(LIVE_COMPAT_PATH + ".draft") and not FileAccess.file_exists(LIVE_COMPAT_PATH + ".pending"), "DEV148 backup guard modified files before publication", problems)
    # A valid published pending can still be read but must not overwrite
    # either an incompatible backup or an incompatible primary on promotion.
    _expect(_put_raw_compat(LIVE_COMPAT_PATH + ".pending", loaded), "DEV148 valid pending/future backup fixture failed", problems)
    var pending_bytes: String = FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".pending")
    _expect(not (shop.call("_select_valid_save_data", LIVE_COMPAT_PATH) as Dictionary).is_empty(), "DEV148 valid pending no longer recoverable", problems)
    _expect(not bool(shop.call("_promote_pending_save", LIVE_COMPAT_PATH)) and not bool(shop.call("_write_save_safely", LIVE_COMPAT_PATH, legacy)), "DEV148 incompatible backup promotion allowed", problems)
    _expect(FileAccess.get_file_as_string(LIVE_COMPAT_PATH) == original_bytes and FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".bak") == protected_bytes and FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".pending") == pending_bytes, "DEV148 blocked backup promotion changed committed bytes", problems)
    _clean_live_compat()
    _expect(_put_raw_compat(LIVE_COMPAT_PATH, future) and _put_raw_compat(LIVE_COMPAT_PATH + ".bak", legacy) and _put_raw_compat(LIVE_COMPAT_PATH + ".pending", loaded), "DEV148 future primary/valid pending fixture failed", problems)
    original_bytes = FileAccess.get_file_as_string(LIVE_COMPAT_PATH)
    protected_bytes = FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".bak")
    pending_bytes = FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".pending")
    _expect(not (shop.call("_select_valid_save_data", LIVE_COMPAT_PATH) as Dictionary).is_empty(), "DEV148 valid pending blocked by incompatible primary", problems)
    _expect(not bool(shop.call("_promote_pending_save", LIVE_COMPAT_PATH)) and not bool(shop.call("_write_save_safely", LIVE_COMPAT_PATH, legacy)), "DEV148 incompatible primary promotion allowed", problems)
    _expect(FileAccess.get_file_as_string(LIVE_COMPAT_PATH) == original_bytes and FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".bak") == protected_bytes and FileAccess.get_file_as_string(LIVE_COMPAT_PATH + ".pending") == pending_bytes, "DEV148 blocked primary promotion changed committed bytes", problems)
    _expect(not bool(shop.call("_promote_pending_save", "user://lcg_p05_shop_v09.json")), "DEV148 QA direct promotion allowed real save", problems)
    _clean_live_compat()
    print("DEV148 OWNERSHIP BACKUP GUARD QA: valid primary/pending read, incompatible backup/primary rotation refusal, direct promotion guard, byte preservation")
    var explicit_empty: Dictionary = legacy.duplicate(true)
    explicit_empty[Ownership.LIVE_KEY] = Ownership.empty_state()
    _expect(bool(shop.call("_apply_save_payload", explicit_empty)) and (shop.call("_build_save_payload") as Dictionary).get(Ownership.LIVE_KEY) == Ownership.empty_state(), "DEV148 explicit empty section lost", problems)
    _expect(bool(shop.call("_apply_save_payload", legacy)) and not (shop.call("_build_save_payload") as Dictionary).has(Ownership.LIVE_KEY), "DEV148 loading legacy retained prior ownership", problems)
    _expect(bool(shop.call("_apply_save_payload", live)), "DEV148 reapply valid fixture failed", problems)
    shop.call("_new_game")
    _expect(not (shop.call("_build_save_payload") as Dictionary).has(Ownership.LIVE_KEY) and (shop.get("stock") as Array).size() == 27, "DEV148 new game retained previous ownership", problems)
    shop.set("qa_isolated_save_path", previous_path)
    shop.set("qa_save_fault_stage", previous_fault)
    _clean_live_compat()
    for suffix in ["", ".bak", ".pending", ".draft"]:
        _expect(not FileAccess.file_exists(LIVE_COMPAT_PATH + suffix), "DEV148 live compatibility fixture not removed", problems)
    print("DEV148 LIVE OWNERSHIP COMPAT QA: optional v21 section, legacy/no grant, duplicate rejection, real serialization and reload, incompatible file preservation, QA namespace isolation, reset and business protection")

# Live schema staging and actual shop guards, but only in a dedicated QA
# filename and with a developer-only switch. No production buy action.
func _clean_purchase_bridge() -> void:
    for suffix in ["", ".bak", ".pending", ".draft"]:
        var path: String = PurchaseGuard.QA_PATH + suffix
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _purchase_bridge(shop: Node, problems: Array[String]) -> void:
    _clean_purchase_bridge()
    var prior_path: String = str(shop.get("qa_isolated_save_path"))
    var prior_fault: String = str(shop.get("qa_save_fault_stage"))
    var prior_force: bool = bool(shop.get("qa_force_save_failure"))
    var prior_enabled: bool = bool(shop.get("qa_enable_renovation_purchase"))
    shop.set("qa_isolated_save_path", "")
    shop.set("qa_save_fault_stage", "")
    shop.set("qa_force_save_failure", false)
    shop.set("qa_enable_renovation_purchase", false)
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("customer_timer", 1000000.0)
    shop.set("cash", 100)
    shop.call("_open_pause")
    _expect(bool(shop.call("_open_renovation_catalog")), "DEV148 bridge catalog unavailable", problems)
    var before: Dictionary = shop.call("_build_save_payload")
    var catalog = preload("res://scripts/renovation_catalog.gd")
    for entry in catalog.entries():
        _expect(not bool(shop.call("_renovation_player_eligibility", entry["id"]).get("ok", false)) and not bool(entry["purchasable"]), "DEV148 player purchase enabled", problems)
    _expect(not PurchaseGuard.PLAYER_PURCHASES_ENABLED, "DEV148 public gate open", problems)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 disabled QA bridge quoted", problems)
    shop.set("qa_enable_renovation_purchase", true)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 wrong QA path quoted", problems)
    shop.set("qa_isolated_save_path", PurchaseGuard.QA_PATH)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 missing disk baseline quoted", problems)
    _expect(bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, before)), "DEV148 bridge disk baseline write failed", problems)
    var initial_bytes: String = FileAccess.get_file_as_string(PurchaseGuard.QA_PATH)
    _expect((shop.get("qa_renovation_budget_policy") as Dictionary).is_empty() and shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("reason") == "invalid_qa_policy", "DEV148 missing explicit budget accepted", problems)
    var policy: Dictionary = {"daily_cap": 35, "cash_floor": 65}
    shop.set("qa_renovation_budget_policy", policy.duplicate(true))
    _expect(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 36).get("reason") == "operating_cash_floor", "DEV148 bridge one-unit floor breach accepted", problems)
    shop.set("qa_renovation_budget_policy", {"daily_cap": 34, "cash_floor": 0})
    _expect(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 35).get("reason") == "daily_cap_exceeded", "DEV148 bridge one-unit cap breach accepted", problems)
    shop.set("qa_renovation_budget_policy", policy.duplicate(true))
    var blocked_backup: Dictionary = before.duplicate(true)
    blocked_backup["version"] = 22
    blocked_backup[Ownership.LIVE_KEY] = Ownership.empty_state()
    _expect(_put_raw_compat(PurchaseGuard.QA_PATH + ".bak", blocked_backup), "DEV148 bridge incompatible backup fixture failed", problems)
    var backup_bytes: String = FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".bak")
    _expect(FileAccess.file_exists(PurchaseGuard.QA_PATH + ".bak") and backup_bytes == JSON.stringify(blocked_backup), "DEV148 bridge protected backup bytes missing or wrong", problems)
    _expect(bool(shop.call("_has_blocking_ownership_file", PurchaseGuard.QA_PATH + ".bak")), "DEV148 bridge backup not recognized as incompatible", problems)
    var blocked_quote: Dictionary = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    _expect(not bool(blocked_quote.get("ok", false)), "DEV148 bridge quoted despite protected backup", problems)
    _expect(FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == initial_bytes and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".bak") == backup_bytes and before == shop.call("_build_save_payload"), "DEV148 protected backup quote changed state", problems)
    _expect(DirAccess.remove_absolute(ProjectSettings.globalize_path(PurchaseGuard.QA_PATH + ".bak")) == OK and not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".bak"), "DEV148 bridge protected backup fixture cleanup failed", problems)
    for bad in [0, -1, 1.5, true, "15", 101]:
        _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", bad).get("ok", false)), "DEV148 invalid bridge amount accepted", problems)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskBooks", 15).get("ok", false)), "DEV148 unselected item quoted", problems)
    shop.set("tutorial_active", true)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 tutorial purchase quote accepted", problems)
    shop.set("tutorial_active", false)
    shop.set("decoration_preview_active", true)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 draft purchase quote accepted", problems)
    shop.set("decoration_preview_active", false)
    shop.set("report_save_pending", true)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 report pending purchase accepted", problems)
    shop.set("report_save_pending", false)
    var quote: Dictionary = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    var token: int = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)) and int(quote.get("balance_after", -1)) == 85 and quote.get("daily_outflow_after") == 15 and quote.get("lifetime_outflow_after") == 15 and quote.get("daily_budget_remaining") == 20, "DEV148 initial quote/budget invalid", problems)
    _expect(bool(shop.call("_qa_cancel_renovation_purchase_quote", token)) and not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 canceled bridge quote committed", problems)
    # Policy tightening must reject at confirmation even with matching disk/cash.
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)), "DEV148 budget-revocation quote unavailable", problems)
    shop.set("qa_renovation_budget_policy", {"daily_cap": 14, "cash_floor": 0})
    _expect(shop.call("_qa_confirm_renovation_purchase_quote", token).get("reason") == "daily_cap_exceeded", "DEV148 confirmation did not recheck tightened cap", problems)
    shop.set("qa_renovation_budget_policy", policy.duplicate(true))
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 budget-rejected token revived", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    shop.set("qa_renovation_budget_policy", {"daily_cap": 36, "cash_floor": 65})
    _expect(shop.call("_qa_confirm_renovation_purchase_quote", token).get("reason") == "qa_policy_changed", "DEV148 changed permissive policy reused quote", problems)
    shop.set("qa_renovation_budget_policy", policy.duplicate(true))
    _expect(before == shop.call("_build_save_payload") and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == initial_bytes and not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending"), "DEV148 budget denial changed live state or committed bytes", problems)
    # Additional confirmation-UI prerequisites: wrong tokens must not cancel
    # a current quote, and replacing a quote must invalidate its predecessor.
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    var superseded: int = int(quote.get("token", -1))
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 20)
    token = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)) and token > superseded and int(quote.get("balance_after", -1)) == 80, "DEV148 replacement quote token or balance invalid", problems)
    _expect(not bool(shop.call("_qa_cancel_renovation_purchase_quote", superseded)) and not bool(shop.call("_qa_confirm_renovation_purchase_quote", superseded).get("ok", false)), "DEV148 superseded quote accepted", problems)
    _expect(bool(shop.call("_qa_cancel_renovation_purchase_quote", token)), "DEV148 stale token consumed current quote", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)), "DEV148 close/reopen quote unavailable", problems)
    shop.call("_close_renovation_catalog")
    _expect(bool(shop.call("_open_renovation_catalog")), "DEV148 catalog reopen failed", problems)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 reopened catalog accepted old quote", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)), "DEV148 permission-revocation quote unavailable", problems)
    shop.set("qa_enable_renovation_purchase", false)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 revoked permission accepted confirmation", problems)
    shop.set("qa_enable_renovation_purchase", true)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 revoked token revived", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)), "DEV148 path-revocation quote unavailable", problems)
    shop.set("qa_isolated_save_path", "")
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 wrong path accepted existing quote", problems)
    shop.set("qa_isolated_save_path", PurchaseGuard.QA_PATH)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 path-revoked token revived", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    shop.call("_select_renovation_index", 1)
    shop.call("_select_renovation_index", 0)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 selection change did not invalidate quote", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    shop.call("_toggle_renovation_owned_mode")
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)) and not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 owned mode accepted purchase", problems)
    shop.call("_toggle_renovation_owned_mode")
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    shop.set("cash", 99)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 stale memory quote committed", problems)
    shop.set("cash", 100)
    _expect(before == shop.call("_build_save_payload") and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == initial_bytes, "DEV148 failed guards changed save", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    var external: Dictionary = before.duplicate(true)
    external["cash"] = 90
    _expect(bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, external)), "DEV148 external newer save fixture failed", problems)
    var external_bytes: String = FileAccess.get_file_as_string(PurchaseGuard.QA_PATH)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)) and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == external_bytes and before == shop.call("_build_save_payload"), "DEV148 stale disk quote overwrote newer save", problems)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 outdated live snapshot accepted new quote", problems)
    _expect(bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, before)), "DEV148 fixture baseline restore failed", problems)
    # A newer committed pending snapshot outranks an otherwise matching
    # primary. Publish it through the real writer, never the player path.
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)), "DEV148 pending-stale quote unavailable", problems)
    shop.set("qa_save_fault_stage", "promote")
    _expect(bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, external)), "DEV148 newer pending fixture failed", problems)
    var newer_pending: String = FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".pending")
    _expect(not newer_pending.is_empty() and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == initial_bytes, "DEV148 expected old primary plus newer pending", problems)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)) and before == shop.call("_build_save_payload"), "DEV148 stale quote ignored newer pending", problems)
    _expect(FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".pending") == newer_pending and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == initial_bytes, "DEV148 stale pending rejection changed committed bytes", problems)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15).get("ok", false)), "DEV148 new quote ignored pending mismatch", problems)
    shop.set("qa_save_fault_stage", "")
    _expect(bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, before)) and not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending"), "DEV148 pending baseline restoration failed", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    _expect(bool(quote.get("ok", false)), "DEV148 forced-save quote unavailable", problems)
    shop.set("qa_force_save_failure", true)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)) and before == shop.call("_build_save_payload") and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == initial_bytes and not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending"), "DEV148 forced-save rejection changed state", problems)
    shop.set("qa_force_save_failure", false)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 forced-save token revived", problems)
    print("DEV148 QUOTE LIFECYCLE QA: replacement, wrong token, close/reopen, revoked permission/path, newer pending precedence and forced-save rejection")
    shop.set("qa_save_fault_stage", "before_publish")
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)) and before == shop.call("_build_save_payload") and not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending"), "DEV148 unpublished bridge purchase mutated live state", problems)
    _expect(FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == initial_bytes, "DEV148 prepublish fault changed primary", problems)
    shop.set("qa_save_fault_stage", "promote")
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 15)
    token = int(quote.get("token", -1))
    quote["fixture_cost"] = 1
    (quote["policy"] as Dictionary)["daily_cap"] = 0 # Returned copy cannot change stored quote.
    var committed: Dictionary = shop.call("_qa_confirm_renovation_purchase_quote", token)
    _expect(committed.get("daily_outflow_after") == 15 and committed.get("lifetime_outflow_after") == 15 and committed.get("daily_budget_remaining") == 20, "DEV148 committed first accounting totals incorrect", problems)
    var first: Dictionary = shop.call("_build_save_payload")
    var decoded: Dictionary = Ownership.decode_live_payload(first)
    _expect(bool(committed.get("ok", false)) and int(committed.get("instance_id", -1)) == 1 and int(first.get("cash", -1)) == 85 and Ownership.count_owned(decoded.get("state", {}), "DeskLamp") == 1, "DEV148 published bridge did not update live cash and ownership", problems)
    var pending_bytes: String = FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".pending")
    _expect(not pending_bytes.is_empty() and pending_bytes == JSON.stringify(first), "DEV148 pending bytes do not match committed live snapshot", problems)
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)), "DEV148 repeated bridge confirmation committed", problems)
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 20)
    token = int(quote.get("token", -1))
    _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", token).get("ok", false)) and first == shop.call("_build_save_payload") and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".pending") == pending_bytes, "DEV148 second publish while prior pending blocked mutated state", problems)
    shop.set("qa_save_fault_stage", "")
    quote = shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 20)
    committed = shop.call("_qa_confirm_renovation_purchase_quote", int(quote.get("token", -1)))
    _expect(committed.get("daily_outflow_after") == 35 and committed.get("lifetime_outflow_after") == 35 and committed.get("daily_budget_remaining") == 0, "DEV148 committed retry budget totals incorrect", problems)
    var second: Dictionary = shop.call("_build_save_payload")
    decoded = Ownership.decode_live_payload(second)
    _expect(not bool(shop.call("_qa_begin_renovation_purchase_quote", "DeskLamp", 1).get("ok", false)) and second == shop.call("_build_save_payload"), "DEV148 exhausted integrated budget allowed purchase", problems)
    _expect(bool(committed.get("ok", false)) and int(committed.get("instance_id", -1)) == 2 and int(second.get("cash", -1)) == 65 and Ownership.count_owned(decoded.get("state", {}), "DeskLamp") == 2, "DEV148 bridge retry distinct identity failed", problems)
    var preserved: Dictionary = second.duplicate(true)
    preserved.erase(Ownership.LIVE_KEY)
    preserved["cash"] = before["cash"]
    _expect(preserved == before and (shop.get("stock") as Array).size() == 27, "DEV148 bridge altered business fields", problems)
    _expect(bool(shop.call("_toggle_renovation_owned_mode")) and (shop.get("renovation_visible_entries") as Array).size() == 2, "DEV148 committed instances not visible in inventory", problems)
    shop.call("_close_renovation_catalog")
    shop.call("_resume_pause")
    var recovered: Dictionary = shop.call("_read_save_data", PurchaseGuard.QA_PATH)
    _expect(not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending") and not recovered.is_empty() and int(recovered.get("cash", -1)) == 65 and Ownership.decode_live_payload(recovered).get("state") == decoded.get("state"), "DEV148 committed bridge reload data mismatch", problems)
    _expect(bool(shop.call("_reset_model")) and bool(shop.call("_apply_save_payload", recovered)), "DEV148 bridge actual restore failed", problems)
    _expect((shop.call("_build_save_payload") as Dictionary).get(Ownership.LIVE_KEY) == decoded.get("state"), "DEV148 bridge ownership lost on restore", problems)
    _expect((shop.get("qa_renovation_budget_policy") as Dictionary).is_empty() and Accounting.summarize(shop.call("_build_save_payload")).get("lifetime_outflow") == 35, "DEV148 budget policy persisted or accounting lost on reload", problems)
    print("DEV148 BUDGET CONFIRMATION QA: mandatory explicit policy, exact boundaries, current-policy revalidation, changed-policy fresh quote, quote-copy isolation, single debit, exhausted cap, policy reset and reload")
    shop.set("qa_enable_renovation_purchase", false)
    shop.set("qa_isolated_save_path", "")
    shop.call("_new_game")
    shop.set("qa_isolated_save_path", prior_path)
    shop.set("qa_save_fault_stage", prior_fault)
    shop.set("qa_force_save_failure", prior_force)
    shop.set("qa_enable_renovation_purchase", prior_enabled)
    _clean_purchase_bridge()
    for suffix in ["", ".bak", ".pending", ".draft"]:
        _expect(not FileAccess.file_exists(PurchaseGuard.QA_PATH + suffix), "DEV148 purchase bridge test file left behind", problems)
    print("DEV148 PURCHASE GUARD BRIDGE QA: player gate closed, exact QA path, modal/tutorial/draft guards, quote cancel/selection, stale memory and disk, unpublished rollback, pending commit, replay, retry, unique live records, business isolation and reload")

# Actual catalog substate and input handlers, with a dedicated QA-only
# fixture. Preserve all original bridge and quote-lifecycle tests.
func _purchase_confirmation_ui(shop: Node, problems: Array[String]) -> void:
    _clean_purchase_bridge()
    var prior_path: String = str(shop.get("qa_isolated_save_path"))
    var prior_fault: String = str(shop.get("qa_save_fault_stage"))
    var prior_force: bool = bool(shop.get("qa_force_save_failure"))
    var prior_enabled: bool = bool(shop.get("qa_enable_renovation_purchase"))
    shop.set("qa_isolated_save_path", "")
    shop.set("qa_save_fault_stage", "")
    shop.set("qa_force_save_failure", false)
    shop.set("qa_enable_renovation_purchase", false)
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("customer_timer", 1000000.0)
    shop.set("cash", 100)
    shop.call("_open_pause")
    _expect(bool(shop.call("_open_renovation_catalog")), "DEV148 confirmation catalog unavailable", problems)
    var panel: Panel = shop.get("renovation_catalog_ui")
    var status: Label = shop.get("renovation_catalog_status")
    var before: Dictionary = shop.call("_build_save_payload")
    _expect(status.text.contains("Purchases not open") and not bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)) and not bool(shop.get("renovation_confirmation_active")), "DEV148 public eligibility or QA gate failed", problems)
    _expect((shop.get("renovation_confirmation_controls") as Array).is_empty(), "DEV148 ordinary catalog created QA controls", problems)
    shop.set("qa_enable_renovation_purchase", true)
    shop.set("qa_isolated_save_path", PurchaseGuard.QA_PATH)
    _expect(bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, before)), "DEV148 confirmation baseline write failed", problems)
    var original_bytes: String = FileAccess.get_file_as_string(PurchaseGuard.QA_PATH)
    _expect(not bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)), "DEV148 dialog opened without explicit budget", problems)
    var policy: Dictionary = {"daily_cap": 35, "cash_floor": 65}
    shop.set("qa_renovation_budget_policy", policy.duplicate(true))
    var opened: bool = bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15))
    _expect(opened, "DEV148 QA dialog failed to open", problems)
    if opened:
        var cancel: Button = shop.get("renovation_confirmation_cancel")
        var confirm: Button = shop.get("renovation_confirmation_confirm")
        var amounts: Label = shop.get("renovation_confirmation_amounts")
        var item: Label = shop.get("renovation_confirmation_item")
        var saved_token: int = int(shop.get("renovation_confirmation_token"))
        var browse_items: Array = shop.get("renovation_item_buttons")
        var active_buttons: int = 0
        for child in panel.get_children():
            if child is Button and child.visible and not child.disabled:
                active_buttons += 1
        _expect(active_buttons == 2 and cancel.has_focus() and cancel.find_next_valid_focus() == confirm and confirm.find_next_valid_focus() == cancel, "DEV148 confirmation focus containment/default failed", problems)
        _expect(amounts.text.contains("$100") and amounts.text.contains("$15") and amounts.text.contains("$85") and not item.text.is_empty() and not browse_items[0].visible, "DEV148 quote display or browse isolation failed", problems)
        _expect(not bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 20)) and not bool(shop.call("_select_renovation_index", 1)) and not bool(shop.call("_filter_renovation_catalog", "lighting")) and not bool(shop.call("_change_renovation_catalog_page", 1)) and not bool(shop.call("_toggle_renovation_owned_mode")), "DEV148 active confirmation allowed navigation or replacement", problems)
        var turns: int = int(shop.get("renovation_turns"))
        shop.call("_rotate_renovation_preview")
        _expect(int(shop.get("renovation_turns")) == turns and bool(shop.get("paused")) and bool(shop.call("_world_ui_blocks_gameplay")), "DEV148 confirmation rotated preview or unpaused world", problems)
        var old_large: bool = bool(shop.get("large_text"))
        var old_contrast: bool = bool(shop.get("high_contrast"))
        shop.set("large_text", true)
        shop.set("high_contrast", true)
        shop.call("_apply_accessibility")
        for child in panel.get_children():
            if child is Control and child.visible:
                var control: Control = child as Control
                _expect(Rect2(Vector2.ZERO, panel.size).encloses(Rect2(control.position, control.size)), "DEV148 confirmation comfort control outside panel", problems)
        shop.set("large_text", old_large)
        shop.set("high_contrast", old_contrast)
        shop.call("_apply_accessibility")
        var escape := InputEventKey.new()
        escape.keycode = KEY_ESCAPE
        escape.pressed = true
        shop.call("_unhandled_input", escape)
        _expect(panel.visible and not bool(shop.get("renovation_confirmation_active")) and browse_items[0].has_focus() and not confirm.visible and confirm.disabled and status.text.contains("CANCELED"), "DEV148 Escape did not cancel/restore browse focus", problems)
        _expect(not bool(shop.call("_qa_confirm_renovation_purchase_quote", saved_token).get("ok", false)), "DEV148 canceled UI token replayed", problems)
        var a_press := InputEventJoypadButton.new()
        a_press.button_index = JOY_BUTTON_A
        a_press.pressed = true
        var b_press := InputEventJoypadButton.new()
        b_press.button_index = JOY_BUTTON_B
        b_press.pressed = true
        var next_press := InputEventJoypadButton.new()
        next_press.button_index = JOY_BUTTON_DPAD_RIGHT
        next_press.pressed = true
        _expect(bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)), "DEV148 reopen for default cancel failed", problems)
        _expect(bool(shop.call("_handle_joypad_button", a_press)) and not bool(shop.get("renovation_confirmation_active")) and panel.visible, "DEV148 default controller A was not cancel", problems)
        _expect(bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)), "DEV148 reopen for controller back failed", problems)
        _expect(bool(shop.call("_handle_joypad_button", b_press)) and not bool(shop.get("renovation_confirmation_active")) and panel.visible, "DEV148 controller B did not cancel", problems)
        _expect(bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)), "DEV148 reopen for close cleanup failed", problems)
        saved_token = int(shop.get("renovation_confirmation_token"))
        shop.call("_hide_renovation_catalog")
        _expect(not bool(shop.get("renovation_confirmation_active")) and not panel.visible and not bool(shop.call("_qa_confirm_renovation_purchase_quote", saved_token).get("ok", false)), "DEV148 forced hide retained quote", problems)
        # Re-enter the paused catalog after forced cleanup.
        var pause: Panel = shop.get("pause_ui")
        pause.visible = true
        _expect(bool(shop.call("_open_renovation_catalog")), "DEV148 catalog reopen after forced hide failed", problems)
        _expect(before == shop.call("_build_save_payload") and original_bytes == FileAccess.get_file_as_string(PurchaseGuard.QA_PATH), "DEV148 cancel/close changed save", problems)
        _expect(bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)), "DEV148 reopen for revoked permission failed", problems)
        shop.set("qa_enable_renovation_purchase", false)
        confirm.pressed.emit()
        shop.set("qa_enable_renovation_purchase", true)
        _expect(not bool(shop.get("renovation_confirmation_active")) and status.text.contains("NOT COMMITTED") and before == shop.call("_build_save_payload"), "DEV148 dialog permission revocation did not reject", problems)
        _expect(bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)), "DEV148 reopen for tightened budget failed", problems)
        shop.set("qa_renovation_budget_policy", {"daily_cap": 35, "cash_floor": 86})
        confirm.pressed.emit()
        shop.set("qa_renovation_budget_policy", policy.duplicate(true))
        _expect(not bool(shop.get("renovation_confirmation_active")) and status.text.contains("NOT COMMITTED") and before == shop.call("_build_save_payload") and original_bytes == FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) and not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending"), "DEV148 UI tightened operating reserve did not reject safely", problems)
        shop.set("qa_save_fault_stage", "before_publish")
        _expect(bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)), "DEV148 reopen for prepublish fault failed", problems)
        confirm.pressed.emit()
        _expect(not bool(shop.get("renovation_confirmation_active")) and status.text.contains("NOT COMMITTED") and before == shop.call("_build_save_payload") and original_bytes == FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) and not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending"), "DEV148 UI prepublish failure did not preserve state", problems)
        shop.set("qa_save_fault_stage", "promote")
        _expect(bool(shop.call("_qa_open_renovation_confirmation", "DeskLamp", 15)), "DEV148 reopen for pending commit failed", problems)
        saved_token = int(shop.get("renovation_confirmation_token"))
        _expect(bool(shop.call("_handle_joypad_button", next_press)) and confirm.has_focus(), "DEV148 controller focus did not move to confirm", problems)
        _expect(bool(shop.call("_handle_joypad_button", a_press)) and not bool(shop.get("renovation_confirmation_active")) and status.text.contains("QA TEST COMMITTED") and status.text.contains("Pending recovery retained"), "DEV148 UI misreported committed pending", problems)
        var after: Dictionary = shop.call("_build_save_payload")
        var decoded: Dictionary = Ownership.decode_live_payload(after)
        _expect(int(after.get("cash", -1)) == 85 and Ownership.count_owned(decoded.get("state", {}), "DeskLamp") == 1 and FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending"), "DEV148 UI durable acquisition missing", problems)
        confirm.pressed.emit()
        _expect(after == shop.call("_build_save_payload") and not bool(shop.call("_qa_confirm_renovation_purchase_quote", saved_token).get("ok", false)), "DEV148 UI repeated activation acquired duplicate", problems)
        var business: Dictionary = after.duplicate(true)
        business.erase(Ownership.LIVE_KEY)
        business["cash"] = before["cash"]
        _expect(business == before and (shop.get("stock") as Array).size() == 27, "DEV148 UI transaction changed unrelated business state", problems)
        _expect(bool(shop.call("_toggle_renovation_owned_mode")) and (shop.get("renovation_visible_entries") as Array).size() == 1, "DEV148 UI committed item not shown in owned list", problems)
        shop.call("_close_renovation_catalog")
        shop.call("_resume_pause")
        shop.set("qa_save_fault_stage", "")
        var restored: Dictionary = shop.call("_select_valid_save_data", PurchaseGuard.QA_PATH)
        _expect(bool(shop.call("_reset_model")) and bool(shop.call("_apply_save_payload", restored)) and int(shop.get("cash")) == 85 and (shop.call("_build_save_payload") as Dictionary).get(Ownership.LIVE_KEY) == decoded.get("state"), "DEV148 UI pending restore lost acquisition", problems)
    shop.call("_hide_renovation_catalog")
    shop.set("qa_enable_renovation_purchase", false)
    shop.set("qa_save_fault_stage", "")
    shop.set("qa_isolated_save_path", "")
    shop.call("_new_game")
    shop.set("qa_isolated_save_path", prior_path)
    shop.set("qa_save_fault_stage", prior_fault)
    shop.set("qa_force_save_failure", prior_force)
    shop.set("qa_enable_renovation_purchase", prior_enabled)
    _clean_purchase_bridge()
    for suffix in ["", ".bak", ".pending", ".draft"]:
        _expect(not FileAccess.file_exists(PurchaseGuard.QA_PATH + suffix), "DEV148 confirmation fixture left behind", problems)
    print("DEV148 CONFIRMATION UI QA: player eligibility, lazy isolated controls, cancel focus, keyboard Escape, mapped controller A/B and focus, blocked navigation, comfort bounds, revoked permission, prepublish rejection, committed pending result, replay, ownership reload and business isolation")

# Accounting foundation: use explicit test policy and actual isolated writer.
# No UI/policy wiring or player purchase enablement in this candidate.
# Diagnostic only: report JSON boundary type/key/value differences without
# printing save contents. Strict invariants below use the committed disk state.
func _accounting_boundary_diff(before: Variant, after: Variant, at: String, notes: Array[String]) -> void:
    if notes.size() >= 64:
        return
    if typeof(before) != typeof(after):
        notes.append(at + ": " + type_string(typeof(before)) + " -> " + type_string(typeof(after)))
        return
    if before is Dictionary:
        for key in before:
            if notes.size() >= 64:
                return
            if not after.has(key):
                notes.append(at + "." + str(key) + ": missing typed key (" + type_string(typeof(key)) + ")")
            else:
                _accounting_boundary_diff(before[key], after[key], at + "." + str(key), notes)
        for key in after:
            if notes.size() >= 64:
                return
            if not before.has(key):
                notes.append(at + "." + str(key) + ": added typed key (" + type_string(typeof(key)) + ")")
    elif before is Array:
        if before.size() != after.size():
            notes.append(at + ": array length differs")
        for i in range(mini(before.size(), after.size())):
            if notes.size() >= 64:
                return
            _accounting_boundary_diff(before[i], after[i], at + "[" + str(i) + "]", notes)
    elif before != after:
        notes.append(at + ": value differs")

func _decoration_accounting(shop: Node, problems: Array[String]) -> void:
    _clean_purchase_bridge()
    var prior_path: String = str(shop.get("qa_isolated_save_path"))
    var prior_fault: String = str(shop.get("qa_save_fault_stage"))
    var prior_force: bool = bool(shop.get("qa_force_save_failure"))
    shop.set("qa_isolated_save_path", "")
    shop.set("qa_save_fault_stage", "")
    shop.set("qa_force_save_failure", false)
    shop.call("_new_game")
    shop.set("cash", 100)
    var baseline: Dictionary = shop.call("_build_save_payload")
    var policy: Dictionary = {"daily_cap": 35, "cash_floor": 65}
    var zero: Dictionary = Accounting.summarize(baseline)
    _expect(bool(zero.get("ok", false)) and zero.get("daily_outflow") == 0 and zero.get("lifetime_outflow") == 0 and not baseline.has(Ownership.LIVE_KEY), "DEV148 accounting legacy zero/no grant", problems)
    _expect(not bool(Accounting.evaluate_qa(baseline, 15, policy, false).get("ok", false)), "DEV148 accounting disabled QA accepted", problems)
    for invalid in [{}, {"daily_cap": 35}, {"daily_cap": 35, "cash_floor": 65, "extra": 1}, {"daily_cap": -1, "cash_floor": 0}, {"daily_cap": 35.5, "cash_floor": 0}, {"daily_cap": 35, "cash_floor": true}, {"daily_cap": Ownership.MAX_EXACT_INT + 1, "cash_floor": 0}]:
        _expect(not bool(Accounting.evaluate_qa(baseline, 15, invalid, true).get("ok", false)), "DEV148 invalid accounting policy accepted", problems)
    for invalid in [0, -1, 1.5, true, "15", null, INF, NAN, Ownership.MAX_EXACT_INT + 1]:
        _expect(not bool(Accounting.evaluate_qa(baseline, invalid, policy, true).get("ok", false)), "DEV148 invalid accounting cost accepted", problems)
    _expect(Accounting.evaluate_qa(baseline, 101, {"daily_cap": 101, "cash_floor": 0}, true).get("reason") == "insufficient_funds", "DEV148 accounting insufficient funds", problems)
    _expect(Accounting.evaluate_qa(baseline, 36, {"daily_cap": 36, "cash_floor": 65}, true).get("reason") == "operating_cash_floor", "DEV148 accounting floor one unit over", problems)
    _expect(Accounting.evaluate_qa(baseline, 36, {"daily_cap": 35, "cash_floor": 0}, true).get("reason") == "daily_cap_exceeded", "DEV148 accounting cap one unit over", problems)
    _expect(not bool(Accounting.evaluate_qa(baseline, 1, {"daily_cap": 0, "cash_floor": 0}, true).get("ok", false)) and bool(Accounting.evaluate_qa(baseline, 100, {"daily_cap": 100, "cash_floor": 0}, true).get("ok", false)), "DEV148 accounting zero cap/floor", problems)
    var edge: Dictionary = Accounting.evaluate_qa(baseline, 35, policy, true)
    _expect(bool(edge.get("ok", false)) and edge.get("balance_after") == 65 and edge.get("daily_budget_remaining") == 0, "DEV148 accounting exact equality rejected", problems)
    var first: Dictionary = Accounting.stage_qa(baseline, "DeskLamp", 15, policy, true)
    _expect(bool(first.get("ok", false)) and first.get("balance_after") == 85 and first.get("instance_id") == 1, "DEV148 accounting first stage", problems)
    var first_payload: Dictionary = first.get("payload", {})
    var second: Dictionary = Accounting.stage_qa(first_payload, "DeskLamp", 20, policy, true)
    _expect(bool(second.get("ok", false)) and second.get("balance_after") == 65 and second.get("instance_id") == 2, "DEV148 accounting second stage", problems)
    var second_payload: Dictionary = second.get("payload", {})
    var totals: Dictionary = Accounting.summarize(second_payload)
    _expect(bool(totals.get("ok", false)) and totals.get("daily_outflow") == 35 and totals.get("lifetime_outflow") == 35 and Ownership.count_owned(Ownership.decode_live_payload(second_payload).get("state", {}), "DeskLamp") == 2, "DEV148 accounting duplicate catalog instances", problems)
    var preserved: Dictionary = second_payload.duplicate(true)
    preserved.erase(Ownership.LIVE_KEY)
    preserved["cash"] = baseline["cash"]
    _expect(preserved == baseline and baseline == shop.call("_build_save_payload"), "DEV148 accounting changed stock, wholesale, revenue, operating costs or live state", problems)
    _expect(not bool(Accounting.stage_qa(second_payload, "DeskLamp", 1, policy, true).get("ok", false)), "DEV148 accounting exhausted policy accepted", problems)
    _expect(not bool(Accounting.stage_qa(first_payload, "DeskLamp", 20, {"daily_cap": 34, "cash_floor": 0}, true).get("ok", false)), "DEV148 accounting changed confirmation policy ignored", problems)
    var next_day: Dictionary = second_payload.duplicate(true)
    next_day["day"] = int(baseline["day"]) + 1
    totals = Accounting.summarize(next_day)
    _expect(bool(totals.get("ok", false)) and totals.get("daily_outflow") == 0 and totals.get("lifetime_outflow") == 35 and totals.get("by_day", {}).get(int(baseline["day"])) == 35, "DEV148 accounting day rollover", problems)
    var third: Dictionary = Accounting.stage_qa(next_day, "DeskLamp", 10, {"daily_cap": 10, "cash_floor": 55}, true)
    _expect(bool(third.get("ok", false)) and third.get("accounting", {}).get("daily_outflow") == 10 and third.get("accounting", {}).get("lifetime_outflow") == 45, "DEV148 accounting new day budget", problems)
    var overflow: Dictionary = baseline.duplicate(true)
    overflow[Ownership.LIVE_KEY] = {"schema": 1, "next_id": 3, "records": [{"instance_id": 1, "catalog_id": "DeskLamp", "acquired_day": int(baseline["day"]), "cost": Ownership.MAX_EXACT_INT, "state": "inventory"}, {"instance_id": 2, "catalog_id": "DeskLamp", "acquired_day": int(baseline["day"]), "cost": 1, "state": "inventory"}]}
    _expect(Accounting.summarize(overflow).get("reason") == "acquisition_total_overflow", "DEV148 accounting aggregate overflow", problems)
    overflow[Ownership.LIVE_KEY]["records"].pop_back()
    _expect(Accounting.evaluate_qa(overflow, 1, {"daily_cap": Ownership.MAX_EXACT_INT, "cash_floor": 0}, true).get("reason") == "daily_cap_exceeded", "DEV148 accounting cap addition overflow", problems)
    overflow["day"] = int(baseline["day"]) + 1
    _expect(Accounting.evaluate_qa(overflow, 1, {"daily_cap": 1, "cash_floor": 0}, true).get("reason") == "acquisition_total_overflow", "DEV148 accounting lifetime addition overflow", problems)
    overflow[Ownership.LIVE_KEY]["records"][0]["cost"] = -1
    _expect(not bool(Accounting.summarize(overflow).get("ok", false)), "DEV148 accounting invalid ownership accepted", problems)
    # Exercise actual durable writer: rejected unpublished draft, published
    # pending recovery, blocked second publication, promotion and reload.
    if not first_payload.is_empty() and not second_payload.is_empty():
        shop.set("qa_isolated_save_path", PurchaseGuard.QA_PATH)
        _expect(bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, baseline)), "DEV148 accounting baseline disk write", problems)
        var original_bytes: String = FileAccess.get_file_as_string(PurchaseGuard.QA_PATH)
        shop.set("qa_save_fault_stage", "before_publish")
        _expect(not bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, first_payload)) and not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending") and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == original_bytes, "DEV148 accounting failed publication changed committed bytes", problems)
        var recovered: Dictionary = shop.call("_select_valid_save_data", PurchaseGuard.QA_PATH)
        _expect(Accounting.summarize(recovered).get("lifetime_outflow") == 0, "DEV148 accounting unpublished draft counted", problems)
        shop.set("qa_save_fault_stage", "promote")
        _expect(bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, first_payload)), "DEV148 accounting pending publication failed", problems)
        var pending_bytes: String = FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".pending")
        recovered = shop.call("_select_valid_save_data", PurchaseGuard.QA_PATH)
        _expect(not pending_bytes.is_empty() and int(recovered.get("cash", -1)) == 85 and Accounting.summarize(recovered).get("lifetime_outflow") == 15, "DEV148 accounting committed pending not counted exactly once", problems)
        _expect(not bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, second_payload)) and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".pending") == pending_bytes and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == original_bytes, "DEV148 accounting blocked second publication changed committed data", problems)
        shop.set("qa_save_fault_stage", "")
        # Establish the exact disk boundary before any new transaction.
        # JSON may change Variant types/key representations; compare unrelated
        # business fields against the committed recovered dictionary, not a
        # pre-serialization in-memory fixture. Keep raw bytes checks separate.
        var parser: JSON = JSON.new()
        var parsed_ok: bool = parser.parse(pending_bytes) == OK
        var recovered_matches_disk: bool = parsed_ok and parser.data is Dictionary and parser.data == recovered
        _expect(pending_bytes == JSON.stringify(first_payload) and recovered_matches_disk, "DEV148 accounting recovered snapshot not exact published JSON", problems)
        var boundary_notes: Array[String] = []
        _accounting_boundary_diff(first_payload, recovered, "first", boundary_notes)
        print("DEV148 ACCOUNTING JSON BOUNDARY: differences (up to 64) ", JSON.stringify(boundary_notes))
        # Negative control: diagnostic reports a type and a value difference.
        var control_notes: Array[String] = []
        _accounting_boundary_diff({"a": 1, "b": 2}, {"a": 1.0, "b": 3}, "control", control_notes)
        _expect(control_notes.size() == 2, "DEV148 accounting boundary diagnostic missed type or value", problems)
        # Re-stage from recovered current payload, not stale original.
        var retry: Dictionary = Accounting.stage_qa(recovered, "DeskLamp", 20, policy, true)
        var retry_payload: Dictionary = retry.get("payload", {})
        var expected_ownership: Dictionary = Ownership.decode_live_payload(second_payload)
        var actual_ownership: Dictionary = Ownership.decode_live_payload(retry_payload)
        var expected_retry: Dictionary = recovered.duplicate(true)
        expected_retry["cash"] = 65
        expected_retry[Ownership.LIVE_KEY] = expected_ownership.get("state", {})
        var retry_totals: Dictionary = Accounting.summarize(retry_payload)
        var retry_notes: Array[String] = []
        _accounting_boundary_diff(second_payload, retry_payload, "retry_vs_memory", retry_notes)
        print("DEV148 ACCOUNTING RETRY BOUNDARY: differences (up to 64) ", JSON.stringify(retry_notes))
        var retry_valid: bool = recovered_matches_disk and pending_bytes == JSON.stringify(first_payload) and bool(retry.get("ok", false)) and retry.get("instance_id") == 2 and retry.get("balance_after") == 65 and bool(expected_ownership.get("ok", false)) and bool(actual_ownership.get("ok", false)) and actual_ownership.get("state") == expected_ownership.get("state") and retry_payload == expected_retry and bool(retry_totals.get("ok", false)) and retry_totals.get("daily_outflow") == 35 and retry_totals.get("lifetime_outflow") == 35 and int(recovered.get("cash", -1)) - int(retry_payload.get("cash", -1)) == 20
        _expect(retry_valid, "DEV148 accounting retry revalidation: full recovered fields, identity, ownership, cash and totals", problems)
        # Never publish the stale pre-recovery fixture or an invalid retry.
        if retry_valid:
            var retry_bytes: String = JSON.stringify(retry_payload)
            var retry_published: bool = bool(shop.call("_write_save_safely", PurchaseGuard.QA_PATH, retry_payload))
            _expect(retry_published, "DEV148 accounting retry publication", problems)
            if retry_published:
                _expect(FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == retry_bytes and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".bak") == pending_bytes, "DEV148 accounting retry primary/previous committed backup bytes", problems)
                recovered = shop.call("_select_valid_save_data", PurchaseGuard.QA_PATH)
                var retry_parser: JSON = JSON.new()
                _expect(retry_parser.parse(retry_bytes) == OK and retry_parser.data is Dictionary and retry_parser.data == recovered, "DEV148 accounting retry reloaded full payload differs", problems)
                _expect(not FileAccess.file_exists(PurchaseGuard.QA_PATH + ".pending") and int(recovered.get("cash", -1)) == 65 and Accounting.summarize(recovered).get("lifetime_outflow") == 35, "DEV148 accounting retry/reload cash conservation", problems)
                _expect(bool(shop.call("_apply_save_payload", recovered)), "DEV148 accounting real loader rejected acquisition fixture", problems)
                var roundtrip: Dictionary = shop.call("_build_save_payload")
                _expect(Accounting.summarize(roundtrip).get("lifetime_outflow") == 35 and int(roundtrip.get("cash", -1)) == 65 and Ownership.decode_live_payload(roundtrip).get("state") == expected_ownership.get("state"), "DEV148 accounting live serialization lost totals or identities", problems)
        else:
            _expect(FileAccess.get_file_as_string(PurchaseGuard.QA_PATH) == original_bytes and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH + ".pending") == pending_bytes, "DEV148 invalid accounting retry modified committed bytes", problems)
    shop.set("qa_isolated_save_path", "")
    shop.set("qa_save_fault_stage", "")
    shop.call("_new_game")
    shop.set("qa_isolated_save_path", prior_path)
    shop.set("qa_save_fault_stage", prior_fault)
    shop.set("qa_force_save_failure", prior_force)
    _clean_purchase_bridge()
    for suffix in ["", ".bak", ".pending", ".draft"]:
        _expect(not FileAccess.file_exists(PurchaseGuard.QA_PATH + suffix), "DEV148 accounting fixture left behind", problems)
    _expect(not PurchaseGuard.PLAYER_PURCHASES_ENABLED, "DEV148 accounting player gate opened", problems)
    print("DEV148 DECORATION ACCOUNTING QA: derived daily/lifetime, exact boundaries, overflow, rollover, repeated instances, isolated publication failure/pending/retry/reload, original business fields")

# DEV148: real isolated purchases, day close, recovery and read-only ledger.
func _financial_ledger(shop: Node, problems: Array[String]) -> void:
    _clean_purchase_bridge()
    var prior_path: String = str(shop.get("qa_isolated_save_path"))
    var prior_fault: String = str(shop.get("qa_save_fault_stage"))
    var prior_force: bool = bool(shop.get("qa_force_save_failure"))
    var prior_enabled: bool = bool(shop.get("qa_enable_renovation_purchase"))
    shop.set("qa_isolated_save_path", "")
    shop.set("qa_save_fault_stage", "")
    shop.set("qa_force_save_failure", false)
    shop.set("qa_enable_renovation_purchase", false)
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("customer_timer", 1000000.0)
    shop.set("cash", 100)
    var legacy: Dictionary = shop.call("_build_save_payload")
    var zero: Dictionary = Accounting.project_day(legacy, {"day":1,"revenue":10,"outlays":0,"bonus":0,"cash_change":10})
    _expect(bool(zero.get("ok",false)) and zero.get("decoration_outflow")==0 and zero.get("total_cash_change")==10 and not legacy.has(Ownership.LIVE_KEY), "DEV148 financial legacy projection", problems)
    shop.call("_open_pause")
    _expect(bool(shop.call("_open_renovation_catalog")), "DEV148 financial catalog unavailable", problems)
    shop.set("qa_isolated_save_path", PurchaseGuard.QA_PATH)
    shop.set("qa_enable_renovation_purchase", true)
    shop.set("qa_renovation_budget_policy", {"daily_cap":35,"cash_floor":65})
    _expect(bool(shop.call("_write_save_safely",PurchaseGuard.QA_PATH,legacy)), "DEV148 financial initial publication", problems)
    for amount in [15,20]:
        var quote: Dictionary = shop.call("_qa_begin_renovation_purchase_quote","DeskLamp",amount)
        _expect(bool(quote.get("ok",false)), "DEV148 financial acquisition quote", problems)
        var result: Dictionary = shop.call("_qa_confirm_renovation_purchase_quote",int(quote.get("token",-1)))
        _expect(bool(result.get("ok",false)), "DEV148 financial acquisition commit", problems)
    var owned: Dictionary = shop.call("_build_save_payload")
    var preserved: Dictionary = owned.duplicate(true)
    preserved.erase(Ownership.LIVE_KEY)
    preserved["cash"]=legacy["cash"]
    _expect(int(owned.get("cash",-1))==65 and preserved==legacy and (owned["stock"] as Array).size()==27, "DEV148 financial acquisition business isolation", problems)
    shop.call("_close_renovation_catalog")
    shop.call("_resume_pause")
    # Controlled equal receipts and costs. Production day-close grants
    # its normal day-1 goal reward of 10, not an invented sale.
    var target: int=int(shop.call("_daily_sales_target"))
    shop.set("day_sales",target)
    shop.set("day_visitors",target)
    shop.set("total_sales",target)
    shop.set("day_revenue",20)
    shop.set("day_cost",20)
    shop.set("total_revenue",20)
    shop.set("total_wholesale",20)
    var primary_before: String=FileAccess.get_file_as_string(PurchaseGuard.QA_PATH)
    var backup_before: String=FileAccess.get_file_as_string(PurchaseGuard.QA_PATH+".bak")
    shop.set("qa_save_fault_stage","before_publish")
    shop.call("_finish_day")
    var history: Array=shop.get("daily_history")
    var report: Control=shop.get("report_ui")
    var label: Label=shop.get("report_text")
    _expect(report.visible and history.size()==1 and bool(shop.get("report_save_pending")), "DEV148 financial failed close not retained", problems)
    if history.size()==1:
        var record: Dictionary=history[0]
        var closed: Dictionary=shop.call("_build_save_payload")
        var projection: Dictionary=Accounting.project_day(closed,record)
        _expect(record.get("cash_change")==10 and record.get("outlays")==20 and record.get("bonus")==10 and not record.has("decoration_outflow") and not record.has("total_cash_change"), "DEV148 financial original history semantics", problems)
        _expect(bool(projection.get("ok",false)) and projection.get("operating_cash_change")==10 and projection.get("decoration_outflow")==35 and projection.get("total_cash_change")==-25 and int(closed["cash"])==75, "DEV148 financial cash conservation", problems)
        _expect(label.text.contains("DECOR $-35") and label.text.contains("TOTAL $-25") and label.text.contains("OPERATING"), "DEV148 financial report text", problems)
        var tomorrow: Label = shop.get("report_tomorrow")
        var continue_button: Button = shop.get("report_continue")
        _expect(label.get_rect().end.y + 8.0 <= tomorrow.position.y and tomorrow.get_rect().end.y + 8.0 <= continue_button.position.y and continue_button.get_rect().end.y + 30.0 <= report.size.y, "DEV148 financial retry report layout overlaps", problems)
        _expect(label.size.y >= label.get_combined_minimum_size().y and tomorrow.size.y >= tomorrow.get_combined_minimum_size().y and tomorrow.text.contains("SAVE FAILED"), "DEV148 financial save-failure report text does not fit", problems)
        var malformed: Dictionary=record.duplicate(true)
        malformed.erase("cash_change")
        _expect(not bool(Accounting.project_day(closed,malformed).get("ok",false)), "DEV148 missing operating data fabricated", problems)
        malformed=record.duplicate(true)
        malformed["cash_change"]=10.5
        _expect(not bool(Accounting.project_day(closed,malformed).get("ok",false)), "DEV148 fractional operating data accepted", problems)
        malformed={"day":1,"revenue":0,"outlays":Ownership.MAX_EXACT_INT,"bonus":0,"cash_change":-Ownership.MAX_EXACT_INT}
        _expect(Accounting.project_day(closed,malformed).get("reason")=="total_cash_movement_overflow", "DEV148 negative total overflow accepted", problems)
        var bad_view: Array[Dictionary]=Accounting.project_history(closed,[malformed])
        _expect(bad_view.size()==1 and bad_view[0].get("total_cash_change")==null and bad_view[0].get("decoration_outflow")==null, "DEV148 invalid projection replaced by zero", problems)
        var future: Dictionary=closed.duplicate(true)
        future["day"]=16
        _expect(Accounting.project_day(future,record).get("decoration_outflow")==35 and Accounting.summarize(future).get("daily_outflow")==0 and Accounting.summarize(future).get("lifetime_outflow")==35, "DEV148 older acquisition survives history window", problems)
        var projected: Array[Dictionary]=Accounting.project_history(closed,history)
        _expect(projected.size()==1 and projected[0].get("cash_change")==10 and projected[0].get("total_cash_change")==-25 and closed==shop.call("_build_save_payload"), "DEV148 projection mutated history or live data", problems)
        shop.call("_finish_day")
        shop.call("_close_report")
        _expect(closed==shop.call("_build_save_payload") and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH)==primary_before and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH+".bak")==backup_before and not FileAccess.file_exists(PurchaseGuard.QA_PATH+".pending"), "DEV148 failed financial retry changed committed bytes/reward", problems)
        shop.set("qa_save_fault_stage","")
        shop.call("_close_report")
        _expect(not report.visible and int(shop.get("day"))==2 and int(shop.get("cash"))==75 and (shop.get("daily_history") as Array).size()==1, "DEV148 financial close retry did not advance once", problems)
        _expect(FileAccess.get_file_as_string(PurchaseGuard.QA_PATH+".bak")==JSON.stringify(closed), "DEV148 financial closed day backup differs", problems)
        var recovered: Dictionary=shop.call("_read_save_data",PurchaseGuard.QA_PATH+".bak")
        _expect(not recovered.is_empty() and bool(shop.call("_apply_save_payload",recovered)), "DEV148 financial closed-day recovery failed", problems)
        shop.call("_enter_game")
        var resumed: Dictionary=shop.call("_build_save_payload")
        _expect(int(resumed["day"])==2 and int(resumed["cash"])==75 and (resumed["daily_history"] as Array).size()==1 and Accounting.summarize(resumed).get("daily_outflow")==0 and Accounting.summarize(resumed).get("lifetime_outflow")==35, "DEV148 financial recovered day or totals changed", problems)
        shop.call("_open_ledger")
        var ledger_label: Label=shop.get("ledger_text")
        _expect(ledger_label.text.contains("lifetime $35") and ledger_label.text.contains("Total $-25"), "DEV148 financial ledger summary missing", problems)
        shop.call("_toggle_ledger_trend")
        var chart: Control=shop.get("ledger_trend_chart")
        var rows: Array=chart.get("records")
        _expect(bool(chart.get("includes_decoration")) and rows.size()==1 and rows[0].get("cash_change")==-25 and rows[0].get("operating_cash_change")==10 and rows[0].get("decoration_outflow")==35 and str(chart.call("readable_summary")).contains("Total cash"), "DEV148 financial chart incorrect basis", problems)
        _expect(resumed==shop.call("_build_save_payload"), "DEV148 financial ledger display changed state", problems)
        shop.call("_close_ledger")
        shop.call("_toggle_desk")
        shop.call("_finish_day")
        var second_closed: Dictionary=shop.call("_build_save_payload")
        var second_history: Array=second_closed["daily_history"]
        _expect(second_history.size()==2 and Accounting.project_day(second_closed,second_history.back()).get("decoration_outflow")==0, "DEV148 financial new day charged old acquisition", problems)
        var second_bytes: String=FileAccess.get_file_as_string(PurchaseGuard.QA_PATH)
        var second_backup: String=FileAccess.get_file_as_string(PurchaseGuard.QA_PATH+".bak")
        shop.set("qa_save_fault_stage","before_publish")
        shop.call("_close_report")
        var next_day: Dictionary=shop.call("_build_save_payload")
        _expect(report.visible and bool(shop.get("report_next_day_pending")) and int(next_day["day"])==3, "DEV148 financial next-day fault missing", problems)
        shop.call("_close_report")
        _expect(next_day==shop.call("_build_save_payload") and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH)==second_bytes and FileAccess.get_file_as_string(PurchaseGuard.QA_PATH+".bak")==second_backup, "DEV148 financial next-day retry duplicated or changed bytes", problems)
        shop.set("qa_save_fault_stage","")
        shop.call("_close_report")
        _expect(not report.visible and int(shop.get("day"))==3 and int(shop.get("cash"))==75 and (shop.get("daily_history") as Array).size()==2, "DEV148 financial next-day retry lost cash/history", problems)
    shop.set("qa_enable_renovation_purchase",false)
    shop.set("qa_isolated_save_path","")
    shop.set("qa_save_fault_stage","")
    shop.call("_new_game")
    shop.set("qa_isolated_save_path",prior_path)
    shop.set("qa_save_fault_stage",prior_fault)
    shop.set("qa_force_save_failure",prior_force)
    shop.set("qa_enable_renovation_purchase",prior_enabled)
    _clean_purchase_bridge()
    for suffix in ["",".bak",".pending",".draft"]:
        _expect(not FileAccess.file_exists(PurchaseGuard.QA_PATH+suffix), "DEV148 financial fixture left behind", problems)
    print("DEV148 FINANCIAL LEDGER QA: original operating fields, pure projection, explicit QA purchases, real day close/retry, byte preservation, closed-day recovery, next-day rollover, ledger/chart read-only, legacy and overflow")

# DEV149 isolated placement foundation: use real production save writer,
# but never apply a fixture payload to the live game or create world nodes.
func _placement_foundation(shop: Node, problems: Array[String]) -> void:
    var live_before: Dictionary = shop.call("_build_save_payload")
    var prior_fault: String = str(shop.get("qa_save_fault_stage"))
    var prior_recovered: bool = bool(shop.get("recovered_save"))
    var path: String = Placement.QA_PATH
    var wrong_path: String = "user://lcg_p05_qa_dev149_wrong_path.json"
    for target in [path, wrong_path]:
        for suffix in ["", ".pending", ".bak", ".draft"]:
            if FileAccess.file_exists(target + suffix):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(target + suffix))
    shop.set("qa_save_fault_stage", "")
    var seed: Dictionary = live_before.duplicate(true)
    seed.erase(Ownership.LIVE_KEY)
    seed["cash"] = 100
    var empty: Dictionary = Placement.decode(seed)
    _expect(bool(empty.get("ok", false)) and bool(empty.get("legacy", false)) and not seed.has(Placement.KEY), "DEV149 legacy empty placement", problems)
    _expect(not Placement.PLAYER_PLACEMENT_ENABLED and not bool(Placement.player_eligibility().get("ok", false)), "DEV149 public gate", problems)
    var fixture: Dictionary = seed
    for item in ["ReadingChair", "EntryPlantStand", "DeskLamp", "DeskBooks"]:
        var acquired: Dictionary = PurchaseGuard.prepare_qa(fixture, item, 5)
        _expect(bool(acquired.get("ok", false)), "DEV149 fixture acquisition " + item, problems)
        if not bool(acquired.get("ok", false)):
            shop.set("qa_save_fault_stage", prior_fault)
            return
        fixture = acquired["payload"]
    fixture[Placement.KEY] = Placement.empty_state()
    var baseline: Dictionary = fixture.duplicate(true)
    var before_totals: Dictionary = Accounting.summarize(baseline)
    _expect(bool(before_totals.get("ok", false)) and int(baseline["cash"]) == 80 and int(before_totals.get("lifetime_outflow", -1)) == 20, "DEV149 fixture accounting baseline", problems)
    _expect(not bool(Placement.stage_pose(baseline, 1, "fixture_floor", 7, 1, 0, false).get("ok", false)), "DEV149 disabled stage", problems)
    _expect(not bool(Placement.stage_retract(baseline, 1, false).get("ok", false)), "DEV149 disabled retract", problems)
    for pair in [
        [1, "fixture_floor", 3, 3, 0, "protected_space"],
        [1, "fixture_floor", 0, 0, 0, "protected_space"],
        [1, "fixture_floor", 10, 8, 1, "outside_zone"],
        [3, "fixture_floor", 7, 1, 0, "incompatible_surface"],
        [3, "fixture_table", 0, 0, 0, "protected_space"],
        [1, "missing_zone", 7, 1, 0, "unknown_zone"],
        [1, "fixture_floor", 7.5, 1, 0, "invalid_pose"],
        [1, "fixture_floor", 7, 1, 4, "invalid_pose"],
        [1, "fixture_floor", NAN, 1, 0, "invalid_pose"],
        [99, "fixture_floor", 7, 1, 0, "unowned_instance"]
    ]:
        var invalid: Dictionary = Placement.stage_pose(baseline, pair[0], pair[1], pair[2], pair[3], pair[4], true)
        _expect(invalid.get("reason") == pair[5], "DEV149 rejection " + str(pair[5]), problems)
    _expect(bool(Placement.stage_pose(baseline, 1, "fixture_floor", 10, 7, 0, true).get("ok", false)), "DEV149 exact boundary contact", problems)
    var first: Dictionary = Placement.stage_pose(baseline, 1, "fixture_floor", 7, 1, 0, true)
    _expect(bool(first.get("ok", false)), "DEV149 first placement", problems)
    if bool(first.get("ok", false)):
        var placed: Dictionary = first["payload"]
        var second: Dictionary = Placement.stage_pose(placed, 2, "fixture_floor", 9, 1, 0, true)
        _expect(bool(second.get("ok", false)), "DEV149 touching footprints", problems)
        if bool(second.get("ok", false)):
            var two: Dictionary = second["payload"]
            _expect(Placement.stage_pose(two, 1, "fixture_floor", 7, 1, 1, true).get("reason") == "occupied_space", "DEV149 rotated overlap", problems)
            _expect(Placement.stage_pose(two, 2, "fixture_floor", 8, 1, 0, true).get("reason") == "occupied_space", "DEV149 moving overlap", problems)
            var moved: Dictionary = Placement.stage_pose(two, 1, "fixture_floor", 7, 5, 1, true)
            _expect(bool(moved.get("ok", false)), "DEV149 rotate and move", problems)
            if bool(moved.get("ok", false)):
                var three: Dictionary = Placement.stage_pose(moved["payload"], 3, "fixture_table", 2, 0, 0, true)
                _expect(bool(three.get("ok", false)), "DEV149 tabletop support", problems)
                if bool(three.get("ok", false)):
                    var four: Dictionary = Placement.stage_pose(three["payload"], 4, "fixture_table", 3, 0, 0, true)
                    _expect(bool(four.get("ok", false)), "DEV149 independent tabletop footprints", problems)
                    if bool(four.get("ok", false)):
                        var retracted: Dictionary = Placement.stage_retract(four["payload"], 1, true)
                        _expect(bool(retracted.get("ok", false)), "DEV149 retract", problems)
                        if bool(retracted.get("ok", false)):
                            var final_state: Dictionary = retracted["payload"]
                            _expect(Placement.stage_retract(final_state, 1, true).get("reason") == "not_placed", "DEV149 repeat retract", problems)
                            _expect(bool(Placement.stage_pose(final_state, 1, "fixture_floor", 7, 5, 1, true).get("ok", false)), "DEV149 reuse without repurchase", problems)
                            var unchanged: Dictionary = final_state.duplicate(true)
                            unchanged.erase(Placement.KEY)
                            var original: Dictionary = baseline.duplicate(true)
                            original.erase(Placement.KEY)
                            _expect(unchanged == original and Accounting.summarize(final_state) == before_totals and (unchanged["stock"] as Array).size() == 27, "DEV149 immutable acquisition/cash/business", problems)
            var malformed: Dictionary = two.duplicate(true)
            malformed[Placement.KEY]["records"].append(malformed[Placement.KEY]["records"][0].duplicate(true))
            _expect(Placement.decode(malformed).get("reason") == "duplicate_placement", "DEV149 duplicate record", problems)
            malformed = two.duplicate(true)
            malformed[Placement.KEY]["records"][0]["x"] = 8
            _expect(Placement.decode(malformed).get("reason") == "occupied_space", "DEV149 invalid persisted collision", problems)
            malformed = two.duplicate(true)
            malformed[Placement.KEY]["schema"] = 2
            _expect(not bool(Placement.decode(malformed).get("ok", false)), "DEV149 unknown schema", problems)
            malformed = two.duplicate(true)
            malformed[Placement.KEY]["records"][0]["extra"] = true
            _expect(not bool(Placement.decode(malformed).get("ok", false)), "DEV149 unknown record field", problems)
            # Publish baseline, inject pre-publish and promotion failures;
            # use actual parsed pending payload for the second transaction.
            _expect(bool(shop.call("_write_save_safely", path, baseline)), "DEV149 baseline publication", problems)
            var primary_bytes: String = FileAccess.get_file_as_string(path)
            shop.set("qa_save_fault_stage", "before_publish")
            _expect(not bool(shop.call("_write_save_safely", path, placed)), "DEV149 before publish fault", problems)
            _expect(FileAccess.get_file_as_string(path) == primary_bytes and not FileAccess.file_exists(path + ".pending") and not FileAccess.file_exists(path + ".bak"), "DEV149 failed publish byte protection", problems)
            var old: Dictionary = shop.call("_select_valid_save_data", path)
            _expect(old == JSON.parse_string(primary_bytes), "DEV149 unpublished draft ignored", problems)
            shop.set("qa_save_fault_stage", "promote")
            _expect(bool(shop.call("_write_save_safely", path, placed)), "DEV149 committed pending", problems)
            var pending_bytes: String = FileAccess.get_file_as_string(path + ".pending")
            _expect(pending_bytes == JSON.stringify(placed) and FileAccess.get_file_as_string(path) == primary_bytes, "DEV149 pending/primary bytes", problems)
            var recovered: Dictionary = shop.call("_select_valid_save_data", path)
            _expect(recovered == JSON.parse_string(pending_bytes) and bool(Placement.decode(recovered).get("ok", false)), "DEV149 pending JSON recovery", problems)
            var retry: Dictionary = Placement.stage_pose(recovered, 2, "fixture_floor", 9, 1, 0, true)
            _expect(bool(retry.get("ok", false)), "DEV149 recovered placement stage", problems)
            if bool(retry.get("ok", false)):
                var retry_payload: Dictionary = retry["payload"]
                _expect(not bool(shop.call("_write_save_safely", path, retry_payload)), "DEV149 protected pending retry", problems)
                _expect(FileAccess.get_file_as_string(path) == primary_bytes and FileAccess.get_file_as_string(path + ".pending") == pending_bytes and not FileAccess.file_exists(path + ".bak"), "DEV149 pending retry byte protection", problems)
                shop.set("qa_save_fault_stage", "")
                _expect(bool(shop.call("_write_save_safely", path, retry_payload)), "DEV149 publish actual recovered retry", problems)
                var committed_bytes: String = FileAccess.get_file_as_string(path)
                _expect(committed_bytes == JSON.stringify(retry_payload) and FileAccess.get_file_as_string(path + ".bak") == pending_bytes and not FileAccess.file_exists(path + ".pending"), "DEV149 actual recovered primary/backup bytes", problems)
                var restored: Dictionary = shop.call("_read_save_data", path)
                var decoded: Dictionary = Placement.decode(restored)
                _expect(restored == JSON.parse_string(committed_bytes) and bool(decoded.get("ok", false)) and (decoded.get("state", {}).get("records", []) as Array).size() == 2 and Accounting.summarize(restored) == before_totals, "DEV149 recovered occupancy/accounting", problems)
                # Recognized incompatible backup must survive rotation.
                var bad_backup: Dictionary = restored.duplicate(true)
                bad_backup[Placement.KEY]["schema"] = 99
                var bad_bytes: String = JSON.stringify(bad_backup)
                var file: FileAccess = FileAccess.open(path + ".bak", FileAccess.WRITE)
                if file != null:
                    file.store_string(bad_bytes)
                    file.close()
                _expect(file != null and not bool(shop.call("_write_save_safely", path, retry_payload)) and not bool(shop.call("_promote_pending_save", path)), "DEV149 incompatible backup blocks write/promotion", problems)
                _expect(FileAccess.get_file_as_string(path) == committed_bytes and FileAccess.get_file_as_string(path + ".bak") == bad_bytes and not FileAccess.file_exists(path + ".pending"), "DEV149 incompatible backup bytes", problems)
                _expect(not bool(shop.call("_apply_save_payload", restored)) and live_before == shop.call("_build_save_payload"), "DEV149 live apply rejection", problems)
                _expect(not bool(shop.call("_write_save_safely", wrong_path, restored)) and not FileAccess.file_exists(wrong_path), "DEV149 wrong path denied before draft", problems)
                var stray: FileAccess = FileAccess.open(wrong_path, FileAccess.WRITE)
                if stray != null:
                    stray.store_string(committed_bytes)
                    stray.close()
                _expect(stray != null and (shop.call("_read_save_data", wrong_path) as Dictionary).is_empty() and not bool(shop.call("_write_save_safely", wrong_path, live_before)) and FileAccess.get_file_as_string(wrong_path) == committed_bytes, "DEV149 misrouted fixture preserved", problems)
                shop.set("qa_mode", false)
                var disabled_write: bool = not bool(shop.call("_write_save_safely", path, restored))
                var disabled_read: bool = (shop.call("_read_save_data", path) as Dictionary).is_empty()
                shop.set("qa_mode", true)
                _expect(disabled_write and disabled_read and FileAccess.get_file_as_string(path) == committed_bytes, "DEV149 production mode isolation", problems)
    _expect(live_before == shop.call("_build_save_payload") and fixture == baseline, "DEV149 live and input unchanged", problems)
    shop.set("qa_save_fault_stage", prior_fault)
    shop.set("recovered_save", prior_recovered)
    for target in [path, wrong_path]:
        for suffix in ["", ".pending", ".bak", ".draft"]:
            if FileAccess.file_exists(target + suffix):
                DirAccess.remove_absolute(ProjectSettings.globalize_path(target + suffix))
            _expect(not FileAccess.file_exists(target + suffix), "DEV149 isolated fixture cleanup", problems)
    print("DEV149 PLACEMENT FOUNDATION QA: fixture footprints/surfaces, protected space, rotation/move/retract/reuse, immutable ownership/cash, pending retry/recovery, incompatible backup and wrong-path isolation")

# Survey actual imported model scenes and live shop geometry without adding
# nodes, advancing the clock, changing RNG, writing files or approving placement.
func _actual_geometry(shop: Node, problems: Array[String]) -> void:
    var world: Node3D = shop.get("world")
    var before: Dictionary = shop.call("_build_save_payload")
    var children: int = world.get_child_count()
    var random_state: int = (shop.get("rng") as RandomNumberGenerator).state
    var survey: Dictionary = Geometry.survey(shop)
    _expect(bool(survey.get("ok",false)), "DEV149 actual geometry survey: " + str(survey.get("reason","unknown")), problems)
    if not bool(survey.get("ok",false)):
        return
    var models: Dictionary = survey["models"]
    var fixtures: Dictionary = survey["architecture"]
    var room: Rect2 = survey["room"]
    _expect(models.size()==8 and (survey["shelves"] as Dictionary).size()==9 and (survey["arrivals"] as Array).size()==9, "DEV149 actual model/shelf count", problems)
    for id in models:
        var bounds: AABB = models[id]["bounds"]
        _expect(Geometry.valid_bounds(bounds), "DEV149 actual model bounds " + str(id), problems)
        print("DEV149 GEOMETRY MODEL: ",id," surface=",models[id]["surface"]," origin=",bounds.position," size=",bounds.size)
    for id in fixtures:
        var bounds: AABB = fixtures[id]
        print("DEV149 GEOMETRY FIXTURE: ",id," origin=",bounds.position," size=",bounds.size)
    for id in survey["shelves"]:
        var bounds: AABB = survey["shelves"][id]
        print("DEV149 GEOMETRY SHELF: ",id," origin=",bounds.position," size=",bounds.size," arrival=",survey["arrivals"][int(id)])
    var floor: AABB = fixtures["Floor"]
    var counter: AABB = fixtures["CashRegisterCounter"]
    var top: AABB = fixtures["CounterTop"]
    var rear_left: AABB = fixtures["BackWallLeft"]
    var rear_right: AABB = fixtures["BackWallRight"]
    _expect(is_equal_approx(floor.size.x,17.6) and is_equal_approx(floor.size.z,17.6) and is_equal_approx(floor.end.y,0.0), "DEV149 floor measured against source", problems)
    _expect(is_equal_approx(counter.size.x,3.2) and is_equal_approx(counter.size.z,1.25) and is_equal_approx(top.end.y,1.445), "DEV149 checkout measured against source", problems)
    _expect(is_equal_approx(rear_right.position.x-rear_left.end.x,1.5), "DEV149 measured staff doorway", problems)
    _expect(room.size.x>16.0 and room.size.y>16.0 and Geometry.xz(floor).encloses(room), "DEV149 interior envelope", problems)
    var route_only: Dictionary = survey.duplicate(true)
    var routes: Array[Dictionary] = []
    var solids: Array[Dictionary] = []
    for region in survey["regions"]:
        if region["kind"]=="route":
            routes.append(region)
        else:
            solids.append(region)
    route_only["regions"]=routes
    var fixtures_only: Dictionary = survey.duplicate(true)
    fixtures_only["regions"]=solids
    _expect(routes.size()>=40 and not solids.is_empty(), "DEV149 protected region coverage", problems)
    # Source-reviewed independent objects must retain individual bounds,
    # without reintroducing a room-spanning empty container envelope.
    for group_name in ["ShopPersonality","LicensedFurnishingAccents"]:
        var group: Node3D = world.get_node_or_null(group_name) as Node3D
        _expect(group != null and not survey["fixed"].has(group_name), "DEV149 split fixture group " + group_name, problems)
        if group == null:
            continue
        for member in group.get_children():
            if not member is Node3D:
                continue
            var box: AABB = Geometry.measured_bounds(shop,member,world)
            var key: String = group_name + "/" + str(member.name)
            if Geometry.valid_bounds(box) and box.end.y > floor.end.y+0.12 and box.position.y < floor.end.y+2.4 and room.intersects(Geometry.xz(box)):
                _expect(survey["fixed"].has(key) and survey["fixed"].get(key)==box, "DEV149 individual fixture protection " + key, problems)
                var point: Vector2 = Geometry.xz(box).get_center()
                if room.has_point(point):
                    var hit: Dictionary = Geometry.floor_candidate(fixtures_only,"ReadingChair",point,0,0.1)
                    _expect(hit.get("reason")=="protected_space" or hit.get("reason")=="outside_room", "DEV149 individual obstacle rejects placement " + key, problems)
    for region in routes:
        print("DEV149 GEOMETRY ROUTE: ",region["id"]," rect=",region["rect"])
    for region in solids:
        print("DEV149 GEOMETRY PROTECTED: ",region["id"]," rect=",region["rect"])
    var chair: AABB = models["ReadingChair"]["bounds"]
    var factor: float = minf(20.0,0.35/maxf(chair.size.x,maxf(chair.size.y,chair.size.z)))
    var entry: Vector3 = survey["entry"]
    var checkout: Vector3 = survey["checkout"]
    _expect(Geometry.floor_candidate(route_only,"ReadingChair",Vector2(entry.x,entry.z),0,factor).get("reason")=="protected_space", "DEV149 entrance route protected", problems)
    _expect(Geometry.floor_candidate(route_only,"ReadingChair",Vector2(checkout.x,checkout.z),1,factor).get("reason")=="protected_space", "DEV149 checkout route protected", problems)
    _expect(Geometry.floor_candidate(fixtures_only,"ReadingChair",Vector2(counter.get_center().x,counter.get_center().z),0,factor).get("reason")=="protected_space", "DEV149 counter protected", problems)
    for arrival in survey["arrivals"]:
        var point: Vector3 = arrival
        _expect(Geometry.floor_candidate(route_only,"ReadingChair",Vector2(point.x,point.z),0,factor).get("reason")=="protected_space", "DEV149 shelf approach protected", problems)
    _expect(Geometry.floor_candidate(survey,"ReadingChair",room.end+Vector2.ONE,0,factor).get("reason")=="outside_room", "DEV149 wall limit", problems)
    _expect(Geometry.floor_candidate(survey,"DeskLamp",room.get_center(),0,1.0).get("reason")=="unsupported_surface", "DEV149 tabletop floor rejection", problems)
    _expect(Geometry.floor_candidate(survey,"ReadingChair",room.get_center(),4,factor).get("reason")=="invalid_candidate", "DEV149 rotation range", problems)
    _expect(Geometry.floor_candidate(survey,"ReadingChair",room.get_center(),0,NAN).get("reason")=="invalid_candidate", "DEV149 nonfinite scale", problems)
    # Rotation math checked independently of obstacles at a measured room point.
    # Clearing regions here is a diagnostic copy, NOT a valid placement approval.
    var math_only: Dictionary = survey.duplicate(true)
    math_only["regions"]=[]
    var normal: Dictionary = Geometry.floor_candidate(math_only,"ReadingChair",room.get_center(),0,factor)
    var rotated: Dictionary = Geometry.floor_candidate(math_only,"ReadingChair",room.get_center(),1,factor)
    _expect(bool(normal.get("ok",false)) and bool(rotated.get("ok",false)), "DEV149 measured rotation math", problems)
    if bool(normal.get("ok",false)) and bool(rotated.get("ok",false)):
        var n: Rect2 = normal["rect"]
        var t: Rect2 = rotated["rect"]
        _expect(is_equal_approx(n.size.x,t.size.y) and is_equal_approx(n.size.y,t.size.x) and n.get_center().is_equal_approx(t.get_center()), "DEV149 measured footprint rotation", problems)
    # Non-square measured model verifies a real footprint dimension swap.
    # The math-only copy is not used to approve an actual position.
    var stand_normal: Dictionary = Geometry.floor_candidate(math_only,"EntryPlantStand",room.get_center(),0,1.0)
    var stand_rotated: Dictionary = Geometry.floor_candidate(math_only,"EntryPlantStand",room.get_center(),1,1.0)
    _expect(bool(stand_normal.get("ok",false)) and bool(stand_rotated.get("ok",false)), "DEV149 non-square rotation candidates", problems)
    if bool(stand_normal.get("ok",false)) and bool(stand_rotated.get("ok",false)):
        var sn: Rect2 = stand_normal["rect"]
        var sr: Rect2 = stand_rotated["rect"]
        _expect(not is_equal_approx(sn.size.x,sn.size.y) and is_equal_approx(sn.size.x,sr.size.y) and is_equal_approx(sn.size.y,sr.size.x), "DEV149 non-square rotation dimension swap", problems)
    # Count actual unobstructed diagnostic samples; no predetermined slot.
    var samples: int = 0
    var allowed: int = 0
    var first_allowed: Vector2 = Vector2.ZERO
    for x in range(-7,8):
        for z in range(-7,8):
            var point: Vector2 = Vector2(x,z)
            samples+=1
            if bool(Geometry.floor_candidate(survey,"ReadingChair",point,0,factor).get("ok",false)):
                if allowed==0:
                    first_allowed=point
                allowed+=1
    _expect(samples==225 and allowed>0, "DEV149 no clear diagnostic samples after fixture split", problems)
    print("DEV149 GEOMETRY SAMPLE: room=",room," fixed=",solids.size()," routes=",routes.size()," samples=",samples," clear=",allowed," first_clear=",first_allowed," explicit_test_scale=",factor)
    print("DEV149 GEOMETRY GROUP SPLIT QA: per-object protection, non-square rotation, positive diagnostic sample gate")
    _expect(before==shop.call("_build_save_payload") and world.get_child_count()==children and (shop.get("rng") as RandomNumberGenerator).state==random_state, "DEV149 geometry survey changed live game", problems)
    shop.set("qa_mode",false)
    var denied: Dictionary = Geometry.survey(shop)
    shop.set("qa_mode",true)
    _expect(denied.get("reason")=="qa_disabled", "DEV149 public geometry survey gate", problems)
    print("DEV149 ACTUAL GEOMETRY QA: measured eight imported models, live architecture/shelves/fixtures, source route envelopes, conservative bounds, rotation and read-only isolation")

# MAT-D01: inspect real active slots, not just a palette flag or screenshot.
func _mat_profile_matches(anchor: Node3D,id: String) -> bool:
    if not is_instance_valid(anchor):
        return false
    var entry: Dictionary=DecorCatalog.lookup(id)
    var palette: Array=entry["palette"]
    var packed: PackedScene=load(str(entry["asset"])) as PackedScene
    var raw:=Node3D.new()
    raw.add_child(packed.instantiate())
    var source_meshes:=raw.find_children("*","MeshInstance3D",true,false)
    var actual_meshes:=anchor.find_children("*","MeshInstance3D",true,false)
    var ok: bool=source_meshes.size()==actual_meshes.size() and not source_meshes.is_empty()
    if ok:
        for i in range(source_meshes.size()):
            var source: MeshInstance3D=source_meshes[i] as MeshInstance3D
            var actual: MeshInstance3D=actual_meshes[i] as MeshInstance3D
            if source.mesh.get_surface_count()!=actual.mesh.get_surface_count():
                ok=false
                break
            for surface in range(source.mesh.get_surface_count()):
                var original: Material=source.get_active_material(surface)
                var active: Material=actual.get_active_material(surface)
                if palette.is_empty():
                    ok=ok and original==active and source.mesh==actual.mesh
                else:
                    var mat: StandardMaterial3D=active as StandardMaterial3D
                    if mat==null or surface>=palette.size():
                        ok=false
                        break
                    ok=ok and active!=original and mat.albedo_color.is_equal_approx(Color(str(palette[surface]))) and is_equal_approx(mat.roughness,0.94) and not mat.emission_enabled
    raw.free()
    return ok

func _mat_decor_profiles(shop: Node,problems: Array[String]) -> void:
    var before: Dictionary=shop.call("_build_save_payload")
    var group: Node3D=(shop.get("world") as Node3D).get_node_or_null("LicensedFurnishingAccents") as Node3D
    var checked: int=0
    for entry in DecorCatalog.entries():
        var id: String=entry["id"]
        var packed: PackedScene=load(str(entry["asset"])) as PackedScene
        var raw:=Node3D.new()
        var instance:=Node3D.new()
        var sibling:=Node3D.new()
        var catalogue:=Node3D.new()
        for anchor in [raw,instance,sibling,catalogue]:
            anchor.add_child(packed.instantiate())
        var original_bounds: AABB=shop.call("_preview_mesh_bounds",raw,Transform3D.IDENTITY)
        var source_state: Array=[]
        for node in raw.find_children("*","MeshInstance3D",true,false):
            var visual: MeshInstance3D=node as MeshInstance3D
            for surface in range(visual.mesh.get_surface_count()):
                var material: StandardMaterial3D=visual.get_active_material(surface) as StandardMaterial3D
                source_state.append([material,material.albedo_color,material.roughness,material.emission_enabled] if material!=null else [null])
        var applied: bool=bool(shop.call("_apply_decor_staged_palette",instance,id))
        var applied_sibling: bool=bool(shop.call("_apply_decor_staged_palette",sibling,id))
        var applied_catalogue: bool=bool(shop.call("_apply_renovation_preview_palette",catalogue,entry))
        _expect(applied and applied_sibling and applied_catalogue and _mat_profile_matches(instance,id) and _mat_profile_matches(sibling,id) and _mat_profile_matches(catalogue,id),"MAT-D01 profile slots "+id,problems)
        var after_state: Array=[]
        for node in raw.find_children("*","MeshInstance3D",true,false):
            var visual: MeshInstance3D=node as MeshInstance3D
            for surface in range(visual.mesh.get_surface_count()):
                var material: StandardMaterial3D=visual.get_active_material(surface) as StandardMaterial3D
                after_state.append([material,material.albedo_color,material.roughness,material.emission_enabled] if material!=null else [null])
        _expect(source_state==after_state,"MAT-D01 import material unchanged "+id,problems)
        for anchor in [instance,sibling,catalogue]:
            var actual: AABB=shop.call("_preview_mesh_bounds",anchor,Transform3D.IDENTITY)
            _expect(actual.position.is_equal_approx(original_bounds.position) and actual.size.is_equal_approx(original_bounds.size),"MAT-D01 bounds unchanged "+id,problems)
        if not (entry["palette"] as Array).is_empty():
            var a: MeshInstance3D=instance.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
            var b: MeshInstance3D=sibling.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
            var c: MeshInstance3D=catalogue.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
            var fixed: Node3D=group.get_node_or_null(id) as Node3D if is_instance_valid(group) else null
            _expect(a.mesh==b.mesh and a.mesh==c.mesh,"MAT-D01 bounded shared transient mesh "+id,problems)
            _expect(is_instance_valid(fixed) and _mat_profile_matches(fixed,id),"MAT-D01 actual fixed furnishing "+id,problems)
            if is_instance_valid(fixed):
                var fixed_mesh: MeshInstance3D=fixed.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
                for surface in range(a.mesh.get_surface_count()):
                    _expect(a.get_active_material(surface)==b.get_active_material(surface) and a.get_active_material(surface)==c.get_active_material(surface) and a.get_active_material(surface)!=fixed_mesh.get_active_material(surface),"MAT-D01 cached transient and isolated fixed material "+id,problems)
        raw.free()
        instance.free()
        sibling.free()
        catalogue.free()
        checked+=1
    _expect(checked==8 and (shop.get("renovation_preview_mesh_cache") as Dictionary).size()==3 and before==shop.call("_build_save_payload"),"MAT-D01 eight catalogue IDs, exact cache bound and business isolation",problems)
    print("MAT-D01 PROFILE QA: checked=",checked," canonical profiles=3 empty no-op=5; active slots, source ownership, bounds and fixed contexts")

# Actual physics-space query and transient scene visual. Freeze shop
# simulation across physics frames; no disk, stock or purchase changes.
func _placement_preview(shop: Node, problems: Array[String]) -> void:
    var before: Dictionary = shop.call("_build_save_payload")
    var world: Node3D = shop.get("world")
    var children: int = world.get_child_count()
    var shop_children: int = shop.get_child_count()
    var random_state: int = (shop.get("rng") as RandomNumberGenerator).state
    var old_process: bool = shop.is_processing()
    var old_physics: bool = shop.is_physics_processing()
    var old_paused: bool = bool(shop.get("paused"))
    var old_playing: bool = bool(shop.get("playing"))
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.set("paused",true)
    var controller = PlacementPreview.new()
    controller.name = "DEV149QAPreview"
    shop.add_child(controller)
    await physics_frame
    await physics_frame
    var found: Dictionary = controller.find_clear(shop,"EntryPlantStand",1.0,Vector2(-3,-2),true)
    _expect(bool(found.get("ok",false)), "DEV149 actual physics clear sample " + str(found.get("reason","")), problems)
    var clear_count: int = int(found.get("clear_count",0))
    var overlap_count: int = 0
    if bool(found.get("ok",false)):
        var point: Vector2 = found["centre"]
        var first: Dictionary = controller.show_pose(shop,"EntryPlantStand",point,0,1.0,true)
        _expect(bool(first.get("ok",false)) and controller.get_child_count()==1, "DEV149 actual first preview " + str(first.get("reason","")), problems)
        if bool(first.get("ok",false)):
            _expect(_mat_profile_matches(controller.get_child(0) as Node3D,"EntryPlantStand"),"MAT-D01 actual physics preview palette",problems)
            var first_id: int = int(first["visual_id"])
            var first_box: AABB = first["bounds"]
            var second: Dictionary = controller.show_pose(shop,"EntryPlantStand",point,1,1.0,true)
            _expect(bool(second.get("ok",false)) and controller.get_child_count()==1 and not is_instance_id_valid(first_id), "DEV149 actual rotate/replacement", problems)
            if bool(second.get("ok",false)):
                var second_box: AABB = second["bounds"]
                _expect(is_equal_approx(first_box.size.x,second_box.size.z) and is_equal_approx(first_box.size.z,second_box.size.x) and is_equal_approx(first_box.position.y,second_box.position.y), "DEV149 preview actual rotated bounds", problems)
                _expect(not bool(shop.call("_stock_visual_has_collision",controller)), "DEV149 preview adds no physical collider", problems)
        controller.clear_preview()
        _expect(controller.get_child_count()==0, "DEV149 explicit cancel cleanup", problems)
        var survey: Dictionary = Geometry.survey(shop)
        var entry: Vector3 = survey["entry"]
        var route: Dictionary = controller.show_pose(shop,"EntryPlantStand",Vector2(entry.x,entry.z),0,1.0,true)
        _expect(route.get("reason")=="protected_space" and controller.get_child_count()==0, "DEV149 preview protected route", problems)
        _expect(controller.show_pose(shop,"DeskLamp",point,0,1.0,true).get("reason")=="unsupported_surface", "DEV149 preview tabletop gate", problems)
        # Actual isolated StaticBody3D with no visual mesh. It is outside
        # ShopEnvironment, so only real physics (not survey) can catch it.
        var blocker := StaticBody3D.new()
        blocker.name = "DEV149PhysicsFixture"
        blocker.collision_layer = 1 << 30
        blocker.collision_mask = 0
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = Vector3(0.25,0.25,0.25)
        collision.shape = shape
        blocker.add_child(collision)
        shop.add_child(blocker)
        blocker.global_position = Vector3(point.x,float(survey["floor_y"])+0.14,point.y)
        await physics_frame
        await physics_frame
        var blocked: Dictionary = controller.show_pose(shop,"EntryPlantStand",point,0,1.0,true)
        overlap_count = int(blocked.get("hit_count",0))
        _expect(blocked.get("reason")=="physics_overlap" and (blocked.get("hit_ids",[]) as Array).has(blocker.get_instance_id()) and controller.get_child_count()==0, "DEV149 actual physics body rejected", problems)
        blocker.free()
        await physics_frame
        await physics_frame
        var reopened: Dictionary = controller.show_pose(shop,"EntryPlantStand",point,0,1.0,true)
        _expect(bool(reopened.get("ok",false)), "DEV149 collider removal recovery", problems)
        var denied: Dictionary = controller.show_pose(shop,"EntryPlantStand",point,0,1.0,false)
        _expect(denied.get("reason")=="qa_disabled_or_unsafe" and controller.get_child_count()==0, "DEV149 explicit gate clears preview", problems)
        _expect(bool(controller.show_pose(shop,"EntryPlantStand",point,0,1.0,true).get("ok",false)), "DEV149 reopen before mode revocation", problems)
        shop.set("playing",true)
        shop.set("paused",false)
        await process_frame
        await process_frame
        _expect(controller.get_child_count()==0, "DEV149 unsafe mode auto cleanup", problems)
        shop.set("paused",true)
        shop.set("playing",old_playing)
        shop.set("qa_mode",false)
        var public_denied: Dictionary = controller.show_pose(shop,"EntryPlantStand",point,0,1.0,true)
        shop.set("qa_mode",true)
        _expect(public_denied.get("reason")=="qa_disabled_or_unsafe" and controller.get_child_count()==0, "DEV149 production preview gate", problems)
    controller.clear_preview()
    controller.free()
    shop.set("playing",old_playing)
    shop.set("paused",old_paused)
    shop.set_process(old_process)
    shop.set_physics_process(old_physics)
    _expect(before==shop.call("_build_save_payload") and world.get_child_count()==children and shop.get_child_count()==shop_children and (shop.get("rng") as RandomNumberGenerator).state==random_state, "DEV149 actual preview live state/cleanup", problems)
    print("DEV149 PHYSICS PREVIEW QA: both-turn clear=",clear_count," / 225, fixture_hits=",overlap_count,", transient model/rotation/cancel/revocation/cleanup")

func _layout_pose(key: String,id: String,centre: Vector2,turn: int=0,support: String="") -> Dictionary:
    return {"key":key,"id":id,"centre":centre,"turn":turn,"support":support}

func _calibrated_layout(shop: Node,problems: Array[String]) -> void:
    var before: Dictionary=shop.call("_build_save_payload")
    var world: Node3D=shop.get("world")
    var world_children: int=world.get_child_count()
    var shop_children: int=shop.get_child_count()
    var rng: int=(shop.get("rng") as RandomNumberGenerator).state
    var old_process: bool=shop.is_processing()
    var old_physics: bool=shop.is_physics_processing()
    var old_paused: bool=bool(shop.get("paused"))
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.set("paused",true)
    var controller=CalibratedLayout.new()
    shop.add_child(controller)
    await physics_frame
    await physics_frame
    var snapshot: Dictionary=Geometry.survey(shop)
    var calibration: Dictionary=CalibratedLayout.calibration(snapshot)
    var calibrated: int=0
    var tabletop_count: int=0
    var combined_count: int=0
    var physical_rejected: bool=false
    _expect(bool(calibration.get("ok",false)), "DEV149 calibrated eight model survey",problems)
    if bool(calibration.get("ok",false)):
        var items: Dictionary=calibration["items"]
        for id in items:
            var dims: Vector3=items[id]["size"]
            var original: AABB=snapshot["models"][id]["bounds"]
            var factor: float=items[id]["factor"]
            _expect(dims.is_equal_approx(original.size*factor) and is_equal_approx(dims.y,float(CalibratedLayout.TARGET_HEIGHT[id])), "DEV149 uniform calibrated size "+id,problems)
            print("DEV149 CALIBRATED MODEL: ",id," size=",dims," scale=",factor)
            calibrated+=1
        _expect(calibrated==8,"DEV149 exact calibration count",problems)
        var stand_result: Dictionary=controller.find_floor(shop,"EntryPlantStand",Vector2(-5,-5),true)
        var chair_result: Dictionary=controller.find_floor(shop,"ReadingChair",Vector2(5,5),true)
        var lamp_result: Dictionary=controller.find_floor(shop,"ReadingFloorLamp",Vector2(5,-5),true)
        _expect(bool(stand_result.get("ok",false)) and bool(chair_result.get("ok",false)) and bool(lamp_result.get("ok",false)), "DEV149 three calibrated floor categories",problems)
        if bool(stand_result.get("ok",false)) and bool(chair_result.get("ok",false)) and bool(lamp_result.get("ok",false)):
            var centre: Vector2=stand_result["centre"]
            var stand: Dictionary=_layout_pose("stand","EntryPlantStand",centre)
            for id in ["DeskLamp","DeskBooks","EntryPlant","KeepsakeBearDecor","BotanicalTablePlant"]:
                var result: Dictionary=controller.show_layout(shop,[stand,_layout_pose("top",id,centre,0,"stand")],true)
                _expect(bool(result.get("ok",false)), "DEV149 actual mesh tabletop "+id+" "+str(result.get("reason","")),problems)
                if bool(result.get("ok",false)):
                    var staged: Node=controller.get_child(0)
                    _expect(_mat_profile_matches(staged.get_child(0) as Node3D,"EntryPlantStand") and _mat_profile_matches(staged.get_child(1) as Node3D,id),"MAT-D01 actual calibrated slots "+id,problems)
                    var a: AABB=result["records"]["stand"]["bounds"]
                    var b: AABB=result["records"]["top"]["bounds"]
                    _expect(is_equal_approx(a.end.y,b.position.y),"DEV149 tabletop physical contact height "+id,problems)
                    tabletop_count+=1
            var pair: Array=[stand,_layout_pose("plant","EntryPlant",centre+Vector2(-0.22,0),0,"stand"),_layout_pose("books","DeskBooks",centre+Vector2(0.22,0),0,"stand")]
            var combined: Array=pair.duplicate(true)
            combined.append(_layout_pose("chair","ReadingChair",chair_result["centre"]))
            combined.append(_layout_pose("lamp","ReadingFloorLamp",lamp_result["centre"],1))
            var result: Dictionary=controller.show_layout(shop,combined,true)
            combined_count=int(result.get("count",0))
            _expect(bool(result.get("ok",false)) and combined_count==5 and controller.get_child_count()==1 and not bool(shop.call("_stock_visual_has_collision",controller)), "DEV149 combined five independent models "+str(result.get("reason","")),problems)
            var overlapping: Array=[stand,_layout_pose("plant","EntryPlant",centre,0,"stand"),_layout_pose("books","DeskBooks",centre,0,"stand")]
            _expect(controller.show_layout(shop,overlapping,true).get("reason")=="layout_overlap" and controller.get_child_count()==0,"DEV149 tabletop sibling collision and atomic clear",problems)
            _expect(controller.show_layout(shop,[stand,_layout_pose("chair","ReadingChair",centre)],true).get("reason")=="layout_overlap","DEV149 floor sibling collision",problems)
            _expect(controller.show_layout(shop,[_layout_pose("plant","EntryPlant",centre,0,"missing")],true).get("reason")=="missing_table_support","DEV149 unsupported parent",problems)
            _expect(controller.show_layout(shop,[stand,_layout_pose("plant","EntryPlant",centre+Vector2(0.7,0),0,"stand")],true).get("reason")=="unsupported_table_footprint","DEV149 reject tabletop overhang",problems)
            _expect(controller.show_layout(shop,[stand,_layout_pose("plant","EntryPlant",centre+Vector2(0,0.22),0,"stand")],true).get("reason")=="unsupported_table_footprint","DEV149 reject narrow edge overhang",problems)
            _expect(controller.show_layout(shop,[stand,stand],true).get("reason")=="invalid_layout_pose","DEV149 unique transient keys",problems)
            var rotated: Dictionary=controller.show_layout(shop,[_layout_pose("stand","EntryPlantStand",centre,1),_layout_pose("plant","EntryPlant",centre+Vector2(0,0.22),1,"stand")],true)
            _expect(bool(rotated.get("ok",false)), "DEV149 rotated support and object "+str(rotated.get("reason","")),problems)
            var fixture:=StaticBody3D.new()
            fixture.collision_layer=1 << 30
            fixture.collision_mask=0
            var collision:=CollisionShape3D.new()
            var shape:=BoxShape3D.new()
            shape.size=Vector3(0.12,0.12,0.12)
            collision.shape=shape
            fixture.add_child(collision)
            shop.add_child(fixture)
            fixture.global_position=Vector3(centre.x,float(snapshot["floor_y"])+0.65+0.10,centre.y)
            await physics_frame
            await physics_frame
            physical_rejected=controller.show_layout(shop,[stand,_layout_pose("plant","EntryPlant",centre,0,"stand")],true).get("reason")=="physics_overlap"
            _expect(physical_rejected and controller.get_child_count()==0,"DEV149 actual tabletop physics obstruction",problems)
            fixture.free()
            await physics_frame
            await physics_frame
            _expect(bool(controller.show_layout(shop,pair,true).get("ok",false)),"DEV149 layout recovery after physics removal",problems)
            _expect(controller.show_layout(shop,pair,false).get("reason")=="qa_disabled_or_unsafe" and controller.get_child_count()==0,"DEV149 explicit layout revoke",problems)
    controller.clear_layout()
    controller.free()
    shop.set("paused",old_paused)
    shop.set_process(old_process)
    shop.set_physics_process(old_physics)
    _expect(tabletop_count==5 and before==shop.call("_build_save_payload") and world.get_child_count()==world_children and shop.get_child_count()==shop_children and (shop.get("rng") as RandomNumberGenerator).state==rng,"DEV149 calibrated layout isolation and five supported models",problems)
    print("DEV149 CALIBRATED LAYOUT QA: models=",calibrated," supported=",tabletop_count," combined=",combined_count," tabletop_physics_rejected=",physical_rejected)

# Real calibrated geometry plus the preexisting guarded durable writer.
func _owned_calibrated_layout(shop: Node,problems: Array[String]) -> void:
    var before: Dictionary=shop.call("_build_save_payload")
    var old_paused: bool=bool(shop.get("paused"))
    var old_process: bool=shop.is_processing()
    var old_physics: bool=shop.is_physics_processing()
    var old_fault: String=str(shop.get("qa_save_fault_stage"))
    var children: int=shop.get_child_count()
    shop.set("paused",true)
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.set("qa_save_fault_stage","")
    var path: String=Placement.QA_PATH
    for suffix in ["",".pending",".bak",".draft"]:
        if FileAccess.file_exists(path+suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
    var controller=CalibratedLayout.new()
    shop.add_child(controller)
    await physics_frame
    await physics_frame
    var seed: Dictionary=before.duplicate(true)
    seed.erase(Ownership.LIVE_KEY)
    seed["cash"]=100
    var ready: bool=true
    for id in ["EntryPlantStand","EntryPlant","ReadingChair"]:
        var acquired: Dictionary=PurchaseGuard.prepare_qa(seed,id,5)
        if not bool(acquired.get("ok",false)):
            ready=false
            break
        seed=acquired["payload"]
    var stand: Dictionary=controller.find_floor(shop,"EntryPlantStand",Vector2(-5,-5),true)
    var chair: Dictionary=controller.find_floor(shop,"ReadingChair",Vector2(5,5),true)
    ready=ready and bool(stand.get("ok",false)) and bool(chair.get("ok",false))
    _expect(ready,"TR18 calibrated owned fixture prerequisites",problems)
    if ready:
        var centre: Vector2=stand["centre"]
        var chair_centre: Vector2=chair["centre"]
        _expect(bool(controller.begin_owned_layout(shop,seed,true).get("ok",false)),"TR18 durable empty layout",problems)
        _expect(bool(controller.change_owned_pose(shop,1,centre,0,0,false,true).get("ok",false)),"TR18 owned stand placement",problems)
        _expect(bool(controller.change_owned_pose(shop,2,centre,0,1,false,true).get("ok",false)),"TR18 owned tabletop placement",problems)
        _expect(bool(controller.change_owned_pose(shop,3,chair_centre,0,0,false,true).get("ok",false)),"TR18 owned chair placement",problems)
        # One atomic support/dependent rotation, not three durable edits.
        var original_group: Dictionary=controller.owned_snapshot()
        var group_bytes: String=FileAccess.get_file_as_string(path)
        var group_stage: int=controller.get_child(0).get_instance_id()
        var rotate_group: Array=[{"instance_id":2,"centre":centre,"turn":0,"support":1,"retract":true},{"instance_id":1,"centre":centre,"turn":1,"support":0,"retract":false},{"instance_id":2,"centre":centre,"turn":1,"support":1,"retract":false}]
        shop.set("qa_save_fault_stage","before_publish")
        _expect(controller.change_owned_batch(shop,rotate_group,true).get("reason")=="not_published","TR18 group save failure rejected",problems)
        _expect(controller.owned_snapshot()==original_group and FileAccess.get_file_as_string(path)==group_bytes and controller.get_child(0).get_instance_id()==group_stage,"TR18 group failure retains exact scene and bytes",problems)
        shop.set("qa_save_fault_stage","")
        var batch: Dictionary=controller.change_owned_batch(shop,rotate_group,true)
        _expect(bool(batch.get("ok",false)) and int(batch.get("count",-1))==3,"TR18 support and dependent rotate atomically",problems)
        if bool(batch.get("ok",false)):
            var rotated_group: Dictionary=controller.owned_snapshot()
            _expect(rotated_group!=original_group and bool(controller.restore_owned_layout(shop,true).get("ok",false)) and controller.owned_snapshot()==JSON.parse_string(JSON.stringify(rotated_group)),"TR18 group reload retains committed arrangement",problems)
            var reset_group: Array=[{"instance_id":2,"centre":centre,"turn":1,"support":1,"retract":true},{"instance_id":1,"centre":centre,"turn":0,"support":0,"retract":false},{"instance_id":2,"centre":centre,"turn":0,"support":1,"retract":false}]
            _expect(bool(controller.change_owned_batch(shop,reset_group,true).get("ok",false)),"TR18 group return original arrangement",problems)
        var placed: Dictionary=controller.owned_snapshot()
        var primary: String=FileAccess.get_file_as_string(path)
        var stage_id: int=controller.get_child(0).get_instance_id() if controller.get_child_count()==1 else -1
        _expect(controller.change_owned_pose(shop,1,centre,1,0,false,true).get("reason")=="support_has_dependents","TR18 supported stand move rejected",problems)
        _expect(controller.change_owned_pose(shop,1,centre,0,0,true,true).get("reason")=="support_has_dependents","TR18 supported stand retract rejected",problems)
        _expect(not bool(controller.change_owned_pose(shop,3,centre,0,0,false,true).get("ok",false)),"TR18 occupied real geometry move rejected",problems)
        _expect(not bool(controller.change_owned_pose(shop,2,centre+Vector2(0.7,0),0,1,false,true).get("ok",false)),"TR18 unsupported overhang move rejected",problems)
        _expect(controller.owned_snapshot()==placed and FileAccess.get_file_as_string(path)==primary and controller.get_child_count()==1 and controller.get_child(0).get_instance_id()==stage_id,"TR18 rejected operations preserve rendered layout and bytes",problems)
        var duplicate_controller=CalibratedLayout.new()
        shop.add_child(duplicate_controller)
        _expect(duplicate_controller.restore_owned_layout(shop,true).get("reason")=="owned_session_active" and duplicate_controller.get_child_count()==0 and duplicate_controller.owned_snapshot().is_empty(),"TR18 duplicate owned scene session rejected",problems)
        _expect(controller.owned_snapshot()==placed and FileAccess.get_file_as_string(path)==primary and controller.get_child_count()==1 and controller.get_child(0).get_instance_id()==stage_id,"TR18 duplicate session leaves owner and disk intact",problems)
        duplicate_controller.free()
        shop.set("qa_save_fault_stage","before_publish")
        _expect(controller.change_owned_pose(shop,3,chair_centre,1,0,false,true).get("reason")=="not_published","TR18 real move before publication failure",problems)
        _expect(controller.owned_snapshot()==placed and FileAccess.get_file_as_string(path)==primary and controller.get_child_count()==1 and controller.get_child(0).get_instance_id()==stage_id,"TR18 failed write keeps old layout",problems)
        shop.set("qa_save_fault_stage","promote")
        _expect(bool(controller.change_owned_pose(shop,3,chair_centre,1,0,false,true).get("ok",false)) and FileAccess.file_exists(path+".pending"),"TR18 committed pending real rotation",problems)
        var rotated: Dictionary=controller.owned_snapshot()
        controller.clear_layout()
        _expect(bool(controller.restore_owned_layout(shop,true).get("ok",false)) and controller.owned_snapshot()==JSON.parse_string(JSON.stringify(rotated)) and controller.get_child_count()==1,"TR18 reload committed pending real geometry",problems)
        shop.set("qa_save_fault_stage","")
        _expect(bool(controller.change_owned_pose(shop,2,centre,0,1,true,true).get("ok",false)),"TR18 retract dependent first",problems)
        _expect(bool(controller.change_owned_pose(shop,1,centre,1,0,false,true).get("ok",false)),"TR18 rotate cleared support",problems)
        # Find an alternative using the actual survey, not a synthetic grid.
        var moved: bool=false
        for prefer in [Vector2(5,-5),Vector2(-5,5),Vector2(0,-7)]:
            var alternative: Dictionary=controller.find_floor(shop,"EntryPlantStand",prefer,true)
            if not bool(alternative.get("ok",false)):
                continue
            var target: Vector2=alternative["centre"]
            if target.distance_to(centre)<0.5:
                continue
            var move_result: Dictionary=controller.change_owned_pose(shop,1,target,1,0,false,true)
            if bool(move_result.get("ok",false)):
                var moved_bounds: AABB=move_result["records"]["1"]["bounds"]
                moved=Vector2(moved_bounds.get_center().x,moved_bounds.get_center().z).is_equal_approx(target)
                break
        _expect(moved,"TR18 translated owned stand to a different validated real centre",problems)
        _expect(bool(controller.change_owned_pose(shop,1,centre,1,0,true,true).get("ok",false)),"TR18 retract cleared support",problems)
        _expect(bool(controller.change_owned_pose(shop,1,centre,0,0,false,true).get("ok",false)),"TR18 reuse same owned support",problems)
        _expect(bool(controller.change_owned_pose(shop,2,centre,0,1,false,true).get("ok",false)),"TR18 reuse same owned dependent",problems)
        var final_payload: Dictionary=controller.owned_snapshot()
        var immutable: Dictionary=final_payload.duplicate(true)
        immutable.erase(Placement.KEY)
        _expect(immutable==JSON.parse_string(JSON.stringify(seed)) or immutable==seed,"TR18 immutable ownership and cash",problems)
        _expect(not bool(shop.call("_apply_save_payload",final_payload)),"TR18 real QA placement rejected by live loader",problems)
        for repeat in range(2):
            var restored: Dictionary=controller.restore_owned_layout(shop,true)
            _expect(bool(restored.get("ok",false)) and int(restored.get("count",-1))==3 and controller.get_child_count()==1 and controller.get_child(0).get_child_count()==3,"TR18 repeat reload no duplicate scene instances",problems)
        var handoff_controller=CalibratedLayout.new()
        shop.add_child(handoff_controller)
        controller.clear_layout()
        var transferred: Dictionary=handoff_controller.restore_owned_layout(shop,true)
        _expect(bool(transferred.get("ok",false)) and int(transferred.get("count",-1))==3 and handoff_controller.get_child_count()==1 and controller.get_child_count()==0,"TR18 cleared session can hand off durable layout",problems)
        _expect(controller.restore_owned_layout(shop,true).get("reason")=="owned_session_active","TR18 prior controller cannot duplicate handed-off layout",problems)
        handoff_controller.clear_layout()
        handoff_controller.free()
        _expect(bool(controller.restore_owned_layout(shop,true).get("ok",false)) and controller.get_child_count()==1 and controller.get_child(0).get_child_count()==3,"TR18 restored original owner without duplicate nodes",problems)
        _expect(not bool(controller.change_owned_pose(shop,3,chair_centre,0,0,true,false).get("ok",false)),"TR18 explicit QA gate",problems)
    controller.clear_layout()
    controller.free()
    shop.set("qa_save_fault_stage",old_fault)
    shop.set("paused",old_paused)
    shop.set_process(old_process)
    shop.set_physics_process(old_physics)
    for suffix in ["",".pending",".bak",".draft"]:
        if FileAccess.file_exists(path+suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
        _expect(not FileAccess.file_exists(path+suffix),"TR18 fixture file cleanup",problems)
    _expect(before==shop.call("_build_save_payload") and shop.get_child_count()==children,"TR18 no live commerce or scene leak",problems)
    print("TR18 CALIBRATED OWNED QA: owned placement, dependency guard, real move/rotate/retract/reuse, prepublication rollback, pending recovery, repeated reload, exclusive owned session and handoff")

# Production opening path with isolated QA saves; retain existing empty-fixture
# campaigns without quietly changing their accounting assumptions.
# Synthetic capacity controls plus actual five-unit shelf refresh. The
# eight-unit example is geometric only; no stock is created or bought.
func _adaptive_row_controls(shop: Node, problems: Array[String]) -> void:
    var compact: Array=[]
    for i in range(8):
        compact.append({"key":i,"sku":1,"tier":0 if i<4 else 1,"size":Vector3(0.33,0.30,0.32)})
    var plan: Dictionary=RetailAdaptive.plan(compact,Vector2(0.56,0.56))
    _expect(bool(plan.get("ok",false)) and plan.get("poses",{}).size()==8,"TR16 variable-width eight compact envelopes",problems)
    _expect(plan==RetailAdaptive.plan(compact,Vector2(0.56,0.56)),"TR16 variable-width deterministic",problems)
    var wide: Array=compact.duplicate(true)
    for item in wide:
        item["size"]=Vector3(0.53,0.30,0.32)
    _expect(not bool(RetailAdaptive.plan(wide,Vector2(0.56,0.56),true).get("ok",false)),"TR16 wide merchandise overflow rejected",problems)
    var unbalanced: Array=compact.duplicate(true)
    for item in unbalanced:
        item["tier"]=0
    _expect(not bool(RetailAdaptive.plan(unbalanced,Vector2(0.56,0.56)).get("ok",false)) and bool(RetailAdaptive.plan(unbalanced,Vector2(0.56,0.56),true).get("ok",false)),"TR16 optional measured tier allocation",problems)
    var invalid: Array=compact.duplicate(true)
    invalid[1]["key"]=invalid[0]["key"]
    _expect(not bool(RetailAdaptive.plan(invalid,Vector2(0.56,0.56),true).get("ok",false)),"TR16 duplicate key rejected",problems)
    var too_tall: Array=compact.duplicate(true)
    too_tall[0]["size"]=Vector3(0.33,0.90,0.32)
    _expect(not bool(RetailAdaptive.plan(too_tall,Vector2(0.56,0.56),true).get("ok",false)),"TR16 height overflow rejected",problems)
    var before: Dictionary=shop.call("_build_save_payload")
    var holder: Node3D=(shop.get("product_visuals") as Array)[1]
    var labels: Array=(shop.get("retail_slot_labels") as Array)[1]
    var ids: Array[int]=[]
    var positions: Array[Vector3]=[]
    var moved: int=0
    for visual in holder.get_children():
        ids.append(visual.get_instance_id())
        positions.append(visual.position)
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        var fitted: AABB=visual.transform*shop.call("_fixture_stock_bounds",visual)
        var centre: float=float(visual.get_meta("fixture_display_x",99.0))
        _expect(is_equal_approx(centre,fitted.get_center().x) and is_equal_approx(centre,(labels[cell] as Label3D).position.x),"TR16 packed model and label alignment",problems)
        if absf(centre-(-0.57+float(cell%3)*0.57))>0.001:
            moved+=1
    _expect(moved>0,"TR16 actual opening stock packing changed positions",problems)
    shop.call("_refresh_shelf",1)
    var i: int=0
    for visual in holder.get_children():
        _expect(visual.get_instance_id()==ids[i] and visual.position.is_equal_approx(positions[i]),"TR16 packed refresh retains identity and position",problems)
        i+=1
    var divided: Array=shop.get("retail_divided_slots")
    divided.append(1)
    shop.call("_sync_retail_dividers",1)
    shop.call("_refresh_shelf",1)
    for visual in holder.get_children():
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        _expect(is_equal_approx(float(visual.get_meta("fixture_display_x",99.0)),-0.57+float(cell%3)*0.57),"TR16 installed divider restores fixed cells",problems)
    divided.erase(1)
    shop.call("_sync_retail_dividers",1)
    shop.call("_refresh_shelf",1)
    i=0
    for visual in holder.get_children():
        _expect(visual.get_instance_id()==ids[i] and visual.position.is_equal_approx(positions[i]),"TR16 removed divider restores packed presentation",problems)
        i+=1
    _expect(before==shop.call("_build_save_payload"),"TR16 geometry and restored divider do not mutate business",problems)
    print("TR16 ADAPTIVE ROW QA: real stock positions/labels/identity and divider restoration; synthetic 8 compact envelopes; width, height and duplicate rejection; no capacity change; moved=",moved)

# Transaction baseline for future measured capacity. Actual game buy/stock/sale
# functions and isolated disk publication; never enlarge production capacity.
func _dense_transaction_baseline(shop: Node, problems: Array[String]) -> void:
    _clean()
    shop.set("qa_stocked_opening",true)
    shop.set("qa_force_save_failure",false)
    shop.set("qa_save_fault_stage","")
    var prior_path: String=str(shop.get("qa_isolated_save_path"))
    shop.set("qa_isolated_save_path",TEMP_PATH)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("reduced_motion",true)
    shop.call("_apply_accessibility")
    var sku: int=0
    var slot: int=int(shop.call("_product_shelf",sku))
    var holder: Node3D=(shop.get("product_visuals") as Array)[slot]
    var before: Dictionary=shop.call("_procurement_snapshot",sku)
    var initial_geometry: Dictionary=shop.call("_qa_measured_stock_plan",slot)
    _expect(bool(initial_geometry.get("ok",false)) and initial_geometry.get("stock_count")==5 and initial_geometry.get("units",[]).size()==5 and not bool(initial_geometry.get("paid",true)),"TR16 real five-stock measured preflight",problems)
    var capacity_probe: Dictionary=shop.call("_qa_measured_capacity_probe",slot,sku)
    _expect(bool(capacity_probe.get("ok",false)) and capacity_probe.get("cases",[]).size()==4 and capacity_probe.get("candidates",[]).size()==4 and before==shop.call("_procurement_snapshot",sku),"TR16 actual catalogue candidate sizes through ninth unit without state changes",problems)
    if bool(capacity_probe.get("ok",false)) and capacity_probe["cases"].size()==4:
        _expect(int(capacity_probe["cases"][0]["units"])==6 and int(capacity_probe["cases"][-1]["units"])==9 and not bool(capacity_probe["cases"][-1]["fits"]),"TR16 nine real measured model candidates rejected",problems)
        print("TR16 REAL CAPACITY PROBE: ",JSON.stringify(capacity_probe))
    var cost: int=int(shop.call("_supplier_cost",sku))
    _expect(int(shop.call("_shelf_inventory_count",slot))==5 and int(shop.call("_delivery_space",sku))==1 and shop.call("_catalogue_buy_block",sku)=="","TR16 transaction baseline available last place",problems)
    _expect(bool(shop.call("_save_game")),"TR16 transaction baseline publication",problems)
    var initial_bytes: String=FileAccess.get_file_as_string(TEMP_PATH)
    shop.set("qa_force_save_failure",true)
    shop.call("_buy_product",sku)
    _expect(before==shop.call("_procurement_snapshot",sku) and FileAccess.get_file_as_string(TEMP_PATH)==initial_bytes,"TR16 failed buy retains metadata and committed bytes",problems)
    shop.set("qa_force_save_failure",false)
    shop.call("_buy_product",sku)
    _expect(int(shop.get("carrying"))==sku and int(shop.get("cash"))==int(before["cash"])-cost and int(shop.call("_delivery_space",sku))==0 and holder.get_child_count()==5,"TR16 paid carried unit reserves last place",problems)
    var paid: Dictionary=shop.call("_procurement_snapshot",sku)
    var paid_bytes: String=FileAccess.get_file_as_string(TEMP_PATH)
    var reserved_geometry: Dictionary=shop.call("_qa_measured_stock_plan",slot)
    _expect(bool(reserved_geometry.get("ok",false)) and reserved_geometry.get("stock_count")==5 and reserved_geometry.get("units",[]).size()==6 and bool(reserved_geometry.get("paid",false)) and paid==shop.call("_procurement_snapshot",sku) and FileAccess.get_file_as_string(TEMP_PATH)==paid_bytes,"TR16 paid appearance measured without changing stock or save",problems)
    if bool(reserved_geometry.get("ok",false)):
        _expect(bool(reserved_geometry["units"][-1]["paid"]) and int(reserved_geometry["units"][-1]["sku"])==sku,"TR16 correct paid unit reserved in geometry candidate",problems)
    print("TR16 REAL STOCK CAPACITY PREFLIGHT: ",JSON.stringify(reserved_geometry))
    shop.set("qa_force_save_failure",true)
    shop.call("_stock_from_desk",sku)
    _expect(paid==shop.call("_procurement_snapshot",sku) and holder.get_child_count()==5 and FileAccess.get_file_as_string(TEMP_PATH)==paid_bytes,"TR16 failed stocking preserves paid unit, metadata and bytes",problems)
    shop.set("qa_force_save_failure",false)
    shop.call("_stock_from_desk",sku)
    shop.call("_cancel_stock_object_motion")
    _expect(int(shop.get("carrying"))==-1 and int(shop.call("_shelf_inventory_count",slot))==6 and holder.get_child_count()==6 and int(shop.get("cash"))==int(before["cash"])-cost,"TR16 last paid unit placed once without double charge",problems)
    var full: Dictionary=shop.call("_procurement_snapshot",sku)
    var full_bytes: String=FileAccess.get_file_as_string(TEMP_PATH)
    var full_geometry: Dictionary=shop.call("_qa_measured_stock_plan",slot)
    _expect(bool(full_geometry.get("ok",false)) and full_geometry.get("units",[]).size()==6 and not bool(full_geometry.get("paid",true)),"TR16 six real placed units measured",problems)
    # Production six-stock width path must preserve all logical cells
    # and fitted model identities even if the planner falls back.
    var six_cells: Dictionary={}
    for visual in holder.get_children():
        var logical: int=int(visual.get_meta("fixture_slot",-1))
        _expect(logical>=0 and logical<6 and not six_cells.has(logical),"TR16 six-stock unique logical cell",problems)
        six_cells[logical]=true
    _expect(six_cells.size()==6,"TR16 all six actual stock anchors retained",problems)
    _expect(shop.call("_catalogue_buy_block",sku)=="full" and int(shop.call("_delivery_space",sku))==0,"TR16 full shelf rejects more deliveries",problems)
    shop.call("_buy_product",sku)
    _expect(full==shop.call("_procurement_snapshot",sku) and FileAccess.get_file_as_string(TEMP_PATH)==full_bytes,"TR16 overflow buy does not charge or publish",problems)
    var durable: Dictionary=shop.call("_read_save_data",TEMP_PATH)
    _expect(not durable.is_empty() and bool(shop.call("_apply_save_payload",durable)),"TR16 full shelf durable reload",problems)
    shop.call("_recreate_shelf_views")
    _expect(int(shop.call("_shelf_inventory_count",slot))==6 and holder.get_child_count()==6 and int(shop.get("cash"))==int(full["cash"]),"TR16 full shelf reload exact count and cash",problems)
    _expect(full_geometry==shop.call("_qa_measured_stock_plan",slot),"TR16 measured full fixture deterministic after disk reload",problems)
    shop.set("customer_target",sku)
    shop.set("customer_budget",1000)
    shop.set("customer_agreed_price",-1)
    var cash_before: int=int(shop.get("cash"))
    var assessment: Dictionary=shop.call("_checkout_assessment")
    var sales_before: int=int(shop.get("total_sales"))
    _expect(assessment.get("status")=="ready","TR16 full shelf checkout ready",problems)
    _expect(bool(shop.call("_complete_sale")),"TR16 sale publishes released space",problems)
    _expect(int(shop.call("_shelf_inventory_count",slot))==5 and holder.get_child_count()==5 and int(shop.call("_delivery_space",sku))==1 and int(shop.get("cash"))==cash_before+int(assessment.get("price",0)) and int(shop.get("total_sales"))==sales_before+1,"TR16 sale releases one space and credits one price",problems)
    var sold: Dictionary=shop.call("_read_save_data",TEMP_PATH)
    _expect(not sold.is_empty() and bool(shop.call("_apply_save_payload",sold)),"TR16 released space durable reload",problems)
    shop.call("_recreate_shelf_views")
    _expect(int(shop.call("_shelf_inventory_count",slot))==5 and holder.get_child_count()==5 and int(shop.call("_delivery_space",sku))==1,"TR16 released space remains after reload",problems)
    shop.set("qa_isolated_save_path",prior_path)
    shop.set("qa_stocked_opening",false)
    _clean()
    print("TR16 DENSE TRANSACTION QA: paid last place, purchase and stocking failure rollback, overflow rejection, sale and two actual disk reloads")

func _measured_capacity_transaction(shop: Node, problems: Array[String]) -> void:
    shop.set("qa_stocked_opening",false)
    shop.call("_new_game")
    var processing: bool=shop.is_processing()
    var physics: bool=shop.is_physics_processing()
    shop.set_process(false)
    shop.set_physics_process(false)
    var original: Dictionary=shop.call("_build_save_payload")
    _expect(MeasuredSession.clean_qa(shop),"TR16 measured journal cleanup",problems)
    var session=MeasuredSession.new()
    var began: Dictionary=session.begin(shop,4)
    _expect(bool(began.get("ok",false)) and began.get("units")==7,"TR16 measured seven imported units",problems)
    if bool(began.get("ok",false)):
        var prior: Dictionary=session.state.duplicate(true)
        var prior_stage: int=session.stage.get_instance_id()
        var failed: Dictionary=session.buy(1,true)
        _expect(failed.get("reason")=="publication_failed" and session.state==prior and session.stage.get_instance_id()==prior_stage and MeasuredSession.latest()==prior,"TR16 measured purchase failed publication rollback",problems)
        var bought: Dictionary=session.buy(1)
        _expect(bool(bought.get("ok",false)) and bought.get("units")==8 and bought.get("cash")==92,"TR16 measured eighth paid model",problems)
        if bool(bought.get("ok",false)):
            var full: Dictionary=session.state.duplicate(true)
            var full_stage: int=session.stage.get_instance_id()
            var overflow: Dictionary=session.buy(1)
            _expect(not bool(overflow.get("ok",false)) and session.state==full and session.stage.get_instance_id()==full_stage and MeasuredSession.latest()==full,"TR16 measured ninth geometry rejection unchanged",problems)
            _expect(not bool(session.sell(7,true).get("ok",false)) and session.state==full and MeasuredSession.latest()==full,"TR16 measured sale failure rollback",problems)
            var sold: Dictionary=session.sell(7)
            _expect(bool(sold.get("ok",false)) and sold.get("units")==7 and sold.get("cash")==104,"TR16 measured sale releases one unit and credits price",problems)
            _expect(not bool(session.sell(7).get("ok",false)),"TR16 measured duplicate sale rejected",problems)
            var committed: Dictionary=session.state.duplicate(true)
            session.close()
            # A structurally valid but financially inconsistent record must
            # fail closed, even when its IDs and revision look legitimate.
            var corrupt_path: String=MeasuredSession.PREFIX+"2.json"
            var saved_text: String=FileAccess.get_file_as_string(corrupt_path)
            var altered: Dictionary=committed.duplicate(true)
            altered["cash"]=int(altered["cash"])+1
            var altered_file: FileAccess=FileAccess.open(corrupt_path,FileAccess.WRITE)
            _expect(altered_file!=null,"TR16 measured tamper fixture write",problems)
            if altered_file!=null:
                altered_file.store_string(JSON.stringify(altered))
                altered_file.close()
                _expect(MeasuredSession.latest().is_empty(),"TR16 measured impossible accounting chain rejected",problems)
                var denied=MeasuredSession.new()
                _expect(not bool(denied.restore(shop,4).get("ok",false)),"TR16 measured tampered history cannot restore",problems)
                denied.close()
                var repaired_file: FileAccess=FileAccess.open(corrupt_path,FileAccess.WRITE)
                _expect(repaired_file!=null,"TR16 measured restore test fixture bytes",problems)
                if repaired_file!=null:
                    repaired_file.store_string(saved_text)
                    repaired_file.close()
            var reopened=MeasuredSession.new()
            var restored: Dictionary=reopened.restore(shop,4)
            _expect(bool(restored.get("ok",false)) and reopened.state==committed and restored.get("units")==7,"TR16 measured isolated disk recovery",problems)
            if bool(restored.get("ok",false)):
                var again: Dictionary=reopened.buy(1)
                _expect(bool(again.get("ok",false)) and again.get("units")==8 and int(reopened.state["next_id"])==9 and int(reopened.state["units"][-1]["id"])==8,"TR16 measured reacquisition new identity",problems)
            reopened.close()
    session.close()
    _expect(original==shop.call("_build_save_payload") and int(shop.call("_shelf_inventory_count",4))==0,"TR16 measured session never changes player stock or cash",problems)
    _expect(MeasuredSession.clean_qa(shop),"TR16 measured journal final cleanup",problems)
    shop.set_process(processing)
    shop.set_physics_process(physics)
    print("TR16 MEASURED TRANSACTION QA: seven to eight imported units, ninth rejection, purchase/sale failure rollback, isolated revision recovery, distinct unit IDs")

func _stocked_opening(shop: Node, problems: Array[String]) -> void:
    # Independent actual imported models on an empty real shelf. Stage is
    # removed synchronously and never enters the production stock holder.
    shop.set("qa_stocked_opening",false)
    shop.call("_new_game")
    var before_trial: Dictionary=shop.call("_build_save_payload")
    var was_processing: bool=shop.is_processing()
    var was_physics: bool=shop.is_physics_processing()
    shop.set_process(false)
    shop.set_physics_process(false)
    var trial: Dictionary=RetailAssetTrial.build(shop,4)
    _expect(bool(trial.get("ok",false)) and int(trial.get("units",0))==8,"TR21 actual FBX source/geometry trial: "+str(trial.get("reason","")),problems)
    if bool(trial.get("ok",false)):
        var repeated: Dictionary=RetailAssetTrial.build(shop,4)
        _expect(repeated.get("reason")=="trial_already_active","TR21 duplicate trial rejected",problems)
        _expect(int(shop.call("_shelf_inventory_count",4))==0 and before_trial==shop.call("_build_save_payload"),"TR21 trial not inventory or save",problems)
        (trial["stage"] as Node3D).free()
        var again: Dictionary=RetailAssetTrial.build(shop,4)
        _expect(bool(again.get("ok",false)) and trial["metrics"]==again.get("metrics",[]) and trial["row_widths"]==again.get("row_widths",[]),"TR21 deterministic actual model re-import",problems)
        if bool(again.get("ok",false)):
            (again["stage"] as Node3D).free()
        var polished: Dictionary=RetailAssetTrial.build(shop,4,null,false,true)
        _expect(bool(polished.get("ok",false)) and polished.get("units")==8,"MAT imported eight-unit polish fit",problems)
        if bool(polished.get("ok",false)):
            var old_metrics: Array=trial["metrics"]
            var new_metrics: Array=polished["metrics"]
            var changed: int=0
            for i in range(new_metrics.size()):
                _expect(new_metrics[i]["source_sha256"]==old_metrics[i]["source_sha256"] and new_metrics[i]["raw_size"]==old_metrics[i]["raw_size"],"MAT source geometry and digest retained",problems)
                _expect(float(new_metrics[i]["factor"])>=float(old_metrics[i]["factor"]),"MAT uniform fit not shrunk",problems)
                changed+=int(new_metrics[i]["changed_surfaces"])
            _expect(changed>0,"MAT actual local material copies applied",problems)
            (polished["stage"] as Node3D).free()
            var unchanged: Dictionary=RetailAssetTrial.build(shop,4,null,false)
            _expect(bool(unchanged.get("ok",false)) and unchanged.get("metrics",[])==old_metrics,"MAT original source material remains unchanged",problems)
            if bool(unchanged.get("ok",false)):
                (unchanged["stage"] as Node3D).free()
    var mixed: Dictionary=RetailAssetTrial.build(shop,4,[{"id":0,"kind":0},{"id":1,"kind":2},{"id":2,"kind":4},{"id":3,"kind":1},{"id":4,"kind":3},{"id":5,"kind":3}],false,true,true)
    _expect(bool(mixed.get("ok",false)) and mixed.get("units")==6,"TR21 five-source six-unit mixed display fit: "+str(mixed.get("reason","")),problems)
    if bool(mixed.get("ok",false)):
        var sources: Dictionary={}
        var tilted: int=0
        for metric in mixed["metrics"]:
            sources[metric["source"]]=true
            if bool(metric["tilted"]):
                tilted+=1
                _expect(float(metric["fitted_size"][1])>0.08 and metric.has("stand_size") and metric.has("stand_bottom") and metric.has("occupied_size") and int(metric.get("stand_contact_samples",0))==9 and float(metric.get("stand_sample_gap_max",INF))<=0.045 and int(metric.get("stand_triangle_count",0))>0,"MAT tilted ceramic exact vertex fit and sampled support contact",problems)
            _expect(metric["surface_count"]>0 and metric["materials"].size()==metric["surface_count"],"TR21 actual source surface metrics",problems)
        _expect(sources.size()==5 and tilted==3,"TR21 five distinct sources and three tilted plates",problems)
        (mixed["stage"] as Node3D).free()
    _expect(before_trial==shop.call("_build_save_payload"),"TR21 trial cleanup leaves business state intact",problems)
    shop.set_process(was_processing)
    shop.set_physics_process(was_physics)
    var world: Node3D=shop.get("world")
    var crate: Node3D=world.get_node_or_null("RetailReceivingCrate") as Node3D
    _expect(crate!=null and crate.is_visible_in_tree(),"TR16 same receiving crate retained",problems)
    if crate!=null:
        var actual: AABB=shop.call("_preview_mesh_bounds",crate,crate.transform)
        var envelope:=AABB(Vector3(7.33,0.02,-5.69),Vector3(0.44,0.44,0.42))
        _expect(envelope.grow(0.002).encloses(actual) and actual.size.length_squared()>0.000001 and not bool(shop.call("_stock_visual_has_collision",crate)),"TR16 measured crate envelope, contact, no collision",problems)
        _expect(absf(actual.position.y-0.02)<=0.002 and crate.get_meta("decor_source","")=="res://assets/third_party/restaurant_bits/crate.fbx","TR16 original source and floor contact",problems)
        for shelf in shop.get("shelves"):
            var fixture: Node3D=shelf
            var bounds: AABB=shop.call("_preview_mesh_bounds",fixture,fixture.transform)
            _expect(not actual.intersects(bounds),"TR16 crate clear of existing shelf geometry",problems)
    print("TR16/TR21 QA: bounded original crate, actual source models, eight measured envelopes, cleanup and unchanged stock; trial=",trial.get("ok",false))
    shop.set("qa_stocked_opening",true)
    shop.set("qa_force_save_failure",false)
    shop.set("qa_save_fault_stage","")
    shop.call("_new_game")
    var expected: Dictionary=shop.get_script().get_script_constant_map()["OPENING_STOCK"]
    var counts: Array=shop.get("stock")
    var holders: Array=shop.get("product_visuals")
    var total: int=0
    for sku in range(counts.size()):
        var amount: int=int(expected.get(sku,0))
        _expect(int(counts[sku])==amount,"TR16 opening exact SKU "+str(sku),problems)
        total+=int(counts[sku])
        if amount>0:
            _expect((shop.get("condition_shelf") as Dictionary).get(str(sku),[]).size()==amount and (shop.get("textile_stock_variants") as Dictionary).get(str(sku),[]).size()==amount and (shop.get("acquired_shelf") as Dictionary).get(str(sku),[]).size()==amount,"TR16 opening metadata "+str(sku),problems)
    _expect(total==45 and holders.size()==9 and int(shop.get("cash"))==80 and int(shop.get("total_sales"))==0 and int(shop.get("day_cost"))==0 and int(shop.get("total_wholesale"))==0,"TR16 opening endowment/accounting",problems)
    var compact_checked: int=0
    var compact_enlarged: int=0
    var compact_forwarded: int=0
    var compact_caps: Dictionary={1:1.30,4:1.35,10:1.30,13:1.35,19:1.35}
    var profiles: Array=shop.get_script().get_script_constant_map()["SHELF_FIXTURE_PROFILES"]
    for slot in range(holders.size()):
        var holder: Node3D=holders[slot]
        var n: int=int(shop.call("_shelf_inventory_count",slot))
        _expect(n==5 and holder.get_child_count()==n and int(shop.call("_delivery_space",slot))==1,"TR16 dense visible shelf and one spare cell "+str(slot),problems)
        var cells: Array[int]=[]
        var tier_counts: Array[int]=[0,0]
        var occupied_bounds: Array[AABB]=[]
        var visible_skus: Dictionary={}
        for visual in holder.get_children():
            var sku: int=int(visual.get_meta("stock_sku",-1))
            _expect(visual.is_visible_in_tree() and sku>=0 and int(shop.call("_product_shelf",sku))==slot,"TR16 real visible unit",problems)
            visible_skus[sku]=int(visible_skus.get(sku,0))+1
            var cell: int=int(visual.get_meta("fixture_slot",-1))
            _expect(cell>=0 and cell<6 and not cell in cells,"TR16 dense distinct cells",problems)
            if cell<0 or cell>=6:
                continue
            cells.append(cell)
            tier_counts[0 if cell<3 else 1]+=1
            var fitted: AABB=visual.transform*shop.call("_fixture_stock_bounds",visual)
            _expect(fitted.size.x>0.0 and fitted.size.y>0.0 and fitted.size.z>0.0 and fitted.size.x<=0.531,"TR16 fitted merchandise bounds",problems)
            for previous in occupied_bounds:
                _expect(not fitted.intersects(previous),"TR16 dense merchandise AABB overlap",problems)
            occupied_bounds.append(fitted)
            if compact_caps.has(sku):
                compact_checked+=1
                var raw: AABB=shop.call("_fixture_stock_bounds",visual)
                var layout: Vector3=shop.call("_fixture_cell_layout",profiles[slot],cell,false)
                var previous_fit: float=minf(1.0,minf(0.53/maxf(raw.size.x,0.001),minf(0.84/maxf(raw.size.z,0.001),layout.z/maxf(raw.size.y,0.001))))
                var intended_fit: float=minf(float(compact_caps[sku]),minf(0.53/maxf(raw.size.x,0.001),minf(0.84/maxf(raw.size.z,0.001),layout.z/maxf(raw.size.y,0.001))))
                _expect(visual.scale.is_equal_approx(Vector3.ONE*intended_fit),"TR16 compact uniform fitted scale",problems)
                var forward: float=float(visual.get_meta("fixture_compact_forward",-1.0))
                var rise: float=float(visual.get_meta("fixture_riser_height",0.0))
                var expected_forward: float=clampf(0.42-fitted.size.z*0.5,0.0,0.12) if rise<=0.0 else 0.0
                _expect(is_equal_approx(forward,expected_forward) and fitted.position.z>=0.058 and fitted.end.z<=0.902 and fitted.end.y<=layout.y+layout.z+0.002,"TR16 compact front and upper clearance",problems)
                if intended_fit>previous_fit+0.0001:
                    compact_enlarged+=1
                if forward>0.0001:
                    compact_forwarded+=1
        _expect(tier_counts[0]>=2 and tier_counts[1]>=2 and cells.size()==5,"TR16 both tiers populated "+str(slot),problems)
        for sku in range(counts.size()):
            if int(shop.call("_product_shelf",sku))==slot:
                _expect(int(visible_skus.get(sku,0))==int(counts[sku]),"TR16 visible SKU quantities match ledger "+str(sku),problems)
        print("TR16 DENSE SHELF QA slot=",slot," stock=",n," tiers=",tier_counts," cells=",cells)
    _expect(compact_checked==8 and compact_enlarged>0 and compact_forwarded>0,"TR16 actual compact opening improvement coverage",problems)
    print("TR16 COMPACT PRESENTATION QA checked=",compact_checked," enlarged=",compact_enlarged," forward=",compact_forwarded)
    var rail_snapshot: Dictionary=shop.call("_build_save_payload")
    var rails: Array=shop.get("price_tags")
    var current_stock: Array=shop.get("stock")
    for slot in range(rails.size()):
        shop.call("_refresh_featured_price_rail",slot)
        var expected_featured: bool=int(shop.call("_shelf_inventory_count",slot))>0
        for sku in range(current_stock.size()):
            if int(shop.call("_product_shelf",sku))==slot and int(current_stock[sku])>0 and not bool(shop.call("_is_featured_product",sku)):
                expected_featured=false
        var tag: Label3D=rails[slot]
        _expect(bool(tag.get_meta("daily_featured_stock",false))==expected_featured,"Final merchandising actual featured stock",problems)
        if expected_featured:
            var rail_total: int=int(shop.call("_shelf_inventory_count",slot))
            var rail_lowest: int=int(shop.call("min_price_at_shelf",slot))
            var rail_highest: int=int(shop.call("_max_price_at_shelf",slot))
            var rail_focus: int=int(shop.call("_shelf_focus",slot))
            var rail_expected_text: String="PICK · $%d   |   %d/%d" % [rail_lowest,rail_total,6] if rail_total==int(current_stock[rail_focus]) and rail_lowest==rail_highest else "PICK · %d/%d  ·  FROM $%d" % [rail_total,6,rail_lowest]
            _expect(tag.text==rail_expected_text and not tag.text.contains("% OFF"),"Final merchandising truthful price rail",problems)
    _expect(rail_snapshot==shop.call("_build_save_payload"),"Final merchandising rails do not mutate saved economy",problems)
    _adaptive_row_controls(shop,problems)
    # The clothes shelf now includes two genuine suitcase units. Keep the
    # garment-specific sale/recovery tests and assert unrelated stock survives.
    var rack: Array=shop.get("clothing_rack_samples")
    _expect(rack.size()==3,"TR16 existing hanging samples",problems)
    for sample in rack:
        _expect(sample.visible,"TR16 opening sample visible",problems)
    _expect(shop.call("_catalogue_buy_block",25)=="locked","TR16 opening stock not supplier unlock",problems)
    var start: Dictionary=shop.call("_build_save_payload")
    _expect(bool(shop.call("_write_save_safely",TEMP_PATH,start)),"TR16 opening durable write",problems)
    _expect(bool(shop.call("_apply_save_payload",shop.call("_read_save_data",TEMP_PATH))),"TR16 opening reload",problems)
    shop.call("_recreate_shelf_views")
    _expect((shop.get("stock") as Array)==start["stock"],"TR16 opening reload no duplication",problems)
    var holder: Node3D=holders[int(shop.call("_product_shelf",25))]
    var survivor_ids: Array[int]=[]
    for visual in holder.get_children():
        if int(visual.get_meta("stock_sku",-1))==25 and int(visual.get_meta("textile_display_ordinal",-1))<2:
            survivor_ids.append(visual.get_instance_id())
    shop.set("customer_target",25)
    shop.set("customer_budget",1000)
    shop.set("customer_agreed_price",-1)
    shop.set("qa_force_save_failure",true)
    var cash_before: int=int(shop.get("cash"))
    _expect(not bool(shop.call("_complete_sale")),"TR16 failed sale rejected",problems)
    _expect(int((shop.get("stock") as Array)[25])==3 and holder.get_child_count()==5 and int((shop.get("stock") as Array)[16])==2 and int(shop.get("cash"))==cash_before,"TR16 failed sale keeps merchandise",problems)
    shop.set("qa_force_save_failure",false)
    _expect(bool(shop.call("_complete_sale")),"TR16 owned clothing sale before supplier unlock",problems)
    _expect(int((shop.get("stock") as Array)[25])==2 and holder.get_child_count()==4 and int((shop.get("stock") as Array)[16])==2,"TR16 exactly one unit removed",problems)
    var remaining_ids: Array[int]=[]
    for visual in holder.get_children():
        remaining_ids.append(visual.get_instance_id())
    _expect(survivor_ids.size()==2 and remaining_ids.has(survivor_ids[0]) and remaining_ids.has(survivor_ids[1]),"TR16 surviving model identities",problems)
    var shown: int=0
    for sample in rack:
        if sample.visible:
            shown+=1
    _expect(shown==2,"TR16 rack follows one sale",problems)
    var sold: Dictionary=shop.call("_build_save_payload")
    _expect(bool(shop.call("_write_save_safely",TEMP_PATH,sold)) and bool(shop.call("_apply_save_payload",shop.call("_read_save_data",TEMP_PATH))),"TR16 sold state durable reload",problems)
    shop.call("_recreate_shelf_views")
    _expect(int((shop.get("stock") as Array)[25])==2 and holder.get_child_count()==4 and int((shop.get("stock") as Array)[16])==2,"TR16 no reseed on restore",problems)
    # Sell the remaining two units, then explicitly restore the depleted save.
    for i in range(2):
        shop.set("customer_target",25)
        shop.set("customer_budget",1000)
        shop.set("customer_agreed_price",-1)
        _expect(bool(shop.call("_complete_sale")),"TR16 remaining unit sale",problems)
    _expect(int((shop.get("stock") as Array)[25])==0 and holder.get_child_count()==2 and int((shop.get("stock") as Array)[16])==2,"TR16 sold out only after last unit",problems)
    for sample in rack:
        _expect(not sample.visible,"TR16 sold-out rack empty",problems)
    var depleted: Dictionary=shop.call("_build_save_payload")
    _expect(bool(shop.call("_write_save_safely",TEMP_PATH,depleted)) and bool(shop.call("_apply_save_payload",shop.call("_read_save_data",TEMP_PATH))),"TR16 depleted durable restore",problems)
    shop.call("_recreate_shelf_views")
    _expect(int((shop.get("stock") as Array)[25])==0 and holder.get_child_count()==2 and int((shop.get("stock") as Array)[16])==2,"TR16 depleted clothing stays empty; suitcase stock preserved",problems)
    # The sample rail is linked to owned folded bundles, not a second inventory.
    # Test real paid reserve purchase followed by refill after the three sales.
    shop.set("tutorial_active",false)
    shop.set("control_practice_stage",0)
    var garment_cash_before: int=int(shop.get("cash"))
    var garment_reserve_before: int=int((shop.get("backroom_stock") as Array)[25])
    var garment_cost: int=int(shop.call("_supplier_cost",25))
    var garment_buy_ok: bool=bool(shop.call("_buy_to_backroom",25))
    _expect(garment_buy_ok,"Final clothing actual paid reserve purchase after sell-out",problems)
    if garment_buy_ok:
        _expect(int(shop.get("cash"))==garment_cash_before-garment_cost and int((shop.get("backroom_stock") as Array)[25])==garment_reserve_before+1 and int((shop.get("stock") as Array)[25])==0,"Final clothing reserve purchase does not fill display",problems)
        for garment_sample in rack:
            _expect(not garment_sample.visible,"Final clothing reserve-only rack remains empty",problems)
        var garment_refill_ok: bool=bool(shop.call("_refill_from_backroom",25))
        _expect(garment_refill_ok,"Final clothing paid reserve refill",problems)
        if garment_refill_ok:
            _expect(int((shop.get("stock") as Array)[25])==1 and int((shop.get("backroom_stock") as Array)[25])==garment_reserve_before and int(shop.get("cash"))==garment_cash_before-garment_cost and int((shop.get("stock") as Array)[16])==2,"Final clothing refill stock and cash exact",problems)
            var garment_refilled_count: int=0
            for garment_sample in rack:
                if garment_sample.visible:
                    garment_refilled_count+=1
            _expect(garment_refilled_count==1,"Final clothing rack shows one sample after refill",problems)
            var garment_refilled_save: Dictionary=shop.call("_build_save_payload")
            _expect(bool(shop.call("_write_save_safely",TEMP_PATH,garment_refilled_save)) and bool(shop.call("_apply_save_payload",shop.call("_read_save_data",TEMP_PATH))),"Final clothing refilled durable reload",problems)
            shop.call("_recreate_shelf_views")
            _expect(rack[0].visible and not rack[1].visible and not rack[2].visible and int((shop.get("stock") as Array)[25])==1,"Final clothing rack reload retains exact quantity",problems)
    shop.set("qa_stocked_opening",false)
    print("TR16 STOCKED OPENING QA: 45 owned units, 9 shelves, 5 per shelf, 3 hanging samples; both tiers, distinct cells, no AABB overlap, one spare slot, failed sale, one sale, survivor identity, last sale, reload")

func _run() -> void:
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    if scene == null:
        push_error("QA 0163 FAILED: main scene unavailable")
        quit(1)
        return
    var shop: Node3D = scene.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    shop.set("qa_mode", true)
    var problems: Array[String] = []
    _clean()
    _expect(not bool(shop.call("_has_any_saved_file", TEMP_PATH)), "empty save path incorrectly detected", problems)
    var first: Dictionary = {"stock": [], "prices": [], "cash": 80, "day": 1}
    for i in range(27):
        first["stock"].append(0)
        first["prices"].append(10)
    _expect(bool(shop.call("_write_save_safely", TEMP_PATH, first)), "first write failed", problems)
    _expect(int((shop.call("_read_save_data", TEMP_PATH) as Dictionary).get("cash", -1)) == 80, "first file unreadable", problems)
    _expect(bool(shop.call("_has_any_saved_file", TEMP_PATH)), "existing primary save ignored", problems)
    var second: Dictionary = first.duplicate(true)
    second["cash"] = 125
    _expect(bool(shop.call("_write_save_safely", TEMP_PATH, second)), "second write failed", problems)
    _expect(int((shop.call("_read_save_data", TEMP_PATH) as Dictionary).get("cash", -1)) == 125, "new save value missing", problems)
    _expect(int((shop.call("_read_save_data", TEMP_PATH + ".bak") as Dictionary).get("cash", -1)) == 80, "previous valid version not backed up", problems)
    # Simulate a partial primary file while the older good backup survives.
    var broken: FileAccess = FileAccess.open(TEMP_PATH, FileAccess.WRITE)
    if broken != null:
        broken.store_string("{ not-json")
        broken.close()
    _expect(int((shop.call("_select_valid_save_data", TEMP_PATH) as Dictionary).get("cash", -1)) == 80, "corrupt primary did not fall back to backup", problems)
    # Simulate a completed staged write at the moment the app loses power.
    var staged: FileAccess = FileAccess.open(TEMP_PATH + ".pending", FileAccess.WRITE)
    if staged != null:
        var newest: Dictionary = first.duplicate(true)
        newest["cash"] = 210
        staged.store_string(JSON.stringify(newest))
        staged.close()
    _expect(int((shop.call("_select_valid_save_data", TEMP_PATH) as Dictionary).get("cash", -1)) == 210, "validated pending state not recovered", problems)
    # Legacy saves retain the 24-cell contract; valid current expanded saves
    # can load independently of the still-closed purchase gate.
    shop.call("_new_game")
    var reserve_before: Dictionary = shop.call("_build_save_payload")
    _expect(int(reserve_before.get("backroom_upgrade_level",-1)) == 0,"base tier missing in save",problems)
    var reserve_case: Dictionary = reserve_before.duplicate(true)
    reserve_case["backroom_stock"][0] = 24
    _expect(bool(shop.call("_valid_save_core",reserve_case)),"full base reserve rejected",problems)
    reserve_case.erase("backroom_upgrade_level")
    _expect(bool(shop.call("_valid_save_core",reserve_case)),"legacy full reserve rejected",problems)
    reserve_case["backroom_stock"][0] = 25
    _expect(not bool(shop.call("_valid_save_core",reserve_case)),"legacy overflow accepted",problems)
    reserve_case["backroom_upgrade_level"] = 1
    _expect(bool(shop.call("_valid_save_core",reserve_case)),"valid expanded save rejected",problems)
    var incompatible: Dictionary = reserve_case.duplicate(true)
    incompatible["stock"].resize(9)
    incompatible["prices"].resize(9)
    _expect(not bool(shop.call("_apply_save_payload",incompatible)),"expanded save with obsolete SKU schema applied",problems)
    reserve_case["backroom_stock"][0] = 37
    _expect(not bool(shop.call("_apply_save_payload",reserve_case)),"expanded overflow applied",problems)
    reserve_case["backroom_stock"][0] = 0
    for invalid_tier in [-1,3,0.5,"0",null,true]:
        reserve_case["backroom_upgrade_level"] = invalid_tier
        _expect(not bool(shop.call("_apply_save_payload",reserve_case)),"invalid tier accepted",problems)
    _expect(reserve_before == shop.call("_build_save_payload"),"rejected reserve changed live data",problems)
    reserve_case["backroom_upgrade_level"] = 0
    reserve_case["backroom_stock"][0] = 12
    _expect(bool(shop.call("_apply_save_payload",reserve_case)),"base reserve round trip failed",problems)
    _expect(int(shop.call("_backroom_total")) == 12,"base reserve quantity lost",problems)
    _expanded_reserve_roundtrip(shop,problems)
    _durable_expansion_transaction(shop,problems)
    _player_warehouse_purchase_roundtrip(shop,problems)
    # Round-trip the actual game serialization and restoration functions.
    shop.call("_new_game")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    shop.set("customer_target", 0)
    shop.set("customer_budget", 100)
    shop.set("last_customer_appearance", 0)
    shop.call("_complete_sale")
    var snapshot: Dictionary = shop.call("_build_save_payload")
    _expect(bool(shop.call("_write_save_safely", TEMP_PATH, snapshot)), "story save write failed", problems)
    shop.call("_reset_model")
    var restored: Dictionary = shop.call("_read_save_data", TEMP_PATH)
    _expect(bool(shop.call("_apply_save_payload", restored)), "story save restoration failed", problems)
    _expect((shop.get("discovered_keepsakes") as Array).size() == 1 and (shop.get("discovered_keepsakes") as Array).has(0), "keepsake discovery lost", problems)
    _expect(int((shop.get("customer_purchase_counts") as Array)[0]) == 1, "regular purchase count lost", problems)
    _expect(int((shop.get("customer_last_purchase") as Array)[0]) == 0, "previous product lost", problems)
    _expect(int(shop.get("last_keepsake_index")) == 0, "latest story lost", problems)
    # Older saves may retain only the most recent story and previous purchase.
    restored.erase("discovered_keepsakes")
    restored.erase("customer_purchase_counts")
    _expect(bool(shop.call("_apply_save_payload", restored)), "legacy story save restoration failed", problems)
    _expect((shop.get("discovered_keepsakes") as Array).has(0), "legacy latest story not migrated", problems)
    _expect(int((shop.get("customer_purchase_counts") as Array)[0]) == 1, "legacy purchase count not migrated", problems)
    # Do not touch the real player save, and reject QA writes to that path.
    _expect(not bool(shop.call("_write_save_safely", "user://lcg_p05_shop_v09.json", first)), "QA guard did not block main save path", problems)
    _clean()
    # Pending-only state must trigger explicit overwrite confirmation, not silent New Game.
    var pending_only: FileAccess = FileAccess.open(TEMP_PATH + ".pending", FileAccess.WRITE)
    if pending_only != null:
        pending_only.store_string(JSON.stringify(first))
        pending_only.close()
    _expect(bool(shop.call("_has_any_saved_file", TEMP_PATH)), "pending-only save not protected", problems)
    _clean()
    _expect(not FileAccess.file_exists(TEMP_PATH) and not FileAccess.file_exists(TEMP_PATH + ".bak") and not FileAccess.file_exists(TEMP_PATH + ".pending") and not FileAccess.file_exists(TEMP_PATH + ".draft"), "test files left behind", problems)
    _ownership_fixture(shop, problems)
    _live_ownership_compat(shop, problems)
    _purchase_bridge(shop, problems)
    _purchase_confirmation_ui(shop, problems)
    _decoration_accounting(shop, problems)
    _financial_ledger(shop, problems)
    _placement_foundation(shop, problems)
    _actual_geometry(shop, problems)
    await _placement_preview(shop, problems)
    _mat_decor_profiles(shop, problems)
    await _calibrated_layout(shop, problems)
    await _owned_calibrated_layout(shop, problems)
    await _continuous_campaign(shop, problems)
    _stocked_opening(shop, problems)
    _dense_transaction_baseline(shop, problems)
    _measured_capacity_transaction(shop, problems)
    _clean()
    if problems.is_empty():
        print("QA 0163 PASSED: staged writes, backup recovery, pending recovery, isolated test cleanup")
        quit(0)
    else:
        for issue in problems:
            push_error("QA 0163 FAILED: " + issue)
        quit(1)
