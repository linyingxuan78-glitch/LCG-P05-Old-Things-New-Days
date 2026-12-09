extends SceneTree
## This test must run under an actual Godot 4 editor; Python static checks are not a substitute.
func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, description: String, problems: Array[String]) -> void:
    if not condition:
        problems.append(description)

func _run() -> void:
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    if scene == null:
        push_error("QA 0162 FAIL: main scene cannot import")
        quit(1)
        return
    var shop: Node3D = scene.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    shop.set("qa_mode", true) # Absolutely no writes/deletes of user save data.
    var failures: Array[String] = []
    _check(ResourceLoader.exists("res://assets/ui_symbols_v0162/buy.png"), "BUY icon absent", failures)
    _check(ResourceLoader.exists("res://assets/ui_symbols_v0162/shelf.png"), "STOCK icon absent", failures)
    _check(ResourceLoader.exists("res://assets/ui_symbols_v0162/bundle.png"), "BULK icon absent", failures)
    for i in range(27):
        _check(ResourceLoader.exists("res://assets/product_previews_v0162/product_%02d.png" % i), "SKU picture missing %d" % i, failures)
    var rows: Array = shop.get("desk_rows")
    _check(rows.size() == 9, "nine 3-page catalog rows missing", failures)
    for row in rows:
        _check(row.has("picture") and row["picture"] is TextureRect, "product picture control absent", failures)
        _check(row.has("icon") and row["icon"] is TextureRect, "category icon lost", failures)
    shop.call("_new_game")
    _check(bool(shop.get("playing")), "new game not active", failures)
    shop.call("_toggle_desk")
    _check((shop.get("desk_ui") as Panel).visible, "store desk did not open", failures)
    # Repeated world/HUD updates must preserve the existing catalogue style
    # resources; actual stock actions and reopening the desk must refresh it.
    var first_card: Panel = rows[0]["card"]
    var first_label: Label = rows[0]["label"]
    var first_buy: Button = rows[0]["buy"]
    var first_stock: Button = rows[0]["stock"]
    var price_legend: Label = shop.get("desk_price_legend")
    _check(price_legend != null and price_legend.text == "CARD PRICES: COST > ASKING PRICE", "Catalogue price meaning must be visible without hovering", failures)
    _check((first_buy.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Color("46634a") and (first_stock.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Color("46634a"), "Primary catalogue actions lack distinct visual role", failures)
    _check((first_buy.get_theme_stylebox("normal") as StyleBoxFlat).bg_color != ((rows[0]["minus"] as Button).get_theme_stylebox("normal") as StyleBoxFlat).bg_color, "Price adjustment should not share primary action styling", failures)
    var style_before: StyleBox = first_card.get_theme_stylebox("panel")
    for _frame in range(60):
        shop.call("_refresh_ui", false)
    _check(first_card.get_theme_stylebox("panel") == style_before, "idle HUD ticks rebuilt catalogue card styles", failures)
    var status_label: Label = rows[0]["supplier"]
    var cash_before_buy: int = int(shop.get("cash"))
    var stock_data: Array = shop.get("stock")
    var supply_data: Array = shop.get("supplier_remaining")
    var original_quantity: int = stock_data[0]
    var original_supply: int = supply_data[0]
    _check(not first_buy.disabled and status_label.text.begins_with("SUPPLY"), "available purchase should explain supply", failures)
    shop.set("cash", 0)
    shop.call("_refresh_ui")
    _check(first_buy.disabled and status_label.text == "NEED $%d" % int(shop.call("_supplier_cost", 0)), "cash shortage should have a visible amount", failures)
    _check(first_buy.tooltip_text.contains("more dollars"), "cash shortage missing in purchase explanation", failures)
    var blocked_before: Dictionary = shop.call("_build_save_payload")
    shop.call("_buy_product", 0)
    var blocked_after: Dictionary = shop.call("_build_save_payload")
    for key in ["cash", "stock", "carrying", "supplier_remaining", "day_cost"]:
        _check(blocked_after[key] == blocked_before[key], "blocked purchase changed " + key, failures)
    shop.set("cash", cash_before_buy)
    supply_data[0] = 0
    shop.call("_refresh_ui")
    _check(first_buy.disabled and status_label.text == "SUPPLY OUT" and first_buy.tooltip_text.contains("tomorrow"), "supplier shortage lacks next step", failures)
    supply_data[0] = original_supply
    stock_data[0] = 6
    shop.call("_refresh_ui")
    _check(first_buy.disabled and status_label.text == "SHELF FULL" and first_buy.tooltip_text.contains("make room"), "full shelf lacks explanation", failures)
    stock_data[0] = original_quantity
    shop.call("_refresh_ui")
    shop.call("_buy_product", 0)
    _check(first_buy.disabled, "buy action did not refresh carrying-dependent buttons", failures)
    _check(status_label.text == "PLACE ITEM" and not (rows[0]["stock"] as Button).disabled, "carried item should prioritise placement", failures)
    _check((rows[1]["supplier"] as Label).text == "STOCK FIRST", "other available item should explain carrying block", failures)
    _check((rows[0]["price"] as Label).tooltip_text.contains("Buy cost:") and (rows[0]["price"] as Label).tooltip_text.contains("Shelf asking price:"), "price meaning unclear", failures)
    shop.call("_stock_from_desk", 0)
    _check(first_label.text.contains("1 IN · SHELF 1/6"), "stock action left stale catalogue quantity", failures)
    # SKU 9 shares the radio shelf but is not a radio. Show its own stock
    # separately from the total shared capacity, including locked stock.
    shop.call("_change_catalog_page", 1)
    _check(first_label.text.contains("0 IN · SHELF 1/6"), "shared shelf quantity misrepresented as SKU inventory", failures)
    _check(first_buy.tooltip_text.contains("0 units in stock") and first_buy.tooltip_text.contains("Shared shelf 1 of 6") and first_buy.tooltip_text.contains("Unlock after"), "accessible stock or supplier status missing", failures)
    _check(first_buy.disabled and status_label.text == "LOCKED", "locked card must remain clearly labelled", failures)
    shop.call("_change_catalog_page", -1)
    _check(first_label.text.contains("1 IN · SHELF 1/6"), "returning to SKU page lost individual inventory", failures)
    # Measure all 27 actual catalogue labels under both typefaces and sizes.
    var original_font: int = int(shop.get("font_mode"))
    var original_large: bool = bool(shop.get("large_text"))
    var original_all: bool = bool(shop.get("desk_show_all"))
    shop.set("desk_show_all", true)
    for font_index in range(2):
        shop.set("font_mode", font_index)
        for enlarged in [false, true]:
            shop.set("large_text", enlarged)
            shop.call("_apply_accessibility")
            await process_frame
            var legend_font: Font = price_legend.get_theme_font("font")
            var legend_size: int = price_legend.get_theme_font_size("font_size")
            var stats: Label = shop.get("desk_stats")
            _check(legend_font.get_string_size(price_legend.text, HORIZONTAL_ALIGNMENT_LEFT, -1, legend_size).x <= price_legend.size.x, "Visible price legend is clipped", failures)
            var tutorial_header: Label = shop.get("desk_tutorial_label")
            _check(not stats.get_rect().intersects(price_legend.get_rect()) and not tutorial_header.get_rect().intersects(price_legend.get_rect()) and not tutorial_header.get_rect().intersects(stats.get_rect()), "Catalogue header overlaps: stats %s legend %s tutorial %s" % [stats.get_rect(), price_legend.get_rect(), tutorial_header.get_rect()], failures)
            _check(stats.get_rect().end.y <= 110.0 and price_legend.get_rect().end.y <= 110.0, "Catalogue header extends into navigation controls: %s / %s" % [stats.get_rect(), price_legend.get_rect()], failures)
            _check(stats.get_minimum_size().y <= stats.size.y and price_legend.get_minimum_size().y <= price_legend.size.y, "Catalogue header text exceeds allocated height", failures)
            for page in range(3):
                shop.set("desk_page", page)
                shop.call("_refresh_ui")
                # Let Control's deferred minimum-size notifications settle,
                # then check the final geometry rather than a stale frame.
                await process_frame
                shop.call("_refresh_ui")
                await process_frame
                for row in rows:
                    var title_label: Label = row["name"]
                    var price_label: Label = row["price"]
                    var info_label: Label = row["label"]
                    var supplier: Label = row["supplier"]
                    var buy_control: Button = row["buy"]
                    for field in [title_label, price_label, info_label, supplier]:
                        var font: Font = field.get_theme_font("font")
                        var font_size: int = field.get_theme_font_size("font_size")
                        for line in field.text.split("\n"):
                            _check(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= field.size.x + 0.5, "Catalogue text exceeds lane: " + line, failures)
                    # Decorative Unicode fallback fonts had expanded Windows
                    # line heights. Verify the compact labels use safe glyphs.
                    _check(not title_label.text.contains("★") and not price_label.text.contains("➜"), "Dense card uses OS-dependent decorative glyphs", failures)
                    var picture: TextureRect = row["picture"]
                    var bounds: Rect2 = (row["card"] as Panel).get_rect()
                    for field in [title_label, price_label, info_label, supplier]:
                        _check(bounds.encloses(field.get_rect()), "Catalogue label outside card: " + field.text, failures)
                        _check(field.get_rect().end.y <= buy_control.position.y, "Catalogue label overlaps action buttons: %s (rect %s, button y %.1f, font %d, large %s)" % [field.text, str(field.get_rect()), buy_control.position.y, font_index, str(enlarged)], failures)
                        _check(field.get_minimum_size().y <= field.size.y + 0.5, "Catalogue label height exceeds lane: " + field.text, failures)
                    # The taller card must still fit its original grid cell.
                    _check(picture.size.y >= 16.0, "Catalogue preview has insufficient visible height: %s %s" % [title_label.text, str(picture.size)], failures)
                    _check(bounds.size.y <= 145.0, "Card exceeds catalogue row pitch", failures)
                    _check(bounds.end.y <= 585.0, "Catalogue card overlaps footer", failures)
                    for action in ["buy", "stock", "minus", "plus", "bulk"]:
                        var action_button: Button = row[action]
                        _check(bounds.encloses(action_button.get_rect()), "Action button outside card: %s rect %s card %s minimum %s font %d large %s" % [action, str(action_button.get_rect()), str(bounds), str(action_button.get_combined_minimum_size()), font_index, str(enlarged)], failures)
                        _check(action_button.scale == Vector2.ONE, "Catalogue button scaling may cross adjacent controls: " + action, failures)
                    var action_fields: Array[Control] = [row["buy"] as Button, row["stock"] as Button, row["minus"] as Button, row["plus"] as Button, row["bulk"] as Button]
                    for left in range(action_fields.size()):
                        for right in range(left + 1, action_fields.size()):
                            _check(not action_fields[left].get_rect().intersects(action_fields[right].get_rect()), "Catalogue actions overlap: %s %s" % [str(action_fields[left].get_rect()), str(action_fields[right].get_rect())], failures)
                    var visual_fields: Array[Control] = [title_label, price_label, info_label, supplier, picture, row["icon"] as TextureRect]
                    for left in range(visual_fields.size()):
                        for right in range(left + 1, visual_fields.size()):
                            _check(not visual_fields[left].get_rect().intersects(visual_fields[right].get_rect()), "Catalogue independent lanes overlap: %s, fields %d and %d, rects %s and %s" % [title_label.text, left, right, str(visual_fields[left].get_rect()), str(visual_fields[right].get_rect())], failures)
    shop.set("font_mode", original_font)
    shop.set("large_text", original_large)
    shop.set("desk_show_all", original_all)
    shop.set("desk_page", 0)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    shop.call("_toggle_desk")
    style_before = first_card.get_theme_stylebox("panel")
    for _frame in range(60):
        shop.call("_refresh_ui", false)
    _check(first_card.get_theme_stylebox("panel") == style_before, "hidden catalogue rebuilt on HUD ticks", failures)
    shop.set("high_contrast", true)
    # Apply theme changes as the production accessibility settings handler does.
    shop.call("_apply_accessibility")
    shop.call("_toggle_desk")
    var contrast_style: StyleBoxFlat = first_card.get_theme_stylebox("panel") as StyleBoxFlat
    _check(contrast_style != null and contrast_style.bg_color.r < 0.05, "catalogue refresh overwrote high contrast background", failures)
    _check((first_buy.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Color("0d0d0d"), "Primary button must respect high contrast", failures)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    _check((first_buy.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Color("46634a"), "Primary action style did not restore", failures)
    var day_before: int = int(shop.get("day"))
    shop.call("_request_finish_day")
    _check((shop.get("close_day_confirm_ui") as Panel).visible, "close-day confirmation missing", failures)
    _check(not (shop.get("desk_ui") as Panel).visible, "desk should hide under confirmation", failures)
    _check(int(shop.get("day")) == day_before, "day changed before confirmation", failures)
    shop.call("_cancel_finish_day")
    _check(not (shop.get("close_day_confirm_ui") as Panel).visible, "cancel did not close confirmation", failures)
    _check((shop.get("desk_ui") as Panel).visible, "cancel did not restore desk", failures)
    _check((shop.get("daily_history") as Array).is_empty(), "cancel recorded a business day", failures)
    shop.call("_request_finish_day")
    shop.call("_confirm_finish_day")
    _check((shop.get("report_ui") as Panel).visible, "confirmed close did not display summary", failures)
    _check((shop.get("daily_history") as Array).size() == 1, "closing did not record exactly one day", failures)
    shop.call("_close_report")
    _check(int(shop.get("day")) == day_before + 1, "day did not advance once", failures)
    # Inject disk-write failures without touching player saves. Closing-day
    # reward, ledger and supplier reset must not run twice when retrying.
    shop.set("day_sales", 3)
    shop.set("qa_force_save_failure", true)
    var failed_day: int = int(shop.get("day"))
    shop.call("_finish_day")
    var report: Panel = shop.get("report_ui")
    var retry: Button = shop.get("report_continue")
    var saved_cash: int = int(shop.get("cash"))
    var records: int = (shop.get("daily_history") as Array).size()
    _check(report.visible and retry.text == "RETRY SAVE", "failed closed-day save must be visible", failures)
    shop.call("_close_report")
    shop.call("_close_report")
    _check(report.visible and int(shop.get("day")) == failed_day, "failed closed-day save advanced trading", failures)
    _check(int(shop.get("cash")) == saved_cash and (shop.get("daily_history") as Array).size() == records, "retry repeated reward or ledger", failures)
    shop.set("qa_force_save_failure", false)
    shop.call("_close_report")
    _check(not report.visible and int(shop.get("day")) == failed_day + 1, "successful retry must open exactly one new day", failures)
    # Fail only after the closed-day save has succeeded.
    shop.call("_finish_day")
    failed_day = int(shop.get("day"))
    shop.set("qa_force_save_failure", true)
    shop.call("_close_report")
    _check(report.visible and retry.text == "RETRY SAVE" and int(shop.get("day")) == failed_day + 1, "next-day failure must retain paused report", failures)
    var quotas: Array = (shop.get("supplier_remaining") as Array).duplicate()
    var offer: int = int(shop.get("resident_offer_index"))
    shop.call("_close_report")
    _check(int(shop.get("day")) == failed_day + 1 and shop.get("supplier_remaining") == quotas and int(shop.get("resident_offer_index")) == offer, "retry rerolled or skipped a business day", failures)
    shop.set("qa_force_save_failure", false)
    shop.call("_close_report")
    _check(not report.visible and int(shop.get("day")) == failed_day + 1 and retry.text == "CONTINUE SHOPPING", "next-day retry did not restore normal play", failures)
    var speed_before: int = int(shop.get("mouse_speed_mode"))
    shop.call("_cycle_mouse_speed")
    _check(int(shop.get("mouse_speed_mode")) == (speed_before + 1) % 3, "mouse look speed did not cycle", failures)
    shop.call("_cycle_mouse_speed")
    shop.call("_cycle_mouse_speed")
    _check(int(shop.get("mouse_speed_mode")) == speed_before, "mouse look speed cycle failed to wrap", failures)
    if failures.is_empty():
        print("QA 0162 PASSED: 27 product pictures, action symbols, guarded day close/cancel, mouse-speed settings")
        quit(0)
    else:
        for issue in failures:
            push_error("QA 0162 FAIL: " + issue)
        quit(1)
