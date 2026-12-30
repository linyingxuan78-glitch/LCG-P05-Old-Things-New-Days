extends Node3D

const MotionProfile = preload("res://scripts/ui_motion_profile.gd")
const RenovationCatalog = preload("res://scripts/renovation_catalog.gd")
const RenovationOwnership = preload("res://scripts/renovation_ownership.gd")
const RenovationPurchaseGuard = preload("res://scripts/renovation_purchase_guard.gd")
const RenovationAccounting = preload("res://scripts/renovation_accounting.gd")
const RenovationPlacement = preload("res://scripts/renovation_placement.gd")
## Little Cozy Games / LCG-P05 — Godot 4 native gameplay v0.16.9 (quiet intro, guarded OS/window close and desktop exit).
## Internal prototype, not a Steam-ready commercial release.
## Third-party models and sound: see licenses/ and documentation/ASSET_INTAKE_v0145.md.

# One brief brand ident at application boot only. No flashing, spinning, zooming or forced credits.
const BRAND_SPLASH_SECONDS: float = 1.8
const BRAND_FADE_IN_SECONDS: float = 0.50
const BRAND_FADE_OUT_SECONDS: float = 0.32
const SAVE_PATH: String = "user://lcg_p05_shop_v09.json" # Retain v0.9 saves.
const SAVE_PENDING_SUFFIX: String = ".pending" # Published, recoverable save; not an extra player slot.
const SAVE_DRAFT_SUFFIX: String = ".draft" # Unpublished bytes, never selected for recovery.
const SETTINGS_PATH: String = "user://lcg_p05_audio_settings.json"
const HEALTHY_PLAY_SCRIPT: Script = preload("res://scripts/healthy_play.gd")
const PRIVACY_SAFETY_SCRIPT: Script = preload("res://scripts/privacy_safety.gd")
const SECONDHAND_EVENTS_SCRIPT: Script = preload("res://scripts/secondhand_events.gd")
const ENGINE_NOTICES_SCRIPT: Script = preload("res://scripts/engine_notices.gd")
const SHELF_CAPACITY: int = 6
# TR-16 dense opening candidate: 45 inherited real units, five per
# six-cell fixture. Keep one free position per shelf for the buy/stock tutorial.
# Existing SKU IDs and supplier unlocks remain unchanged. This is a development
# endowment candidate, not final economy balancing or a Continue migration.
const OPENING_STOCK = {0:3,1:3,2:3,3:3,4:2,5:3,6:3,8:3,10:1,11:2,13:1,14:2,15:2,16:2,18:2,19:1,21:2,22:2,25:3,26:2}
const BackroomCapacity = preload("res://scripts/backroom_capacity.gd")
const BackroomRack = preload("res://scripts/backroom_rack.gd")
const BackroomAnnex = preload("res://scripts/backroom_annex.gd")
# A new game always starts at the base tier. Save loading is separate
# from the still-gated warehouse purchase permission.
const BACKROOM_ACTIVE_LEVEL: int = 0
# Enabled in the development branch after dual-platform Development 81 QA.
# Commercial release and final economy balancing remain separate gates.
const BACKROOM_PLAYER_PURCHASES_ENABLED: bool = true
const BACKROOM_CAPACITY: int = BackroomCapacity.BASE_CAPACITY
const CONSIGNMENT_PRODUCT_INDEX: int = 1 # Old Book Set: supplier-funded recovery stock.
const LEDGER_MAX_DAYS: int = 14
const TUTORIAL_ACTIONS = ["open_desk", "buy", "stock", "price", "sale"]
const TUTORIAL_TITLES = ["OPEN STORE DESK", "BUY YOUR FIRST ITEM", "PLACE ITEM ON SHELF", "SET YOUR SELLING PRICE", "COMPLETE ONE SALE"]
# Short prompts plus a matching static picture and keycap. This improves reading
# load but is NOT a full non-reader mode or audio narration system.
const TUTORIAL_INSTRUCTIONS = [
    "Open the shop desk.",
    "Open the desk and choose BUY.",
    "Place at the shelf, or use STOCK in the desk.",
    "Open the desk and choose + or -.",
    "Wait for a customer to pay."
]
const TUTORIAL_PICTURE_IDS = [0, 0, 1, 2, 2]
const TUTORIAL_KEYCAPS = ["TAB", "TAB", "E / TAB", "TAB", "WATCH CHECKOUT"]
const TUTORIAL_CONTROLLER_KEYCAPS = ["X", "X", "A / X", "X", "WATCH CHECKOUT"]
const TUTORIAL_DESK_INSTRUCTIONS = ["Open the desk.", "Choose BUY on a product.", "Choose STOCK on your item.", "Choose + or - to set price.", "Close the desk and wait for a sale."]

const BULK_DISCOUNT: float = 0.90
# Daily demand cycles are visible in the shop desk: customers prefer the featured group.
# Existing nine goods retain their original category order; new finds extend the six groups.
const CATEGORY_NAMES = ["Vintage Tech", "Home & Books", "Kitchen Finds", "Clothes & Travel", "Toys & Collectibles", "Small Furniture"]
const PRODUCT_CATEGORIES = [0, 1, 1, 0, 1, 2, 2, 0, 2, 0, 1, 1, 0, 1, 2, 5, 3, 2, 0, 4, 1, 0, 1, 5, 5, 3, 1]
const SHELF_LABELS = ["TECH", "BOOKS & TOYS", "LAMPS", "SCREENS", "HOME DECOR", "KITCHEN / HALL", "FURNITURE / COFFEE", "TRAVEL / CLOTHES", "KITCHEN / RUGS"]
# Presentation profiles preserve legacy SKU mapping, interaction and capacity.
const SHELF_FIXTURE_PROFILES = ["tech_bench","collectibles_case","open_display","tech_bench","bookcase","open_display","open_display","textile_counter","open_display"]
# Fit larger original GLB models to six small shelf slots instead of letting
# furniture or tall props intersect the board above them. Product scale is
# retained for carried items; only in-shelf display changes.
const DISPLAY_FIT_FACTORS = {0:0.78, 2:0.84, 3:0.74, 4:0.87, 5:0.93, 6:0.74, 7:0.87, 8:0.90, 18:0.87, 20:0.87, 21:0.87, 23:0.53, 24:0.93}
# TR-16: bounded shelf-only emphasis for undersized compact stock.
# Keep uniform proportions, slot clearance, actual units and held sizes.
const SHELF_COMPACT_SCALE_CAPS = {1:1.30,4:1.35,10:1.30,13:1.35,19:1.35}
const SHELF_COMPACT_FORWARD_MAX: float=0.12
const PRODUCT_PICTURE_TEXTURES = [
    preload("res://assets/product_previews_v0162/product_00.png"),
    preload("res://assets/product_previews_v0162/product_01.png"),
    preload("res://assets/product_previews_v0162/product_02.png"),
    preload("res://assets/product_previews_v0162/product_03.png"),
    preload("res://assets/product_previews_v0162/product_04.png"),
    preload("res://assets/product_previews_v0162/product_05.png"),
    preload("res://assets/product_previews_v0162/product_06.png"),
    preload("res://assets/product_previews_v0162/product_07.png"),
    preload("res://assets/product_previews_v0162/product_08.png"),
    preload("res://assets/product_previews_v0162/product_09.png"),
    preload("res://assets/product_previews_v0162/product_10.png"),
    preload("res://assets/product_previews_v0162/product_11.png"),
    preload("res://assets/product_previews_v0162/product_12.png"),
    preload("res://assets/product_previews_v0162/product_13.png"),
    preload("res://assets/product_previews_v0162/product_14.png"),
    preload("res://assets/product_previews_v0162/product_15.png"),
    preload("res://assets/product_previews_v0162/product_16.png"),
    preload("res://assets/product_previews_v0162/product_17.png"),
    preload("res://assets/product_previews_v0162/product_18.png"),
    preload("res://assets/product_previews_v0162/product_19.png"),
    preload("res://assets/product_previews_v0162/product_20.png"),
    preload("res://assets/product_previews_v0162/product_21.png"),
    preload("res://assets/product_previews_v0162/product_22.png"),
    preload("res://assets/product_previews_v0162/product_23.png"),
    preload("res://assets/product_previews_v0162/product_24.png"),
    preload("res://assets/product_previews_v0162/product_25.png"),
    preload("res://assets/product_previews_v0162/product_26.png"),
]
const CATALOG_PAGE_SIZE: int = 9
const SUPPLIER_ROTATION: int = 4
const BASE_SUPPLIER_QUOTA: int = 8 # Common donated goods; allows two 3-packs after two normal orders.
const CUSTOMER_TURN_SPEED: float = 9.0
const CHECKOUT_PLACEMENT_SECONDS: float = 0.36
const PARCEL_HANDOFF_SECONDS: float = 0.42
const PARCEL_CARRY_POSITION := Vector3(0.38, 0.90, -0.30)
const CHECKOUT_BASKET_POSITION := Vector3(3.65, 1.55, 4.83)
const CUSTOMER_WALK_SPEED: float = 1.65 # A casual walk, not a sprint across the shop.
const CUSTOMER_GAP_FRACTION: float = 0.25 # Preserve a small weather-sensitive gap after departure.
const CUSTOMER_OPENING_WAIT: float = 4.0
# Optional, low-frequency events. Never use flashing lights, jump scares or punish the player without explanation.
const DAY_EVENT_IDS = ["rain", "delivery_delay", "neighbour_tip", "donation_day"]
const DAY_EVENT_TITLES = {
    "none":"A quiet shop day", "rain":"Rainy weather · fewer walk-ins",
    "delivery_delay":"Delayed delivery · fewer uncommon goods",
    "neighbour_tip":"Neighbour referral · a few more visitors",
    "donation_day":"Community clear-out · a few extra donated finds"
}
const DAILY_EVENT_CHANCE: float = 0.30
const EVENT_MIN_GAP_DAYS: int = 3 # Days between non-empty event dates.


const HOT_CATEGORY_INTEREST: float = 0.60
const HOT_CATEGORY_BUDGET_BONUS: float = 1.10
const MOVEMENT_SPEED: float = 4.5
const LOOK_SENSITIVITY: float = 0.0024
const LOOK_SPEED_MULTIPLIERS = [0.65, 1.0, 1.25]
const LOOK_SPEED_LABELS = ["SLOW", "STANDARD", "FAST"]
const DAY_SECONDS: float = 140.0
# A small, optional visual/narrative finale; not a profit rank or a mandatory ending.
const COMMUNITY_FINALE_SCENES = [
    {"title":"A DAY FOR OLD THINGS", "body":"The shop opens for a neighbourhood exchange.\nPeople arrive with lamps, books and small keepsakes. Nothing needs to be new to be loved."},
    {"title":"A SECOND CHAPTER", "body":"A neighbour finds a radio that sounds like her childhood kitchen.\nSomeone picks up a book to read with a friend. Old objects are finding new homes."},
    {"title":"THE DOOR STAYS OPEN", "body":"Before leaving, a guest places a small note by the counter:\n\n'Thank you for giving these things another chance.'\n\nThe community day ends. Your shop's next chapter is yours to choose."},
]
const BG_MUSIC: String = "res://assets/audio/Swinging Sweet.ogg"
const SHOP_MUSIC_TRACKS: Array[String] = ["res://assets/audio/Swinging Sweet.ogg", "res://assets/audio/A Brand New Wisdom.ogg", "res://assets/audio/Just Saying Tho.ogg", "res://assets/audio/Winter Dust.ogg"]
# Curated sixteen-color visual language. Every entry has a live purpose in
# the cards, game-world accents, customer feedback or onboarding surfaces.
# Pale colors carry backgrounds; dark inks carry important text.
const COZY_PALETTE: Array[Color] = [
    Color("#FFF8E7"), # 00 vanilla — warm UI
    Color("#FFD1C1"), # 01 peach — personality
    Color("#FF9F8A"), # 02 coral — actions
    Color("#E8B44F"), # 03 honey — rewards
    Color("#CC7357"), # 04 terracotta — interactive focus
    Color("#C68E55"), # 05 caramel — furnishings
    Color("#9BBF91"), # 06 sage — plants
    Color("#A9D5DE"), # 07 blue — windows
    Color("#633D2B"), # 08 cocoa — text
    Color("#F4D8A8"), # 09 apricot — cards
    Color("#F3B6B8"), # 10 rose — accent
    Color("#DFCEA8"), # 11 oat — surfaces
    Color("#B9B5DF"), # 12 lavender — collectibles
    Color("#FFD96D"), # 13 sunshine — discovery
    Color("#B6D6B9"), # 14 mint — books
    Color("#D7A5C9")  # 15 mauve — home objects
]
const CARD_COLORS: Array[int] = [9, 14, 1, 12, 10, 11]
const PRODUCTS = [
    {"name":"Retro Radio",      "cost":7,  "base":18, "unlock":0, "model":"radio",                "scale":2.1, "target":17},
    {"name":"Old Book Set",     "cost":5,  "base":14, "unlock":0, "model":"books",                "scale":3.5, "target":13},
    {"name":"Table Lamp",       "cost":9,  "base":23, "unlock":0, "model":"lampRoundTable",       "scale":2.1, "target":23},
    {"name":"Vintage Television","cost":23,"base":56,"unlock":3,"model":"televisionVintage",    "scale":1.7, "target":56},
    {"name":"Ceramic-Style Plant","cost":10,"base":25,"unlock":3,"model":"pottedPlant",      "scale":0.95, "target":24},
    {"name":"Classic Toaster",   "cost":12,"base":30,"unlock":3,"model":"toaster",             "scale":3.0, "target":30},
    {"name":"Coffee Machine",    "cost":19,"base":46,"unlock":8,"model":"kitchenCoffeeMachine","scale":2.7,"target":47},
    {"name":"Small Speaker",     "cost":14,"base":34,"unlock":8,"model":"speakerSmall",        "scale":2.1, "target":34},
    {"name":"Vintage Blender",   "cost":17,"base":40,"unlock":8,"model":"kitchenBlender",      "scale":2.7, "target":39},
    {"name":"Compact Laptop","cost":24,"base":54,"unlock":8,"model":"expanded/laptop","scale":1.80,"target":53,"category":0,"condition":"Good"},
    {"name":"Comic Book Bundle","cost":6,"base":17,"unlock":3,"model":"books","scale":3.20,"target":17,"category":1,"condition":"Well-Loved"},
    {"name":"Square Desk Lamp","cost":12,"base":28,"unlock":3,"model":"expanded/lampSquareTable","scale":1.80,"target":27,"category":1,"condition":"Excellent"},
    {"name":"Modern Television","cost":28,"base":67,"unlock":12,"model":"expanded/televisionModern","scale":0.70,"target":66,"category":0,"condition":"Good"},
    {"name":"Small Indoor Plant","cost":8,"base":21,"unlock":3,"model":"expanded/plantSmall2","scale":2.00,"target":21,"category":1,"condition":"Good"},
    {"name":"Microwave Oven","cost":18,"base":44,"unlock":8,"model":"expanded/kitchenMicrowave","scale":1.70,"target":44,"category":2,"condition":"Good"},
    {"name":"Wooden Side Table","cost":19,"base":43,"unlock":8,"model":"expanded/sideTable","scale":0.88,"target":43,"category":5,"condition":"Well-Loved"},
    {"name":"Travel Suitcase","cost":11,"base":29,"unlock":3,"model":"expanded/item-luggage","scale":1.65,"target":29,"category":3,"condition":"Good"},
    {"name":"Mini Fridge","cost":27,"base":65,"unlock":12,"model":"expanded/kitchenFridgeSmall","scale":0.75,"target":64,"category":2,"condition":"Excellent"},
    {"name":"Computer Keyboard","cost":7,"base":20,"unlock":3,"model":"expanded/computerKeyboard","scale":2.10,"target":20,"category":0,"condition":"Good"},
    {"name":"Teddy Bear","cost":6,"base":18,"unlock":3,"model":"expanded/bear","scale":1.18,"target":18,"category":4,"condition":"Well-Loved"},
    {"name":"Floor Lamp","cost":15,"base":37,"unlock":8,"model":"expanded/lampRoundFloor","scale":0.73,"target":37,"category":1,"condition":"Good"},
    {"name":"Retro Computer Screen","cost":15,"base":36,"unlock":8,"model":"computerScreen","scale":1.50,"target":35,"category":0,"condition":"Good"},
    {"name":"Soft Cushion","cost":4,"base":12,"unlock":0,"model":"expanded/pillow","scale":1.55,"target":12,"category":1,"condition":"Excellent"},
    {"name":"Standing Coat Rack","cost":15,"base":36,"unlock":8,"model":"expanded/coatRackStanding","scale":1.30,"target":35,"category":5,"condition":"Good"},
    {"name":"Rounded Wooden Chair","cost":18,"base":44,"unlock":8,"model":"expanded/chairRounded","scale":1.30,"target":43,"category":5,"condition":"Well-Loved"},
    {"name":"Folded Clothes Bundle","cost":9,"base":24,"unlock":3,"model":"procedural/foldedClothes","scale":1.00,"target":24,"category":3,"condition":"Good"},
    {"name":"Round Rug","cost":13,"base":32,"unlock":8,"model":"expanded/rugRound","scale":0.52,"target":31,"category":1,"condition":"Well-Loved"},
]
const DISPLAY_LEVEL_PRICES = [35, 65, 110]
const SHELF_POINTS = [
    Vector3(-4.5, 0.95, -6.0), Vector3(0, 0.95, -6.0), Vector3(4.5, 0.95, -6.0),
    Vector3(-6.6, 0.95, -3.8), Vector3(-6.6, 0.95, 0), Vector3(-6.6, 0.95, 3.8),
    Vector3(6.6, 0.95, -3.8), Vector3(6.6, 0.95, 0), Vector3(6.6, 0.95, 3.8),
]

var rng := RandomNumberGenerator.new()
# Audio randomness must not consume the economy/customer RNG sequence.
var ui_audio_rng := RandomNumberGenerator.new()
const UI_CLICK_PITCH_MIN: float = 0.97
const UI_CLICK_PITCH_MAX: float = 1.03
const UI_CUE_COOLDOWN_MS: int = 85
var cash: int = 80
var total_sales: int = 0
var total_revenue: int = 0
var total_wholesale: int = 0
var day: int = 1
var day_clock: float = 0.0
var day_revenue: int = 0
var day_cost: int = 0
var day_sales: int = 0
var day_visitors: int = 0
var total_visitors: int = 0
var day_no_stock: int = 0
var day_over_budget: int = 0
var day_unserved_at_close: int = 0
var total_goal_rewards: int = 0
var day_goal_awarded: bool = false
var day_consignment_paid: int = 0
var day_hot_sales: int = 0
var recovered_save: bool = false
var total_consignment_paid: int = 0
var daily_history: Array[Dictionary] = []
var consignment_stock: Array[int] = []
var paused: bool = false
var qa_mode: bool = false # QA scripts must never overwrite a real player save.
# Older deterministic accounting/placement suites use the original empty fixture.
# Dedicated opening QA and visual tests explicitly exercise the real stocked path.
var qa_stocked_opening: bool = false
# Explicit matched-render control only; never a player setting or save field.
var qa_fixed_shelf_presentation: bool = false
const RetailAdaptiveLayout = preload("res://scripts/retail_adaptive_layout.gd")
var qa_atmosphere_profile_mode: int = 1 # DEV 143: reference=0, shipped guards=1, candidate=2; QA-only.
var qa_palette_call_count: int = -1 # DEV 143: nonnegative only during untimed QA counting.
var qa_accessibility_world_calls: int = -1 # DEV 144: untimed QA instrumentation only.
var qa_force_save_failure: bool = false # Fault injection for Godot QA only.
var qa_save_fault_stage: String = "" # before_publish or promote; isolated QA only.
var qa_isolated_save_path: String = "" # Exercise real save code without a player file.
var exit_committed: bool = false # Avoid repeat close notifications after a successful quit.
var display_level: int = 0
var carrying: int = -1
var stock: Array[int] = []
# Paid reserve stock. Never included in saleable shelf counts.
var backroom_stock: Array[int] = []
var backroom_slots: Array[Node3D] = []
# Scene level is separate from the persisted base tier until upgrade commit is enabled.
var backroom_layout_level: int = 0
var backroom_persisted_level: int = 0
var qa_enable_backroom_upgrades: bool = false
var qa_use_player_backroom_rules: bool = false # Exercise player rules with isolated QA save I/O.
var backroom_slot_labels: Array[Label3D] = []
var backroom_slot_materials: Array[StandardMaterial3D] = []
var backroom_slot_paper_materials: Array[ShaderMaterial] = []
var backroom_count_sign: Label3D
var backroom_terminal: StaticBody3D
const BACKROOM_BULK_SKUS = [15,17,20,23,24,26]
var backroom_bulk_bays: Dictionary = {}
const BACKROOM_CABINET_SKUS = [0,7,9,18]
# Compact books and soft toys use removable bins on the existing reserve racks.
# The shared 24-unit reserve capacity and original SKU ownership are unchanged.
const BACKROOM_BIN_SKUS = [1,10,19]
var backroom_cabinet: StaticBody3D
var backroom_cabinet_shutter: Node3D
var backroom_cabinet_contents: Node3D
var backroom_cabinet_sign: Label3D
var backroom_cabinet_lots: Dictionary = {}
var backroom_cabinet_open: bool = false
var backroom_receiving: StaticBody3D
var backroom_receiving_sign: Label3D
var packing_supply_carton: MeshInstance3D
var packing_status_sign: Label3D
var packing_paper: ShaderMaterial
var packing_paper_plain: StandardMaterial3D
var packing_tape: StandardMaterial3D
var packing_tape_plain: StandardMaterial3D
var packing_tape_meshes: Array[MeshInstance3D] = []
var reserve_packaging_mesh_cache: Dictionary = {}
var reserve_label_material_cache: Dictionary = {}
# DEV 140: enabled after DEV 139 real render parity and dual-platform stress QA.
# The reference renderer remains available to internal regression tests.
var reserve_inventory_batching: bool = true
var backroom_dispatch: StaticBody3D
var backroom_dispatch_sign: Label3D
var backroom_dispatch_card: MeshInstance3D
var prices: Array[int] = []
var supplier_remaining: Array[int] = [] # Per-SKU daily supplier offers. Persisted in saves.
# One optional neighbourhood resale offer per business day (after opening day).
# This is a distinct, finite opportunity rather than unlimited wholesale stock.
var resident_offer_index: int = -1
var resident_offer_cost: int = 0
var resident_offer_decided: bool = false
var resident_purchases_total: int = 0
var resident_purchase_spending: int = 0
# Each event is decided once at the start of a day and saved. Reloading does not reroll it.
var day_event_id: String = "none"
var last_day_event_id: String = "none"
var last_day_event_day: int = -100
var event_days_total: int = 0
var day_feedback: Dictionary = {"pleased":0, "missing":0, "expensive":0}
# Sparse, optional per-SKU outcomes. Legacy saves contain no such evidence.
var day_product_demand: Dictionary = {}
var last_customer_appearance: int = -1
var customer_agreed_price: int = -1
var customer_bargain_offer: int = -1
var day_bargain_offers: int = 0
var day_bargain_accepted: int = 0
var day_bargain_rejected: int = 0
var day_assisted_shoppers: int = 0
var total_assisted_shoppers: int = 0
# Keep legacy suggestion counts separate from completed assisted purchases.
var day_helped_sales: int = 0
var total_helped_sales: int = 0
var customer_helped_this_visit: bool = false
var sold_milestone: bool = false
var music_volume: float = 0.50
var spoken_ui: bool = false # Opt-in system voice; captions and buttons always remain.
var recorded_voice_volume: float = 0.58 # Optional sidecar media; 0 fully mutes voice.
var font_mode: int = 1 # 1 Atkinson Hyperlegible, 0 Inter; installed media only.
var font_style_button: Button
var sidecar_font_inter: FontFile
var sidecar_font_clear: FontFile
var audio_customer_voice: AudioStreamPlayer
var audio_shop_room: AudioStreamPlayer
var audio_outdoors: AudioStreamPlayer
var audio_wrap: AudioStreamPlayer
var sidecar_audio_cache: Dictionary = {}
# Additive keyboard bindings preserve a recovery route even if a preference is invalid.
# Keep action definitions and labels in one registry so the settings UI, validation
# and loading cannot disagree about which shortcut is supported.
const KEYBOARD_ACTIONS = [
    ["forward","MOVE UP","W / UP"], ["backward","MOVE DOWN","S / DOWN"], ["left","MOVE LEFT","A / LEFT"],
    ["right","MOVE RIGHT","D / RIGHT"], ["turn_left","LOOK LEFT","J"], ["turn_right","LOOK RIGHT","L"],
    ["look_up","LOOK UP","I"], ["look_down","LOOK DOWN","K"], ["interact","INTERACT","E"],
    ["desk","SHOP DESK","TAB"], ["end_day","END DAY","N"], ["back","PAUSE / BACK","ESC"],
    ["price_up","PRICE UP","+ / ="], ["price_down","PRICE DOWN","−"], ["page_prev","PREV PAGE","PAGE UP"],
    ["page_next","NEXT PAGE","PAGE DOWN"], ["help","HELP","F1"], ["read","READ ALOUD","F2"],
    ["memory","LAST KEEPSAKE","F3"], ["stop_read","STOP SPEECH","F4"], ["notice","REPLAY NOTICE","F5"],
    ["toggle_read","TOGGLE SPEECH","F6"], ["read_catalogue","READ CATALOGUE","F7"]
]
const EXTRA_KEY_DEFAULT_EVENTS = {"back":KEY_ESCAPE,"price_up":KEY_EQUAL,"price_down":KEY_MINUS,"help":KEY_F1,"memory":KEY_F3,"stop_read":KEY_F4,"notice":KEY_F5}
# Replacement mode disables only the defaults of actions with a valid custom key.
const KEYBOARD_DEFAULTS = {
    "forward":[KEY_W,KEY_UP],"backward":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],
    "turn_left":[KEY_J],"turn_right":[KEY_L],"look_up":[KEY_I],"look_down":[KEY_K],
    "interact":[KEY_E],"desk":[KEY_TAB],"end_day":[KEY_N],"back":[KEY_ESCAPE],
    "price_up":[KEY_EQUAL,KEY_KP_ADD],"price_down":[KEY_MINUS,KEY_KP_SUBTRACT],
    "page_prev":[KEY_PAGEUP],"page_next":[KEY_PAGEDOWN],"help":[KEY_F1],"read":[KEY_F2],
    "memory":[KEY_F3],"stop_read":[KEY_F4],"notice":[KEY_F5],"toggle_read":[KEY_F6],"read_catalogue":[KEY_F7]
}
var alternate_keys: Dictionary = {}
var replace_original_keys: bool = false
var keyboard_mode_button: Button
var keyboard_title_hint: Label
var keyboard_speech_help: Label
var settings_detail_label: Label
var settings_detail_owner: Control
# Pointer preview follows real movement, not synthetic hover changes when
# a keyboard/controller selection scrolls the panel.
var ui_detail_pointer_preview: bool = false
var ui_detail_preview_control: Control
var ui_detail_generation: int = 0
var keyboard_splash_hint: Label
var keyboard_day_cancel: Button
var keyboard_reno_back: Button
var keyboard_title_help: Button
var keyboard_help_heading: Label
var sfx_volume: float = 0.70
var ui_volume: float = 0.70
var hover_sounds: bool = false
const UI_HOVER_COOLDOWN_MS: int = 250
var ui_last_hover_ms: int = -1000
var master_volume: float = 0.75
# Optional first-session, event-driven tutorial. Existing v0.9-v0.13 saves default to complete.
var tutorial_active: bool = false
var tutorial_step: int = 0
# Runtime input preference only; never alter a saved tutorial or device binding.
var tutorial_uses_controller: bool = false
var tutorial_hear_button: Button
var help_skip_tutorial_button: Button
var help_practice_button: Button
var help_show_me_button: Button
var help_normal_controls: Array[Control] = []
var show_me_controls: Array[Control] = []
var show_me_active: bool = false
var show_me_frame: int = 0
var show_me_heading: Label
var show_me_action: Label
var show_me_state: Label
var show_me_explanation: Label
var show_me_picture: TextureRect
var show_me_symbol: TextureRect
var show_me_previous: Button
var show_me_next: Button
var show_me_try_button: Button
var show_me_replay_button: Button
var help_guide_scroll: ScrollContainer
var help_guide_text: Label
var show_me_slots: Array[Panel] = []
var show_me_from: Label
var show_me_to: Label
var show_me_product_label: Label
var show_me_motion: Tween
const SHOW_ME_LEFT := Vector2(17, 72)
const SHOW_ME_RIGHT := Vector2(173, 72)
const SHOW_ME_MOVE_SECONDS: float = 0.55
var desk_close_button: Button
var desk_consignment_button: Button
var tutorial_skip_button: Button
# Optional session-only control lesson; saved commerce tutorial stays unchanged.
var control_practice_stage: int = 0
var practice_origin: Vector3 = Vector3.ZERO
var practice_yaw: float = 0.0
var practice_pitch: float = 0.0
var large_text: bool = false
var high_contrast: bool = false
# Comfortable defaults: no unnecessary animated intro, slightly gentler look,
# and less intense lighting. Preferences are independent and can be disabled.
var reduced_motion: bool = false
var picture_guides: bool = true
var compact_hud: bool = false
var relaxed_mode: bool = false # Optional no-countdown trading; manual end-day still works.
var gentle_camera: bool = true
var soft_lighting: bool = true
var mouse_speed_mode: int = 1  # 0 slow, 1 standard (old saved-game default), 2 fast.
var sunlight_light: DirectionalLight3D
var shop_lamps: Array[OmniLight3D] = []
var shop_lamp_shades: Array[MeshInstance3D] = []
# Restrained static interior tints; no new lights, shadows or exposure changes.
const INTERIOR_LAMP_TINTS = [Color("fff0d8"),Color("fff4e5"),Color("ffe8cb"),Color("f5f4ed")]
const INTERIOR_SHADE_TINTS = [Color("f1dfba"),Color("e5e5cd"),Color("e8cba3"),Color("dce5e3")]
var shop_lamp_shade_finish: StandardMaterial3D
var shop_lamp_shade_plain: StandardMaterial3D
var shop_environment: Environment
var weather_window_materials: Array[StandardMaterial3D] = []
var storefront_window_meshes: Array[MeshInstance3D] = []
var storefront_glass_material: ShaderMaterial
var storefront_metal_meshes: Array[MeshInstance3D] = []
var storefront_metal_material: ShaderMaterial
var storefront_metal_plain: StandardMaterial3D
var vintage_cloth_materials: Array[ShaderMaterial] = []
var vintage_cloth_plain: Array[StandardMaterial3D] = []
var vintage_folded_mesh: ArrayMesh
var weather_sidewalk_material: StandardMaterial3D
var weather_sidewalk_mesh: MeshInstance3D
var weather_sidewalk_shader: ShaderMaterial
var weather_puddles: Array[MeshInstance3D] = []
var sorting_display_boxes: Array[Node3D] = []
var sorting_display_sign: Label3D
var sorting_display_pending: bool = false
const COMMUNITY_NOTE_THRESHOLDS = [1, 3, 5]
var community_note_cards: Array[Node3D] = []
var community_note_board: Node3D
var community_note_cursor: int = 0
const COMMUNITY_NOTE_TITLES = ["THANK YOU", "A KIND SHOP", "GOOD NEIGHBOUR"]
const COMMUNITY_NOTE_MESSAGES = [
    "Thank you for helping me find something I could take home.",
    "It is lovely to have a shop that makes room for old things and new beginnings.",
    "A little kindness makes this neighbourhood feel more like home."
]


var healthy_play: Control
var privacy_safety: Control
var secondhand_events: Control
var story_entry_button: Button
var playing: bool = false
var player: CharacterBody3D
var camera: Camera3D
var head: Node3D
var ray: RayCast3D
var held_item: Node3D
var shelves: Array[StaticBody3D] = []
var product_visuals: Array[Node3D] = []
# Samples reflect the existing stock; no additional saleable units.
var furniture_showroom: Dictionary = {}
var furniture_finish_cache: Dictionary = {}
var furniture_geometry_cache: Dictionary = {}
var furniture_surface_profile_cache: Dictionary = {}
var lamp_cloth_cache: Dictionary = {}
var floor_lamp_metal_cache: Dictionary = {}
var luggage_finish_cache: Dictionary = {}
# A separate cached finish per original resource and restoration profile.
var restored_surface_cache: Dictionary = {}
# Bounded texture pair shared by eligible opaque replacement appliance shells.
var shell_patina_texture: ImageTexture
var shell_restored_texture: ImageTexture
var folded_care_cache: Dictionary = {}
var radio_finish_cache: Dictionary = {}
var radio_disc_mesh_cache: Dictionary = {}
var merchandise_box_mesh_cache: Dictionary = {}
var merchandise_frustum_mesh_cache: Dictionary = {}
var merchandise_frustum_material_cache: Dictionary = {}
var book_finish_cache: Dictionary = {}
const WOOD_FURNITURE_SKUS = [15,23,24]
const APPEARANCE_VARIANT_SKUS = [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26]
const TECH_APPEARANCE_SKUS = [3,7,9,12,18,21]
const KITCHEN_APPEARANCE_SKUS = [5,6,8,14,17]
const LUGGAGE_APPEARANCE_COUNT: int=10
const FLOOR_LAMP_APPEARANCE_COUNT: int=10
const TOY_APPEARANCE_COUNT: int=10
const CERAMIC_APPEARANCE_COUNT: int=10
var showroom_shadow_mesh: PlaneMesh
var showroom_shadow_material: ShaderMaterial
const SHOWROOM_LAYOUT_NAMES = ["CLASSIC","CHAIR FOCUS","LAMP FOCUS"]
# Every layout is a permutation of the existing bays; old indices stay valid.
const SHOWROOM_BAY_SKUS = [15,17,20,23,24]
const SHOWROOM_LAYOUT_SOURCES = [[15,17,20,23,24],[24,17,20,23,15],[15,17,24,23,20]]
var showroom_layout_index: int = 0
var showroom_layout_board: StaticBody3D
var showroom_layout_sign: Label3D
var clothing_rack_samples: Array[MeshInstance3D] = []
var clothing_rack_label: Label3D
var clothing_rack_frame: MeshInstance3D
var clothing_rack_frame_finish: BaseMaterial3D
var display_textile_cache: Dictionary = {}
var textile_variant_cache: Dictionary = {}
# Optional per-SKU shelf appearance sequence, independent of economy RNG.
var textile_stock_variants: Dictionary = {}
var textile_reserve_variants: Dictionary = {}
var held_textile_variant: int = -1
# Condition records are per unit and parallel the appearance ordinal.
# 0..2 = uninspected grade; 3..5 = inspected grade; 6..8 = cleaned grade; 11 = repaired Excellent; -1 = legacy fallback.
# 9 and 10 are intentionally invalid to preserve existing save validation.
const ITEM_CONDITION_NAMES = ["Well-Loved","Good","Excellent"]
const ITEM_REPAIR_COST: int = 3
const ITEM_REPAIRED_RECORD: int = 11
var condition_shelf: Dictionary={}
var condition_reserve: Dictionary={}
var held_condition: int=-1
# Acquisition day follows each unit, not its shelf or refurbishment date.
# -1 is unknown (including old saves); do not manufacture historical ages.
var acquired_shelf: Dictionary={}
var acquired_reserve: Dictionary={}
var held_acquired_day: int=-1
var backroom_inspection: StaticBody3D
var backroom_inspection_sign: Label3D
var backroom_cleaning: StaticBody3D
var backroom_cleaning_sign: Label3D
var backroom_repair: StaticBody3D
var backroom_repair_sign: Label3D
var restoration_feedback_sign: Label3D
var restoration_progress_signs: Array[Label3D]=[]
var restoration_feedback_remaining: float=0.0
const RESTORATION_FEEDBACK_HOME: Vector3=Vector3(0,0.565,0.468)
const RESTORATION_FEEDBACK_SECONDS: float=0.35
var textile_variant_rng:=RandomNumberGenerator.new()
var rolled_rug_mesh: CylinderMesh
# Original + five curated secondhand colorways. Purely cosmetic, no economy RNG.
const TEXTILE_VARIANT_COLORS = [Color("ffffff"),Color("829d9f"),Color("b49b68"),Color("8e9e79"),Color("a67f89"),Color("c5bca8")]
const TEXTILE_VARIANT_PATTERNS = [0,1,2,0,3,1]
var mannequin_display: Node3D
var mannequin_surface: MeshInstance3D
var textile_contact_mesh: PlaneMesh
var textile_contact_material: ShaderMaterial
var textile_contact_shadows: Array[MeshInstance3D] = []
var textile_shelf_shadows: Dictionary = {}
# Reusable contact masks for non-textile merchandise; independent from stock.
var merchandise_contact_mesh: PlaneMesh
var merchandise_contact_material: ShaderMaterial
var merchandise_contact_pools: Dictionary={}
var rug_display_supports: Array[Node3D] = []
var rug_support_side_mesh: BoxMesh
var rug_support_back_mesh: BoxMesh

var stock_motion_target: Node3D
var stock_motion_home: Vector3
var stock_motion_tween: Tween
var stock_motion_count: int = 0
var price_tags: Array[Label3D] = []
var retail_slot_labels: Array[Array] = []
var retail_slot_rails: Array[MeshInstance3D] = []
var retail_slot_paper: ShaderMaterial
var retail_slot_plain: StandardMaterial3D
var retail_tech_panels: Array[MeshInstance3D] = []
var retail_tech_painted: StandardMaterial3D
var retail_tech_plain: StandardMaterial3D
var retail_raised_slots: Array[int] = []
var retail_support_material: StandardMaterial3D
var retail_support_plain: StandardMaterial3D
var retail_support_meshes: Array[MeshInstance3D] = []
var merchandising_risers: Array[Array] = []
var merchandising_riser_mesh: BoxMesh
const MERCHANDISING_RISER_HEIGHT: float=0.045
const MERCHANDISING_MIN_RISER_HEIGHT: float=0.025
const MERCHANDISING_MAX_FORWARD: float=0.055
const MERCHANDISING_RISER_SKUS = [7,9,18,19]
var product_finish_cache: Dictionary = {}
var kitchen_finish_cache: Dictionary = {}
var tech_finish_cache: Dictionary = {}
var ceramic_finish_cache: Dictionary = {}
var ceramic_geometry_cache: Dictionary = {}
var ceramic_surface_profile_cache: Dictionary = {}
var ceramic_glaze_shader: Shader
var toy_shared_sphere: SphereMesh
var toy_material_cache: Dictionary = {}
var shelf_wood_meshes: Array[MeshInstance3D] = []
var collectible_glass_meshes: Array[MeshInstance3D] = []
var collectible_glass_material: ShaderMaterial
# Three intentionally global, cosmetic retail finishes. The backroom is independent.
const RETAIL_FINISH_NAMES = ["HONEY OAK","WARM WALNUT","LIGHT BIRCH"]
const RETAIL_FINISH_COLORS = [Color("bea16e"),Color("927052"),Color("d5bc90")]
var retail_finish_index: int = 0
# Independent shop architecture finishes; the backroom and stock are excluded.
const INTERIOR_WALL_NAMES = ["IVORY","SOFT SAGE","DUSTY ROSE","MIST BLUE"]
const INTERIOR_FLOOR_NAMES = ["WARM WALNUT","NATURAL OAK","PALE BIRCH","DARK CHESTNUT"]
const INTERIOR_WALL_COLORS = [Color("efe8dc"),Color("c5d0bd"),Color("ddc2bc"),Color("c3d0d5")]
const INTERIOR_INSET_COLORS = [Color("82917b"),Color("788f79"),Color("a67f79"),Color("778e9a")]
const INTERIOR_FLOOR_COLORS = [
    [Color("a57754"),Color("ad805e"),Color("bd8a63")],
    # DEV146: matched-render validated oak and birch (rollback: 373df1d).
    [Color("987c59"),Color("a58b6a"),Color("b59876")],
    [Color("9a907c"),Color("ab9f89"),Color("baad95")],
    [Color("6f5040"),Color("805e4b"),Color("916e55")]
]
var interior_wall_index: int=0
var interior_floor_index: int=0
var interior_surfaces: Dictionary={}
var interior_floor_batches: Array[MultiMeshInstance3D] = []
var retail_board_mesh_cache: Dictionary = {}
var retail_fixed_board_batches: Array[MultiMeshInstance3D] = []
var retail_fixed_board_batching: bool = true
var retail_inset_batches: Array[MultiMeshInstance3D] = []
var interior_finish_materials: Dictionary={}
var interior_wall_board: StaticBody3D
var interior_floor_board: StaticBody3D
var interior_wall_sign: Label3D
var interior_floor_sign: Label3D
var interior_apply_board: StaticBody3D
var interior_cancel_board: StaticBody3D
var interior_apply_sign: Label3D
var interior_cancel_sign: Label3D
# Draft values never enter a save until explicitly applied.
var decoration_preview_active: bool=false
var decoration_draft_wall: int=0
var decoration_draft_floor: int=0
var decoration_draft_wood: int=0
const ACCESSORY_NAMES = ["ORIGINAL","BOTANICAL","HERITAGE","COASTAL"]
var interior_accessory_index: int=0
var decoration_draft_accessory: int=0
var interior_accessory_board: StaticBody3D
# Coordinated palettes reuse existing materials; no new save fields.
const DECORATION_STYLE_NAMES = ["ORIGINAL","BOTANICAL","HERITAGE","COASTAL"]
# Each entry: wall, floor, shop wood, accessories.
const DECORATION_STYLES = [[0,0,0,0],[1,1,0,1],[2,3,1,2],[3,2,2,3]]
var interior_style_board: StaticBody3D
var interior_style_sign: Label3D
var interior_decor_backplate: MeshInstance3D
var interior_accessory_sign: Label3D
var accessory_mat_material: StandardMaterial3D
var accessory_mat_original: Color
var accessory_stripe_material: StandardMaterial3D
var accessory_stripes: Array[Node3D]=[]
var accessory_poster_frames: Array[StandardMaterial3D]=[]
var accessory_poster_papers: Array[StandardMaterial3D]=[]
var accessory_poster_labels: Array[Label3D]=[]
var accessory_motif_groups: Array[Node3D]=[]
var accessory_motif_material: StandardMaterial3D
# DEV147: instance-local palette variants retain the exact uploaded GLB.
var counter_botanical_materials: Array[StandardMaterial3D]=[]
var counter_botanical_originals: Array[Color]=[]
var accessory_poster_rule_mesh: ArrayMesh
var accessory_poster_rule_material: StandardMaterial3D
var accessory_accent_materials: Array[StandardMaterial3D]=[]
var accessory_accent_originals: Array[Color]=[]
var retail_local_finishes: Array[int] = [-1,-1,-1,-1,-1,-1,-1,-1,-1]
var retail_finish_target: int = 0
var retail_local_materials: Array[ShaderMaterial] = []
var retail_local_plain: Array[StandardMaterial3D] = []
var retail_target_board: StaticBody3D
var retail_local_board: StaticBody3D
var retail_target_sign: Label3D
var retail_local_sign: Label3D
var retail_divided_slots: Array[int] = []
var retail_divider_board: StaticBody3D
var retail_divider_sign: Label3D
var retail_divider_material: StandardMaterial3D
var retail_divider_plain: StandardMaterial3D
var retail_divider_meshes: Array[MeshInstance3D] = []
# Shared hardware palettes: oak/brass, walnut/bronze, birch/pewter, tech/steel.
var retail_divider_finishes: Array[StandardMaterial3D] = []
var retail_divider_comfort_finishes: Array[StandardMaterial3D] = []
var retail_finish_board: StaticBody3D
var retail_finish_sign: Label3D
var shelf_wood_material: ShaderMaterial
var shelf_wood_plain: StandardMaterial3D
# A single non-flashing, camera-facing sign for the shelf matching the carried item.
var stock_wayfinder: Label3D
var display_elements: Array[Node3D] = []
var customer: Node3D
var customer_target: int = -1
var customer_phase: String = "idle"
var customer_timer: float = CUSTOMER_OPENING_WAIT
var customer_departure_gap: float = 0.0
var customer_wait: float = 0.0
var customer_budget: int = 0
var customer_entry: Vector3 = Vector3(0, 0, 6.7)
var customer_route: Array[Vector3] = []
var customer_waypoint: int = 0
var customer_visual: Node3D
var customer_walk_phase: float = 0.0
var customer_animation_player: AnimationPlayer
var customer_animation_state: String = ""
var shopper_reaction: Label3D
var shopper_speech: Label3D
var tutorial_world_arrow: Label3D
var customer_checkout: Vector3 = Vector3(3.1, 0.0, 4.1)
var world: Node3D
var ambient_motes: MultiMeshInstance3D
var audio_brand: AudioStreamPlayer
var audio_music: AudioStreamPlayer
var audio_click: AudioStreamPlayer
var audio_hover: AudioStreamPlayer
var ui_action_active: bool = false
var qa_click_count: int = 0 # Count accepted click requests without playing audio in QA.
var audio_ui_cue: AudioStreamPlayer
var ui_cues: Dictionary = {}
var ui_media_loaded: Dictionary = {}
var ui_click_streams: Array[AudioStream] = []
var ui_click_index: int = 0
var ui_pending_cue: String = ""
var ui_stock_sound_claimed: bool = false
var qa_stock_sound_count: int = 0 # Accepted stock sound route; no playback in QA.
var ui_last_cue: String = ""
var ui_last_cue_ms: int = -1000
var qa_cue_history: Array[String] = []
# Opt-in developer instrumentation; never records player audio or saves.
signal qa_feedback_audio_started(kind: String)
var qa_feedback_trace_enabled: bool = false
const UI_CUE_PRIORITIES = {"click":0,"transition":1,"panel_open":1,"panel_close":1,"cancel":1,"confirm":2,"notification":2,"error":3,"achievement":3}
var qa_sale_sound_count: int = 0 # Accepted physical sale route, not playback evidence.
var audio_sale: AudioStreamPlayer
var audio_footstep: AudioStreamPlayer
var audio_entry_bell: AudioStreamPlayer
var audio_stock: AudioStreamPlayer
var footstep_streams: Array[AudioStream] = []
var footstep_elapsed: float = 0.0
var footstep_index: int = 0

var ui_layer: CanvasLayer
var title_ui: Panel
var hud_ui: Control
var desk_ui: Panel
# Independent 200% catalogue preference, separate from settings and global type.
var desk_zoom_200: bool = false
var desk_zoom_active: bool = false
var desk_zoom_title: Label
var desk_zoom_button: Button
var desk_zoom_scroll: ScrollContainer
var desk_zoom_content: Control
var desk_zoom_notice_scroll: ScrollContainer
var desk_zoom_notice_content: VBoxContainer
var desk_zoom_originals: Dictionary = {}
var desk_zoom_top: Array[Button] = []
var desk_zoom_bottom: Array[Button] = []
var desk_zoom_focus_order: Array[Control] = []
var report_ui: Panel
var settings_ui: Panel
# Independent enlarged settings view. Global legacy large-text stays reversible.
var settings_zoom_200: bool = false
var settings_zoom_button: Button
var settings_done_button: Button
var settings_zoom_scroll: ScrollContainer
var settings_zoom_column: VBoxContainer
var settings_zoom_items: Array[Control] = []
var settings_zoom_originals: Dictionary = {}
var settings_zoom_title: Label
var settings_zoom_detail_heading: Label
var settings_zoom_layout_active: bool = false
const PAD_PROFILE = preload("res://scripts/controller_profile.gd")
var controller_profile: Dictionary = PAD_PROFILE.defaults()
var controller_ui: Panel
var controller_pick_ui: Panel
var controller_sticks_ui: Panel
var controller_status: Label
var controller_pick_status: Label
var controller_action_buttons: Dictionary = {}
var controller_choice_buttons: Dictionary = {}
var controller_axis_buttons: Dictionary = {}
var controller_pending: String = ""
var keyboard_ui: Panel
var keyboard_buttons: Dictionary = {}
var keyboard_status: Label
var keyboard_pending: String = ""
var mouse_speed_button: Button
var voice_button: Button
var hover_sound_button: Button
var narration_rate_button: Button
var narration_pitch_button: Button
var narration_rate_index: int = 1
var narration_pitch_index: int = 1
var narration_volume: float = 1.0
var narration_volume_slider: HSlider
var narration_volume_label: Label
var narration_context_menu: Control
var narration_generation: int = 0
var last_narration_text: String = ""
var qa_narration_requests: int = 0 # Requested text only; no physical audio in QA.
const NARRATION_RATES: Array[float] = [0.70, 0.91, 1.20, 1.50]
const NARRATION_PITCHES: Array[float] = [0.85, 1.0, 1.15]
var close_day_confirm_ui: Panel
var close_day_return_to_desk: bool = false
var settings_return_to_game: bool = false
var settings_source: String = "title"
var pause_ui: Panel
# DEV148: transient browsing state; never serialized or added to sale stock.
## Preserve a validated optional ownership section; no grant or purchase path.
var renovation_ownership_state: Dictionary = RenovationOwnership.empty_state()
var renovation_ownership_present: bool = false
# Explicit developer-only bridge; never set by UI, preferences or saves.
var qa_enable_renovation_purchase: bool = false
# Explicit, transient QA policy only. No default numeric limit or saved policy.
var qa_renovation_budget_policy: Dictionary = {}
var _renovation_quote_token: int = 1
var _renovation_quote: Dictionary = {}
var _renovation_quote_disk: String = ""
var _renovation_commit_busy: bool = false
# Lazily created only after an explicitly isolated QA quote succeeds.
var renovation_confirmation_active: bool = false
var renovation_confirmation_token: int = 0
var renovation_confirmation_controls: Array[Control] = []
var _renovation_browse_visibility: Dictionary = {}
var renovation_confirmation_item: Label
var renovation_confirmation_amounts: Label
var renovation_confirmation_note: Label
var renovation_confirmation_cancel: Button
var renovation_confirmation_confirm: Button
var renovation_catalog_ui: Panel
var renovation_heading: Label
var renovation_owned_button: Button
var renovation_owned_mode: bool = false
var renovation_entry_button: Button
var renovation_category_buttons: Array[Button] = []
var renovation_item_buttons: Array[Button] = []
var renovation_visible_entries: Array[Dictionary] = []
var renovation_filtered_entries: Array[Dictionary] = []
var renovation_page: int = 0
var renovation_prev_button: Button
var renovation_next_button: Button
var renovation_page_label: Label
var renovation_category: String = "all"
var renovation_selected_id: String = ""
var renovation_preview_image: TextureRect
var renovation_preview_caption: Label
var renovation_catalog_status: Label
var renovation_rotate_button: Button
var renovation_reset_button: Button
var renovation_angle_label: Label
var renovation_turns: int = 0
# Three immutable preview-only ArrayMeshes, at most six copied materials.
# Keep their RIDs alive across rapid preview destruction and renderer flushes.
var renovation_preview_mesh_cache: Dictionary = {}
var renovation_preview_viewport: SubViewport
var renovation_preview_pivot: Node3D
var ledger_ui: Panel
var ledger_text: Label
var ledger_trend_mode: bool = false
var ledger_trend_chart: Control
var ledger_trend_button: Button
var ledger_stock_mode: bool = false
var ledger_stock_chart: Control
var ledger_stock_button: Button
var ledger_market_mode: bool = false
var ledger_market_chart: Control
var ledger_market_button: Button
var ledger_customer_mode: bool = false
var ledger_customer_chart: Control
var ledger_customer_button: Button
var ledger_events_mode: bool = false
var ledger_product_mode: bool=false
var ledger_product_index: int=0
var ledger_product_button: Button
var ledger_product_prev: Button
var ledger_product_next: Button
var ledger_product_priority: Button
var ledger_product_panel: Control
var ledger_product_labels: Array[Label]=[]
var ledger_events_button: Button
var ledger_events_panel: Control
var ledger_events_labels: Array[Label] = []
var ledger_world_mode: bool = false
var ledger_world_button: Button
var ledger_world_panel: Control
var ledger_world_labels: Array[Label] = []
var ledger_day_mode: bool = false
var ledger_day_button: Button
var ledger_day_panel: Control
var ledger_day_labels: Array[Label] = []
var ledger_day_bars: Array[ProgressBar] = []
var ledger_memory_mode: bool = false
var ledger_memory_button: Button
var ledger_memory_panel: Control
var ledger_memory_labels: Array[Label] = []
var ledger_heading: Label
var notice_history: Array[String] = []
var notice_history_mode: bool = false
var notice_history_index: int = 0
var notice_history_tab: Button
var keepsake_album_mode: bool = false
var keepsake_album_index: int = 0
var keepsake_album_picture: TextureRect
var keepsake_album_caption: Label
var keepsake_album_scroll: ScrollContainer
var keepsake_album_tab: Button
var keepsake_album_prev: Button
var keepsake_album_next: Button
var volume_labels: Array[Label] = []
var volume_sliders: Array[HSlider] = []
var credits_ui: Panel
var credits_legal_label: RichTextLabel
var credits_scroll: ScrollContainer
var credits_default_text: String = ""
var pause_status_label: Label
var relaxed_button: Button
var splash_ui: Panel
var splash_logo: Control
var splash_remaining: float = BRAND_SPLASH_SECONDS
var hud_status: Label
var hud_credit: Label
var ui_vfx: Node
var hud_help_panel: Panel
var hud_bottom_panel: Panel
var hud_crosshair: Label
var pictogram_panel: Panel
var pictogram_icons: Array[TextureRect] = []
var pictogram_labels: Array[Label] = []
var pictogram_event: Label
var context_action_panel: Panel
var context_action_icon: TextureRect
var context_action_key: Label
var context_action_text: Label
var hud_hint: Label
var hud_message: Label
# DEV146: read-only theme draft status, separate from business notices.
var decoration_preview_panel: Panel
var decoration_preview_title: Label
var decoration_preview_style_text: Label
var decoration_preview_details: Label
var decoration_preview_footer: Label
var first_sale_panel: Panel
var first_sale_home: Vector2
var first_sale_intro: Tween
var first_sale_text: Label
var first_sale_remaining: float = 0.0
var memory_card: Panel
var memory_card_image: TextureRect
var memory_card_caption: Label
var memory_card_remaining: float = 0.0
var last_keepsake_index: int = -1
var last_keepsake_featured: bool = false
var discovered_keepsakes: Array[int] = []
var desk_stats: Label
var desk_notice_label: Label
var desk_price_legend: Label
var desk_rows: Array[Dictionary] = []
var catalogue_category_texture_cache: Dictionary = {}
var qa_catalogue_layout_calls: int = 0
var qa_catalogue_style_changes: int = 0
var desk_page: int = 0
var desk_advanced: bool = false
var desk_backroom_mode: bool = false
var desk_backroom_preview: bool = false # UI-only, never saved.
var desk_backroom_confirm_quote: Dictionary = {} # Ephemeral confirmation; never serialized.
var desk_backroom_button: Button
var desk_advanced_button: Button
var desk_page_label: Label
var desk_prev_button: Button
var desk_next_button: Button
var desk_show_all: bool = false
var desk_show_all_button: Button
var desk_feature_panel: Panel
var desk_feature_picture: TextureRect
var desk_assist_button: Button
var desk_alternative_index: int = -1
var desk_next_alternative: Button
var desk_find_request: Button
var desk_feature_caption: Label
var resident_offer_ui: Panel
var customer_bargain_ui: Panel
var customer_bargain_description: Label
var customer_bargain_accept: Button
var resident_offer_description: Label
var resident_offer_accept_button: Button
var resident_offer_decline_button: Button
var desk_upgrade_button: Button
var report_text: Label
var report_title: Label
var report_tomorrow: Label
var report_continue: Button
# Transient retry state, not part of the saved game schema.
var report_save_pending: bool = false
var report_next_day_pending: bool = false
var title_continue: Button
var title_status: Label
var title_primary_buttons: Array[Control] = []
var title_extra_buttons: Array[Control] = []
var title_more_button: Button
var title_extras_open: bool = false
# Fictional regulars: stable identities and distinct shopping priorities.
const SHOPPER_NAMES := ["Sam", "Mina", "Nora", "June", "Lina", "Alex"]
const SHOPPER_BUDGET_FACTORS := [0.95, 1.10, 0.90, 1.05, 1.00, 1.15]
var customer_last_purchase: Array[int] = [-1, -1, -1, -1, -1, -1]
var customer_purchase_counts: Array[int] = [0, 0, 0, 0, 0, 0]
# The last completed purchase, not an unaccepted suggestion.
var customer_last_purchase_helped: Array[bool] = [false, false, false, false, false, false]
var customer_visit_counts: Array[int] = [0, 0, 0, 0, 0, 0]
var customer_favourite_categories: Array[int] = [-1, -1, -1, -1, -1, -1]
var message_time: float = 0.0
var last_status_message: String = ""
var result_is_milestone: bool = false
var tutorial_panel: Panel
var tutorial_heading: Label
var tutorial_body: Label
var tutorial_layout_key: Array = []
var tutorial_layout_passes: int = 0
# QA-only work counters; not timing claims and not persisted.
var qa_world_hud_refreshes: int = 0
var qa_view_ray_queries: int = 0
var qa_desk_idle_skips: int = 0
var qa_desk_hud_syncs: int = 0
var tutorial_icon: TextureRect
var tutorial_keycap: Label
var desk_tutorial_label: Label
var help_ui: Panel
var help_source: String = "title"
var accessibility_buttons: Array[Button] = []
var new_game_confirm_ui: Panel
var community_finale_seen: bool = false
var community_finale_page: int = 0
var community_finale_ui: Panel
var community_finale_heading: Label
var community_finale_body: Label
var community_finale_progress: Label
var community_finale_next: Button
var community_finale_access: Button
var community_finale_stage: Node3D


func _ready() -> void:
    # Intercept the window X / Alt+F4, not only the in-game Quit button.
    # Otherwise a closing window can lose progress even when the menu path is safe.
    get_tree().set_auto_accept_quit(false)
    _configure_window_layout()
    rng.randomize()
    ui_audio_rng.randomize()
    _reset_model()
    _load_audio_settings()
    _create_world()
    _create_player()
    _create_audio()
    if "--verify-bundled-ui-media" in OS.get_cmdline_user_args():
        if not _verify_bundled_ui_media():
            get_tree().quit(1)
            return
    _create_ui()
    _apply_accessibility()
    _show_splash()

# Desktop minimum is a readability guard, not a mobile support claim.
# Respect a smaller available work area instead of forcing a window offscreen.
func _configure_window_layout() -> void:
    if DisplayServer.get_name() == "headless":
        return
    var window: Window = get_window()
    var work_area: Vector2i = DisplayServer.screen_get_usable_rect(window.current_screen).size
    if work_area.x > 0 and work_area.y > 0:
        window.min_size = Vector2i(mini(960, work_area.x), mini(540, work_area.y))
    else:
        window.min_size = Vector2i(960, 540)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST and not exit_committed and is_inside_tree():
        _quit_desktop()
    elif what == NOTIFICATION_EXIT_TREE:
        # The custom pointer is stored in the global Input singleton, not this
        # scene. Release its reference before the Windows rendering server
        # shuts down, including QA scene teardown and normal application exit.
        Input.set_custom_mouse_cursor(null)

func _reset_model() -> bool:
    _hide_renovation_catalog()
    # Restore the base scene before clearing the existing business state.
    if backroom_layout_level!=BACKROOM_ACTIVE_LEVEL:
        if not _set_backroom_layout_level(BACKROOM_ACTIVE_LEVEL,true):
            return false
    if ui_vfx != null:
        ui_vfx.call("reset_session_feedback")
    control_practice_stage = 0
    report_save_pending = false
    report_next_day_pending = false
    last_status_message = ""
    notice_history.clear()
    notice_history_mode = false
    notice_history_index = 0
    renovation_ownership_state = RenovationOwnership.empty_state()
    renovation_ownership_present = false
    qa_renovation_budget_policy = {}
    cash = 80
    total_sales = 0
    total_revenue = 0
    total_wholesale = 0
    day = 1
    day_clock = 0.0
    day_revenue = 0
    day_cost = 0
    day_sales = 0
    day_visitors = 0
    total_visitors = 0
    day_no_stock = 0
    day_over_budget = 0
    day_unserved_at_close = 0
    total_goal_rewards = 0
    day_goal_awarded = false
    day_consignment_paid = 0
    day_hot_sales = 0
    recovered_save = false
    total_consignment_paid = 0
    daily_history.clear()
    consignment_stock.clear()
    paused = false
    display_level = 0
    retail_raised_slots.clear()
    retail_finish_index=0
    interior_wall_index=0
    interior_floor_index=0
    decoration_preview_active=false
    interior_accessory_index=0
    retail_local_finishes.resize(SHELF_POINTS.size())
    retail_local_finishes.fill(-1)
    retail_divided_slots.clear()
    showroom_layout_index=0
    retail_finish_target=0
    textile_stock_variants.clear()
    textile_reserve_variants.clear()
    held_textile_variant=-1
    condition_shelf.clear()
    condition_reserve.clear()
    acquired_shelf.clear()
    acquired_reserve.clear()
    held_acquired_day=-1
    held_condition=-1
    textile_variant_rng.randomize()
    carrying = -1
    sold_milestone = false
    community_finale_seen = false
    community_finale_page = 0
    last_keepsake_index = -1
    last_keepsake_featured = false
    discovered_keepsakes.clear()
    desk_page = 0
    resident_purchases_total = 0
    resident_purchase_spending = 0
    day_event_id = "none"
    last_day_event_id = "none"
    last_day_event_day = -100
    event_days_total = 0
    day_feedback = {"pleased":0,"missing":0,"expensive":0}
    day_product_demand.clear()
    last_customer_appearance = -1
    customer_last_purchase = [-1, -1, -1, -1, -1, -1]
    customer_purchase_counts = [0, 0, 0, 0, 0, 0]
    customer_last_purchase_helped = [false, false, false, false, false, false]
    customer_visit_counts = [0, 0, 0, 0, 0, 0]
    customer_favourite_categories = [-1, -1, -1, -1, -1, -1]
    customer_agreed_price = -1
    customer_bargain_offer = -1
    day_bargain_offers = 0
    day_bargain_accepted = 0
    day_bargain_rejected = 0
    day_assisted_shoppers = 0
    total_assisted_shoppers = 0
    day_helped_sales = 0
    total_helped_sales = 0
    community_note_cursor = 0
    tutorial_active = false
    tutorial_step = TUTORIAL_ACTIONS.size()
    _dismiss_customer()
    _clear_community_finale_stage()
    customer_timer = CUSTOMER_OPENING_WAIT
    customer_departure_gap = 0.0
    stock.clear()
    backroom_stock.clear()
    desk_backroom_mode = false
    desk_backroom_preview = false
    desk_backroom_confirm_quote.clear()
    prices.clear()
    supplier_remaining.clear()
    for i in range(PRODUCTS.size()):
        var product: Dictionary = PRODUCTS[i]
        stock.append(0)
        backroom_stock.append(0)
        consignment_stock.append(0)
        prices.append(int(product["base"]))
        supplier_remaining.append(_daily_supplier_quota(i))
    backroom_persisted_level=BACKROOM_ACTIVE_LEVEL
    _roll_resident_offer()
    if secondhand_events != null:
        secondhand_events.call("reset_state")
    return true

func _box(parent: Node3D, location: Vector3, dimensions: Vector3, color: Color, name_tag: String = "", solid: bool = false, metallic: float = 0.0) -> Node3D:
    var holder: Node3D
    if solid:
        var body := StaticBody3D.new()
        var collider := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collider.shape = shape
        body.add_child(collider)
        holder = body
    else:
        holder = Node3D.new()
    holder.name = name_tag if name_tag != "" else "Prop"
    holder.position = location
    parent.add_child(holder)
    var visual := MeshInstance3D.new()
    # DEV 138: only the five immutable reserve-cell packaging profiles
    # share geometry. All nodes, visibility and category overrides stay local.
    var reserve_profile: bool = not solid and ((str(parent.name).begins_with("ReserveSlot") and name_tag in ["ReservePackage","StockLabelBacking","StockLabelFoot"]) or (str(parent.name)=="ReservePackage" and name_tag in ["Tape","TapeTop"]))
    var mesh: BoxMesh
    if reserve_profile and reserve_packaging_mesh_cache.has(dimensions):
        mesh=reserve_packaging_mesh_cache[dimensions] as BoxMesh
    else:
        mesh=BoxMesh.new()
        mesh.size=dimensions
        if reserve_profile:
            reserve_packaging_mesh_cache[dimensions]=mesh
    visual.mesh=mesh
    var share_label: bool=reserve_profile and name_tag in ["StockLabelBacking","StockLabelFoot"]
    var material_key: String="%s:%s:%s" % [name_tag,color.to_html(),str(metallic)]
    var mat: StandardMaterial3D
    if share_label and reserve_label_material_cache.has(material_key):
        mat=reserve_label_material_cache[material_key] as StandardMaterial3D
    else:
        mat=StandardMaterial3D.new()
        mat.albedo_color=color
        mat.metallic=metallic
        mat.roughness=0.78
        if share_label:
            reserve_label_material_cache[material_key]=mat
    visual.material_override=mat
    if reserve_profile:
        visual.set_meta("reserve_packaging_profile",name_tag)
    holder.add_child(visual)
    return holder

func _sphere(parent: Node3D, location: Vector3, size: float, color: Color) -> void:
    var visual := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = size
    mesh.height = size * 2.0
    visual.mesh = mesh
    visual.position = location
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.98
    visual.material_override = mat
    parent.add_child(visual)

func _model(parent: Node3D, filename: String, location: Vector3, size_factor: float = 1.0) -> Node3D:
    var anchor := Node3D.new()
    anchor.position = location
    parent.add_child(anchor)
    if filename == "procedural/foldedClothes":
        # A humble stack of three folded garments, made from native primitive meshes.
        var colors: Array[Color] = [Color("ba9876"), Color("7f9a86"), Color("c1b0b4")]
        _ensure_vintage_cloth_materials(colors)
        if vintage_folded_mesh==null:
            vintage_folded_mesh = _make_folded_cloth_mesh()
        for j in range(3):
            var garment: Node3D = _box(anchor, Vector3(0, 0.08 + float(j) * 0.13, 0), Vector3(0.54, 0.12, 0.40), colors[j], "FoldedGarment")
            var garment_mesh: MeshInstance3D = garment.get_child(0) as MeshInstance3D
            garment_mesh.mesh = vintage_folded_mesh
            garment_mesh.set_meta("vintage_cloth_index", j)
            garment_mesh.add_to_group("vintage_cloth_surface")
            garment_mesh.material_override = vintage_cloth_plain[j] if high_contrast else vintage_cloth_materials[j]
        return anchor
    if filename in ["expanded/sideTable","expanded/chairRounded"]:
        anchor.set_meta("furniture_geometry_profile",filename)
    var asset_path: String = "res://assets/models/%s.glb" % filename
    if filename.begins_with("expanded/"):
        asset_path = "res://assets/expanded_v0153/%s.glb" % filename.trim_prefix("expanded/")
    var resource: Resource = load(asset_path)
    if resource is PackedScene:
        var instance: Node = (resource as PackedScene).instantiate()
        anchor.add_child(instance)
        if instance is Node3D:
            (instance as Node3D).scale = Vector3.ONE * size_factor
        if filename in ["expanded/computerKeyboard","kitchenCoffeeMachine","pottedPlant","kitchenBlender"]:
            _apply_product_surface_finish(instance,filename)
        if filename in ["expanded/pillow","expanded/rugRound"]:
            _apply_imported_textile(instance,filename)
    else:
        # Development fallback is only visible if the source model fails to import.
        _box(anchor, Vector3.ZERO, Vector3(0.42, 0.43, 0.42), Color("c28b68"))
    return anchor

# Rounded folded garment, built once and shared by shelf, held and reserve models.
# Start with Godot's closed, indexed box topology, keeping its winding and UVs.
# The fold lies inside the previous size envelope; no animation or simulation.
func _folded_cloth_height(x: float, z: float) -> float:
    var mask: float = (1.0-smoothstep(0.18,0.23,absf(x)))*(1.0-smoothstep(0.11,0.16,absf(z)))
    var lane: float = z-0.035*sin(x*11.0)
    return -0.012*exp(-pow(lane/0.037,2.0))*mask

func _make_folded_cloth_mesh() -> ArrayMesh:
    var source := BoxMesh.new()
    source.size = Vector3(0.54,0.12,0.40)
    source.subdivide_width = 16
    source.subdivide_height = 4
    source.subdivide_depth = 16
    var arrays: Array = source.get_mesh_arrays()
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var core := Vector3(0.252,0.042,0.182)
    for i in range(vertices.size()):
        var p: Vector3 = vertices[i]
        var c: Vector3 = p.clamp(-core,core)
        var n: Vector3 = (p-c).normalized()
        p = c+n*0.018
        if n.y>0.999 and absf(p.x)<0.23 and absf(p.z)<0.16:
            p.y += _folded_cloth_height(p.x,p.z)
            var dx: float = (_folded_cloth_height(p.x+0.001,p.z)-_folded_cloth_height(p.x-0.001,p.z))/0.002
            var dz: float = (_folded_cloth_height(p.x,p.z+0.001)-_folded_cloth_height(p.x,p.z-0.001))/0.002
            n = Vector3(-dx,1.0,-dz).normalized()
        vertices[i] = p
        normals[i] = n
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    # Original tangents no longer describe the curved surface.
    arrays[Mesh.ARRAY_TANGENT] = null
    var result := ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return result

func _ensure_vintage_cloth_materials(colors: Array[Color]) -> void:
    if not vintage_cloth_materials.is_empty():
        return
    for tint in colors:
        var material := ShaderMaterial.new()
        material.shader = preload("res://scripts/vintage_cloth.gdshader")
        material.set_shader_parameter("cloth_color", tint)
        material.set_shader_parameter("weave_strength",0.025)
        material.set_shader_parameter("stitch_strength",0.07)
        # Godot get_shader_parameter can return null for implicit defaults.
        material.set_shader_parameter("care_wear",1.0)
        vintage_cloth_materials.append(material)
        var plain := StandardMaterial3D.new()
        plain.albedo_color = tint
        plain.roughness = 0.78
        vintage_cloth_plain.append(plain)

# Audited GLB surface slots only. Keep imported mesh resources untouched.
# Keyboard plastic is an art interpretation of the original neutral slots.
# The coffee mug is a separate mesh in the original coffee-machine asset.
func _apply_product_surface_finish(node: Node, filename: String) -> void:
    if node is MeshInstance3D:
        var mesh: MeshInstance3D = node as MeshInstance3D
        if mesh.mesh!=null and mesh.material_override==null:
            var finishes: Dictionary = {}
            for surface in range(mesh.mesh.get_surface_count()):
                var original: StandardMaterial3D = mesh.mesh.surface_get_material(surface) as StandardMaterial3D
                if original==null or mesh.get_surface_override_material(surface)!=null:
                    continue
                var slot_name: String = original.resource_name.to_lower()
                var finish: String = ""
                if filename=="expanded/computerKeyboard" and slot_name in ["metaldark","metalmedium"]:
                    finish="plastic"
                elif filename=="kitchenCoffeeMachine" and str(mesh.name).to_lower()=="mug" and slot_name=="carpetwhite":
                    finish="ceramic"
                elif filename=="pottedPlant" and slot_name in ["wood","wooddark"]:
                    # Ceramic-style plant: reinterpret only the two pot surfaces.
                    # The separate plant material remains untouched.
                    finish="ceramic_pot"
                elif filename=="kitchenBlender" and str(mesh.name).to_lower()=="blendertop" and slot_name=="metalmedium":
                    # Only the separate lid, never the transparent cup or base.
                    finish="plastic_lid"
                if finish.is_empty():
                    continue
                var key: String = finish+":"+str(original.get_instance_id())
                if not product_finish_cache.has(key):
                    var refined: StandardMaterial3D = original.duplicate() as StandardMaterial3D
                    refined.metallic=0.0
                    match finish:
                        "plastic":
                            refined.roughness=0.52
                            refined.metallic_specular=0.40
                        "ceramic_pot":
                            refined.roughness=0.32
                            refined.metallic_specular=0.50
                            refined.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
                        "plastic_lid":
                            refined.roughness=0.60
                            refined.metallic_specular=0.40
                            refined.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
                        _:
                            refined.roughness=0.24
                            refined.metallic_specular=0.50
                    product_finish_cache[key]=refined
                finishes[surface]=product_finish_cache[key]
                mesh.set_surface_override_material(surface,null if high_contrast else product_finish_cache[key])
            if not finishes.is_empty():
                mesh.set_meta("product_surface_finishes",finishes)
                mesh.add_to_group("product_refined_surface")
    for child in node.get_children():
        _apply_product_surface_finish(child,filename)

func _sync_product_surface_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("product_refined_surface"):
        if not is_ancestor_of(node) or node.is_queued_for_deletion():
            continue
        var mesh: MeshInstance3D = node as MeshInstance3D
        if mesh==null:
            continue
        var finishes: Dictionary = mesh.get_meta("product_surface_finishes",{})
        for surface in finishes:
            var desired: Material = null if high_contrast else finishes[surface]
            if mesh.get_surface_override_material(int(surface))!=desired:
                mesh.set_surface_override_material(int(surface),desired)

# Folded cloth uses its own shader, not the imported display textile shader.
# Retain the original colourway, shared geometry and comfort fallback.
func _sync_one_vintage_cloth(mesh: MeshInstance3D) -> void:
    var color_index: int=int(mesh.get_meta("vintage_cloth_index",-1))
    if color_index<0 or color_index>=vintage_cloth_materials.size():
        return
    var desired: Material=vintage_cloth_plain[color_index] if high_contrast else vintage_cloth_materials[color_index]
    var key: String=str(mesh.get_meta("folded_variant_key",""))
    if textile_variant_cache.has(key):
        var pair: Array=textile_variant_cache[key]
        desired=pair[1] if high_contrast else pair[0]
    var stage: int=clampi(int(mesh.get_meta("folded_care_stage",0)),0,2)
    if not high_contrast and stage>0 and desired is ShaderMaterial:
        var care_key: String="%d:%d" % [desired.get_instance_id(),stage]
        if not folded_care_cache.has(care_key):
            var finish: ShaderMaterial=desired.duplicate() as ShaderMaterial
            finish.set_shader_parameter("care_wear",0.48 if stage==1 else 0.15)
            folded_care_cache[care_key]=finish
        desired=folded_care_cache[care_key] as Material
    if mesh.material_override!=desired:
        mesh.material_override=desired

func _sync_vintage_cloth_materials() -> void:
    if vintage_cloth_materials.is_empty() or not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("vintage_cloth_surface"):
        if is_ancestor_of(node) and not node.is_queued_for_deletion() and node is MeshInstance3D:
            _sync_one_vintage_cloth(node as MeshInstance3D)

func _third_party_character(parent: Node3D, scene_path: String, size_factor: float) -> Node3D:
    var anchor := Node3D.new()
    parent.add_child(anchor)
    if ResourceLoader.exists(scene_path):
        var resource: Resource = load(scene_path)
        if resource is PackedScene:
            var instance: Node = (resource as PackedScene).instantiate()
            anchor.add_child(instance)
            if instance is Node3D:
                (instance as Node3D).scale = Vector3.ONE * size_factor
            return anchor
    _model(anchor, "character-female-a", Vector3.ZERO, 1.0)
    return anchor

func _find_customer_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found: AnimationPlayer = _find_customer_animation_player(child)
        if found != null:
            return found
    return null

func _customer_animation_name(requested: String) -> String:
    if customer_animation_player == null or not is_instance_valid(customer_animation_player):
        return ""
    # Godot may import glTF animations as 'walk' or 'Library/walk'.
    for candidate_name in customer_animation_player.get_animation_list():
        var candidate: String = str(candidate_name)
        if candidate == requested or candidate.ends_with("/" + requested):
            return candidate
    return ""

func _play_customer_animation(requested: String) -> void:
    # Fallback models use a procedural walk bob. Every stationary action
    # restores ground contact, including when no imported animation exists.
    if requested != "walk" and customer_visual != null and is_instance_valid(customer_visual):
        customer_visual.position.y = 0.0
    if customer_animation_player == null or not is_instance_valid(customer_animation_player):
        return
    var effective: String = requested
    var animation_name: String = _customer_animation_name(effective)
    # Some imported characters may lack a particular gesture. Never leave
    # a stationary shopper playing their previous walk or reach animation.
    if animation_name.is_empty():
        effective = "idle"
        animation_name = _customer_animation_name(effective)
    if animation_name.is_empty():
        customer_animation_player.stop()
        customer_animation_state = ""
        return
    var playing_clip: Animation = customer_animation_player.get_animation(animation_name)
    if playing_clip != null and effective in ["walk", "idle"]:
        # Imported glTF clips are not guaranteed to be flagged as looping.
        # Make movement seamless instead of restarting on every final frame.
        playing_clip.loop_mode = Animation.LOOP_LINEAR
    if customer_animation_state == effective:
        # Short gestures are one-shot, not replayed each frame after completion.
        if effective not in ["walk", "idle"] or customer_animation_player.is_playing():
            return
    customer_animation_state = effective
    customer_animation_player.play(animation_name, 0.15)

func _third_party_decoration(parent: Node3D, scene_path: String, location: Vector3, size_factor: float = 1.0) -> void:
    # Optional visual dressing. Original commerce logic never depends on these assets.
    # If native FBX import is unavailable, this simply leaves the scene unchanged.
    if not ResourceLoader.exists(scene_path):
        return
    var imported_resource: Resource = load(scene_path)
    if not (imported_resource is PackedScene):
        return
    var instance: Node = (imported_resource as PackedScene).instantiate()
    if not (instance is Node3D):
        instance.queue_free()
        return
    parent.add_child(instance)
    (instance as Node3D).position = location
    (instance as Node3D).scale = Vector3.ONE * size_factor

# Decorative only, no new collision, sale stock, or save fields.
# Keep this source separate from the other Kenney crate at the left wall.
func _create_bounded_receiving_crate() -> void:
    var source: PackedScene=load("res://assets/third_party/restaurant_bits/crate.fbx") as PackedScene
    if source==null:
        return
    var crate: Node3D=_fit_licensed_furnishing(world,"RetailReceivingCrate","fixed_dressing",source,Vector3(7.55,0.02,-5.48),Vector3(0.44,0.44,0.42))
    if crate!=null:
        crate.set_meta("tr16_bounded_receiving_crate",true)

func _create_retail_inset_frames(finish: Material) -> void:
    # Repeated shallow timber profiles sit on existing decorative panels.
    # Two shared meshes, one existing material, no physics or light nodes.
    var group:=Node3D.new()
    group.name="RetailInsetFrames"
    world.add_child(group)
    var rail_mesh:=BoxMesh.new()
    rail_mesh.size=Vector3(0.035,0.075,3.60)
    var stile_mesh:=BoxMesh.new()
    stile_mesh.size=Vector3(0.035,2.60,0.075)
    for n in range(3):
        var center_z: float=-5.8+float(n)*5.3
        for side in [-1.0,1.0]:
            var rail:=MeshInstance3D.new()
            rail.name="InsetRail"
            rail.mesh=rail_mesh
            rail.material_override=finish
            rail.position=Vector3(-7.542,1.75+side*1.3375,center_z)
            rail.set_meta("inset_kind","InsetRail")
            rail.set_meta("inset_panel",n)
            group.add_child(rail)
            var stile:=MeshInstance3D.new()
            stile.name="InsetStile"
            stile.mesh=stile_mesh
            stile.material_override=finish
            stile.position=Vector3(-7.542,1.75,center_z+side*1.7625)
            stile.set_meta("inset_kind","InsetStile")
            stile.set_meta("inset_panel",n)
            group.add_child(stile)
    _create_retail_inset_batches(group)

# DEV 136: batch each decorative inset independently, keeping its culling
# bounds local. Preserve all original frame nodes for inspection and QA.
func _create_retail_inset_batches(group: Node3D) -> void:
    if not retail_inset_batches.is_empty():
        return
    var batch_root:=Node3D.new()
    batch_root.name="RetailInsetRenderBatches"
    world.add_child(batch_root)
    for panel in range(3):
        for kind in ["InsetRail","InsetStile"]:
            var members: Array[MeshInstance3D]=[]
            for node in group.get_children():
                var piece: MeshInstance3D=node as MeshInstance3D
                if piece==null:
                    continue
                if str(piece.get_meta("inset_kind",""))==kind and int(piece.get_meta("inset_panel",-1))==panel:
                    members.append(piece)
            if members.size()!=2:
                continue
            var first: MeshInstance3D=members[0]
            var second: MeshInstance3D=members[1]
            if first.mesh!=second.mesh or first.material_override!=second.material_override or first.cast_shadow!=second.cast_shadow:
                continue
            var instances:=MultiMesh.new()
            instances.transform_format=MultiMesh.TRANSFORM_3D
            instances.mesh=first.mesh
            instances.instance_count=2
            var submitted: Array[Transform3D]=[]
            for i in range(2):
                var pose: Transform3D=batch_root.global_transform.affine_inverse()*members[i].global_transform
                submitted.append(pose)
                instances.set_instance_transform(i,pose)
            var batch:=MultiMeshInstance3D.new()
            batch.name="Inset_%d_%s" % [panel,kind]
            batch.multimesh=instances
            batch.material_override=first.material_override
            batch.cast_shadow=first.cast_shadow
            batch.set_meta("inset_sources",members)
            batch.set_meta("inset_transforms",submitted)
            batch.set_meta("inset_panel",panel)
            batch_root.add_child(batch)
            retail_inset_batches.append(batch)
    _set_retail_inset_batching(true)

func _set_retail_inset_batching(enabled: bool) -> void:
    for batch in retail_inset_batches:
        batch.visible=enabled
        for source in batch.get_meta("inset_sources",[]):
            (source as MeshInstance3D).visible=not enabled

func _make_light(position_3d: Vector3, energy_value: float, range_value: float) -> void:
    var light := OmniLight3D.new()
    light.position = position_3d
    light.light_color = Color("fff0d8")
    light.light_energy = energy_value
    light.omni_range = range_value
    light.omni_attenuation = 1.10
    light.shadow_enabled = false
    light.light_specular = 0.60
    light.name = "WarmShopLamp"
    light.set_meta("normal_energy", energy_value)
    light.set_meta("normal_range", range_value)
    light.set_meta("interior_style_lamp",true)
    world.add_child(light)
    shop_lamps.append(light)
    # A small visible ceiling fitting explains the existing light source.
    # No extra light, shadow caster, texture or collision body is introduced.
    var fitting: Node3D = _box(world, position_3d + Vector3(0, 0.20, 0), Vector3(0.66, 0.11, 0.46), Color("8b634b"), "CeilingLampFitting")
    var shade: Node3D = _box(fitting, Vector3(0, -0.067, 0), Vector3(0.54, 0.05, 0.34), Color("f1dfba"), "WarmLampShade")
    if shop_lamp_shade_finish==null:
        shop_lamp_shade_plain = StandardMaterial3D.new()
        shop_lamp_shade_plain.albedo_color=Color("f1dfba")
        shop_lamp_shade_plain.roughness=0.78
        shop_lamp_shade_finish=shop_lamp_shade_plain.duplicate() as StandardMaterial3D
        shop_lamp_shade_finish.roughness=0.62
        shop_lamp_shade_finish.metallic=0.0
        shop_lamp_shade_finish.metallic_specular=0.35
    var visual: MeshInstance3D = shade.get_child(0) as MeshInstance3D
    visual.material_override=shop_lamp_shade_plain if high_contrast else shop_lamp_shade_finish
    shop_lamp_shades.append(visual)

# DEV 142: opt-in developer comparison only. Keep the existing player
# lighting radius until matched render and human visual review approve it.
# Never change energy, colour, specular, attenuation, shadows or save state.
func _qa_set_retail_lamp_range_candidate(enabled: bool) -> bool:
    if not qa_mode:
        return false
    var retail_lamps: Array[OmniLight3D]=[]
    for lamp in shop_lamps:
        if is_instance_valid(lamp) and bool(lamp.get_meta("interior_style_lamp",false)):
            if not lamp.has_meta("normal_range") or float(lamp.get_meta("normal_range"))<=0.60:
                return false
            retail_lamps.append(lamp)
    if retail_lamps.size()!=3:
        return false
    for lamp in retail_lamps:
        var original: float=float(lamp.get_meta("normal_range"))
        var desired: float=original-0.60 if enabled else original
        if not is_equal_approx(lamp.omni_range,desired):
            lamp.omni_range=desired
    return true

func _sync_interior_lamp_palette() -> void:
    if qa_mode and qa_palette_call_count>=0:
        qa_palette_call_count+=1
    var guarded: bool=_qa_atmosphere_resource_guard()
    var reference_lights: bool=qa_mode and qa_atmosphere_profile_mode==0
    var style: int=decoration_draft_accessory if decoration_preview_active else interior_accessory_index
    var original: Color=INTERIOR_LAMP_TINTS[0]
    var tint: Color=INTERIOR_LAMP_TINTS[style]
    # Comfort takes precedence over decorative colour shifts.
    if high_contrast:
        tint=original
    elif soft_lighting:
        tint=original.lerp(tint,0.5)
    for lamp in shop_lamps:
        if is_instance_valid(lamp) and bool(lamp.get_meta("interior_style_lamp",false)):
            if reference_lights or lamp.light_color!=tint:
                lamp.light_color=tint
    if shop_lamp_shade_finish!=null and (not guarded or shop_lamp_shade_finish.albedo_color!=INTERIOR_SHADE_TINTS[style]):
        shop_lamp_shade_finish.albedo_color=INTERIOR_SHADE_TINTS[style]
    if shop_lamp_shade_plain!=null and (not guarded or shop_lamp_shade_plain.albedo_color!=INTERIOR_SHADE_TINTS[0]):
        shop_lamp_shade_plain.albedo_color=INTERIOR_SHADE_TINTS[0]

func _sync_shop_lamp_shades(sync_palette: bool = true) -> void:
    if sync_palette:
        _sync_interior_lamp_palette()
    for visual in shop_lamp_shades:
        if is_instance_valid(visual):
            visual.material_override=shop_lamp_shade_plain if high_contrast else shop_lamp_shade_finish

# Five floor-level sample bays replace the old decorative coffee-table
# corner. Their bounded footprint stays inside the existing left-aisle
# detour (x=-4.9, z=2.0); stock ownership and shopper routes are unchanged.
func _create_furniture_showroom() -> void:
    var zone := Node3D.new()
    zone.name = "FurnitureShowroom"
    world.add_child(zone)
    var layout: Array[Dictionary] = [
        {"sku":20,"x":-3.60,"z":3.00,"height":1.60},
        {"sku":23,"x":-2.45,"z":3.00,"height":1.65},
        {"sku":24,"x":-1.30,"z":3.00,"height":0.96},
        {"sku":17,"x":-3.60,"z":4.25,"height":1.10},
        {"sku":15,"x":-2.45,"z":4.25,"height":0.70}
    ]
    for entry in layout:
        var sku: int = int(entry["sku"])
        var body: StaticBody3D = _box(zone,Vector3(float(entry["x"]),0.055,float(entry["z"])),Vector3(0.95,0.09,0.95),Color("927452"),"FurnitureBay_%02d" % sku,true) as StaticBody3D
        var plinth: MeshInstance3D = body.get_child(1) as MeshInstance3D
        plinth.name = "ShowroomWoodPlinth"
        body.set_meta("showroom_sku",sku)
        body.set_meta("kind","furniture_sample")
        var visual: Node3D = _model(body,str(PRODUCTS[sku]["model"]),Vector3.ZERO,1.0)
        visual.name = "StockSample"
        var bounds: AABB = _preview_mesh_bounds(visual,Transform3D.IDENTITY)
        if bounds.size.length_squared() <= 0.000001:
            body.free()
            continue
        # Fit to a generous floor bay instead of the legacy small shelf.
        # Preserve actual model proportions and align feet to the plinth.
        var factor: float = minf(0.82/maxf(bounds.size.x,0.001),minf(0.82/maxf(bounds.size.z,0.001),float(entry["height"])/maxf(bounds.size.y,0.001)))
        var center: Vector3 = bounds.get_center()
        visual.scale = Vector3.ONE*factor
        visual.position = Vector3(-center.x*factor,0.045-bounds.position.y*factor,-center.z*factor)
        visual.visible = false
        var fitted: AABB = _preview_mesh_bounds(visual,visual.transform)
        var contact: MeshInstance3D = _create_showroom_contact_shadow(body,fitted)
        var collision := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = fitted.size
        collision.shape = box
        collision.position = fitted.get_center()
        collision.disabled = true
        body.add_child(collision)
        # Physical sign backing with actual product name and count.
        # No additional independent stock or fabricated merchandise.
        _box(body,Vector3(0.475,0.12,0),Vector3(0.05,0.24,0.89),Color("3a3028"),"FurnitureSampleSign")
        var sign := Label3D.new()
        sign.name = "FurnitureSampleLabel"
        sign.position = Vector3(0.507,0.12,0)
        sign.rotation.y = PI/2.0
        sign.font_size = 24
        sign.pixel_size = 0.0027
        sign.outline_size = 0
        sign.modulate = Color("f6f0d5")
        body.add_child(sign)
        furniture_showroom[sku] = {"body":body,"visual":visual,"sign":sign,"collision":collision,"plinth":plinth,"home_position":body.position,"contact_shadow":contact}
    _sync_showroom_layout()
    _sync_showroom_plinth_finish()
    _refresh_furniture_showroom(-1)

# One shared horizontal mesh and stationary soft contact mask, compatible
# with the existing GL renderer. No additional lights or physics objects.
func _create_showroom_contact_shadow(body: Node3D, fitted: AABB) -> MeshInstance3D:
    if showroom_shadow_mesh==null:
        showroom_shadow_mesh=PlaneMesh.new()
        showroom_shadow_mesh.size=Vector2.ONE
        showroom_shadow_material=ShaderMaterial.new()
        showroom_shadow_material.shader=preload("res://scripts/showroom_contact_shadow.gdshader")
    var contact := MeshInstance3D.new()
    contact.name="FurnitureContactShadow"
    contact.mesh=showroom_shadow_mesh
    contact.material_override=showroom_shadow_material
    contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # The 0.95 m plinth's upper surface is local y=0.045.
    # Limit the soft mask to that surface, even for a tall or narrow model.
    contact.position=Vector3(0,0.047,0)
    contact.scale=Vector3(clampf(fitted.size.x+0.06,0.14,0.88),1.0,clampf(fitted.size.z+0.06,0.14,0.88))
    contact.visible=false
    body.add_child(contact)
    return contact

func _sync_showroom_contact_shadows() -> void:
    if showroom_shadow_material==null:
        return
    var guarded: bool=_qa_atmosphere_resource_guard()
    var strength: float=0.14 if soft_lighting else 0.22
    if not guarded or not _atmosphere_shader_matches(showroom_shadow_material,"strength",strength):
        showroom_shadow_material.set_shader_parameter("strength",strength)
    for bay in furniture_showroom.values():
        var contact: MeshInstance3D=bay["contact_shadow"]
        var sample: Node3D=bay["visual"]
        if is_instance_valid(contact):
            var desired: bool=sample.visible and not high_contrast
            if not guarded or contact.visible!=desired:
                contact.visible=desired

# Reversible placement uses precisely the original five occupied footprints.
# Each whole bay travels with its model, collision, sign and SKU identity.
func _showroom_layout_ready() -> bool:
    for sku in SHOWROOM_BAY_SKUS:
        if not furniture_showroom.has(sku):
            return false
        var bay: Dictionary=furniture_showroom[sku]
        if not is_instance_valid(bay.get("body")) or not bay.has("home_position"):
            return false
    return true

func _sync_showroom_layout() -> void:
    if _showroom_layout_ready():
        var sources: Array=SHOWROOM_LAYOUT_SOURCES[showroom_layout_index]
        for i in range(SHOWROOM_BAY_SKUS.size()):
            var sku: int=SHOWROOM_BAY_SKUS[i]
            var source: int=sources[i]
            var body: StaticBody3D=furniture_showroom[sku]["body"]
            var target: Vector3=furniture_showroom[source]["home_position"]
            if body.position!=target:
                body.position=target
    if showroom_layout_sign!=null:
        showroom_layout_sign.text="FURNITURE\n%s\nE / A · LAYOUT" % SHOWROOM_LAYOUT_NAMES[showroom_layout_index]

func _inside_showroom_rearrangement_zone(point: Vector3) -> bool:
    # Protect the entire display footprint, including the lamp's original bay,
    # signs and the existing player/customer capsule clearance.
    return point.x>=-4.45 and point.x<=-0.45 and point.z>=2.15 and point.z<=5.10

func _cycle_showroom_layout() -> bool:
    if not _can_change_retail_finish() or not _showroom_layout_ready():
        return false
    if (is_instance_valid(player) and _inside_showroom_rearrangement_zone(player.position)) or (is_instance_valid(customer) and _inside_showroom_rearrangement_zone(customer.position)):
        _message("Clear the furniture display area before rearranging.")
        return false
    var previous: int = showroom_layout_index
    showroom_layout_index=(showroom_layout_index+1)%SHOWROOM_LAYOUT_NAMES.size()
    _sync_showroom_layout()
    if not _save_game():
        showroom_layout_index=previous
        _sync_showroom_layout()
        _request_ui_cue("error")
        _message("Layout not saved. Previous arrangement restored.")
        _refresh_ui()
        return false
    _message("Furniture layout: %s. No charge." % SHOWROOM_LAYOUT_NAMES[showroom_layout_index])
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

# The floor sample bases follow the global shop finish, never a local shelf override.
# Existing geometry, collision, merchandise and inventory remain independent.
func _sync_showroom_plinth_finish() -> void:
    if shelf_wood_material == null or shelf_wood_plain == null:
        return
    var desired: Material = shelf_wood_plain if high_contrast else shelf_wood_material
    for bay in furniture_showroom.values():
        var plinth: MeshInstance3D = bay["plinth"]
        if is_instance_valid(plinth) and plinth.material_override != desired:
            plinth.material_override = desired

func _refresh_furniture_showroom(slot: int) -> void:
    for key in furniture_showroom:
        var sku: int = int(key)
        if slot >= 0 and _product_shelf(sku) != slot:
            continue
        var bay: Dictionary = furniture_showroom[sku]
        var visual: Node3D = bay["visual"]
        var sign: Label3D = bay["sign"]
        var collision: CollisionShape3D = bay["collision"]
        var quantity: int = stock[sku]
        if sku in WOOD_FURNITURE_SKUS and quantity>0:
            _apply_furniture_variant(visual,_textile_variant_for_unit(sku,0))
        elif sku==20 and quantity>0:
            _apply_floor_lamp_variant(visual,_textile_variant_for_unit(sku,0))
        elif sku==17 and quantity>0:
            _apply_kitchen_variant(visual,sku,_textile_variant_for_unit(sku,0))
        if quantity>0:
            _apply_item_condition_visual(visual,int(_condition_sequence(condition_shelf,sku,quantity)[0]))
        var available: bool = quantity > 0
        if visual.visible != available:
            visual.visible = available
            collision.set_deferred("disabled",not available)
        var contact: MeshInstance3D=bay["contact_shadow"]
        contact.visible=available and not high_contrast
        var title: String = str(PRODUCTS[sku]["name"])
        sign.text = "%s\nSAMPLE · %d STOCK · $%d" % [title,quantity,_unit_asking_price(sku,0)] if available else "%s\nOUT OF STOCK" % title
    _sync_showroom_contact_shadows()

# Independent, walkable staff stockroom. Slots visualize reserve units,
# not extra inventory. Existing donation rack remains a separate system.
# Bulk quantities use the same reserve array and 24-unit limit.
# One real-sized representative per stocked SKU, with the exact lot count,
# keeps large goods off the shelves without inventing additional stock.
# Actual dimensioned meshes avoid renderer-dependent instance transform readback.
# One pair of meshes and a shared material set for all six platforms.
var pallet_wood_material: ShaderMaterial
var pallet_wood_plain: StandardMaterial3D
var pallet_wood_meshes: Array[MeshInstance3D] = []

func _make_bulk_pallet_meshes(board: Color) -> Array[BoxMesh]:
    pallet_wood_material = ShaderMaterial.new()
    pallet_wood_material.shader = preload("res://scripts/shelf_wood.gdshader")
    pallet_wood_material.set_shader_parameter("wood_color",board)
    pallet_wood_material.set_shader_parameter("grain_strength",0.09)
    pallet_wood_plain = StandardMaterial3D.new()
    pallet_wood_plain.albedo_color = board
    pallet_wood_plain.roughness = 0.78
    var deck := BoxMesh.new()
    deck.size = Vector3(1.42,0.04,0.184)
    var runner := BoxMesh.new()
    runner.size = Vector3(1.42,0.05,0.14)
    return [deck,runner]

func _create_bulk_pallet_visual(body: StaticBody3D, meshes: Array[BoxMesh]) -> void:
    var pallet := Node3D.new()
    pallet.name = "WoodenPallet"
    body.add_child(pallet)
    for i in range(10):
        var piece := MeshInstance3D.new()
        piece.name = "DeckPlank%d" % i if i<7 else "Runner%d" % (i-7)
        piece.mesh = meshes[0] if i<7 else meshes[1]
        if i<7:
            piece.position = Vector3(0,0.025,-0.606+float(i)*0.202)
        else:
            piece.rotation.y = PI/2.0
            piece.position = Vector3(-0.58+float(i-7)*0.58,-0.020,0)
        piece.material_override = pallet_wood_plain if high_contrast else pallet_wood_material
        pallet.add_child(piece)
        pallet_wood_meshes.append(piece)

func _sync_pallet_wood_material() -> void:
    if pallet_wood_material==null or pallet_wood_plain==null:
        return
    var desired: Material = pallet_wood_plain if high_contrast else pallet_wood_material
    for piece in pallet_wood_meshes:
        if is_instance_valid(piece) and piece.material_override!=desired:
            piece.material_override = desired

func _create_backroom_bulk_annex(room: Node3D, wall: Color, steel: Color, board: Color) -> void:
    var annex := Node3D.new()
    annex.name = "BulkStorageAnnex"
    room.add_child(annex)
    _box(annex,Vector3(-3.75,-0.17,-11.55),Vector3(6.0,0.34,6.0),Color("9a8d77"),"BulkFloor",true)
    _box(annex,Vector3(-6.75,1.65,-11.55),Vector3(0.20,3.3,6.0),wall,"BulkOuterWall",true)
    _box(annex,Vector3(-3.75,1.65,-14.55),Vector3(6.0,3.3,0.20),wall,"BulkBackWall",true)
    _box(annex,Vector3(-3.75,3.35,-11.55),Vector3(6.0,0.16,6.0),Color("f7f2e9"),"BulkCeiling")
    # Existing shop back wall encloses the south edge of this annex.
    for side in [-1,1]:
        var sign := Label3D.new()
        sign.text = "BULK STORAGE" if side == 1 else "RESERVE RACKS"
        sign.position = Vector3(-0.75+float(side)*0.13,2.57,-11.55)
        sign.rotation.y = float(side)*PI/2.0
        sign.font_size = 30
        sign.pixel_size = 0.003
        sign.outline_size = 4
        sign.modulate = Color("fff1d7")
        room.add_child(sign)
    var heights: Array[float] = [0.76,1.12,1.60,1.65,0.98,0.25]
    var pallet_meshes: Array[BoxMesh] = _make_bulk_pallet_meshes(board)
    for i in range(BACKROOM_BULK_SKUS.size()):
        var sku: int = BACKROOM_BULK_SKUS[i]
        var front: bool = i>=3
        var facing: float = -1.0 if front else 1.0
        var body: StaticBody3D = _box(annex,Vector3(-5.60+float(i%3)*1.80,0.055,-9.65 if front else -13.45),Vector3(1.42,0.09,1.42),board,"BulkBay_%02d" % sku,true) as StaticBody3D
        body.set_meta("kind","reserve_bulk")
        body.set_meta("reserve_sku",sku)
        # Replace only the old solid plinth visual, not its physics body.
        var old_visual: MeshInstance3D = body.get_child(1) as MeshInstance3D
        old_visual.free()
        _create_bulk_pallet_visual(body,pallet_meshes)
        var model: Node3D = _model(body,str(PRODUCTS[sku]["model"]),Vector3.ZERO,1.0)
        model.name = "BulkLotModel"
        _fit_reserve_model(model,Vector3(1.24,heights[i],1.16),Vector3(0,0.045,-facing*0.08))
        var fitted: AABB = _preview_mesh_bounds(model,model.transform)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = fitted.size
        collision.shape = shape
        collision.position = fitted.get_center()
        collision.disabled = true
        body.add_child(collision)
        model.visible = false
        _box(body,Vector3(0,0.12,facing*0.70),Vector3(1.34,0.24,0.05),steel,"BulkLotSignBacking")
        var label := Label3D.new()
        label.name = "BulkLotCount"
        label.position = Vector3(0,0.12,facing*0.735)
        label.rotation.y = 0.0 if facing>0 else PI
        label.font_size = 25
        label.pixel_size = 0.0027
        label.outline_size = 0
        label.modulate = Color("fff1d7")
        body.add_child(label)
        backroom_bulk_bays[sku] = {"body":body,"model":model,"label":label,"collision":collision}

func _fit_reserve_model(model: Node3D, limit: Vector3, support: Vector3) -> void:
    var bounds: AABB = _preview_mesh_bounds(model,Transform3D.IDENTITY)
    if bounds.size.length_squared()<=0.000001:
        model.position=support
        return
    var factor: float = minf(limit.x/maxf(bounds.size.x,0.001),minf(limit.y/maxf(bounds.size.y,0.001),limit.z/maxf(bounds.size.z,0.001)))
    var center: Vector3 = bounds.get_center()
    model.scale = Vector3.ONE*factor
    model.position = support-Vector3(center.x,bounds.position.y,center.z)*factor

func _refresh_bulk_lots() -> void:
    for sku in backroom_bulk_bays:
        var bay: Dictionary = backroom_bulk_bays[sku]
        var quantity: int = backroom_stock[sku] if sku<backroom_stock.size() else 0
        var model: Node3D = bay["model"]
        var collision: CollisionShape3D = bay["collision"]
        if sku in WOOD_FURNITURE_SKUS and quantity>0:
            var sequence: Array=_current_textile_reserve(sku,quantity)
            _apply_furniture_variant(model,maxi(0,int(sequence[0])))
        elif sku==20 and quantity>0:
            var sequence: Array=_current_textile_reserve(sku,quantity)
            _apply_floor_lamp_variant(model,maxi(0,int(sequence[0])))
        elif sku==17 and quantity>0:
            var sequence: Array=_current_textile_reserve(sku,quantity)
            _apply_kitchen_variant(model,sku,maxi(0,int(sequence[0])))
        if quantity>0:
            _apply_item_condition_visual(model,int(_condition_sequence(condition_reserve,sku,quantity)[0]))
        if model.visible != (quantity>0):
            model.visible = quantity>0
            collision.set_deferred("disabled",quantity<=0)
        (bay["label"] as Label3D).text = "%s\nPALLET · %d RESERVE" % [str(PRODUCTS[sku]["name"]),quantity]

# Modular open-front insert; lazily allocated once per shared reserve slot.
# A bin represents one paid unit, never an additional storage entitlement.
# Shared fixture finishes. Keep original colors for high contrast and
# never override imported merchandise or the SKU-colored package markers.
var backroom_surface_materials: Dictionary = {}
var backroom_surface_meshes: Array[MeshInstance3D] = []

func _backroom_surface_box(parent: Node3D, location: Vector3, dimensions: Vector3, tint: Color, name_tag: String, finish: String) -> Node3D:
    var holder: Node3D = _box(parent,location,dimensions,tint,name_tag)
    var visual: MeshInstance3D = holder.get_child(0) as MeshInstance3D
    var key: String = finish+":"+tint.to_html()
    if not backroom_surface_materials.has(key):
        var plain := StandardMaterial3D.new()
        plain.albedo_color = tint
        plain.roughness = 0.78
        var refined: Material
        if finish=="wood":
            var grain := ShaderMaterial.new()
            grain.shader = preload("res://scripts/shelf_wood.gdshader")
            grain.set_shader_parameter("wood_color",tint)
            grain.set_shader_parameter("grain_strength",0.09)
            refined = grain
        else:
            # Painted steel is a dielectric coating, not exposed metal.
            var painted := StandardMaterial3D.new()
            painted.albedo_color = tint
            painted.metallic = 0.0
            painted.roughness = 0.62
            painted.metallic_specular = 0.5
            refined = painted
        backroom_surface_materials[key] = {"plain":plain,"refined":refined}
    var pair: Dictionary = backroom_surface_materials[key]
    visual.set_meta("backroom_surface_key",key)
    visual.material_override = pair["plain"] if high_contrast else pair["refined"]
    backroom_surface_meshes.append(visual)
    return holder

func _sync_backroom_surface_materials() -> void:
    for visual in backroom_surface_meshes:
        if not is_instance_valid(visual):
            continue
        var key: String = str(visual.get_meta("backroom_surface_key",""))
        if not backroom_surface_materials.has(key):
            continue
        var pair: Dictionary = backroom_surface_materials[key]
        var desired: Material = pair["plain"] if high_contrast else pair["refined"]
        if visual.material_override!=desired:
            visual.material_override=desired
        # Batches are rack-owned, including staged/removed annex racks.
        # Their material follows the original registered surface.
        if visual.has_meta("reserve_structure_batch"):
            var batch: MultiMeshInstance3D=visual.get_meta("reserve_structure_batch") as MultiMeshInstance3D
            if is_instance_valid(batch) and batch.material_override!=desired:
                batch.material_override=desired

# DEV 137: resolve live batches from the current scene, not a retained list.
# Annex replacement therefore cannot leave stale batch references.
func _reserve_structure_batches() -> Array[MultiMeshInstance3D]:
    var batches: Array[MultiMeshInstance3D]=[]
    if not is_instance_valid(world):
        return batches
    var room: Node3D=world.get_node_or_null("BackroomRoom") as Node3D
    if room==null:
        return batches
    for node in room.find_children("*","MultiMeshInstance3D",true,false):
        var batch: MultiMeshInstance3D=node as MultiMeshInstance3D
        if batch.has_meta("reserve_structure_sources"):
            batches.append(batch)
    return batches

func _set_reserve_structure_batching(enabled: bool) -> void:
    for batch in _reserve_structure_batches():
        batch.visible=enabled
        for source in batch.get_meta("reserve_structure_sources",[]):
            (source as MeshInstance3D).visible=not enabled


func _refresh_reserve_bin(cell: Node3D, sku: int, appearance: int = 0) -> void:
    var bin: Node3D = cell.get_node_or_null("ReserveBin") as Node3D
    var use_bin: bool = sku in BACKROOM_BIN_SKUS
    if not use_bin:
        if bin!=null:
            bin.visible = false
        return
    if bin==null:
        bin = Node3D.new()
        bin.name = "ReserveBin"
        cell.add_child(bin)
        var tint := Color("81958b")
        _backroom_surface_box(bin,Vector3(0,0.025,0),Vector3(0.60,0.05,0.58),tint,"BinBase","paint")
        _backroom_surface_box(bin,Vector3(0,0.17,-0.265),Vector3(0.60,0.29,0.05),tint,"BinBack","paint")
        for x in [-0.275,0.275]:
            _backroom_surface_box(bin,Vector3(x,0.15,0),Vector3(0.05,0.25,0.50),tint,"BinSide","paint")
        _backroom_surface_box(bin,Vector3(0,0.075,0.265),Vector3(0.60,0.10,0.05),tint,"BinFrontLip","paint")
    bin.visible = true
    # Both book SKUs deliberately share their existing model; the SKU label
    # identifies the actual unit. At most two cached samples per slot.
    var model_sku: int = 19 if sku==19 else 1
    for id in [1,19]:
        var model_name: String = "BinSample_%02d" % id
        var sample: Node3D = bin.get_node_or_null(model_name) as Node3D
        if id==model_sku and id==1 and sample!=null and (int(sample.get_meta("book_style",0))!=appearance or int(sample.get_meta("book_sku",1))!=sku):
            bin.remove_child(sample)
            sample.queue_free()
            sample=null
        if id==model_sku and id==19 and sample!=null and int(sample.get_meta("toy_style",0))!=appearance:
            bin.remove_child(sample)
            sample.queue_free()
            sample=null
        if id==model_sku and sample==null:
            if id==1:
                sample=_make_book_variant(bin,sku,Vector3.ZERO,1.0,appearance)
            else:
                sample=_make_toy_variant(bin,Vector3.ZERO,1.0,appearance)
            sample.name = model_name
            _fit_reserve_model(sample,Vector3(0.48,0.29,0.44),Vector3(0,0.05,0))
        if sample!=null:
            sample.visible = id==model_sku

# Use existing clothing and suitcase geometry on normal rack locations.
# Lazily create at most two variants per slot, then reuse them.
func _uses_reserve_carton(sku: int) -> bool:
    return sku>=0 and sku<PRODUCTS.size() and sku!=16 and sku!=25 and not sku in BACKROOM_BULK_SKUS and not sku in BACKROOM_CABINET_SKUS and not sku in BACKROOM_BIN_SKUS

func _refresh_reserve_slot_model(cell: Node3D, sku: int, appearance: int = 0) -> void:
    var parcel: Node3D = cell.get_node("ReservePackage")
    parcel.visible = _uses_reserve_carton(sku)
    _refresh_reserve_bin(cell,sku,appearance)
    for id in [16,25]:
        var name_tag: String = "ReserveTextile_%d" % id
        var model: Node3D = cell.get_node_or_null(name_tag) as Node3D
        if sku==id and id==16 and model!=null and int(model.get_meta("textile_display_variant",0))!=appearance:
            cell.remove_child(model)
            model.queue_free()
            model=null
        if sku==id and model==null:
            if id==16:
                model=_make_luggage_variant(cell,Vector3.ZERO,1.0,appearance)
            else:
                model=_model(cell,str(PRODUCTS[id]["model"]),Vector3.ZERO,1.0)
            model.name = name_tag
            _fit_reserve_model(model,Vector3(0.57,0.36,0.52),Vector3(0,0.0,-0.04))
        if model!=null:
            model.visible = sku==id

# Staff workbench with the exact CC0 open carton imported from Furniture Kit.
# Receiving a held item transfers existing paid stock, not a second purchase.
func _create_backroom_workstations(room: Node3D, steel: Color, board: Color) -> void:
    backroom_receiving = StaticBody3D.new()
    backroom_receiving.name = "ReceivingWorkbench"
    backroom_receiving.position = Vector3(0.08,0,-9.48)
    backroom_receiving.rotation.y = PI
    backroom_receiving.set_meta("kind","reserve_receiving")
    room.add_child(backroom_receiving)
    var worktop: Node3D = _backroom_surface_box(backroom_receiving,Vector3(0,1.04,0),Vector3(1.38,0.08,0.74),board,"Worktop","wood")
    for x in [-0.60,0.60]:
        for z in [-0.29,0.29]:
            _backroom_surface_box(backroom_receiving,Vector3(x,0.50,z),Vector3(0.08,1.00,0.08),steel,"BenchLeg","paint")
    _backroom_surface_box(backroom_receiving,Vector3(0,0.25,0),Vector3(1.30,0.07,0.60),board,"LowerShelf","wood")
    var bench_shape := BoxShape3D.new()
    bench_shape.size = Vector3(1.38,1.08,0.74)
    var bench_collision := CollisionShape3D.new()
    bench_collision.shape = bench_shape
    bench_collision.position.y = 0.54
    backroom_receiving.add_child(bench_collision)
    var backboard: Node3D = _backroom_surface_box(backroom_receiving,Vector3(0,1.40,-0.31),Vector3(1.38,0.64,0.07),steel,"ReceivingSignBacking","paint")
    var sign_shape := BoxShape3D.new()
    sign_shape.size = Vector3(1.38,0.64,0.07)
    var sign_collision := CollisionShape3D.new()
    sign_collision.shape = sign_shape
    sign_collision.position = backboard.position
    backroom_receiving.add_child(sign_collision)
    backroom_receiving_sign = Label3D.new()
    backroom_receiving_sign.name = "ReceivingStatus"
    backroom_receiving_sign.position = Vector3(0,1.47,-0.268)
    backroom_receiving_sign.font_size = 28
    backroom_receiving_sign.pixel_size = 0.0026
    backroom_receiving_sign.outline_size = 0
    backroom_receiving_sign.modulate = Color("fff1d7")
    backroom_receiving.add_child(backroom_receiving_sign)
    backroom_inspection=_box(backroom_receiving,Vector3(0,1.98,-0.31),Vector3(1.30,0.39,0.07),Color("35463b"),"InspectionControl",true) as StaticBody3D
    backroom_inspection.set_meta("kind","reserve_inspection")
    backroom_inspection_sign=_make_finish_control_label(backroom_inspection)
    backroom_inspection_sign.pixel_size=0.0022
    backroom_inspection_sign.position.z=0.047
    # Keep the existing inspection and receiving hitboxes unchanged.
    backroom_cleaning=_box(backroom_receiving,Vector3(0,2.41,-0.31),Vector3(1.30,0.39,0.07),Color("35463b"),"CleaningControl",true) as StaticBody3D
    backroom_cleaning.set_meta("kind","reserve_cleaning")
    backroom_cleaning_sign=_make_finish_control_label(backroom_cleaning)
    backroom_cleaning_sign.pixel_size=0.0022
    backroom_cleaning_sign.position.z=0.047
    # Front-mounted control keeps the existing upper signs and workbench hitboxes intact.
    backroom_repair=_box(backroom_receiving,Vector3(0,0.83,0.41),Vector3(1.10,0.28,0.07),Color("35463b"),"RepairControl",true) as StaticBody3D
    backroom_repair.set_meta("kind","reserve_repair")
    backroom_repair_sign=_make_finish_control_label(backroom_repair)
    backroom_repair_sign.pixel_size=0.0020
    backroom_repair_sign.position.z=0.047
    var carton: Node3D = _model(worktop,"cardboardBoxOpen",Vector3.ZERO,1.0)
    carton.name = "ReceivingOpenCarton"
    _fit_reserve_model(carton,Vector3(0.60,0.40,0.49),Vector3(-0.35,0.04,0.02))
    carton.set_meta("asset_source","res://assets/models/cardboardBoxOpen.glb")
    var monitor: Node3D = _model(worktop,"computerScreen",Vector3.ZERO,1.0)
    monitor.name = "ReceivingMonitor"
    _fit_reserve_model(monitor,Vector3(0.48,0.44,0.38),Vector3(0.36,0.04,0.0))
    _create_restoration_details(backroom_receiving)
    _create_packing_supplies(backroom_receiving)
    _create_backroom_cabinet(room,steel,board)
    _create_backroom_dispatch(room,steel,board)

# Decorative preparation mat and status strip stay inside the receiving bench footprint.
# They are never stock, interaction targets, or additional collision bodies.
func _create_restoration_details(bench: Node3D) -> void:
    var details:=Node3D.new()
    details.name="RestorationDetails"
    bench.add_child(details)
    _box(details,Vector3(0,1.087,0.25),Vector3(0.19,0.014,0.16),Color("889782"),"CareMat")
    _box(details,Vector3(-0.035,1.102,0.25),Vector3(0.085,0.016,0.10),Color("d5c5a8"),"FoldedCareCloth")
    _box(details,Vector3(0.052,1.099,0.26),Vector3(0.056,0.010,0.079),Color("b89b74"),"SmallCarePad")
    _box(details,Vector3(0,0.565,0.41),Vector3(1.10,0.18,0.06),Color("35463b"),"CareStatusBacking")
    restoration_feedback_sign=Label3D.new()
    restoration_feedback_sign.name="RestorationFeedback"
    restoration_feedback_sign.position=RESTORATION_FEEDBACK_HOME
    restoration_feedback_sign.font_size=23
    restoration_feedback_sign.pixel_size=0.0018
    restoration_feedback_sign.outline_size=2
    restoration_feedback_sign.modulate=Color("fff1ce")
    details.add_child(restoration_feedback_sign)
    # A fixed, text-first progress row inside the existing backing.
    # No extra world collision, animation, or persistent state.
    for i in range(3):
        var stage:=Label3D.new()
        stage.name="CareStage%d" % (i+1)
        stage.position=Vector3(float(i-1)*0.34,0.507,RESTORATION_FEEDBACK_HOME.z)
        stage.font_size=16
        stage.pixel_size=0.0016
        stage.outline_size=2
        stage.modulate=Color("fff1ce")
        details.add_child(stage)
        restoration_progress_signs.append(stage)
    _refresh_restoration_feedback()

func _restoration_progress_states() -> Array[String]:
    if carrying<0:
        return ["WAIT","WAIT","WAIT"]
    var record: int=_held_condition_record()
    if record<3:
        return ["NEXT","WAIT","WAIT"]
    if record<6:
        return ["DONE","NEXT","WAIT"]
    if record==ITEM_REPAIRED_RECORD:
        return ["DONE","DONE","DONE"]
    if record==8:
        return ["DONE","DONE","SKIP"]
    return ["DONE","DONE","OPTIONAL"]

func _refresh_restoration_feedback() -> void:
    if restoration_feedback_sign==null:
        return
    var record: int=_held_condition_record()
    var status: String="CARE · BRING AN ITEM"
    if carrying>=0:
        if record<3:
            status="CARE · INSPECT"
        elif record<6:
            status="CHECKED · CLEAN NEXT"
        elif record==ITEM_REPAIRED_RECORD:
            status="RESTORED · READY TO STOCK"
        elif record==8:
            status="CLEANED · READY TO STOCK"
        else:
            status="CLEANED · REPAIR OPTIONAL"
    restoration_feedback_sign.text=status
    var states: Array[String]=_restoration_progress_states()
    var names: Array[String]=["CHECK","CLEAN","REPAIR"]
    for i in range(restoration_progress_signs.size()):
        var stage: Label3D=restoration_progress_signs[i]
        if is_instance_valid(stage):
            var line: String="%d %s: %s" % [i+1,names[i],states[i]]
            if stage.text!=line:
                stage.text=line

func _stop_restoration_feedback() -> void:
    restoration_feedback_remaining=0.0
    if restoration_feedback_sign!=null:
        restoration_feedback_sign.position=RESTORATION_FEEDBACK_HOME

# A single small label accent, not an extra transaction or a timed repair.
func _play_restoration_feedback() -> void:
    _stop_restoration_feedback()
    if restoration_feedback_sign==null or reduced_motion or high_contrast:
        return
    restoration_feedback_remaining=RESTORATION_FEEDBACK_SECONDS
    restoration_feedback_sign.position=RESTORATION_FEEDBACK_HOME+Vector3(0,0.018,0)

func _advance_restoration_feedback(delta: float) -> void:
    if restoration_feedback_remaining<=0.0:
        return
    if restoration_feedback_sign==null or reduced_motion or high_contrast or not DisplayServer.window_is_focused() or not _world_guides_available() or tutorial_active or control_practice_stage>0:
        _stop_restoration_feedback()
        return
    restoration_feedback_remaining=maxf(0.0,restoration_feedback_remaining-maxf(0.0,delta))
    var fraction: float=restoration_feedback_remaining/RESTORATION_FEEDBACK_SECONDS
    restoration_feedback_sign.position=RESTORATION_FEEDBACK_HOME+Vector3(0,0.018*fraction*fraction,0)

# A preparation module on the existing lower shelf, not extra stock.
# The receiving interaction still transfers one already-paid item.
func _create_packing_supplies(bench: Node3D) -> void:
    var supplies := Node3D.new()
    supplies.name="PackingSupplies"
    bench.add_child(supplies)
    var carton: Node3D = _box(supplies,Vector3(-0.31,0.395,0),Vector3(0.42,0.22,0.35),Color("bba47c"),"EmptySupplyCarton")
    packing_supply_carton=carton.get_child(0) as MeshInstance3D
    packing_supply_carton.material_override=packing_paper_plain if high_contrast else packing_paper
    _packing_tape_strip(carton,Vector3(0,0.113,0),Vector3(0.065,0.006,0.35),"TopTape")
    _packing_tape_strip(carton,Vector3(0,0,0.178),Vector3(0.065,0.22,0.006),"FrontTape")
    # A narrow fold mark on either side of the taped flap, kept inside shelf.
    for x in [-0.105,0.105]:
        _box(carton,Vector3(x,0.112,0),Vector3(0.003,0.002,0.34),Color("9e865f"),"FlapFold")
    packing_status_sign=Label3D.new()
    packing_status_sign.name="PackingPreparationStatus"
    packing_status_sign.position=Vector3(0.27,0.44,0.31)
    packing_status_sign.font_size=23
    packing_status_sign.pixel_size=0.0017
    packing_status_sign.outline_size=2
    packing_status_sign.modulate=Color("fff1d7")
    supplies.add_child(packing_status_sign)
    _refresh_packing_status()

func _packing_tape_strip(parent: Node3D, at: Vector3, dimensions: Vector3, name_tag: String) -> void:
    var strip: Node3D = _box(parent,at,dimensions,Color("e5d8bc"),name_tag)
    var mesh: MeshInstance3D = strip.get_child(0) as MeshInstance3D
    mesh.material_override=packing_tape_plain if high_contrast else packing_tape
    packing_tape_meshes.append(mesh)

func _refresh_packing_status() -> void:
    if packing_status_sign==null:
        return
    if carrying<0 or carrying>=PRODUCTS.size():
        packing_status_sign.text="PACKING SUPPLIES\nNOT STOCK"
    elif _backroom_total()>=_active_backroom_capacity():
        packing_status_sign.text="RESERVE FULL\nUSE SALES DISPLAY"
    elif _uses_reserve_carton(carrying):
        packing_status_sign.text="CARTON STORAGE\nE / A · STORE"
    else:
        packing_status_sign.text="DIRECT STORAGE\nE / A · STORE"

# A modular roll-front cabinet for small electronic lots. Its shutter
# retracts within the frame; no door swing enters the player aisle.
func _create_backroom_cabinet(room: Node3D, steel: Color, board: Color) -> void:
    backroom_cabinet = StaticBody3D.new()
    backroom_cabinet.name = "ElectronicsCabinet"
    backroom_cabinet.position = Vector3(4.73,0,-12.02)
    backroom_cabinet.rotation.y = -PI/2.0
    backroom_cabinet.set_meta("kind","reserve_cabinet")
    room.add_child(backroom_cabinet)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.44,1.94,0.66)
    collision.shape = shape
    collision.position.y = 0.97
    backroom_cabinet.add_child(collision)
    _backroom_surface_box(backroom_cabinet,Vector3(0,0.98,-0.30),Vector3(1.44,1.88,0.06),steel,"CabinetBack","paint")
    for x in [-0.685,0.685]:
        _backroom_surface_box(backroom_cabinet,Vector3(x,0.97,0),Vector3(0.07,1.94,0.66),steel,"CabinetSide","paint")
    for y in [0.11,0.85,1.84]:
        _backroom_surface_box(backroom_cabinet,Vector3(0,y,0),Vector3(1.34,0.08,0.60),board,"CabinetShelf","wood")
    _backroom_surface_box(backroom_cabinet,Vector3(0,1.82,0.30),Vector3(1.34,0.24,0.08),steel,"CabinetHeader","paint")
    backroom_cabinet_contents = Node3D.new()
    backroom_cabinet_contents.name = "ElectronicsLots"
    backroom_cabinet.add_child(backroom_cabinet_contents)
    for i in range(BACKROOM_CABINET_SKUS.size()):
        var sku: int = BACKROOM_CABINET_SKUS[i]
        var x: float = -0.33+float(i%2)*0.66
        var y: float = 0.15 if i<2 else 0.89
        var model: Node3D = _model(backroom_cabinet_contents,str(PRODUCTS[sku]["model"]),Vector3.ZERO,1.0)
        model.name = "CabinetLot_%02d" % sku
        _fit_reserve_model(model,Vector3(0.57,0.55,0.46),Vector3(x,y,-0.02))
        model.visible = false
        _box(backroom_cabinet_contents,Vector3(x,y+0.055,0.292),Vector3(0.60,0.11,0.018),Color("e7dfcb"),"LotRail")
        var label := Label3D.new()
        label.position = Vector3(x,y+0.055,0.305)
        label.font_size = 22
        label.pixel_size = 0.0021
        label.outline_size = 0
        label.modulate = Color("352f25")
        backroom_cabinet_contents.add_child(label)
        backroom_cabinet_lots[sku] = {"model":model,"label":label,"support_y":y,"x":x}
    backroom_cabinet_shutter = Node3D.new()
    backroom_cabinet_shutter.name = "RollFrontShutter"
    backroom_cabinet.add_child(backroom_cabinet_shutter)
    for n in range(12):
        _backroom_surface_box(backroom_cabinet_shutter,Vector3(0,0.18+float(n)*0.13,0.31),Vector3(1.33,0.125,0.04),Color("81918b") if n%2==0 else Color("758780"),"ShutterSlat","paint")
    _backroom_surface_box(backroom_cabinet_shutter,Vector3(0,0.25,0.342),Vector3(0.23,0.045,0.045),Color("3c4943"),"ShutterHandle","paint")
    backroom_cabinet_sign = Label3D.new()
    backroom_cabinet_sign.name = "CabinetCount"
    backroom_cabinet_sign.position = Vector3(0,1.82,0.346)
    backroom_cabinet_sign.font_size = 25
    backroom_cabinet_sign.pixel_size = 0.0024
    backroom_cabinet_sign.outline_size = 0
    backroom_cabinet_sign.modulate = Color("fff1d7")
    backroom_cabinet.add_child(backroom_cabinet_sign)
    _set_reserve_cabinet_open(false)

# A parked hand truck is a dispatch fixture, not a second inventory.
# Its next-item label is derived from the existing reserve quantities.
func _create_backroom_dispatch(room: Node3D, steel: Color, board: Color) -> void:
    var packed: PackedScene = load("res://assets/curated_v0147/mini_shop/hand-truck.glb") as PackedScene
    if packed==null:
        push_warning("Dispatch trolley source missing")
        return
    var cart: Node3D = packed.instantiate() as Node3D
    if cart==null:
        return
    backroom_dispatch = StaticBody3D.new()
    backroom_dispatch.name = "ReserveDispatchTrolley"
    backroom_dispatch.position = Vector3(3.76,0,-9.20)
    backroom_dispatch.rotation.y = -PI/2.0
    backroom_dispatch.set_meta("kind","reserve_dispatch")
    room.add_child(backroom_dispatch)
    var model := Node3D.new()
    model.name = "ImportedHandTruck"
    backroom_dispatch.add_child(model)
    model.add_child(cart)
    _fit_reserve_model(model,Vector3(0.68,1.25,0.64),Vector3(0,0,0))
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.78,1.62,0.76)
    var collider := CollisionShape3D.new()
    collider.shape = shape
    collider.position.y = 0.81
    backroom_dispatch.add_child(collider)
    _backroom_surface_box(backroom_dispatch,Vector3(0,1.37,-0.25),Vector3(0.06,0.36,0.06),steel,"DispatchSignSupport","paint")
    _backroom_surface_box(backroom_dispatch,Vector3(0,1.43,0),Vector3(0.76,0.29,0.055),steel,"DispatchSignFrame","paint")
    var card: Node3D = _box(backroom_dispatch,Vector3(0,1.43,0.035),Vector3(0.72,0.25,0.015),Color("e5d5b6"),"DispatchPaperCard")
    backroom_dispatch_card = card.get_child(0) as MeshInstance3D
    var paper := StandardMaterial3D.new()
    paper.albedo_color = Color("e5d5b6")
    paper.roughness = 0.94
    paper.metallic = 0.0
    paper.metallic_specular = 0.27
    backroom_dispatch_card.material_override = paper
    backroom_dispatch_sign = Label3D.new()
    backroom_dispatch_sign.name = "DispatchStatus"
    backroom_dispatch_sign.position = Vector3(0,1.43,0.050)
    backroom_dispatch_sign.font_size = 22
    backroom_dispatch_sign.pixel_size = 0.0019
    backroom_dispatch_sign.outline_size = 0
    backroom_dispatch_sign.modulate = Color("332c25")
    backroom_dispatch.add_child(backroom_dispatch_sign)

func _dispatch_next_sku() -> int:
    for sku in BACKROOM_BULK_SKUS:
        if sku<backroom_stock.size() and backroom_stock[sku]>0:
            return sku
    for sku in range(backroom_stock.size()):
        if backroom_stock[sku]>0:
            return sku
    return -1

func _refresh_dispatch_sign() -> void:
    if backroom_dispatch_sign==null:
        return
    var sku: int = _dispatch_next_sku()
    backroom_dispatch_sign.text = "DISPATCH EMPTY\nMANAGE RESERVE AT DESK" if sku<0 else "%s\n%d RESERVE · E / A TAKE ONE" % [str(PRODUCTS[sku]["name"]),backroom_stock[sku]]

func _take_dispatch_item() -> bool:
    return _take_reserve_item(_dispatch_next_sku())

# Both parked trolley and specific bulk bay use the same paid transfer.
func _take_reserve_item(sku: int) -> bool:
    if not _world_guides_available() or tutorial_active or control_practice_stage>0:
        return false
    if carrying>=0:
        _message("Place or store the item already in hand first.")
        return false
    if sku<0 or sku>=backroom_stock.size() or backroom_stock[sku]<=0:
        _message("No paid reserve stock to dispatch.")
        return false
    if _delivery_space(sku)<=0:
        _message("This item's sales display is full. Manage reserve at the desk.")
        return false
    var before: Dictionary = _inventory_transfer_snapshot(sku)
    backroom_stock[sku]-=1
    held_textile_variant=_take_textile_reserve_variant(sku)
    held_condition=_condition_remove(condition_reserve,sku,backroom_stock[sku],0)
    held_acquired_day=_acquired_remove(acquired_reserve,sku,backroom_stock[sku],0)
    carrying = sku
    if not _save_game():
        _rollback_inventory_transfer(sku,before,"Collection not saved. Please retry.")
        return false
    _set_carried_model(sku)
    _refresh_backroom_room()
    _message("Collected: %s. Place on its sales display or return at receiving." % str(PRODUCTS[sku]["name"]))
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

func _refresh_receiving_status() -> void:
    _refresh_packing_status()
    _refresh_restoration_feedback()
    if backroom_repair_sign!=null:
        backroom_repair_sign.text="RESTORATION\n"+_repair_action_label()
    if backroom_cleaning_sign!=null:
        var record: int=_held_condition_record()
        backroom_cleaning_sign.text="CLEANING\nBRING AN ITEM" if carrying<0 else ("INSPECT FIRST" if record<3 else ("CLEANED · "+_condition_label(record) if record>=6 else "CLEAN ITEM\nE / A · CLEAN"))
    if backroom_inspection_sign!=null:
        backroom_inspection_sign.text="INSPECT ITEM\nE / A · CHECK" if carrying>=0 and _held_condition_record()<3 else ("CHECKED · "+_condition_label(_held_condition_record()) if carrying>=0 else "INSPECTION\nBRING AN ITEM")
    if backroom_receiving_sign==null:
        return
    if carrying>=0 and carrying<PRODUCTS.size():
        var record: int=_held_condition_record()
        var estimate: int=_condition_estimate(carrying,record)
        var quote: String="—" if estimate<0 else "$%d" % estimate
        backroom_receiving_sign.text = "SKU %02d · %s\nCONDITION: %s\nEST. %s · RESERVE %d/%d" % [carrying+1,str(PRODUCTS[carrying]["name"]),_condition_label(record),quote,_backroom_total(),_active_backroom_capacity()]
    else:
        backroom_receiving_sign.text = "RECEIVE / CHECK\nRESERVE %d/%d\nE / A · STORE OR MANAGE" % [_backroom_total(),_active_backroom_capacity()]

func _refresh_backroom_workstations() -> void:
    _refresh_dispatch_sign()
    _refresh_receiving_status()
    var count: int = 0
    var names: Array[String] = ["RADIO","SPEAKER","LAPTOP","KEYBOARD"]
    for i in range(BACKROOM_CABINET_SKUS.size()):
        var sku: int = BACKROOM_CABINET_SKUS[i]
        if not backroom_cabinet_lots.has(sku):
            continue
        var quantity: int = backroom_stock[sku] if sku<backroom_stock.size() else 0
        var lot: Dictionary = backroom_cabinet_lots[sku]
        # One sample represents the first paid unit in the FIFO reserve lot.
        if sku==0 and quantity>0:
            var sequence: Array=_current_textile_reserve(sku,quantity)
            var variant: int=maxi(0,int(sequence[0]))
            var previous: Node3D=lot["model"] as Node3D
            if int(previous.get_meta("textile_display_variant",0))!=variant:
                var old_name: String=String(previous.name)
                previous.get_parent().remove_child(previous)
                previous.queue_free()
                var replacement: Node3D=_make_radio_variant(backroom_cabinet_contents,Vector3.ZERO,1.0,variant)
                replacement.name=old_name
                _fit_reserve_model(replacement,Vector3(0.57,0.55,0.46),Vector3(float(lot["x"]),float(lot["support_y"]),-0.02))
                lot["model"]=replacement
                backroom_cabinet_lots[sku]=lot
        if sku in TECH_APPEARANCE_SKUS and quantity>0:
            var sequence: Array=_current_textile_reserve(sku,quantity)
            _apply_tech_variant(lot["model"] as Node3D,sku,maxi(0,int(sequence[0])))
        if quantity>0:
            var records: Array=_condition_sequence(condition_reserve,sku,quantity)
            _apply_item_condition_visual(lot["model"] as Node3D,int(records[0]))
        (lot["model"] as Node3D).visible = quantity>0
        (lot["label"] as Label3D).text = "%s · %d" % [names[i],quantity]
        count+=quantity
    if backroom_cabinet_sign!=null:
        backroom_cabinet_sign.text = "TECH CABINET · %d\nE / A · %s" % [count,"CLOSE" if backroom_cabinet_open else "OPEN"]

func _set_reserve_cabinet_open(open: bool) -> void:
    backroom_cabinet_open = open
    if backroom_cabinet_contents!=null:
        backroom_cabinet_contents.visible = open
    if backroom_cabinet_shutter!=null:
        backroom_cabinet_shutter.visible = not open
    _refresh_backroom_workstations()

func _reserve_action_label(collider: Object) -> String:
    if collider==backroom_repair and backroom_repair!=null:
        return _repair_action_label()
    if collider==backroom_cleaning and backroom_cleaning!=null:
        if carrying<0:
            return "NO ITEM"
        var record: int=_held_condition_record()
        return "INSPECT FIRST" if record<3 else ("ALREADY CLEANED" if record>=6 else "CLEAN ITEM")
    if collider==backroom_inspection and backroom_inspection!=null:
        return "INSPECT ITEM" if carrying>=0 else "NO ITEM"
    if collider is StaticBody3D and str(collider.get_meta("kind",""))=="reserve_bulk":
        var sku: int = int(collider.get_meta("reserve_sku",-1))
        if sku in BACKROOM_BULK_SKUS and backroom_stock[sku]>0:
            return "TAKE RESERVE" if carrying<0 else "HANDS FULL"
    if collider==backroom_dispatch and backroom_dispatch!=null:
        return "TAKE RESERVE" if carrying<0 else "HANDS FULL"
    if collider==backroom_cabinet:
        return "CLOSE CABINET" if backroom_cabinet_open else "OPEN CABINET"
    if collider==backroom_receiving and carrying>=0:
        return "STORE ITEM"
    return "BACKROOM"

func _use_backroom_fixture(collider: Object) -> void:
    if not _world_guides_available() or tutorial_active or control_practice_stage>0:
        return
    if collider==backroom_repair:
        _repair_held_condition()
    elif collider==backroom_cleaning:
        _clean_held_condition()
    elif collider==backroom_inspection:
        _inspect_held_condition()
    elif collider==backroom_cabinet:
        _set_reserve_cabinet_open(not backroom_cabinet_open)
        _request_ui_cue("panel_open" if backroom_cabinet_open else "panel_close")
        _refresh_ui()
    elif collider==backroom_dispatch and backroom_dispatch!=null:
        _take_dispatch_item()
    elif collider is StaticBody3D and str(collider.get_meta("kind",""))=="reserve_bulk" and int(collider.get_meta("reserve_sku",-1)) in BACKROOM_BULK_SKUS and backroom_stock[int(collider.get_meta("reserve_sku",-1))]>0:
        _take_reserve_item(int(collider.get_meta("reserve_sku",-1)))
    elif collider==backroom_receiving and carrying>=0:
        _store_carried_backroom(carrying)
    else:
        _open_world_backroom()

func _create_backroom_room() -> void:
    var room := Node3D.new()
    room.name = "BackroomRoom"
    world.add_child(room)
    var wall: Color = Color("d9dcd1")
    var steel: Color = Color("61756c")
    var board: Color = Color("c1af91")
    _box(room,Vector3(2.25,-0.17,-11.55),Vector3(6.0,0.34,6.0),Color("9a8d77"),"StockroomFloor",true)
    # An open staff doorway into the neighbouring bulky-storage annex.
    for z in [-13.425,-9.675]:
        _box(room,Vector3(-0.75,1.65,z),Vector3(0.20,3.3,2.25),wall,"StockroomLeft",true)
    _box(room,Vector3(-0.75,2.85,-11.55),Vector3(0.20,0.90,1.50),wall,"BulkDoorLintel",true)
    _create_backroom_bulk_annex(room,wall,steel,board)
    _box(room,Vector3(5.25,1.65,-11.55),Vector3(0.20,3.3,6.0),wall,"StockroomRight",true)
    _box(room,Vector3(2.25,1.65,-14.55),Vector3(6.0,3.3,0.20),wall,"StockroomBack",true)
    _box(room,Vector3(2.25,3.35,-11.55),Vector3(6.0,0.16,6.0),Color("f7f2e9"),"StockroomCeiling")
    # Door trim, both faces readable. No threshold obstruction.
    for x in [1.48,3.02]:
        _backroom_surface_box(room,Vector3(x,1.20,-8.65),Vector3(0.07,2.4,0.28),steel,"DoorJamb","paint")
    _backroom_surface_box(room,Vector3(2.25,2.48,-8.65),Vector3(1.65,0.16,0.30),steel,"DoorHeader","paint")
    for side in [-1,1]:
        var door_sign := Label3D.new()
        door_sign.text = "STAFF STOCKROOM" if side == 1 else "SALES FLOOR"
        door_sign.position = Vector3(2.25,2.48,-8.65+float(side)*0.17)
        door_sign.rotation.y = 0.0 if side == 1 else PI
        door_sign.font_size = 28
        door_sign.pixel_size = 0.0026
        door_sign.outline_size = 0
        door_sign.modulate = Color("fff1d7")
        room.add_child(door_sign)
    # Shared category materials make the physical counts readable even
    # when there are many units. Each slot also carries an SKU text label.
    for tint in [Color("87999b"),Color("bba47c"),Color("c4ad79"),Color("b49b9b"),Color("a8a4be"),Color("94775b")]:
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tint
        mat.roughness = 0.92
        backroom_slot_materials.append(mat)
        var paper := ShaderMaterial.new()
        paper.shader = preload("res://scripts/reserve_paper.gdshader")
        paper.set_shader_parameter("paper_color",tint)
        paper.set_shader_parameter("fibre_strength",0.025)
        backroom_slot_paper_materials.append(paper)
    packing_paper=ShaderMaterial.new()
    packing_paper.shader=preload("res://scripts/reserve_paper.gdshader")
    packing_paper.set_shader_parameter("paper_color",Color("bba47c"))
    packing_paper.set_shader_parameter("fibre_strength",0.025)
    packing_paper_plain=StandardMaterial3D.new()
    packing_paper_plain.albedo_color=Color("bba47c")
    packing_paper_plain.roughness=0.94
    packing_tape_plain=StandardMaterial3D.new()
    packing_tape_plain.albedo_color=Color("e5d8bc")
    packing_tape_plain.roughness=0.78
    packing_tape=packing_tape_plain.duplicate() as StandardMaterial3D
    packing_tape.roughness=0.44
    packing_tape.metallic=0.0
    packing_tape.metallic_specular=0.38
    # Use the same rack builder for the base room and future annex.
    for rack_index in range(2):
        var built: Dictionary = BackroomRack.build(room,rack_index,Vector3(0.70+float(rack_index)*3.10,0,-13.85),steel,board,Callable(self,"_backroom_surface_box"),Callable(self,"_box"),Callable(self,"_packing_tape_strip"))
        if built.is_empty():
            push_error("Base reserve rack construction failed")
            return
        backroom_slots.append_array(built["cells"])
        backroom_slot_labels.append_array(built["labels"])
    if not BackroomCapacity.physical_capacity_matches(BACKROOM_ACTIVE_LEVEL,backroom_slots.size()) or backroom_slot_labels.size()!=backroom_slots.size():
        push_error("Base reserve rack capacity mismatch")
        return
    # A physical management station opens the very same reserve catalogue.
    backroom_terminal = _box(room,Vector3(4.60,0.62,-10.25),Vector3(0.82,1.24,1.25),Color("856d50"),"ReserveDesk",true) as StaticBody3D
    backroom_terminal.set_meta("kind","reserve_desk")
    _backroom_surface_box(backroom_terminal,Vector3(0,0.65,0),Vector3(0.90,0.08,1.33),board,"DeskTop","wood")
    _backroom_surface_box(backroom_terminal,Vector3(0.31,1.06,0),Vector3(0.06,0.54,1.22),steel,"CountSignBacking","paint")
    backroom_count_sign = Label3D.new()
    backroom_count_sign.name = "ReserveCount"
    backroom_count_sign.position = Vector3(0.263,1.06,0)
    backroom_count_sign.rotation.y = -PI/2.0
    backroom_count_sign.font_size = 32
    backroom_count_sign.pixel_size = 0.003
    backroom_count_sign.outline_size = 0
    backroom_count_sign.modulate = Color("fff1d7")
    backroom_terminal.add_child(backroom_count_sign)
    _create_backroom_workstations(room,steel,board)
    _refresh_backroom_room()

# Actual world capacity follows its physical layout. Only QA may activate
# expanded tiers until the paid transaction and save migration are integrated.
func _active_backroom_capacity() -> int:
    return BackroomCapacity.capacity_for_level(backroom_layout_level)

func _prune_backroom_mesh_refs() -> void:
    for i in range(backroom_surface_meshes.size()-1,-1,-1):
        if not is_instance_valid(backroom_surface_meshes[i]):
            backroom_surface_meshes.remove_at(i)
    for i in range(packing_tape_meshes.size()-1,-1,-1):
        if not is_instance_valid(packing_tape_meshes[i]):
            packing_tape_meshes.remove_at(i)

# Internal scene integration: stage new geometry off-tree, verify its capacity,
# then publish the layout synchronously. No cash change or persistent save write.
func _qa_set_backroom_layout_level(level: int, replacing_save: bool = false) -> bool:
    if not qa_mode:
        return false
    return _set_backroom_layout_level(level,replacing_save)

func _set_backroom_layout_level(level: int, replacing_save: bool = false) -> bool:
    if not is_instance_valid(world):
        return false
    var capacity: int = BackroomCapacity.capacity_for_level(level)
    if capacity<0 or (not replacing_save and _backroom_total()>capacity):
        return false
    if not BackroomCapacity.physical_capacity_matches(backroom_layout_level,backroom_slots.size()) or backroom_slot_labels.size()!=backroom_slots.size():
        return false
    if level==backroom_layout_level:
        return true
    var room: Node3D = world.get_node_or_null("BackroomRoom") as Node3D
    if room==null or not is_instance_valid(backroom_cabinet):
        return false
    var wall: StaticBody3D = room.get_node_or_null("StockroomRight") as StaticBody3D
    if wall==null:
        return false
    var wall_shape: CollisionShape3D = wall.get_child(0) as CollisionShape3D
    if wall_shape==null:
        return false
    var player_in_annex: bool = is_instance_valid(player) and player.position.x>BackroomAnnex.JOIN_X and player.position.z<-8.55
    if level==0 and player_in_annex and not replacing_save:
        return false
    var old_annex: Node3D = room.get_node_or_null("EastReserveAnnex") as Node3D
    if (old_annex!=null)!=(backroom_layout_level>0):
        return false
    var candidate: Dictionary = {}
    var staging: Node3D = Node3D.new()
    if level>0:
        candidate=BackroomAnnex.build(staging,level,Callable(self,"_box"),Callable(self,"_backroom_surface_box"),Callable(self,"_box"),Callable(self,"_packing_tape_strip"))
        if candidate.is_empty() or (candidate["cells"] as Array).size()!=capacity-BACKROOM_CAPACITY or (candidate["labels"] as Array).size()!=capacity-BACKROOM_CAPACITY:
            staging.free()
            _prune_backroom_mesh_refs()
            return false
    # No operation above this point removes any live fixture.
    # Save replacement/new game resumes at the main shop entrance. Do not
    # leave the player inside a removed annex or a newly installed rack.
    if replacing_save and player_in_annex:
        player.position=Vector3(0,0.12,5.2)
        player.velocity=Vector3.ZERO
    backroom_slots.resize(BACKROOM_CAPACITY)
    backroom_slot_labels.resize(BACKROOM_CAPACITY)
    if old_annex!=null:
        var old_light: OmniLight3D = old_annex.get_node_or_null("AnnexWarmLight") as OmniLight3D
        if old_light!=null:
            shop_lamps.erase(old_light)
        old_annex.free()
    if level>0:
        var annex: Node3D = candidate["annex"]
        staging.remove_child(annex)
        room.add_child(annex)
        backroom_slots.append_array(candidate["cells"])
        backroom_slot_labels.append_array(candidate["labels"])
        shop_lamps.append(candidate["light"] as OmniLight3D)
        backroom_cabinet.position=candidate["cabinet_position"]
        backroom_cabinet.rotation.y=float(candidate["cabinet_rotation_y"])
    else:
        backroom_cabinet.position=Vector3(4.73,0,-12.02)
        backroom_cabinet.rotation.y=-PI/2.0
    staging.free()
    wall.visible=level==0
    wall_shape.disabled=level>0
    backroom_layout_level=level
    _prune_backroom_mesh_refs()
    if not replacing_save:
        _refresh_backroom_room()
    _apply_day_atmosphere()
    return true

# Keep injected QA fees separate from the confirmed player quote.
func _qa_purchase_backroom_upgrade(target: int, fee: int) -> bool:
    if not qa_mode or not qa_enable_backroom_upgrades or _backroom_uses_player_rules():
        return false
    return _commit_backroom_upgrade(target,fee)

func _backroom_uses_player_rules() -> bool:
    return not qa_mode or qa_use_player_backroom_rules

func _backroom_upgrade_permission() -> bool:
    return BACKROOM_PLAYER_PURCHASES_ENABLED if _backroom_uses_player_rules() else qa_enable_backroom_upgrades

func _backroom_expansion_space_clear() -> bool:
    # Rebuilds replace the annex rack nodes. Keep the player and their
    # capsule clear of the annex and join during purchase and rollback.
    return is_instance_valid(player) and not (player.position.x>BackroomAnnex.JOIN_X-BackroomAnnex.PLAYER_RADIUS and player.position.z<-8.55+BackroomAnnex.PLAYER_RADIUS)

func _commit_backroom_upgrade(target: int, fee: int) -> bool:
    if not _backroom_upgrade_permission() or backroom_layout_level!=backroom_persisted_level:
        return false
    if tutorial_active or control_practice_stage>0 or carrying>=0 or not _backroom_expansion_space_clear():
        return false
    if _backroom_uses_player_rules():
        var quote: Dictionary = _backroom_upgrade_quote()
        if not _can_confirm_backroom_quote(quote) or int(quote.get("target",-1))!=target or int(quote.get("fee",-1))!=fee:
            return false
    var before: Dictionary = _build_save_payload()
    var expected: int = BackroomCapacity.capacity_for_level(target)
    var preliminary: Dictionary = BackroomCapacity.prepare_upgrade(before,PRODUCTS.size(),target,fee,expected)
    if not bool(preliminary.get("ok",false)):
        return false
    var old_level: int = backroom_persisted_level
    if not _set_backroom_layout_level(target):
        return false
    var staged: Dictionary = BackroomCapacity.prepare_upgrade(before,PRODUCTS.size(),target,fee,backroom_slots.size())
    if not bool(staged.get("ok",false)):
        if not _set_backroom_layout_level(old_level):
            push_error("Expansion staging rollback failed")
        return false
    var payload: Dictionary = staged["payload"]
    cash=int(payload["cash"])
    day_cost=int(payload["day_cost"])
    backroom_persisted_level=target
    if not _save_game():
        cash=int(before["cash"])
        day_cost=int(before["day_cost"])
        backroom_persisted_level=old_level
        if not _set_backroom_layout_level(old_level):
            push_error("Expansion save rollback failed")
        _refresh_ui()
        return false
    _refresh_ui()
    return true

# Deterministic category/SKU order; allocation is derived, never saved.
# No frame-loop work or new nodes during purchasing/refilling.
func _reserve_paper_finish(category: int) -> Material:
    return backroom_slot_materials[category] if high_contrast else backroom_slot_paper_materials[category]

# DEV 139: only occupied, actually visible packaging is eligible. Rack
# ownership bounds culling and automatically releases annex batches.
func _set_reserve_inventory_batching(enabled: bool) -> void:
    reserve_inventory_batching=enabled
    _sync_reserve_inventory_batches()

func _reserve_inventory_batches() -> Array[MultiMeshInstance3D]:
    var result: Array[MultiMeshInstance3D]=[]
    if not is_instance_valid(world):
        return result
    var room: Node3D=world.get_node_or_null("BackroomRoom") as Node3D
    if room==null:
        return result
    for node in room.find_children("*","MultiMeshInstance3D",true,false):
        if node.has_meta("reserve_inventory_group"):
            result.append(node as MultiMeshInstance3D)
    return result

func _sync_reserve_inventory_batches() -> void:
    var existing: Array[MultiMeshInstance3D]=_reserve_inventory_batches()
    if not reserve_inventory_batching and existing.is_empty():
        return
    var paths: Array[String]=["ReservePackage","ReservePackage/Tape","ReservePackage/TapeTop","StockLabelBacking","StockLabelFoot"]
    var groups: Dictionary={}
    for cell in backroom_slots:
        if not is_instance_valid(cell) or not cell.is_inside_tree():
            continue
        var rack: Node3D=cell.get_parent()
        var parcel: Node3D=cell.get_node("ReservePackage")
        for i in range(paths.size()):
            var visual: MeshInstance3D=cell.get_node(paths[i]).get_child(0) as MeshInstance3D
            visual.visible=true
            if not reserve_inventory_batching or not cell.visible or (i<3 and not parcel.visible):
                continue
            var sku: int=int(cell.get_meta("reserve_sku",-1))
            if sku<0 or sku>=PRODUCT_CATEGORIES.size() or visual.mesh==null or visual.material_override==null:
                continue
            var category: int=int(PRODUCT_CATEGORIES[sku]) if i==0 else -1
            var key: String="%s:%d:%d" % [rack.get_instance_id(),i,category]
            if not groups.has(key):
                groups[key]={"rack":rack,"members":[]}
            (groups[key]["members"] as Array).append(visual)
    var by_key: Dictionary={}
    for batch in existing:
        var key: String=str(batch.get_meta("reserve_inventory_group",""))
        by_key[key]=batch
    var active_keys: Dictionary={}
    for key in groups:
        var group: Dictionary=groups[key]
        var members: Array=group["members"]
        if members.size()<2 or members.size()>12:
            continue
        var rack: Node3D=group["rack"]
        var first: MeshInstance3D=members[0]
        var compatible: bool=true
        var poses: Array[Transform3D]=[]
        for node in members:
            var source: MeshInstance3D=node
            if source.mesh!=first.mesh or source.material_override!=first.material_override or source.cast_shadow!=first.cast_shadow:
                compatible=false
            poses.append(rack.global_transform.affine_inverse()*source.global_transform)
        if not compatible:
            continue
        var batch: MultiMeshInstance3D=by_key.get(key) as MultiMeshInstance3D
        if batch==null:
            batch=MultiMeshInstance3D.new()
            batch.name="ReserveInventoryBatch"
            var instances:=MultiMesh.new()
            instances.transform_format=MultiMesh.TRANSFORM_3D
            instances.mesh=first.mesh
            instances.instance_count=12
            instances.visible_instance_count=0
            batch.multimesh=instances
            batch.cast_shadow=first.cast_shadow
            batch.set_meta("reserve_inventory_group",key)
            rack.add_child(batch)
        if batch.multimesh.mesh!=first.mesh:
            batch.multimesh.mesh=first.mesh
        if batch.material_override!=first.material_override:
            batch.material_override=first.material_override
        if batch.get_meta("reserve_inventory_transforms",[])!=poses:
            for i in range(poses.size()):
                batch.multimesh.set_instance_transform(i,poses[i])
            batch.set_meta("reserve_inventory_transforms",poses)
        batch.set_meta("reserve_inventory_sources",members)
        batch.multimesh.visible_instance_count=members.size()
        batch.visible=true
        active_keys[key]=true
        for source in members:
            (source as MeshInstance3D).visible=false
    for key in by_key:
        if not active_keys.has(key):
            var batch: MultiMeshInstance3D=by_key[key]
            batch.visible=false
            batch.multimesh.visible_instance_count=0
            batch.set_meta("reserve_inventory_sources",[])
            batch.set_meta("reserve_inventory_transforms",[])

func _sync_reserve_paper_materials() -> void:
    if is_instance_valid(packing_supply_carton):
        packing_supply_carton.material_override=packing_paper_plain if high_contrast else packing_paper
    for mesh in packing_tape_meshes:
        if is_instance_valid(mesh):
            mesh.material_override=packing_tape_plain if high_contrast else packing_tape
    for cell in backroom_slots:
        var sku: int = int(cell.get_meta("reserve_sku",-1))
        if sku>=0 and sku<PRODUCT_CATEGORIES.size():
            var mesh: MeshInstance3D = cell.get_node("ReservePackage").get_child(0) as MeshInstance3D
            mesh.material_override = _reserve_paper_finish(int(PRODUCT_CATEGORIES[sku]))
    _sync_reserve_inventory_batches()

func _refresh_backroom_room() -> void:
    if backroom_slots.size()!=_active_backroom_capacity():
        return
    var slot: int = 0
    for category in range(CATEGORY_NAMES.size()):
        for sku in range(backroom_stock.size()):
            if int(PRODUCT_CATEGORIES[sku])!=category:
                continue
            for unit in range(backroom_stock[sku]):
                if slot>=backroom_slots.size():
                    break
                var cell: Node3D = backroom_slots[slot]
                cell.visible = true
                cell.set_meta("reserve_sku",sku)
                var mesh: MeshInstance3D = cell.get_node("ReservePackage").get_child(0) as MeshInstance3D
                mesh.material_override = _reserve_paper_finish(category)
                var appearance: int=0
                if sku in [1,10,16,19]:
                    var sequence: Array=textile_reserve_variants.get(str(sku),[])
                    appearance=maxi(0,int(sequence[unit])) if unit<sequence.size() else 0
                _refresh_reserve_slot_model(cell,sku,appearance)
                if sku==16:
                    var luggage: Node3D=cell.get_node_or_null("ReserveTextile_16") as Node3D
                    if luggage!=null:
                        _apply_item_condition_visual(luggage,int(_condition_sequence(condition_reserve,sku,backroom_stock[sku])[unit]))
                if sku==25:
                    var reserved: Node3D=cell.get_node_or_null("ReserveTextile_25") as Node3D
                    if reserved!=null:
                        var sequence: Array=textile_reserve_variants.get(str(sku),[])
                        var colorway: int=int(sequence[unit]) if unit<sequence.size() else 0
                        _sync_reserved_folded_variant(reserved,maxi(0,colorway))
                var storage_label: String = "BULK LOT" if sku in BACKROOM_BULK_SKUS else ("CABINET LOT" if sku in BACKROOM_CABINET_SKUS else ("BIN STORAGE" if sku in BACKROOM_BIN_SKUS else str(["TECH","HOME","KITCHEN","TEXTILES","TOYS","FURNITURE"][category])))
                if sku in [2,11]:
                    var recorded: Array=textile_reserve_variants.get(str(sku),[])
                    var style: int=maxi(0,int(recorded[unit])) if unit<recorded.size() else 0
                    cell.set_meta("lamp_reserve_style",style)
                    storage_label="HOME · L%d" % style
                elif cell.has_meta("lamp_reserve_style"):
                    cell.remove_meta("lamp_reserve_style")
                if sku in [4,13]:
                    var glaze_ledger: Array=textile_reserve_variants.get(str(sku),[])
                    var glaze: int=maxi(0,int(glaze_ledger[unit])) if unit<glaze_ledger.size() else 0
                    cell.set_meta("ceramic_reserve_style",glaze)
                    storage_label="HOME · G%d" % glaze
                elif cell.has_meta("ceramic_reserve_style"):
                    cell.remove_meta("ceramic_reserve_style")
                if sku in KITCHEN_APPEARANCE_SKUS:
                    var kitchen_ledger: Array=textile_reserve_variants.get(str(sku),[])
                    var kitchen_style: int=maxi(0,int(kitchen_ledger[unit])) if unit<kitchen_ledger.size() else 0
                    cell.set_meta("kitchen_reserve_style",kitchen_style)
                    storage_label="KITCHEN · K%d" % kitchen_style
                elif cell.has_meta("kitchen_reserve_style"):
                    cell.remove_meta("kitchen_reserve_style")
                if sku in TECH_APPEARANCE_SKUS:
                    var tech_ledger: Array=textile_reserve_variants.get(str(sku),[])
                    var tech_style: int=maxi(0,int(tech_ledger[unit])) if unit<tech_ledger.size() else 0
                    cell.set_meta("tech_reserve_style",tech_style)
                    storage_label="TECH · T%d" % tech_style
                elif cell.has_meta("tech_reserve_style"):
                    cell.remove_meta("tech_reserve_style")
                backroom_slot_labels[slot].text = "SKU %02d\n%s" % [sku+1,storage_label]
                slot+=1
    for i in range(slot,backroom_slots.size()):
        backroom_slots[i].visible = false
        backroom_slots[i].set_meta("reserve_sku",-1)
        if backroom_slots[i].has_meta("lamp_reserve_style"):
            backroom_slots[i].remove_meta("lamp_reserve_style")
        if backroom_slots[i].has_meta("ceramic_reserve_style"):
            backroom_slots[i].remove_meta("ceramic_reserve_style")
        if backroom_slots[i].has_meta("kitchen_reserve_style"):
            backroom_slots[i].remove_meta("kitchen_reserve_style")
        if backroom_slots[i].has_meta("tech_reserve_style"):
            backroom_slots[i].remove_meta("tech_reserve_style")
        _refresh_reserve_slot_model(backroom_slots[i],-1)
        backroom_slot_labels[i].text = ""
    _refresh_bulk_lots()
    _refresh_backroom_workstations()
    _sync_reserve_inventory_batches()
    if backroom_count_sign!=null:
        backroom_count_sign.text = "RESERVE %d/%d\nE / A · MANAGE" % [_backroom_total(),_active_backroom_capacity()]

func _backroom_from_collider(collider: Object) -> bool:
    return collider is StaticBody3D and str((collider as StaticBody3D).get_meta("kind","")) in ["reserve_rack","reserve_desk","reserve_bulk","reserve_receiving","reserve_cabinet","reserve_dispatch","reserve_inspection","reserve_cleaning","reserve_repair"]

func _open_world_backroom() -> void:
    if not _world_guides_available() or tutorial_active or control_practice_stage>0:
        return
    # Keep original customer-help and TAB entry semantics; this is a
    # deliberate staff-room action, not an automatic proximity purchase.
    _toggle_desk()
    if desk_ui.visible:
        desk_backroom_mode = true
        desk_backroom_preview = false
        desk_backroom_confirm_quote.clear()
        _refresh_ui()
        _focus_menu_controls(desk_ui,"",true)
        desk_backroom_button.grab_focus()

func _create_world() -> void:
    world = Node3D.new()
    world.name = "ShopEnvironment"
    add_child(world)
    ambient_motes = preload("res://scripts/shop_ambient_motes.gd").new()
    ambient_motes.name = "WindowAmbientMotes"
    world.add_child(ambient_motes)
    var environment := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = COZY_PALETTE[7]
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = COZY_PALETTE[0]
    env.ambient_light_energy = 0.82
    shop_environment = env
    environment.environment = env
    world.add_child(environment)
    var sunlight := DirectionalLight3D.new()
    sunlight.rotation_degrees = Vector3(-55, 18, 0)
    sunlight.light_color = Color("fff3dc")
    sunlight.light_energy = 0.95
    sunlight.light_specular = 0.78
    sunlight_light = sunlight
    world.add_child(sunlight)
    # Warm walnut plank floor, ivory wall panels and green display niches.
    _register_interior_surface(_box(world, Vector3(0, -0.17, 0), Vector3(17.6, 0.34, 17.6), Color("a57754"), "Floor", true), "floor_base")
    for n in range(31):
        var z_value := -8.5 + float(n) * 0.55
        var brown := Color("ad805e") if n % 4 != 0 else Color("bd8a63")
        _register_interior_surface(_box(world, Vector3(0, 0.006, z_value), Vector3(17.2, 0.014, 0.53), brown, "FloorPlank"),"floor_light" if n%4==0 else "floor_dark")
    _create_floor_plank_batches()
    _register_interior_surface(_box(world, Vector3(-8.65, 1.65, 0), Vector3(0.24, 3.3, 17.5), Color("efe8dc"), "LeftWall", true), "wall")
    _register_interior_surface(_box(world, Vector3(8.65, 1.65, 0), Vector3(0.24, 3.3, 17.5), Color("efe8dc"), "RightWall", true), "wall")
    # Preserve the wall except for a 1.50m staff doorway between shelf rows.
    _register_interior_surface(_box(world, Vector3(-3.625,1.65,-8.65),Vector3(10.25,3.3,0.24),Color("efe8dc"),"BackWallLeft",true), "wall")
    _register_interior_surface(_box(world, Vector3(5.875,1.65,-8.65),Vector3(5.75,3.3,0.24),Color("efe8dc"),"BackWallRight",true), "wall")
    _register_interior_surface(_box(world, Vector3(2.25,2.85,-8.65),Vector3(1.50,0.90,0.24),Color("efe8dc"),"BackroomLintel",true), "wall")
    _create_backroom_room()
    # Restrained matte ceiling and shallow crown trim soften the retail room.
    # Keep the architecture collision envelope and theme-controlled surfaces unchanged.
    var ceiling: Node3D=_box(world,Vector3(0,3.35,0),Vector3(17.6,0.16,17.6),Color("e3ddce"),"Ceiling")
    var ceiling_mesh: MeshInstance3D=ceiling.get_child(0) as MeshInstance3D
    var ceiling_finish: StandardMaterial3D=ceiling_mesh.material_override as StandardMaterial3D
    ceiling_finish.roughness=0.94
    ceiling_finish.metallic_specular=0.12
    var trim_group:=Node3D.new()
    trim_group.name="RetailCrownTrim"
    world.add_child(trim_group)
    var trim_finish:=StandardMaterial3D.new()
    trim_finish.albedo_color=Color("bba88b")
    trim_finish.roughness=0.90
    trim_finish.metallic_specular=0.18
    for side in [-1.0,1.0]:
        var trim: Node3D=_box(trim_group,Vector3(side*8.48,3.12,0),Vector3(0.10,0.13,17.0),trim_finish.albedo_color,"SideCrownTrim")
        (trim.get_child(0) as MeshInstance3D).material_override=trim_finish
    var back_trim: Node3D=_box(trim_group,Vector3(0,3.12,-8.48),Vector3(16.86,0.13,0.10),trim_finish.albedo_color,"BackCrownTrim")
    (back_trim.get_child(0) as MeshInstance3D).material_override=trim_finish
    for n in range(3):
        _register_interior_surface(_box(world, Vector3(-7.6, 1.75, -5.8 + float(n) * 5.3), Vector3(0.08, 2.75, 3.6), Color("82917b"), "GreenInset"), "inset")
    _create_retail_inset_frames(trim_finish)
    _box(world, Vector3(0, 2.65, -8.45), Vector3(6.5, 0.65, 0.05), Color("25302c"), "BackFeature")
    _register_interior_surface(_box(world, Vector3(-6.7, 1.65, 8.64), Vector3(3.9, 3.3, 0.16), Color("efe8dc"), "FrontWallLeft", true), "wall")
    _register_interior_surface(_box(world, Vector3(6.7, 1.65, 8.64), Vector3(3.9, 3.3, 0.16), Color("efe8dc"), "FrontWallRight", true), "wall")
    # Keep the two existing transparent panes and their original weather
    # material fallbacks. Only the shared visual surface shader is new.
    storefront_glass_material = ShaderMaterial.new()
    storefront_glass_material.shader = preload("res://scripts/storefront_glass.gdshader")
    storefront_glass_material.set_shader_parameter("edge_strength", 0.06)
    storefront_glass_material.set_shader_parameter("pane_half_extent",Vector2(0.65,1.45))
    storefront_glass_material.set_shader_parameter("side_pane",false)
    storefront_glass_material.set_shader_parameter("fresnel_strength",0.05)
    storefront_glass_material.set_shader_parameter("glass_roughness",0.16)
    storefront_glass_material.set_shader_parameter("alpha_limit",0.42)
    storefront_glass_material.set_shader_parameter("reflection_strength",0.0)
    for x_coord in [-4.4, 4.4]:
        var pane := _box(world, Vector3(x_coord, 1.7, 8.59), Vector3(1.3, 2.9, 0.09), Color("afd5d5"), "Window")
        var mesh: MeshInstance3D = pane.get_child(0) as MeshInstance3D
        var mat := StandardMaterial3D.new()
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color = Color(0.55, 0.79, 0.79, 0.24)
        mat.roughness = 0.16
        weather_window_materials.append(mat)
        storefront_window_meshes.append(mesh)
        mesh.material_override = mat if high_contrast else storefront_glass_material
    _box(world, Vector3(0, 2.65, 8.62), Vector3(3.2, 0.55, 0.14), Color("25302c"), "ShopSign")
    var store_sign := Label3D.new()
    store_sign.name = "StorefrontName"
    store_sign.text = "LITTLE RESALE SHOP"
    store_sign.position = Vector3(0.0, 2.66, 8.77)
    store_sign.font_size = 42
    store_sign.pixel_size = 0.005
    store_sign.modulate = Color("f7e8c9")
    store_sign.outline_size = 0
    world.add_child(store_sign)
    var entrance_mat: Node3D=_box(world, Vector3(0, 0.01, 6.5), Vector3(2.4, 0.05, 1.4), COZY_PALETTE[4], "EntranceMat")
    accessory_mat_material=(entrance_mat.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
    accessory_mat_original=accessory_mat_material.albedo_color
    accessory_stripe_material=StandardMaterial3D.new()
    accessory_stripe_material.roughness=0.78
    for z in [-0.58,-0.47,0.47,0.58]:
        var stripe: Node3D=_box(entrance_mat,Vector3(0,0.027,z),Vector3(2.22,0.002,0.035),Color("d7c6a4"),"MatBorder")
        (stripe.get_child(0) as MeshInstance3D).material_override=accessory_stripe_material
        stripe.visible=false
        accessory_stripes.append(stripe)
    # Warm shop accents: saturated colors live on small decor, not text panels.
    # Placed out of the aisles, never in the player's or shopper's path.
    for accent in [
        {"p":Vector3(-8.42, 2.75, -5.8), "s":Vector3(0.08, 0.30, 2.4), "c":2},
        {"p":Vector3(-8.42, 2.75, -0.5), "s":Vector3(0.08, 0.30, 2.4), "c":10},
        {"p":Vector3(-8.42, 2.75, 4.8), "s":Vector3(0.08, 0.30, 2.4), "c":15},
        {"p":Vector3(8.41, 2.86, -5.0), "s":Vector3(0.08, 0.20, 3.0), "c":13},
        {"p":Vector3(8.41, 2.86, 0.0), "s":Vector3(0.08, 0.20, 3.0), "c":12},
        {"p":Vector3(8.41, 2.86, 5.0), "s":Vector3(0.08, 0.20, 3.0), "c":6}
    ]:
        var accent_node: Node3D=_box(world, accent["p"], accent["s"], COZY_PALETTE[accent["c"]], "ColourAccent")
        var accent_mat: StandardMaterial3D=(accent_node.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
        accessory_accent_materials.append(accent_mat)
        accessory_accent_originals.append(accent_mat.albedo_color)
    # A static wayfinding arrow: appears only during the first lesson.
    tutorial_world_arrow = Label3D.new()
    tutorial_world_arrow.name = "TutorialCounterArrow"
    tutorial_world_arrow.text = "▼  TAB"
    tutorial_world_arrow.position = Vector3(4.0, 2.73, 5.25)
    tutorial_world_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    tutorial_world_arrow.font_size = 64
    tutorial_world_arrow.pixel_size = 0.005
    tutorial_world_arrow.modulate = COZY_PALETTE[13]
    tutorial_world_arrow.no_depth_test = true
    tutorial_world_arrow.visible = false
    world.add_child(tutorial_world_arrow)
    _box(world, Vector3(0, 3.0, 8.7), Vector3(0.12, 0.6, 0.28), COZY_PALETTE[3], "SignHighlight")
    # Lower the retail-only lamp budget after the captured ceiling hotspot review.
    # Preserve positions, ranges, attenuation and accessibility multipliers.
    _make_light(Vector3(-4.7, 3.02, -3.0), 1.05, 10.4)
    _make_light(Vector3(4.7, 3.02, 1.8), 1.05, 10.4)
    _make_light(Vector3(0, 3.02, 5.0), 0.88, 10.4)
    var checkout_counter: Node3D = _box(world, Vector3(4.0, 0.68, 5.3), Vector3(3.2, 1.3, 1.25), Color("8b634b"), "CashRegisterCounter", true)
    checkout_counter.set_meta("kind", "desk")
    # In-world access to the same management screen; TAB remains an accessibility shortcut.
    var counter_sign := Label3D.new()
    counter_sign.name = "CounterInteractHint"
    counter_sign.text = "[E]  $  SHOP DESK"
    counter_sign.position = Vector3(4.0, 2.08, 5.3)
    counter_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    counter_sign.font_size = 36
    counter_sign.pixel_size = 0.005
    counter_sign.modulate = Color("f4e5c8")
    world.add_child(counter_sign)
    _box(world, Vector3(4.0, 1.38, 5.3), Vector3(3.33, 0.13, 1.36), Color("f0e5d2"), "CounterTop")
    _model(world, "computerScreen", Vector3(4.2, 1.51, 5.15), 1.5)
    _create_counter_botanical_accent()
    _model(world, "pottedPlant", Vector3(5.1, 0, 3.0), 1.65)
    _create_furniture_showroom()
    # v0.14.4: reuse already bundled Kenney CC0 props for a lived-in resale shop.
    # Visual-only dressings are kept near walls, away from the central customer aisle.
    _model(world, "bookcaseOpen", Vector3(-7.95, 0.0, -8.03), 1.9)
    _model(world, "cardboardBoxClosed", Vector3(7.55, 0.0, -7.85), 3.0)
    var decor_desk: Node3D = _model(world, "desk", Vector3(-7.90, 0.0, 6.05), 1.7)
    var original_entry_plant: Node3D = _model(world, "plantSmall1", Vector3(7.85, 0.0, 7.10), 4.2)
    _create_licensed_furnishing_accents(decor_desk, original_entry_plant)
    # v0.14.5: imported CC0 FBX visual props; non-colliding and guarded against import failure.
    _third_party_decoration(world, "res://assets/third_party/homely_house/bench_A.fbx", Vector3(-5.8, 0.0, 11.3), 1.3) # 商店外长椅
    _third_party_decoration(world, "res://assets/third_party/homely_house/doormat.fbx", Vector3(0.0, 0.05, 9.1), 1.4) # 商店门垫
    _third_party_decoration(world, "res://assets/third_party/homely_house/mailbox.fbx", Vector3(6.8, 0.03, 11.0), 1.3) # 店外邮筒
    _third_party_decoration(world, "res://assets/third_party/homely_house/package.fbx", Vector3(7.5, 0.06, -6.4), 1.4) # 店内货物纸包
    _third_party_decoration(world, "res://assets/third_party/pretty_park/bush.fbx", Vector3(7.5, 0.0, 13.0), 1.6) # 街边绿植
    _third_party_decoration(world, "res://assets/third_party/pretty_park/flower_A.fbx", Vector3(-7.5, 0.0, 12.4), 1.4) # 街边花卉
    # TR-16 measured obstruction: the uncalibrated imported crate extended
    # to x=5.8 and crossed the actual furniture/coffee display. Keep the
    # same verified model, but fit its real AABB behind the retail frontage.
    _create_bounded_receiving_crate()
    # v0.14.6: new CC0 Kenney glTF/GLB visual pass (not sellable items).
    # Every position is provisional until a native engine screenshot and collision pass.
    _third_party_decoration(world, "res://assets/third_party_kenney/mini_arcade/cash-register.glb", Vector3(3.0, 1.50, 5.08), 1.0)
    _third_party_decoration(world, "res://assets/third_party_kenney/city_suburban/planter.glb", Vector3(-4.0, 0.01, 10.75), 1.0)
    _third_party_decoration(world, "res://assets/third_party_kenney/city_suburban/planter.glb", Vector3(4.0, 0.01, 10.75), 1.0)
    _third_party_decoration(world, "res://assets/third_party_kenney/factory/box-small.glb", Vector3(7.25, 0.01, -7.15), 1.0)
    _third_party_decoration(world, "res://assets/third_party_kenney/prototype/crate.glb", Vector3(-6.9, 0.01, -7.2), 0.85)
    _third_party_decoration(world, "res://assets/third_party_kenney/building/column-thin.glb", Vector3(-5.80, 0.03, 8.77), 1.2)
    _third_party_decoration(world, "res://assets/third_party_kenney/building/column-thin.glb", Vector3(5.80, 0.03, 8.77), 1.2)
    # v0.14.7: curated CC0 resale-shop set dressing. Decorative only; no gameplay collisions.
    # Nine display slots persist, with a 27-SKU catalogue added in v0.15.3.
    _create_mannequin_display(world)
    _third_party_decoration(world, "res://assets/curated_v0147/mini_shop/shopping-basket.glb", Vector3(-4.0, 0.02, 5.5), 0.85)
    _create_receiving_rack()
    # Existing hand-truck model is now used by the reserve dispatch fixture.
    _third_party_decoration(world, "res://assets/curated_v0147/furniture/coatRackStanding.glb", Vector3(-7.65, 0.02, 2.85), 2.2)
    # v0.15.0: single storefront canopy; no game logic attached to decoration.
    _third_party_decoration(world, "res://assets/selected_v015/urban/detail-awning-wide.glb", Vector3(0.0, 2.93, 8.88), 2.3)
    # Outdoor reference: sidewalk and trees are original primitive geometry.
    var sidewalk: Node3D = _box(world, Vector3(0, -0.25, 12.7), Vector3(19, 0.36, 6.0), Color("c6beb0"), "Sidewalk", true)
    for child in sidewalk.get_children():
        if child is MeshInstance3D:
            weather_sidewalk_mesh = child as MeshInstance3D
            weather_sidewalk_material = child.material_override as StandardMaterial3D
    weather_sidewalk_shader = ShaderMaterial.new()
    weather_sidewalk_shader.shader = preload("res://scripts/weather_sidewalk.gdshader")
    _sync_weather_sidewalk(false)
    _create_weather_puddles()
    _box(world, Vector3(0, -0.35, 17), Vector3(28, 0.25, 4.7), Color("59605e"), "Road")
    for xpos in [-8.0, 8.0]:
        _box(world, Vector3(xpos, 1.5, 13.8), Vector3(0.23, 3.0, 0.23), Color("7c624b"), "StreetTree")
        for off in [-0.55,0,0.55]:
            _sphere(world, Vector3(xpos+off, 3.2, 13.8), 0.85, COZY_PALETTE[6])
    _create_shelves()
    _create_retail_finish_board()
    _create_interior_finish_controls()
    _create_sorting_display()
    _create_community_note_board()
    _create_shop_personality()
    _update_display_decor()

# DEV147: reuse the already registered CC0 GLBs, independent from stock.
# Fit actual imported bounds, preserve source transforms, and keep every
# floor-standing addition within the previous entrance plant's envelope.
func _fit_licensed_furnishing(parent: Node3D, decor_id: String, category: String, scene: PackedScene, centre: Vector3, limits: Vector3) -> Node3D:
    var anchor := Node3D.new()
    anchor.name = decor_id
    var visual: Node3D = scene.instantiate() as Node3D
    if visual == null:
        anchor.free()
        return null
    anchor.add_child(visual)
    var bounds: AABB = _preview_mesh_bounds(visual, visual.transform)
    if bounds.size.x <= 0.001 or bounds.size.y <= 0.001 or bounds.size.z <= 0.001 or _stock_visual_has_collision(anchor) or not anchor.find_children("*", "Light3D", true, false).is_empty():
        anchor.free()
        return null
    var factor: float = minf(limits.x / bounds.size.x, minf(limits.y / bounds.size.y, limits.z / bounds.size.z))
    if factor <= 0.0:
        anchor.free()
        return null
    var model_centre: Vector3 = bounds.get_center()
    anchor.scale = Vector3.ONE * factor
    anchor.position = centre - Vector3(model_centre.x, bounds.position.y, model_centre.z) * factor
    anchor.set_meta("decor_id", decor_id)
    anchor.set_meta("decor_category", category)
    anchor.set_meta("decor_source", scene.resource_path)
    anchor.set_meta("decor_envelope", AABB(centre - Vector3(limits.x * 0.5, 0, limits.z * 0.5), limits))
    parent.add_child(anchor)
    return anchor

# MAT-D01: one surface profile for fixed, catalogue and staged decor.
# Keep the original imported material and all unrelated instances untouched.
func _decor_profile_material(source: StandardMaterial3D, color: Color) -> StandardMaterial3D:
    if source == null:
        return null
    var local: StandardMaterial3D = source.duplicate() as StandardMaterial3D
    if local == null or local == source:
        return null
    local.albedo_color = color
    local.roughness = 0.94
    local.emission_enabled = false
    return local

# Canonical catalogue palette, not a caller-supplied arbitrary color.
# Empty profiles are deliberately a no-op; decoration is not sale stock.
func _apply_decor_instance_palette(anchor: Node3D, id: String) -> bool:
    if not is_instance_valid(anchor):
        return false
    var entry: Dictionary = RenovationCatalog.lookup(id)
    if entry.is_empty():
        return false
    var palette: Array = entry["palette"]
    if palette.is_empty():
        return true
    if not id in ["DeskLamp", "EntryPlantStand", "EntryPlant"] or palette.size() != 2:
        return false
    var colors: Array[Color] = []
    for value in palette:
        colors.append(Color(str(value)))
    return _polish_licensed_furnishing(anchor, colors)

# DEV147 visual polish: two verified GLB primitives per model. Use local
# surface overrides for fixed/staged world furnishings, not saleable copies.
func _polish_licensed_furnishing(anchor: Node3D, colors: Array[Color]) -> bool:
    var meshes := anchor.find_children("*", "MeshInstance3D", true, false)
    if meshes.size() != 1 or colors.size() != 2:
        return false
    var visual: MeshInstance3D = meshes[0] as MeshInstance3D
    if visual.mesh == null or visual.mesh.get_surface_count() != colors.size():
        return false
    var locals: Array[StandardMaterial3D] = []
    for surface in range(colors.size()):
        var source: StandardMaterial3D = visual.get_active_material(surface) as StandardMaterial3D
        if source == null:
            return false
        var local: StandardMaterial3D = _decor_profile_material(source, colors[surface])
        if local == null:
            return false
        locals.append(local)
    for surface in range(locals.size()):
        visual.set_surface_override_material(surface, locals[surface])
    anchor.set_meta("decor_polish", true)
    return true

func _create_licensed_furnishing_accents(desk: Node3D, original_plant: Node3D) -> void:
    if world.has_node("LicensedFurnishingAccents"):
        return
    var desk_bounds: AABB = _preview_mesh_bounds(desk, desk.transform)
    var original_bounds: AABB = _preview_mesh_bounds(original_plant, original_plant.transform)
    if desk_bounds.size.x < 0.2 or desk_bounds.size.z < 0.2 or original_bounds.size.x < 0.1 or original_bounds.size.z < 0.1 or original_bounds.size.y < 0.2:
        return
    var group := Node3D.new()
    group.name = "LicensedFurnishingAccents"
    world.add_child(group)
    var desk_centre: Vector3 = desk_bounds.get_center()
    var desk_top: float = desk_bounds.end.y + 0.003
    var lamp: Node3D = _fit_licensed_furnishing(group, "DeskLamp", "lighting", preload("res://assets/expanded_v0153/lampSquareTable.glb"), Vector3(desk_bounds.position.x + desk_bounds.size.x * 0.25, desk_top, desk_centre.z), Vector3(desk_bounds.size.x * 0.25, 0.32, desk_bounds.size.z * 0.60))
    var books: Node3D = _fit_licensed_furnishing(group, "DeskBooks", "tabletop", preload("res://assets/models/books.glb"), Vector3(desk_bounds.position.x + desk_bounds.size.x * 0.72, desk_top, desk_centre.z), Vector3(desk_bounds.size.x * 0.30, 0.17, desk_bounds.size.z * 0.60))
    var plant_centre: Vector3 = original_bounds.get_center()
    var stand: Node3D = _fit_licensed_furnishing(group, "EntryPlantStand", "furniture", preload("res://assets/expanded_v0153/sideTable.glb"), Vector3(plant_centre.x, original_bounds.position.y, plant_centre.z), Vector3(original_bounds.size.x * 0.96, original_bounds.size.y * 0.60, original_bounds.size.z * 0.96))
    if lamp == null or books == null or stand == null:
        group.free()
        return
    var stand_bounds: AABB = _preview_mesh_bounds(stand, stand.transform)
    var remaining_height: float = original_bounds.end.y - stand_bounds.end.y - 0.003
    var plant: Node3D = _fit_licensed_furnishing(group, "EntryPlant", "greenery", preload("res://assets/expanded_v0153/plantSmall2.glb"), Vector3(plant_centre.x, stand_bounds.end.y + 0.003, plant_centre.z), Vector3(stand_bounds.size.x * 0.72, remaining_height, stand_bounds.size.z * 0.72))
    if plant == null:
        group.free()
        return
    # GLB primitive order checked against the registered source binaries:
    # lamp shade/metal; stand wood/default; plant pot/foliage.
    # Muted amber, bronze and walnut separate the silhouettes from pale walls
    # and warm flooring, without adding lights, geometry or collision.
    if not _apply_decor_instance_palette(lamp, "DeskLamp") or not _apply_decor_instance_palette(stand, "EntryPlantStand") or not _apply_decor_instance_palette(plant, "EntryPlant"):
        group.free()
        return
    group.set_meta("entry_original_envelope", original_bounds)
    group.set_meta("desk_original_envelope", desk_bounds)
    # Only remove the previous decorative instance after the bounded
    # replacement is fully constructed. No stock, cash or save writes.
    original_plant.free()

# Small permanent architectural details, independent of saleable stock and
# earned upgrades. All geometry stays on existing walls/window planes.
# DEV147: exact CC0 model from the owner's uploaded Furniture Kit.
# Static counter decoration, separate from products, saves and interaction.
func _create_counter_botanical_accent() -> void:
    if world.has_node("CounterBotanicalAccent"):
        return
    var anchor := Node3D.new()
    anchor.name = "CounterBotanicalAccent"
    anchor.position = Vector3(5.31,1.445,5.60)
    anchor.set_meta("decor_source","Kenney Furniture Kit 2.0 / plantSmall3")
    world.add_child(anchor)
    var plant: Node3D = preload("res://assets/models/plantSmall3.glb").instantiate() as Node3D
    anchor.add_child(plant)
    # Preserve the source transform on the imported scene root.
    anchor.scale = Vector3.ONE * 1.7
    # GLB primitive order: pot (wood), foliage (plant). Duplicate once for
    # this placed decoration; never mutate the shared imported resource.
    for node in anchor.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.mesh==null or mesh.mesh.get_surface_count()!=2:
            continue
        for surface in range(2):
            var source: StandardMaterial3D=mesh.get_active_material(surface) as StandardMaterial3D
            if source==null:
                continue
            var local: StandardMaterial3D=source.duplicate() as StandardMaterial3D
            counter_botanical_originals.append(source.albedo_color)
            counter_botanical_materials.append(local)
            mesh.set_surface_override_material(surface,local)
    _sync_counter_botanical_finish(interior_accessory_index)

func _sync_counter_botanical_finish(style: int) -> void:
    if counter_botanical_materials.size()!=2 or counter_botanical_originals.size()!=2:
        return
    # Match the existing accessory themes without adding geometry or lights.
    var pot: Array[Color]=[counter_botanical_originals[0],Color("a68b68"),Color("9b6b57"),Color("b6a995")]
    var leaves: Array[Color]=[counter_botanical_originals[1],Color("668f67"),Color("637c5b"),Color("749997")]
    var selected: int=clampi(style,0,3)
    counter_botanical_materials[0].albedo_color=pot[selected]
    counter_botanical_materials[1].albedo_color=leaves[selected]

func _create_shop_personality() -> void:
    if world.has_node("ShopPersonality"):
        return
    var decor := Node3D.new()
    decor.name = "ShopPersonality"
    world.add_child(decor)
    storefront_metal_material = ShaderMaterial.new()
    storefront_metal_material.shader = preload("res://scripts/storefront_metal.gdshader")
    storefront_metal_material.set_shader_parameter("brass_color", Color("bea16e"))
    storefront_metal_plain = StandardMaterial3D.new()
    storefront_metal_plain.albedo_color = Color("bea16e")
    storefront_metal_plain.roughness = 0.78
    for i in range(2):
        var frame := Node3D.new()
        frame.name = "WindowFrame%d" % (i + 1)
        frame.position = Vector3(-4.4 if i == 0 else 4.4, 1.7, 8.53)
        decor.add_child(frame)
        for x in [-0.60, 0.60]:
            _box(frame, Vector3(x, 0, 0), Vector3(0.10, 2.90, 0.10), Color("a78361"), "SideTrim")
        for y in [-1.40, 1.40]:
            _box(frame, Vector3(0, y, 0), Vector3(1.30, 0.10, 0.10), Color("a78361"), "EndTrim")
        var mullion: Node3D = _box(frame, Vector3.ZERO, Vector3(1.20, 0.055, 0.07), Color("bea16e"), "Mullion")
        var metal_mesh: MeshInstance3D = mullion.get_child(0) as MeshInstance3D
        storefront_metal_meshes.append(metal_mesh)
        metal_mesh.material_override = storefront_metal_plain if high_contrast else storefront_metal_material
    # Leave the central back-wall upgrade plaques and shelf labels alone.
    for i in range(2):
        var poster := Node3D.new()
        poster.name = "ShopPoster%d" % (i + 1)
        poster.position = Vector3(-6.80 if i == 0 else 6.80, 2.42, -8.43)
        decor.add_child(poster)
        var frame: Node3D=_box(poster, Vector3.ZERO, Vector3(1.42, 0.82, 0.07), Color("896548"), "WoodFrame")
        var paper: Node3D=_box(poster, Vector3(0, 0, 0.045), Vector3(1.28, 0.68, 0.025), Color("f1e4c9"), "Paper")
        accessory_poster_frames.append((frame.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D)
        accessory_poster_papers.append((paper.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D)
        var line := Label3D.new()
        line.name = "DecorativeMessage"
        line.text = "OLD THINGS\nNEW DAYS" if i == 0 else "THANK YOU\nFOR SHOPPING SMALL"
        line.position = Vector3(0, 0, 0.065)
        line.font_size = 30
        line.pixel_size = 0.0032
        line.modulate = Color("405746")
        line.outline_size = 0
        poster.add_child(line)
        accessory_poster_labels.append(line)
        _create_accessory_paper_rule(poster)
        _create_accessory_poster_motifs(poster)
    _sync_accessory_finish()

# DEV146/147: original inked inset rule and four inner corner flourishes in ONE shared mesh.
# It sits on the paper, behind the label plane. No collision/light nodes,
# no per-style allocations and no changes to the original wall fixtures.
func _create_accessory_paper_rule(poster: Node3D) -> void:
    if accessory_poster_rule_mesh == null:
        var surface := SurfaceTool.new()
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)
        var strips: Array[Rect2] = [
            Rect2(-0.58, 0.264, 1.16, 0.012),
            Rect2(-0.58, -0.276, 1.16, 0.012),
            Rect2(-0.58, -0.264, 0.012, 0.528),
            Rect2(0.568, -0.264, 0.012, 0.528),
            # DEV147: paired corner strokes inside the rule, clear of the central text.
            Rect2(-0.548, 0.234, 0.074, 0.012),
            Rect2(-0.548, 0.172, 0.012, 0.062),
            Rect2(0.474, 0.234, 0.074, 0.012),
            Rect2(0.536, 0.172, 0.012, 0.062),
            Rect2(-0.548, -0.246, 0.074, 0.012),
            Rect2(-0.548, -0.234, 0.012, 0.062),
            Rect2(0.474, -0.246, 0.074, 0.012),
            Rect2(0.536, -0.234, 0.012, 0.062)
        ]
        for strip in strips:
            var a := Vector3(strip.position.x, strip.position.y, 0.0)
            var b := Vector3(strip.end.x, strip.position.y, 0.0)
            var c := Vector3(strip.end.x, strip.end.y, 0.0)
            var d := Vector3(strip.position.x, strip.end.y, 0.0)
            for vertex in [a,c,b,a,d,c]:
                surface.set_normal(Vector3(0,0,1))
                surface.add_vertex(vertex)
        accessory_poster_rule_mesh = surface.commit()
        accessory_poster_rule_material = StandardMaterial3D.new()
        accessory_poster_rule_material.roughness = 0.90
        accessory_poster_rule_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    var rule := MeshInstance3D.new()
    rule.name = "PaperRule"
    rule.mesh = accessory_poster_rule_mesh
    rule.material_override = accessory_poster_rule_material
    rule.position.z = 0.061
    rule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    poster.add_child(rule)

# Original procedural ornament geometry on the poster frame corners.
# All three designs are allocated once; switching style changes visibility only.
func _create_accessory_poster_motifs(poster: Node3D) -> void:
    if accessory_motif_material==null:
        accessory_motif_material=StandardMaterial3D.new()
        accessory_motif_material.roughness=0.84
    for style in [1,2,3]:
        var group:=Node3D.new()
        group.name="PosterOrnament%d" % style
        group.set_meta("accessory_style",style)
        poster.add_child(group)
        group.visible=false
        accessory_motif_groups.append(group)
        for corner in [-1,1]:
            var centre:=Vector3(float(corner)*0.56,float(corner)*0.365,0.046)
            for part in range(3):
                var offset: float=float(part-1)
                var size:=Vector3(0.026,0.063,0.012)
                var pos:=centre+Vector3(offset*0.043,0,0)
                var angle: float=0.0
                match style:
                    1:
                        # Three leaf-like strokes.
                        angle=offset*0.58
                    2:
                        # Stepped Art Deco fan.
                        size=Vector3(0.023,0.035 if part!=1 else 0.073,0.012)
                    3:
                        # Three small diagonal wave strokes.
                        size=Vector3(0.049,0.018,0.012)
                        angle=0.35 if part!=1 else -0.35
                var detail: Node3D=_box(group,pos,size,Color.WHITE,"Ornament")
                detail.rotation.z=angle
                (detail.get_child(0) as MeshInstance3D).material_override=accessory_motif_material

# A small visual index of the existing backroom inventory, not extra sellable stock.
# Mount against the interior front wall, outside the customer routes.
func _create_sorting_display() -> void:
    var rack := Node3D.new()
    rack.name = "CommunitySortingDisplay"
    rack.position = Vector3(6.7, 1.30, 8.10)
    world.add_child(rack)
    _box(rack, Vector3(0, 0.30, 0.18), Vector3(2.10, 1.23, 0.08), Color("557363"), "SortingBack")
    for y in [-0.30, 0.28, 0.86]:
        _box(rack, Vector3(0, y, 0), Vector3(2.10, 0.08, 0.54), Color("bea16e"), "SortingShelf")
    for x in [-1.02, 1.02]:
        _box(rack, Vector3(x, 0.28, 0), Vector3(0.08, 1.20, 0.54), Color("82917b"), "SortingSide")
    for i in range(8):
        var x: float = -0.72 + float(i % 4) * 0.48
        var y: float = -0.05 if i < 4 else 0.53
        var parcel: Node3D = _box(rack, Vector3(x, y, -0.03), Vector3(0.40, 0.40, 0.40), Color("c6a47c"), "StoredBox_%d" % (i + 1))
        _box(parcel, Vector3(0, 0, -0.203), Vector3(0.065, 0.40, 0.006), Color("f0dfbd"), "PaperTape")
        _box(parcel, Vector3(0, 0.203, 0), Vector3(0.065, 0.006, 0.40), Color("f0dfbd"), "PaperTapeTop")
        parcel.visible = false
        sorting_display_boxes.append(parcel)
    sorting_display_sign = Label3D.new()
    sorting_display_sign.name = "SortingCount"
    sorting_display_sign.position = Vector3(0, 1.06, -0.12)
    sorting_display_sign.rotation.y = PI
    sorting_display_sign.font_size = 36
    sorting_display_sign.pixel_size = 0.004
    sorting_display_sign.modulate = Color("f5e7c9")
    sorting_display_sign.outline_size = 6
    rack.add_child(sorting_display_sign)
    _refresh_sorting_display(0, false)

# A small permanent corkboard on the interior front wall. Earned cards
# derive from recorded assisted purchases, not random events or new currency.
func _create_community_note_board() -> void:
    var board := Node3D.new()
    board.name = "CommunityThankYouBoard"
    community_note_board = board
    board.position = Vector3(-6.7, 2.25, 8.38)
    board.rotation.y = PI
    world.add_child(board)
    _box(board, Vector3.ZERO, Vector3(2.52, 0.98, 0.08), Color("896548"), "WoodFrame")
    _box(board, Vector3(0, 0, 0.05), Vector3(2.38, 0.84, 0.035), Color("bb9b75"), "Cork")
    var heading := Label3D.new()
    heading.text = "NEIGHBOUR NOTES"
    heading.position = Vector3(0, 0.30, 0.078)
    heading.font_size = 32
    heading.pixel_size = 0.004
    heading.modulate = Color("392f26")
    heading.outline_size = 0
    board.add_child(heading)
    for i in range(COMMUNITY_NOTE_THRESHOLDS.size()):
        var card := Node3D.new()
        card.name = "ThanksCard%d" % COMMUNITY_NOTE_THRESHOLDS[i]
        card.position = Vector3(-0.78 + float(i) * 0.78, -0.10, 0.09)
        card.set_meta("assisted_sales_required", COMMUNITY_NOTE_THRESHOLDS[i])
        board.add_child(card)
        _box(card, Vector3.ZERO, Vector3(0.67, 0.47, 0.018), [Color("f4e6ca"), Color("d9e2ce"), Color("e9c8b3")][i], "NotePaper")
        _box(card, Vector3(0, 0.19, 0.018), Vector3(0.085, 0.065, 0.025), Color("a17b48"), "Pin")
        var note := Label3D.new()
        note.text = COMMUNITY_NOTE_TITLES[i]
        note.position = Vector3(0, -0.035, 0.023)
        note.font_size = 25
        note.pixel_size = 0.002
        note.modulate = Color("3a4539")
        note.outline_size = 0
        card.add_child(note)
        community_note_cards.append(card)
    _refresh_community_notes()

func _refresh_community_notes() -> void:
    for i in range(community_note_cards.size()):
        community_note_cards[i].visible = total_helped_sales >= int(COMMUNITY_NOTE_THRESHOLDS[i])
    if community_note_cursor >= _earned_community_note_count():
        community_note_cursor = 0

func _earned_community_note_count() -> int:
    var earned: int = 0
    for threshold in COMMUNITY_NOTE_THRESHOLDS:
        if total_helped_sales >= int(threshold):
            earned += 1
    return earned

func _can_read_community_notes() -> bool:
    if not _world_guides_available() or carrying >= 0 or community_note_board == null or player == null or camera == null:
        return false
    var direction: Vector3 = community_note_board.global_position - player.global_position
    if direction.z <= 0.0:
        return false
    direction.y = 0.0
    if direction.length_squared() > 2.5 * 2.5 or direction.length_squared() < 0.01:
        return false
    var facing: Vector3 = -camera.global_transform.basis.z
    facing.y = 0.0
    return facing.normalized().dot(direction.normalized()) >= 0.65

func _read_next_community_note() -> void:
    if not _can_read_community_notes():
        return
    var earned: int = _earned_community_note_count()
    if earned == 0:
        _message("Neighbour notes: a place for thanks from your community.")
    else:
        community_note_cursor = posmod(community_note_cursor, earned)
        _message("%s (%d/%d)\n%s" % [COMMUNITY_NOTE_TITLES[community_note_cursor], community_note_cursor + 1, earned, COMMUNITY_NOTE_MESSAGES[community_note_cursor]])
        community_note_cursor = (community_note_cursor + 1) % earned
    if spoken_ui:
        _speak_short(last_status_message, false)

func _refresh_sorting_display(count: int, pending: bool) -> void:
    sorting_display_pending = pending
    var visible_count: int = clampi(count, 0, sorting_display_boxes.size())
    for i in range(sorting_display_boxes.size()):
        sorting_display_boxes[i].visible = i < visible_count
    if sorting_display_sign != null:
        sorting_display_sign.text = ("SORT · " if pending else "STORED · ") + "%d/8" % visible_count

# A broad, camera-facing proximity target; no new physics obstacle.
# Do not interrupt stocking, another modal, or interaction from outside.
func _can_use_sorting_display() -> bool:
    if not playing or not sorting_display_pending or carrying >= 0 or secondhand_events == null or sorting_display_sign == null or player == null or camera == null:
        return false
    if desk_ui.visible or _world_ui_blocks_gameplay():
        return false
    var target: Vector3 = sorting_display_sign.global_position
    var direction: Vector3 = target - player.global_position
    if direction.z <= 0.0:
        return false
    direction.y = 0.0
    if direction.length_squared() > 2.3 * 2.3 or direction.length_squared() < 0.01:
        return false
    var facing: Vector3 = -camera.global_transform.basis.z
    facing.y = 0.0
    return facing.normalized().dot(direction.normalized()) >= 0.65

# Original static geometry, no particles, physics bodies or reflected cameras.
func _create_weather_puddles() -> void:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("819c9f")
    material.roughness = 0.72
    for location in [Vector3(-3.0, -0.064, 11.7), Vector3(2.6, -0.064, 13.1), Vector3(-6.0, -0.064, 14.2)]:
        var puddle := MeshInstance3D.new()
        puddle.name = "RainPuddle"
        var mesh := CylinderMesh.new()
        mesh.top_radius = 1.0
        mesh.bottom_radius = 1.0
        mesh.height = 0.008
        mesh.radial_segments = 24
        puddle.mesh = mesh
        puddle.material_override = material
        puddle.position = location
        puddle.scale = Vector3(0.90, 1.0, 0.34)
        puddle.visible = false
        world.add_child(puddle)
        weather_puddles.append(puddle)

func _fixture_board(body: Node3D, at: Vector3, dimensions: Vector3, label: String) -> void:
    var board: Node3D = _box(body, at, dimensions, Color("bea16e"), label)
    var mesh: MeshInstance3D = board.get_child(0) as MeshInstance3D
    # Immutable geometry sharing only: independent board nodes and per-slot
    # material overrides remain intact for interaction and decoration previews.
    if not retail_board_mesh_cache.has(dimensions):
        retail_board_mesh_cache[dimensions]=mesh.mesh
    mesh.mesh=retail_board_mesh_cache[dimensions] as Mesh
    shelf_wood_meshes.append(mesh)
    mesh.set_meta("retail_finish_slot",int(body.get_meta("item_index",-1)))
    mesh.material_override = shelf_wood_plain if high_contrast else shelf_wood_material

# Glass-sided open-front cabinet: same stock slots and interaction ray.
# The glazing stays outside the actual merchandise bounds.
func _build_collectible_case_sides(body: Node3D) -> void:
    var frame: Color = Color("6d513a")
    collectible_glass_material = ShaderMaterial.new()
    collectible_glass_material.shader = preload("res://scripts/storefront_glass.gdshader")
    collectible_glass_material.set_shader_parameter("pane_tint",Color(0.74,0.88,0.85,0.19))
    collectible_glass_material.set_shader_parameter("pane_half_extent",Vector2(0.50,0.31))
    collectible_glass_material.set_shader_parameter("side_pane",true)
    collectible_glass_material.set_shader_parameter("edge_strength",0.04)
    collectible_glass_material.set_shader_parameter("fresnel_strength",0.04)
    collectible_glass_material.set_shader_parameter("glass_roughness",0.32)
    collectible_glass_material.set_shader_parameter("alpha_limit",0.30)
    collectible_glass_material.set_shader_parameter("reflection_strength",0.0)
    for side in [-1,1]:
        var x: float = float(side)*0.995
        for z in [-0.19,0.91]:
            _box(body,Vector3(x,-0.03,z),Vector3(0.10,1.64,0.10),frame,"CollectibleSidePost")
        for y in [-0.79,-0.03,0.69]:
            _box(body,Vector3(x,y,0.36),Vector3(0.10,0.10,1.10),frame,"CollectibleSideRail")
        for y in [-0.40,0.33]:
            var pane: Node3D = _box(body,Vector3(x,y,0.36),Vector3(0.025,0.62,1.00),Color(0.74,0.88,0.85,0.19),"CollectibleSideGlass")
            var mesh: MeshInstance3D = pane.get_child(0) as MeshInstance3D
            mesh.material_override = collectible_glass_material
            mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            collectible_glass_meshes.append(mesh)
    _sync_collectible_case_glass()

func _sync_collectible_case_glass() -> void:
    for pane in collectible_glass_meshes:
        if is_instance_valid(pane):
            pane.visible = not high_contrast

# Share the bench finish without overriding imported merchandise.
func _retail_fixture_panel(body: Node3D, at: Vector3, dimensions: Vector3, tint: Color, label: String, profile: String) -> void:
    var panel: Node3D = _box(body,at,dimensions,tint,label)
    if profile=="tech_bench":
        var mesh: MeshInstance3D = panel.get_child(0) as MeshInstance3D
        mesh.material_override = retail_tech_plain if high_contrast else retail_tech_painted
        retail_tech_panels.append(mesh)

func _build_retail_fixture(body: Node3D, profile: String) -> void:
    body.set_meta("fixture_profile", profile)
    var finish: Color = Color("8e7154")
    if profile == "tech_bench":
        finish = Color("465e59")
    elif profile == "textile_counter":
        finish = Color("a17d66")
    elif profile == "open_display":
        finish = Color("756c5b")
    # Preserve both stock support surfaces and the existing interaction body.
    # Open-top fixtures replace the overhead board with a rear sign header.
    # Model support, price strips and merchandise use the same cell datum.
    var lower_y: float = _fixture_cell_layout(profile,3).y-0.045
    var upper_y: float = _fixture_cell_layout(profile,0).y-0.045
    _fixture_board(body, Vector3(0,lower_y,0.45), Vector3(1.91,0.09,1.04),"ShelfBoardLower")
    _fixture_board(body, Vector3(0,upper_y,0.45), Vector3(1.91,0.09,1.04),"ShelfBoardUpper")
    if profile in ["bookcase","collectibles_case"]:
        _box(body, Vector3(0,0,-0.29), Vector3(2.06,1.86,0.15),finish,"ShelfBack")
        if profile == "collectibles_case":
            _build_collectible_case_sides(body)
        else:
            for x in [-0.995,0.995]:
                _box(body, Vector3(x,0,0.35),Vector3(0.10,1.86,1.04),finish,"BookcaseSide")
        _fixture_board(body,Vector3(0,0.63,0.45),Vector3(1.91,0.09,1.04),"ShelfBoardTop")
    else:
        _retail_fixture_panel(body,Vector3(0,-0.46,-0.20),Vector3(2.06,0.96,0.23),finish,"CounterBack",profile)
        for x in [-0.995,0.995]:
            _retail_fixture_panel(body,Vector3(x,-0.46,0.43),Vector3(0.10,0.96,0.90),finish,"CounterLeg",profile)
        # Rear uprights physically support the header, outside merchandise space.
        for x in [-0.91,0.91]:
            _retail_fixture_panel(body,Vector3(x,0.58,-0.26),Vector3(0.09,1.24,0.12),finish,"HeaderUpright",profile)
        _fixture_board(body,Vector3(0,1.02,-0.26),Vector3(1.91,0.38,0.09),"ShelfRearHeader")
        if profile == "textile_counter":
            _box(body,Vector3(0,-0.83,0.45),Vector3(1.91,0.20,0.91),finish,"TextilePlinth")
        elif profile == "tech_bench":
            _retail_fixture_panel(body,Vector3(0,-0.83,0.45),Vector3(1.91,0.20,0.91),finish,"BenchPlinth",profile)
    # A narrow fascia is attached to the fixture instead of floating above it.
    if profile in ["bookcase","collectibles_case"]:
        _box(body,Vector3(0,0.79,0.47),Vector3(1.91,0.23,0.08),Color("25302c"),"ShelfSignBacking")
    else:
        _box(body,Vector3(0,1.02,-0.20),Vector3(1.86,0.32,0.04),Color("25302c"),"ShelfSignBacking")

# The original CC0 rack is a single mesh: four frame components and
# three pairs of disconnected garment/hanger components. Split once at
# scene construction; original imported UVs, normals and material survive.
func _rack_root(parents: Array[int], i: int) -> int:
    while parents[i] != i:
        i = parents[i]
    return i

func _rack_subset(source: Array, indices: PackedInt32Array, material: Material) -> ArrayMesh:
    var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
    var arrays: Array = source.duplicate()
    arrays[Mesh.ARRAY_INDEX] = indices
    var result := ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    result.surface_set_material(0, material)
    var bounds := AABB(vertices[indices[0]], Vector3.ZERO)
    for i in indices:
        bounds = bounds.expand(vertices[i])
    result.custom_aabb = bounds
    return result

# The imported palette atlas assigns each audited triangle to a color column.
# Keep every index and source vertex; split only the material assignment.
func _partition_atlas_textile(mesh: Mesh, cloth_columns: Array) -> ArrayMesh:
    if mesh==null or mesh.get_surface_count()!=1:
        return null
    var source: Array=mesh.surface_get_arrays(0)
    var uv: PackedVector2Array=source[Mesh.ARRAY_TEX_UV]
    var indices: PackedInt32Array=source[Mesh.ARRAY_INDEX]
    if uv.is_empty() or indices.is_empty() or indices.size()%3!=0:
        return null
    var hard:=PackedInt32Array()
    var cloth:=PackedInt32Array()
    for i in range(0,indices.size(),3):
        var is_cloth: bool=false
        for column in cloth_columns:
            if absf(uv[indices[i]].x-float(column))<0.002 and absf(uv[indices[i+1]].x-float(column))<0.002 and absf(uv[indices[i+2]].x-float(column))<0.002:
                is_cloth=true
                break
        for j in range(3):
            if is_cloth:
                cloth.append(indices[i+j])
            else:
                hard.append(indices[i+j])
    if hard.is_empty() or cloth.is_empty():
        return null
    var result:=ArrayMesh.new()
    for bucket in [hard,cloth]:
        var arrays: Array=source.duplicate()
        arrays[Mesh.ARRAY_INDEX]=bucket
        result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        result.surface_set_material(result.get_surface_count()-1,mesh.surface_get_material(0))
    if mesh is ArrayMesh:
        result.custom_aabb=(mesh as ArrayMesh).custom_aabb
    return result

# Use indexed cloth vertices, not the shared full atlas mesh bounds.
# Different garment heights therefore get independent, reusable hem profiles.
func _textile_surface_bounds(mesh: Mesh, surface: int) -> AABB:
    var arrays: Array=mesh.surface_get_arrays(surface)
    var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    if vertices.is_empty():
        return AABB()
    var indices: PackedInt32Array=PackedInt32Array()
    if arrays[Mesh.ARRAY_INDEX]!=null:
        indices=arrays[Mesh.ARRAY_INDEX]
    var bounds:=AABB(vertices[0] if indices.is_empty() else vertices[indices[0]],Vector3.ZERO)
    if indices.is_empty():
        for vertex in vertices:
            bounds=bounds.expand(vertex)
    else:
        for index in indices:
            bounds=bounds.expand(vertices[index])
    return bounds

# Static garment sculpt: retain topology, atlas coordinates and hard surfaces.
# Pin shared positions even when the source has separate UV/normal vertices.
func _garment_vertex_key(p: Vector3) -> Vector3i:
    return Vector3i(roundi(p.x*100000.0),roundi(p.y*100000.0),roundi(p.z*100000.0))

func _sculpt_display_garment(instance: MeshInstance3D, style: int, on_mannequin: bool) -> void:
    var source: ArrayMesh=instance.mesh as ArrayMesh
    if source==null or source.get_surface_count()!=2:
        return
    var hard: Array=source.surface_get_arrays(0)
    var fabric: Array=source.surface_get_arrays(1)
    var hard_vertices: PackedVector3Array=hard[Mesh.ARRAY_VERTEX]
    var hard_indices: PackedInt32Array=hard[Mesh.ARRAY_INDEX]
    var vertices: PackedVector3Array=fabric[Mesh.ARRAY_VERTEX]
    var indices: PackedInt32Array=fabric[Mesh.ARRAY_INDEX]
    var normals: PackedVector3Array=fabric[Mesh.ARRAY_NORMAL]
    if indices.is_empty() or hard_indices.is_empty() or normals.size()!=vertices.size():
        return
    var pinned: Dictionary={}
    for index in hard_indices:
        pinned[_garment_vertex_key(hard_vertices[index])]=true
    var bounds: AABB=_textile_surface_bounds(source,1)
    var original: PackedVector3Array=vertices.duplicate()
    var used: Dictionary={}
    var amplitude: float=0.0035 if on_mannequin else [0.0045,0.006,0.0075][posmod(style,3)]
    var length_adjust: float=0.0 if on_mannequin else [-0.012,0.0,0.010][posmod(style,3)]
    var changed: int=0
    for index in indices:
        if used.has(index):
            continue
        used[index]=true
        var p: Vector3=original[index]
        if pinned.has(_garment_vertex_key(p)):
            continue
        var height: float=clampf((p.y-bounds.position.y)/maxf(bounds.size.y,0.001),0.0,1.0)
        var across: float=(p.x-bounds.position.x)/maxf(bounds.size.x,0.001) if on_mannequin else (p.z-bounds.position.z)/maxf(bounds.size.z,0.001)
        var drape: float=1.0-smoothstep(0.65,1.0,height)
        var fold: float=sin(across*TAU*2.0+float(style)*0.7+height*0.65)
        # Position-based displacement keeps duplicated vertices coincident.
        if on_mannequin:
            p.z+=amplitude*fold*drape
        else:
            p.x+=amplitude*fold*drape
            p.y+=length_adjust*drape*drape
        if not p.is_equal_approx(original[index]):
            changed+=1
        vertices[index]=p
    if changed==0:
        return
    # Adjust normals using local face rotation while retaining imported smoothing.
    var normal_delta:=PackedVector3Array()
    normal_delta.resize(vertices.size())
    var weights:=PackedFloat32Array()
    weights.resize(vertices.size())
    for i in range(0,indices.size(),3):
        var a: int=indices[i]
        var b: int=indices[i+1]
        var d: int=indices[i+2]
        var before: Vector3=(original[b]-original[a]).cross(original[d]-original[a])
        var after: Vector3=(vertices[b]-vertices[a]).cross(vertices[d]-vertices[a])
        if before.length_squared()<0.0000000001 or after.length_squared()<0.0000000001:
            continue
        var sign_value: float=1.0 if before.dot(normals[a]+normals[b]+normals[d])>=0.0 else -1.0
        var delta: Vector3=(after.normalized()-before.normalized())*sign_value*before.length()
        for index in [a,b,d]:
            normal_delta[index]+=delta
            weights[index]+=before.length()
    for index in used:
        if weights[index]>0.000001 and not pinned.has(_garment_vertex_key(original[index])):
            normals[index]=(normals[index]+normal_delta[index]/weights[index]).normalized()
    fabric[Mesh.ARRAY_VERTEX]=vertices
    fabric[Mesh.ARRAY_NORMAL]=normals
    # Tangent data is not used by this untextured-normal textile shader.
    var result:=ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,hard)
    result.surface_set_material(0,source.surface_get_material(0))
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,fabric)
    result.surface_set_material(1,source.surface_get_material(1))
    result.custom_aabb=_textile_surface_bounds(result,0).merge(_textile_surface_bounds(result,1))
    instance.set_meta("garment_source_mesh",source)
    instance.set_meta("garment_sculpt_style",style)
    instance.mesh=result

func _register_display_textile(mesh: MeshInstance3D, surface: int, profile: int) -> void:
    var original: StandardMaterial3D=mesh.mesh.surface_get_material(surface) as StandardMaterial3D
    if original==null:
        return
    var bounds: AABB=_textile_surface_bounds(mesh.mesh,surface)
    var key: String="%d:%d:%s:%s" % [original.get_instance_id(),profile,str(bounds.position),str(bounds.size)]
    if not display_textile_cache.has(key):
        var finish:=ShaderMaterial.new()
        finish.shader=preload("res://scripts/display_textile.gdshader")
        finish.set_shader_parameter("textile_color",original.albedo_color)
        finish.set_shader_parameter("use_palette",original.albedo_texture!=null)
        if original.albedo_texture!=null:
            finish.set_shader_parameter("palette_texture",original.albedo_texture)
        finish.set_shader_parameter("textile_profile",profile)
        finish.set_shader_parameter("detail_strength",0.07 if profile==0 else (0.06 if profile==1 else 0.10))
        finish.set_shader_parameter("surface_origin",bounds.position)
        finish.set_shader_parameter("surface_extent",bounds.size)
        finish.set_shader_parameter("seam_strength",0.11 if profile==0 else (0.12 if profile==1 else 0.08))
        finish.set_shader_parameter("crease_strength",0.07 if profile==0 else (0.045 if profile==1 else 0.04))
        finish.set_shader_parameter("patina_strength",1.0)
        display_textile_cache[key]=finish
    var finishes: Dictionary=mesh.get_meta("display_textile_finishes",{})
    finishes[surface]=display_textile_cache[key]
    mesh.set_meta("display_textile_finishes",finishes)
    if not mesh.is_in_group("display_textile_surface"):
        mesh.add_to_group("display_textile_surface")
    mesh.set_surface_override_material(surface,null if high_contrast else finishes[surface])

func _apply_imported_textile(node: Node, filename: String) -> void:
    if node is MeshInstance3D:
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.mesh!=null:
            for i in range(mesh.mesh.get_surface_count()):
                var original: Material=mesh.mesh.surface_get_material(i)
                if original!=null and original.resource_name.to_lower() in ["carpet","carpetdarker"]:
                    _register_display_textile(mesh,i,1 if filename=="expanded/pillow" else 2)
    for child in node.get_children():
        _apply_imported_textile(child,filename)

# Clone only the finished material, never imported geometry or the source atlas.
# Fixed ordinal assortment stays stable through repricing and old-save rebuilds.
# A rolled presentation represents exactly one existing Round Rug SKU.
# Kept within the normal fitting pipeline; no additional merchandise nodes.
func _make_rolled_rug_display(parent: Node3D) -> Node3D:
    if rolled_rug_mesh==null:
        rolled_rug_mesh=CylinderMesh.new()
        rolled_rug_mesh.top_radius=0.085
        rolled_rug_mesh.bottom_radius=0.085
        rolled_rug_mesh.height=0.44
        rolled_rug_mesh.radial_segments=32
        rolled_rug_mesh.rings=1
        var cloth:=StandardMaterial3D.new()
        cloth.albedo_color=Color("bd796e")
        cloth.roughness=0.97
        rolled_rug_mesh.material=cloth
    var anchor:=Node3D.new()
    parent.add_child(anchor)
    anchor.set_meta("rolled_rug_display",true)
    var roll:=MeshInstance3D.new()
    roll.name="RolledRug"
    roll.mesh=rolled_rug_mesh
    roll.position.y=0.22
    anchor.add_child(roll)
    _register_display_textile(roll,0,3)
    return anchor

# Different thickness, tilt and silhouette using the existing cushion model.
# Fit the final local bounds after adjustment, so no cell gains capacity.
func _shape_cushion_display(anchor: Node3D, ordinal: int) -> void:
    if anchor.get_child_count()==0:
        return
    var model: Node3D=anchor.get_child(0) as Node3D
    if model==null:
        return
    var style: int=posmod(ordinal,6)
    var widths: Array[float]=[1.0,0.94,1.06,0.88,1.0,1.04]
    var depths: Array[float]=[1.0,1.18,0.86,1.12,0.92,1.25]
    var tilts: Array[float]=[0.0,-8.0,10.0,-13.0,6.0,14.0]
    model.scale*=Vector3(widths[style],1.0,depths[style])
    model.rotation.z+=deg_to_rad(tilts[style])
    anchor.set_meta("cushion_display_style",style)

# Older saves and fixture-only stock previews use their original ordinal
# appearance. Actual paid arrivals choose from the remaining colorways.
# Six cosmetic radio appearances share SKU 00 and the existing saved
# appearance ledger. The original imported CC0 model remains variant zero.
# Other profiles use native meshes and static, non-emissive materials.
# Cache static finish pairs by material role, tint and mesh dimensions.
# The original imported radio is deliberately left unmodified.
func _register_radio_finish(mesh: MeshInstance3D, kind: int, tint: Color, rough: float, metal: float, extent: Vector3) -> void:
    var key: String="%d:%s:%.3f:%.3f:%.4f:%.4f:%.4f" % [kind,tint.to_html(),rough,metal,extent.x,extent.y,extent.z]
    if not radio_finish_cache.has(key):
        var finish:=ShaderMaterial.new()
        finish.shader=preload("res://scripts/radio_surface.gdshader")
        finish.set_shader_parameter("patina_strength",1.0)
        finish.set_shader_parameter("tint",tint)
        finish.set_shader_parameter("finish_kind",kind)
        finish.set_shader_parameter("finish_roughness",rough)
        finish.set_shader_parameter("finish_metallic",metal)
        finish.set_shader_parameter("half_extent",extent)
        var plain:=StandardMaterial3D.new()
        plain.albedo_color=tint
        plain.roughness=maxf(rough,0.65)
        plain.metallic=0.0
        radio_finish_cache[key]=[finish,plain]
    mesh.set_meta("radio_finish_key",key)
    mesh.set_meta("radio_finish_kind",kind)
    mesh.add_to_group("radio_finish_surface")
    var pair: Array=radio_finish_cache[key]
    mesh.material_override=pair[1] if high_contrast else pair[0]

# A clipped-corner radio cabinet keeps the authored AABB and flat face normals.
# No new texture, collider or surface material. Godot front faces wind clockwise.
func _cabinet_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
    for point in [a,b,c]:
        tool.set_normal(normal)
        tool.add_vertex(point)

func _merchandise_box_geometry(dimensions: Vector3, cabinet: bool) -> Mesh:
    var key: String="%s:%s" % [str(dimensions),str(cabinet)]
    if merchandise_box_mesh_cache.has(key):
        return merchandise_box_mesh_cache[key] as Mesh
    var result: Mesh
    if not cabinet:
        var box:=BoxMesh.new()
        box.size=dimensions
        result=box
    else:
        var half: Vector3=dimensions*0.5
        var cut: float=minf(dimensions.x,dimensions.y)*0.065
        var ring: Array[Vector2]=[
            Vector2(-half.x+cut,-half.y),Vector2(half.x-cut,-half.y),
            Vector2(half.x,-half.y+cut),Vector2(half.x,half.y-cut),
            Vector2(half.x-cut,half.y),Vector2(-half.x+cut,half.y),
            Vector2(-half.x,half.y-cut),Vector2(-half.x,-half.y+cut)]
        var tool:=SurfaceTool.new()
        tool.begin(Mesh.PRIMITIVE_TRIANGLES)
        for i in range(8):
            var a: Vector2=ring[i]
            var b: Vector2=ring[(i+1)%8]
            var af:=Vector3(a.x,a.y,half.z)
            var bf:=Vector3(b.x,b.y,half.z)
            var ab:=Vector3(a.x,a.y,-half.z)
            var bb:=Vector3(b.x,b.y,-half.z)
            _cabinet_triangle(tool,Vector3(0,0,half.z),bf,af,Vector3.BACK)
            _cabinet_triangle(tool,Vector3(0,0,-half.z),ab,bb,Vector3.FORWARD)
            var normal:=Vector3(b.y-a.y,a.x-b.x,0).normalized()
            _cabinet_triangle(tool,af,bf,bb,normal)
            _cabinet_triangle(tool,af,bb,ab,normal)
        result=tool.commit()
    merchandise_box_mesh_cache[key]=result
    return result

func _merchandise_finish_holder(parent: Node3D, location: Vector3, dimensions: Vector3, label: String, cabinet: bool=false) -> Node3D:
    var holder:=Node3D.new()
    holder.name=label
    holder.position=location
    parent.add_child(holder)
    var visual:=MeshInstance3D.new()
    visual.mesh=_merchandise_box_geometry(dimensions,cabinet)
    holder.add_child(visual)
    return holder

func _radio_finish_box(parent: Node3D, location: Vector3, dimensions: Vector3, tint: Color, label: String, kind: int, rough: float, metal: float) -> Node3D:
    var holder: Node3D=_merchandise_finish_holder(parent,location,dimensions,label,label=="RadioHousing")
    _register_radio_finish(holder.get_child(0) as MeshInstance3D,kind,tint,rough,metal,dimensions*0.5)
    return holder

func _sync_radio_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("radio_finish_surface"):
        if not is_ancestor_of(node) or node.is_queued_for_deletion() or not node is MeshInstance3D:
            continue
        var mesh: MeshInstance3D=node as MeshInstance3D
        _sync_one_radio_finish(mesh)

func _sync_one_radio_finish(mesh: MeshInstance3D) -> void:
    var key: String=str(mesh.get_meta("radio_finish_key",""))
    if not radio_finish_cache.has(key):
        return
    var pair: Array=radio_finish_cache[key]
    var restored: bool=bool(mesh.get_meta("condition_restored_finish",false))
    var kind: int=int(mesh.get_meta("radio_finish_kind",-1))
    # Preserve the authored fabric grille and original palette.
    mesh.material_override=_restored_surface(pair[1] if high_contrast else pair[0],"radio_housing",restored and kind in [0,1,2])

func _make_radio_variant(parent: Node3D, location: Vector3, size_factor: float, variant: int) -> Node3D:
    var style: int=clampi(variant,0,5)
    if style==0:
        var original: Node3D=_model(parent,"radio",location,size_factor)
        original.set_meta("textile_display_variant",0)
        original.set_meta("radio_style",0)
        return original
    var anchor:=Node3D.new()
    anchor.position=location
    parent.add_child(anchor)
    anchor.set_meta("textile_display_variant",style)
    anchor.set_meta("radio_style",style)
    var body:=Node3D.new()
    anchor.add_child(body)
    body.scale=Vector3.ONE*size_factor
    var widths: Array[float]=[0.34,0.24,0.30,0.22,0.35]
    var heights: Array[float]=[0.16,0.21,0.18,0.24,0.145]
    var depths: Array[float]=[0.12,0.115,0.10,0.13,0.115]
    var colors: Array[Color]=[Color("8b5e42"),Color("ddd0ae"),Color("708a79"),Color("454948"),Color("95585c")]
    var w: float=widths[style-1]
    var h: float=heights[style-1]
    var d: float=depths[style-1]
    var shell: Color=colors[style-1]
    var trim: Color=Color("bb9a6c") if style in [1,4] else Color("d3c7ac")
    var dark: Color=Color("393c38")
    var housing_kind: int=0 if style==1 else (2 if style==4 else 1)
    _radio_finish_box(body,Vector3(0,h*0.5,0),Vector3(w,h,d),shell,"RadioHousing",housing_kind,0.65 if style==1 else (0.45 if style==4 else 0.54),0.45 if style==4 else 0.0)
    var face: float=d*0.5
    _radio_finish_box(body,Vector3(0,h*0.53,face+0.004),Vector3(w*0.89,h*0.78,0.008),trim,"RadioFace",2 if style in [1,4] else 1,0.48,0.35 if style in [1,4] else 0.0)
    if style in [2,4]:
        _radio_finish_box(body,Vector3(0,h*0.62,face+0.010),Vector3(w*0.70,h*0.42,0.008),dark,"SpeakerGrille",3,0.92,0.0)
        for i in range(5):
            _radio_finish_box(body,Vector3(0,h*(0.46+float(i)*0.075),face+0.015),Vector3(w*0.63,0.004,0.003),trim,"GrilleBar",2,0.56,0.30)
        _radio_disc(body,Vector3(-w*0.20,h*0.25,face+0.018),h*0.075,trim,"TuningKnob")
        _radio_disc(body,Vector3(w*0.20,h*0.25,face+0.018),h*0.059,dark,"VolumeKnob")
    else:
        _radio_finish_box(body,Vector3(-w*0.20,h*0.53,face+0.010),Vector3(w*0.40,h*0.57,0.008),dark,"SpeakerGrille",3,0.92,0.0)
        for i in range(5):
            _radio_finish_box(body,Vector3(-w*(0.36-float(i)*0.08),h*0.53,face+0.015),Vector3(0.004,h*0.51,0.003),trim,"GrilleBar",2,0.56,0.30)
        _box(body,Vector3(w*0.19,h*0.72,face+0.012),Vector3(w*0.29,h*0.15,0.006),dark,"DialWindow")
        _box(body,Vector3(w*0.21,h*0.72,face+0.016),Vector3(0.004,h*0.10,0.003),Color("efe3c2"),"DialNeedle")
        _radio_disc(body,Vector3(w*0.15,h*0.35,face+0.018),h*0.10,trim,"TuningKnob")
        _radio_disc(body,Vector3(w*0.33,h*0.35,face+0.018),h*0.065,dark,"VolumeKnob")
    if style==3:
        for x in [-w*0.26,w*0.26]:
            _box(body,Vector3(x,h+0.013,0),Vector3(0.012,0.026,0.024),dark,"HandleSupport")
        _box(body,Vector3(0,h+0.026,0),Vector3(w*0.56,0.012,0.024),dark,"CarryHandle")
    return anchor

func _radio_disc(parent: Node3D, location: Vector3, radius: float, color: Color, label: String) -> void:
    var part:=MeshInstance3D.new()
    part.name=label
    # Taper only radio knobs, preserving the original outer dimensions and
    # other callers (e.g. toy eyes). Repeated profiles share geometry.
    var tapered: bool=label in ["TuningKnob","VolumeKnob"]
    var key: String="%.9f:%s" % [radius,str(tapered)]
    if not radio_disc_mesh_cache.has(key):
        var mesh:=CylinderMesh.new()
        mesh.top_radius=radius*0.84 if tapered else radius
        mesh.bottom_radius=radius
        mesh.height=0.012
        mesh.radial_segments=16
        radio_disc_mesh_cache[key]=mesh
    part.mesh=radio_disc_mesh_cache[key]
    part.rotation.x=PI*0.5
    part.position=location
    parent.add_child(part)
    var kind: int=2 if label=="TuningKnob" else 1
    _register_radio_finish(part,kind,color,0.46 if kind==2 else 0.70,0.52 if kind==2 else 0.0,Vector3(radius,0.006,radius))

# Static merchandise lamps: two existing SKUs, six styles per SKU.
# Keep original import as style zero. No new light nodes or animated glow.
func _make_lamp_variant(parent: Node3D, sku: int, location: Vector3, size_factor: float, variant: int) -> Node3D:
    var style: int=clampi(variant,0,5)
    if style==0:
        var original: Node3D=_model(parent,str(PRODUCTS[sku]["model"]),location,size_factor)
        original.set_meta("textile_display_variant",0)
        original.set_meta("lamp_style",0)
        return original
    var anchor:=Node3D.new()
    anchor.position=location
    parent.add_child(anchor)
    anchor.set_meta("textile_display_variant",style)
    anchor.set_meta("lamp_style",style)
    var body:=Node3D.new()
    anchor.add_child(body)
    body.scale=Vector3.ONE*size_factor
    var heights: Array[float]=[0.31,0.38,0.29,0.42,0.35]
    var radii: Array[float]=[0.112,0.095,0.122,0.105,0.09]
    var shades: Array[Color]=[Color("e2caa2"),Color("9cb1a0"),Color("ded8bf"),Color("8b9b9d"),Color("c69d8d")]
    var bases: Array[Color]=[Color("91664a"),Color("b89b62"),Color("6c8b81"),Color("4b5656"),Color("d8c6a8")]
    var h: float=heights[style-1]
    var r: float=radii[style-1]
    var shade: Color=shades[style-1]
    var base: Color=bases[style-1]
    var metallic: float=0.45 if style in [2,4] else 0.0
    var base_height: float=0.028
    var shade_height: float=h*0.39
    var stem_height: float=h-shade_height-base_height
    if sku==11:
        _box(body,Vector3(0,base_height*0.5,0),Vector3(r*1.6,base_height,r*1.6),base,"LampBase",false,metallic)
    else:
        _lamp_frustum(body,Vector3(0,base_height*0.5,0),r*0.63,r*0.79,base_height,base,metallic,0.62,"LampBase")
    if style in [3,5]:
        _lamp_frustum(body,Vector3(0,base_height+stem_height*0.39,0),r*0.24,r*0.49,stem_height*0.78,base,0.0,0.38,"CeramicBody")
    _lamp_frustum(body,Vector3(0,base_height+stem_height*0.5,0),0.012,0.015,stem_height,base,metallic,0.65,"LampStem")
    var shade_y: float=h-shade_height*0.5
    if sku==11:
        var top_width: float=r*(1.20 if style in [1,3] else 1.62)
        # Two nested square shade tiers create a stepped silhouette.
        _box(body,Vector3(0,shade_y-shade_height*0.20,0),Vector3(r*2.0,shade_height*0.60,r*1.65),shade,"LampShade")
        _box(body,Vector3(0,shade_y+shade_height*0.30,0),Vector3(top_width,shade_height*0.40,top_width*0.82),shade,"ShadeCrown")
        _box(body,Vector3(0,h-shade_height+0.005,0),Vector3(r*2.02,0.010,r*1.67),base,"ShadeTrim",false,metallic)
    else:
        var top: float=r*(0.55 if style in [1,3] else (0.96 if style in [2,5] else 0.76))
        _lamp_frustum(body,Vector3(0,shade_y,0),top,r,shade_height,shade,0.0,0.88,"LampShade")
        _lamp_frustum(body,Vector3(0,h-shade_height+0.005,0),r*1.01,r*1.01,0.010,base,metallic,0.65,"ShadeTrim")
    _apply_table_lamp_cloth(anchor,shade,style)
    return anchor

func _lamp_frustum(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, tint: Color, metallic: float, roughness: float, label: String) -> void:
    var part:=MeshInstance3D.new()
    part.name=label
    # This builder is shared by table/floor lamps and luggage details.
    # Share only immutable mesh geometry and authored default materials;
    # instance transforms, condition metadata and finish overrides stay local.
    var geometry_key:=Vector3(top,bottom,height)
    if not merchandise_frustum_mesh_cache.has(geometry_key):
        var mesh:=CylinderMesh.new()
        mesh.top_radius=top
        mesh.bottom_radius=bottom
        mesh.height=height
        mesh.radial_segments=24
        merchandise_frustum_mesh_cache[geometry_key]=mesh
    part.mesh=merchandise_frustum_mesh_cache[geometry_key]
    var finish_key:=Vector2(metallic,roughness)
    var finishes: Dictionary=merchandise_frustum_material_cache.get(tint,{})
    if not finishes.has(finish_key):
        var material:=StandardMaterial3D.new()
        material.albedo_color=tint
        material.metallic=metallic
        material.roughness=roughness
        finishes[finish_key]=material
        merchandise_frustum_material_cache[tint]=finishes
    part.material_override=finishes[finish_key]
    part.position=at
    parent.add_child(part)

# Luggage variants are curated, valid combinations, not an unrestricted
# Cartesian product of sizes, materials, handles and wheels. Keep SKU 16.
# A shared material pair per authored finish and dimensions.
# A plain fallback preserves base colour and avoids texture detail in high contrast.
func _register_luggage_finish(mesh: MeshInstance3D, kind: int, tint: Color, rough: float, metal: float, extent: Vector3) -> void:
    var key: String="%d:%s:%.3f:%.3f:%.4f:%.4f:%.4f" % [kind,tint.to_html(),rough,metal,extent.x,extent.y,extent.z]
    if not luggage_finish_cache.has(key):
        var finish:=ShaderMaterial.new()
        finish.shader=preload("res://scripts/luggage_surface.gdshader")
        finish.set_shader_parameter("patina_strength",1.0)
        finish.set_shader_parameter("base_tint",tint)
        finish.set_shader_parameter("finish_kind",kind)
        finish.set_shader_parameter("finish_roughness",rough)
        finish.set_shader_parameter("finish_metallic",metal)
        finish.set_shader_parameter("half_extent",extent)
        finish.set_shader_parameter("detail_strength",0.07 if kind in [0,1] else 0.045)
        var plain:=StandardMaterial3D.new()
        plain.albedo_color=tint
        plain.roughness=rough
        plain.metallic=0.0
        luggage_finish_cache[key]=[finish,plain]
    mesh.set_meta("luggage_finish_key",key)
    mesh.set_meta("luggage_finish_kind",kind)
    mesh.add_to_group("luggage_finish_surface")
    var pair: Array=luggage_finish_cache[key]
    mesh.material_override=pair[1] if high_contrast else pair[0]

func _restored_surface(base: Material, profile: String, restored: bool) -> Material:
    if not restored or high_contrast or base==null:
        return base
    var key: String="%d:%s" % [base.get_instance_id(),profile]
    if restored_surface_cache.has(key):
        return restored_surface_cache[key] as Material
    var finish: Material=base.duplicate() as Material
    if finish is ShaderMaterial:
        var shader_finish: ShaderMaterial=finish as ShaderMaterial
        match profile:
            "leather","metal_luggage","hard_shell","fabric_luggage":
                var rough: float=float(shader_finish.get_shader_parameter("finish_roughness"))
                var amount: float=0.10 if profile in ["leather","metal_luggage"] else 0.035
                shader_finish.set_shader_parameter("finish_roughness",maxf(0.16,rough-amount))
                shader_finish.set_shader_parameter("patina_strength",0.18)
            "radio_housing":
                var radio_rough: float=float(shader_finish.get_shader_parameter("finish_roughness"))
                shader_finish.set_shader_parameter("finish_roughness",maxf(0.20,radio_rough-0.07))
                shader_finish.set_shader_parameter("patina_strength",0.18)
            "book_cover":
                var book_rough: float=float(shader_finish.get_shader_parameter("finish_roughness"))
                shader_finish.set_shader_parameter("finish_roughness",maxf(0.50,book_rough-0.08))
                shader_finish.set_shader_parameter("patina_strength",0.18)
            "ceramic":
                var rough: float=float(shader_finish.get_shader_parameter("glaze_roughness"))
                # Preserve authored glaze crazing, speckles and pigments.
                shader_finish.set_shader_parameter("glaze_roughness",maxf(0.16,rough-0.06))
                shader_finish.set_shader_parameter("patina_strength",0.18)
            "lamp_cloth":
                shader_finish.set_shader_parameter("patina_strength",0.18)
            "textile":
                var crease: float=float(shader_finish.get_shader_parameter("crease_strength"))
                shader_finish.set_shader_parameter("crease_strength",crease*0.72)
                shader_finish.set_shader_parameter("patina_strength",0.18)
            "toy":
                var rough: float=float(shader_finish.get_shader_parameter("fabric_roughness"))
                shader_finish.set_shader_parameter("fabric_roughness",maxf(0.82,rough-0.035))
                shader_finish.set_shader_parameter("patina_strength",0.18)
            _:
                return base
    elif finish is StandardMaterial3D and profile=="metal":
        var metal: StandardMaterial3D=finish as StandardMaterial3D
        metal.roughness=maxf(0.20,metal.roughness-0.10)
    elif finish is StandardMaterial3D and profile in ["tech_wood","tech_chassis","kitchen_enamel"]:
        # Restore only authored replacement shells; retain their tint, geometry,
        # metallic response and any originally textured surface.
        var surface: StandardMaterial3D=finish as StandardMaterial3D
        var amount: float=0.08 if profile=="tech_wood" else (0.06 if profile=="tech_chassis" else 0.045)
        surface.roughness=minf(surface.roughness,maxf(0.24,surface.roughness-amount))
        if shell_patina_texture!=null and surface.albedo_texture==shell_patina_texture:
            surface.albedo_texture=shell_restored_texture
    else:
        return base
    restored_surface_cache[key]=finish
    return finish

func _sync_one_luggage_finish(mesh: MeshInstance3D) -> void:
    var key: String=str(mesh.get_meta("luggage_finish_key",""))
    if not luggage_finish_cache.has(key):
        return
    var pair: Array=luggage_finish_cache[key]
    var kind: int=int(mesh.get_meta("luggage_finish_kind",-1))
    var profile: String="leather" if kind==0 else ("metal_luggage" if kind==3 else ("fabric_luggage" if kind==1 else "hard_shell"))
    mesh.material_override=_restored_surface(pair[1] if high_contrast else pair[0],profile,bool(mesh.get_meta("condition_restored_finish",false)))

func _sync_luggage_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("luggage_finish_surface"):
        if not is_ancestor_of(node) or node.is_queued_for_deletion() or not node is MeshInstance3D:
            continue
        var mesh: MeshInstance3D=node as MeshInstance3D
        _sync_one_luggage_finish(mesh)
    for node in get_tree().get_nodes_in_group("luggage_stitch_detail"):
        if is_ancestor_of(node) and not node.is_queued_for_deletion() and node is MeshInstance3D:
            (node as MeshInstance3D).visible=not high_contrast

# Batch stitch strips in one surface, avoiding a node/draw call per stitch.
func _make_luggage_stitches(parent: Node3D, w: float, h: float, lift: float, front: float, style: int) -> void:
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var stitch_color: Color=Color("c6a37d") if style==1 else Color("9aaa9c")
    var half_width: float=0.0012
    var dash: float=0.006
    var z: float=front+0.0075
    for side in [-1,1]:
        var x: float=float(side)*w*0.42
        for i in range(12):
            var y: float=lift+h*(0.11+float(i)*0.07)
            var a:=Vector3(x-half_width,y-dash*0.5,z)
            var b:=Vector3(x+half_width,y-dash*0.5,z)
            var c:=Vector3(x+half_width,y+dash*0.5,z)
            var d:=Vector3(x-half_width,y+dash*0.5,z)
            for p in [a,c,b,a,d,c]:
                surface.set_normal(Vector3.BACK)
                surface.add_vertex(p)
    var detail:=MeshInstance3D.new()
    detail.name="LuggageStitches"
    detail.mesh=surface.commit()
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=stitch_color
    mat.roughness=0.95
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    detail.material_override=mat
    detail.set_meta("stitch_count",24)
    parent.add_child(detail)
    detail.add_to_group("luggage_stitch_detail")
    detail.visible=not high_contrast

func _make_luggage_variant(parent: Node3D, location: Vector3, size_factor: float, variant: int) -> Node3D:
    var style: int=clampi(variant,0,LUGGAGE_APPEARANCE_COUNT-1)
    if style==0:
        var original: Node3D=_model(parent,"expanded/item-luggage",location,size_factor)
        original.set_meta("textile_display_variant",0)
        original.set_meta("luggage_style",0)
        return original
    var anchor:=Node3D.new()
    anchor.position=location
    parent.add_child(anchor)
    anchor.set_meta("textile_display_variant",style)
    anchor.set_meta("luggage_style",style)
    var body:=Node3D.new()
    anchor.add_child(body)
    body.scale=Vector3.ONE*size_factor
    # Leather hand case, fabric roller, ribbed hard shell, aluminium case,
    # deep trunk. Dimensions exclude projecting handles and wheels.
    var widths: Array[float]=[0.46,0.34,0.39,0.36,0.43,0.35,0.28,0.31,0.48]
    var heights: Array[float]=[0.29,0.48,0.55,0.52,0.64,0.43,0.36,0.39,0.24]
    var depths: Array[float]=[0.16,0.19,0.23,0.22,0.31,0.17,0.16,0.20,0.24]
    var colors: Array[Color]=[Color("95684b"),Color("536e65"),Color("a6b5ac"),Color("b3b7b7"),Color("84645a"),Color("364b59"),Color("d4bd91"),Color("b78b9f"),Color("677965")]
    var kinds: Array[int]=[0,1,2,3,4,1,2,2,1]
    var w: float=widths[style-1]
    var h: float=heights[style-1]
    var d: float=depths[style-1]
    var tint: Color=colors[style-1]
    var trim: Color=Color("be9d69") if style==1 else Color("4b4c49")
    if style==4:
        trim=Color("777e80")
    var lift: float=0.0 if style==1 else 0.05
    var metal: float=0.65 if style==4 else 0.0
    var rough: float=0.42 if style==4 else (0.88 if style in [1,2,6,9] else 0.58)
    var shell: Node3D=_box(body,Vector3(0,lift+h*0.5,0),Vector3(w,h,d),tint,"LuggageShell",false,metal)
    var shell_mesh: MeshInstance3D=shell.get_child(0) as MeshInstance3D
    _register_luggage_finish(shell_mesh,kinds[style-1],tint,rough,metal,Vector3(w,h,d)*0.5)
    var front: float=d*0.5
    # Raised perimeter panels read as seams rather than a painted outline.
    for side in [-1,1]:
        _box(body,Vector3(float(side)*(w*0.5-0.012),lift+h*0.5,front+0.003),Vector3(0.016,h,0.007),trim,"EdgeBinding",false,metal)
        _box(body,Vector3(0,lift+h*(0.5+float(side)*0.46),front+0.003),Vector3(w,0.016,0.007),trim,"EdgeBinding",false,metal)
    if style==1:
        for x in [-w*0.32,w*0.32]:
            var strap: Node3D=_box(body,Vector3(x,lift+h*0.5,front+0.009),Vector3(0.032,h,0.009),Color("69452f"),"LeatherStrap")
            _register_luggage_finish(strap.get_child(0) as MeshInstance3D,0,Color("69452f"),0.85,0.0,Vector3(0.016,h*0.5,0.0045))
            var clasp: Node3D=_box(body,Vector3(x,lift+h*0.72,front+0.017),Vector3(0.045,0.032,0.012),trim,"BrassClasp",false,0.50)
            _register_luggage_finish(clasp.get_child(0) as MeshInstance3D,3,trim,0.48,0.50,Vector3(0.0225,0.016,0.006))
    elif style==2:
        var pocket: Node3D=_box(body,Vector3(0,lift+h*0.45,front+0.012),Vector3(w*0.78,h*0.48,0.024),tint.darkened(0.10),"FabricPocket")
        _register_luggage_finish(pocket.get_child(0) as MeshInstance3D,1,tint.darkened(0.10),0.91,0.0,Vector3(w*0.39,h*0.24,0.012))
        _box(body,Vector3(0,lift+h*0.67,front+0.026),Vector3(w*0.69,0.009,0.005),trim,"PocketZipper")
    elif style==6:
        _box(body,Vector3(0,lift+h*0.48,front+0.012),Vector3(w*0.80,h*0.70,0.024),tint.lightened(0.10),"BusinessFrontPanel")
        _box(body,Vector3(0,lift+h*0.79,front+0.026),Vector3(w*0.68,0.009,0.005),trim,"BusinessZipper")
        _box(body,Vector3(0,lift+h*0.38,front+0.026),Vector3(w*0.62,0.009,0.005),trim,"DocumentPocket")
    elif style==7:
        for i in range(3):
            _box(body,Vector3(w*(-0.23+float(i)*0.23),lift+h*0.5,front+0.005),Vector3(0.012,h*0.72,0.010),tint.lightened(0.10),"MiniRib")
        _box(body,Vector3(0,lift+h*0.76,front+0.014),Vector3(w*0.23,0.026,0.006),trim,"CabinBadge")
    elif style==8:
        # Original animal-face motif, no licensed character artwork.
        for side in [-1,1]:
            _radio_disc(body,Vector3(float(side)*w*0.22,lift+h*0.65,front+0.014),0.017,Color("e7d4bd"),"ChildEyePatch")
            _radio_disc(body,Vector3(float(side)*w*0.22,lift+h*0.65,front+0.022),0.007,Color("554653"),"ChildEye")
        _box(body,Vector3(0,lift+h*0.43,front+0.012),Vector3(w*0.24,0.026,0.009),Color("e7d4bd"),"ChildMuzzle")
    elif style==9:
        # Horizontal rolling holdall: soft rounded top, two carry straps.
        _lamp_frustum(body,Vector3(0,lift+h*0.76,0),d*0.47,d*0.47,w*0.94,tint,0.0,0.88,"DuffelRoundedTop")
        var top: MeshInstance3D=body.get_child(body.get_child_count()-1) as MeshInstance3D
        top.rotation.z=PI*0.5
        for x in [-w*0.26,w*0.26]:
            _box(body,Vector3(x,lift+h*0.5,front+0.008),Vector3(0.027,h,0.008),trim,"DuffelStrap")
        _box(body,Vector3(0,lift+h*0.76,front+0.013),Vector3(w*0.50,0.009,0.006),trim,"DuffelZipper")
    else:
        for i in range(5):
            _box(body,Vector3(w*(-0.32+float(i)*0.16),lift+h*0.5,front+0.005),Vector3(0.012,h*0.82,0.010),tint.lightened(0.10),"ShellRib",false,metal)
        if style==4:
            for x in [-w*0.30,w*0.30]:
                _box(body,Vector3(x,lift+h*0.89,front+0.016),Vector3(0.047,0.028,0.014),trim,"FrameLatch",false,0.65)
    # A single batched mesh for actual raised stitch dashes on soft cases.
    # Keep all stitches inside the existing front trim depth.
    if style in [1,2]:
        _make_luggage_stitches(body,w,h,lift,front,style)
    # Edge guards and restrained, non-emissive scuff accents.
    for x in [-w*0.45,w*0.45]:
        for y in [lift+h*0.06,lift+h*0.94]:
            _box(body,Vector3(x,y,front+0.009),Vector3(w*0.10,h*0.12,0.014),trim,"CornerGuard",false,metal)
    for i in range(3):
        var mark: Node3D=_box(body,Vector3(w*(-0.16+float(i)*0.14),lift+h*(0.20+float(i%2)*0.08),front+0.018),Vector3(0.032+float(i)*0.006,0.004,0.002),tint.lightened(0.15),"WearMark")
        mark.name="WearMark_%d" % i
        mark.rotation.z=0.18+float(i)*0.17
    # Fixed carry grip on every case; only rolling cases have wheel geometry.
    for x in [-w*0.15,w*0.15]:
        _box(body,Vector3(x,lift+h+0.012,0),Vector3(0.018,0.024,0.028),trim,"GripSupport")
    _box(body,Vector3(0,lift+h+0.026,0),Vector3(w*0.36,0.014,0.030),trim,"CarryGrip")
    if style!=1:
        var wheel_index: int=0
        for x in [-w*0.37,w*0.37]:
            var rows: Array=[-d*0.35] if style in [2,9] else [-d*0.35,d*0.35]
            for z in rows:
                _lamp_frustum(body,Vector3(x,0.025,float(z)),0.025,0.025,0.024,Color("343736"),0.0,0.9,"LuggageWheel")
                var wheel: Node3D=body.get_child(body.get_child_count()-1) as Node3D
                wheel.name="LuggageWheel_%d" % wheel_index
                wheel_index+=1
                wheel.rotation.x=PI*0.5
        for x in [-w*0.22,w*0.22]:
            _box(body,Vector3(x,lift+h*0.66,-d*0.5-0.008),Vector3(0.014,h*0.56,0.014),Color("8d918d"),"TelescopicRail",false,0.40)
        _box(body,Vector3(0,lift+h*0.94,-d*0.5-0.008),Vector3(w*0.48,0.018,0.025),trim,"PullHandle")
    return anchor

# Use only the authored wood surface of each imported model. Geometry,
# original non-wood surfaces and collision bounds never change.
# Rebuild only the two inspected static furniture imports.  The original
# style retains its source mesh, and all five refinished styles share one
# subtle thickness refinement.  Remap every surface together to keep seams.
func _refined_furniture_geometry(source: ArrayMesh, profile: String) -> ArrayMesh:
    var variants: Dictionary=furniture_geometry_cache.get(source,{})
    if variants.has(profile):
        return variants[profile] as ArrayMesh
    var bounds: AABB=source.get_aabb()
    var base_y: float=bounds.position.y
    var height: float=bounds.size.y
    var table: bool=profile=="expanded/sideTable"
    if (table and absf(height-0.38440755)>0.001) or (not table and absf(height-0.455)>0.001):
        return source
    var low: float=base_y+(height-0.060 if table else 0.070)
    var mid: float=base_y+(height-0.030 if table else 0.170)
    var high: float=base_y+(height if table else 0.220)
    var lift: float=0.006 if table else 0.008
    var refined:=ArrayMesh.new()
    for surface in range(source.get_surface_count()):
        var arrays: Array=source.surface_get_arrays(surface)
        var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
        var tangents: PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
        for i in range(vertices.size()):
            var p: Vector3=vertices[i]
            if p.y<=low or p.y>=high:
                continue
            var ascending: bool=p.y<=mid
            var span: float=(mid-low) if ascending else (high-mid)
            var t: float=(p.y-low)/span if ascending else (high-p.y)/span
            var weight: float=t*t*(3.0-2.0*t)
            var slope: float=1.0+lift*6.0*t*(1.0-t)/span*(1.0 if ascending else -1.0)
            p.y+=lift*weight
            vertices[i]=p
            if normals.size()==vertices.size():
                var normal: Vector3=normals[i]
                normals[i]=Vector3(normal.x,normal.y/slope,normal.z).normalized()
            if tangents.size()==vertices.size()*4:
                var k: int=i*4
                var tangent:=Vector3(tangents[k],tangents[k+1]*slope,tangents[k+2]).normalized()
                tangents[k]=tangent.x
                tangents[k+1]=tangent.y
                tangents[k+2]=tangent.z
        arrays[Mesh.ARRAY_VERTEX]=vertices
        if not normals.is_empty():
            arrays[Mesh.ARRAY_NORMAL]=normals
        if not tangents.is_empty():
            arrays[Mesh.ARRAY_TANGENT]=tangents
        refined.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
        refined.surface_set_material(surface,source.surface_get_material(surface))
        refined.surface_set_name(surface,source.surface_get_name(surface))
    # Reject any unexpected import or surface rebuild rather than changing
    # the physical fit of the showroom, reserve or held merchandise.
    if refined.get_surface_count()!=source.get_surface_count() or refined.get_aabb()!=bounds:
        return source
    variants[profile]=refined
    furniture_geometry_cache[source]=variants
    return refined

# Geometry is immutable in this path; cache the wood role and exact bounds
# once per shared mesh rather than walking its vertices on every style change.
func _furniture_surface_profile(source: Mesh) -> Dictionary:
    if furniture_surface_profile_cache.has(source):
        return furniture_surface_profile_cache[source]
    var result: Dictionary={}
    for i in range(source.get_surface_count()):
        var original: Material=source.surface_get_material(i)
        if original!=null and original.resource_name.to_lower() in ["wood","wooddark"]:
            result[i]=_textile_surface_bounds(source,i)
    furniture_surface_profile_cache[source]=result
    return result

func _apply_furniture_variant(root: Node3D, variant: int) -> void:
    var style: int=clampi(variant,0,5)
    if int(root.get_meta("furniture_style",-1))==style:
        return
    root.set_meta("furniture_style",style)
    root.set_meta("textile_display_variant",style)
    var profile: String=str(root.get_meta("furniture_geometry_profile",""))
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.mesh==null:
            continue
        if profile in ["expanded/sideTable","expanded/chairRounded"]:
            var source: ArrayMesh=mesh.get_meta("furniture_geometry_source",mesh.mesh) as ArrayMesh
            if source!=null:
                mesh.set_meta("furniture_geometry_source",source)
                var desired: ArrayMesh=_refined_furniture_geometry(source,profile) if style>0 else source
                if mesh.mesh!=desired:
                    mesh.mesh=desired
        var wood_surfaces: Array[int]=[]
        var wood_bounds: Dictionary=_furniture_surface_profile(mesh.mesh)
        for i in wood_bounds:
            wood_surfaces.append(int(i))
            var bounds: AABB=wood_bounds[i]
            mesh.set_surface_override_material(int(i),_furniture_finish(style,bounds,bool(mesh.get_meta("condition_restored_finish",false))))
        if not wood_surfaces.is_empty():
            mesh.set_meta("furniture_wood_surfaces",wood_surfaces)
            mesh.set_meta("furniture_wood_bounds",wood_bounds)
            mesh.set_meta("furniture_style",style)
            if not mesh.is_in_group("furniture_variant_surface"):
                mesh.add_to_group("furniture_variant_surface")

# Five shared static finishes, with plain colour fallbacks for visual comfort.
# Oak/pine/walnut are stylized appearances, not botanical identification.
func _furniture_finish(style: int, bounds: AABB, restored: bool=false) -> Material:
    if style<=0 or style>5:
        return null
    var center: Vector3=bounds.get_center()
    var extent: Vector3=bounds.size*0.5
    var key: String="%d:%.5f:%.5f:%.5f:%.5f:%.5f:%.5f" % [style,center.x,center.y,center.z,extent.x,extent.y,extent.z]
    if restored:
        key+=":restored"
    if not furniture_finish_cache.has(key):
        var colors: Array[Color]=[Color("c19a68"),Color("75513c"),Color("d8bb85"),Color("d9d5c5"),Color("839783")]
        var grain: Array[float]=[0.10,0.12,0.08,0.025,0.035]
        var frequency: Array[float]=[68.0,92.0,52.0,68.0,68.0]
        var roughness: Array[float]=[0.74,0.62,0.82,0.70,0.76]
        var wear: Array[float]=[0.0,0.0,0.0,0.28,0.38]
        var finish:=ShaderMaterial.new()
        finish.shader=preload("res://scripts/furniture_aged_wood.gdshader")
        finish.set_shader_parameter("wood_color",colors[style-1])
        finish.set_shader_parameter("grain_strength",grain[style-1])
        finish.set_shader_parameter("grain_frequency",frequency[style-1])
        finish.set_shader_parameter("finish_roughness",maxf(0.42,roughness[style-1]-0.12) if restored else roughness[style-1])
        finish.set_shader_parameter("paint_wear",wear[style-1]*0.25 if restored else wear[style-1])
        finish.set_shader_parameter("patina_strength",0.18 if restored else 1.0)
        finish.set_shader_parameter("exposed_wood",Color("ad895f"))
        finish.set_shader_parameter("surface_center",center)
        finish.set_shader_parameter("half_extent",extent)
        var plain:=StandardMaterial3D.new()
        plain.albedo_color=colors[style-1]
        plain.roughness=0.78
        furniture_finish_cache[key]=[finish,plain]
    var pair: Array=furniture_finish_cache[key]
    return pair[1] if high_contrast else pair[0]

func _sync_furniture_variant_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("furniture_variant_surface"):
        if not is_ancestor_of(node) or node.is_queued_for_deletion():
            continue
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh==null:
            continue
        var style: int=int(mesh.get_meta("furniture_style",0))
        var wood_bounds: Dictionary=mesh.get_meta("furniture_wood_bounds",{})
        for surface in mesh.get_meta("furniture_wood_surfaces",[]):
            var bounds: AABB=wood_bounds.get(surface,AABB())
            var desired: Material=_furniture_finish(style,bounds,bool(mesh.get_meta("condition_restored_finish",false)))
            if mesh.get_surface_override_material(int(surface))!=desired:
                mesh.set_surface_override_material(int(surface),desired)

# Original book asset plus five curated collections for each of the two
# existing book SKUs. Covers use original geometric ornament, no third-party art.
# A single reusable material pair for matching book surfaces.
# Local-coordinate motifs remain deterministic across stock transfers.
func _book_finish_box(parent: Node3D, location: Vector3, dimensions: Vector3, tint: Color, label: String, role: int, motif: int, accent: Color, rough: float) -> Node3D:
    var holder: Node3D=_merchandise_finish_holder(parent,location,dimensions,label)
    var mesh: MeshInstance3D=holder.get_child(0) as MeshInstance3D
    var key: String="%d:%d:%s:%s:%.3f:%.5f:%.5f:%.5f" % [role,motif,tint.to_html(),accent.to_html(),rough,dimensions.x,dimensions.y,dimensions.z]
    if not book_finish_cache.has(key):
        var finish:=ShaderMaterial.new()
        finish.shader=preload("res://scripts/book_surface.gdshader")
        finish.set_shader_parameter("tint",tint)
        finish.set_shader_parameter("ornament",accent)
        finish.set_shader_parameter("book_role",role)
        finish.set_shader_parameter("patina_strength",1.0)
        finish.set_shader_parameter("motif_id",motif)
        finish.set_shader_parameter("finish_roughness",rough)
        finish.set_shader_parameter("half_extent",dimensions*0.5)
        var plain:=StandardMaterial3D.new()
        plain.albedo_color=tint
        plain.roughness=rough
        book_finish_cache[key]=[finish,plain]
    mesh.set_meta("book_finish_key",key)
    mesh.set_meta("book_finish_role",role)
    mesh.add_to_group("book_finish_surface")
    var pair: Array=book_finish_cache[key]
    mesh.material_override=pair[1] if high_contrast else pair[0]
    return holder

func _sync_book_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("book_finish_surface"):
        if not is_ancestor_of(node) or node.is_queued_for_deletion() or not node is MeshInstance3D:
            continue
        var mesh: MeshInstance3D=node as MeshInstance3D
        _sync_one_book_finish(mesh)

func _sync_one_book_finish(mesh: MeshInstance3D) -> void:
    var key: String=str(mesh.get_meta("book_finish_key",""))
    if not book_finish_cache.has(key):
        return
    var pair: Array=book_finish_cache[key]
    var role: int=int(mesh.get_meta("book_finish_role",-1))
    var restored: bool=bool(mesh.get_meta("condition_restored_finish",false)) and role in [1,2,3]
    mesh.material_override=_restored_surface(pair[1] if high_contrast else pair[0],"book_cover",restored)

# Short fictional in-world titles. No cover scans or external font files.
func _add_book_title(book: Node3D, sku: int, style: int, unit: int, thickness: float, h: float, w: float) -> void:
    var old_titles: Array[String]=["Quiet Days","Moss & Rain","Little Roads","Old Garden","Winter Tea","Maple Lane","Blue Hour","Paper Skies","Fern House","Slow Mornings","Harbor Notes","Evening Light","Cedar Walk","Small Seasons","Soft Horizons"]
    var comic_titles: Array[String]=["Cloud Club","Tiny Town","Moon Cart","Acorn Post","Milo's Kite","Puddle Crew","Pocket Star","Sunny Lane","Doodle Bus","Fox Parade","Bun & Bean","Pebble Quest","Pip's Picnic","Sprout Squad","Little Comet","Moss Mates","Hill Club","Rainy Ride","Star Parcel","Leaf Patrol"]
    var title_text: String=old_titles[(style-1)*3+unit] if sku==1 else comic_titles[(style-1)*4+unit]
    book.set_meta("book_title",title_text)
    var label:=Label3D.new()
    label.name="OriginalCoverTitle"
    label.text=title_text
    label.font_size=32
    label.pixel_size=minf(w*0.53/(32.0*maxf(1.0,float(title_text.length()))),h*0.15/32.0)
    label.outline_size=0
    label.modulate=Color("40352c")
    label.position=Vector3(thickness*0.53+0.001,h*0.13,0)
    label.rotation.y=PI*0.5
    book.add_child(label)

func _make_book_variant(parent: Node3D, sku: int, location: Vector3, size_factor: float, variant: int) -> Node3D:
    var style: int=clampi(variant,0,5)
    if style==0:
        var original: Node3D=_model(parent,"books",location,size_factor)
        original.set_meta("textile_display_variant",0)
        original.set_meta("book_style",0)
        original.set_meta("book_sku",sku)
        return original
    var anchor:=Node3D.new()
    anchor.position=location
    parent.add_child(anchor)
    anchor.set_meta("textile_display_variant",style)
    anchor.set_meta("book_style",style)
    anchor.set_meta("book_sku",sku)
    var body:=Node3D.new()
    anchor.add_child(body)
    body.scale=Vector3.ONE*size_factor
    var palettes: Array=[
        [Color("785347"),Color("9b7950"),Color("53685c")],
        [Color("526c83"),Color("c9b88e"),Color("93616a")],
        [Color("708475"),Color("9c8b6f"),Color("56615d")],
        [Color("a8755a"),Color("566b86"),Color("b6a16a")],
        [Color("744c5b"),Color("b1a18d"),Color("53756d")]
    ]
    var colors: Array=palettes[style-1]
    var count: int=3 if sku==1 else 4
    var stacked: bool=style in [2,4]
    var offset: float=0.0
    for i in range(count):
        var w: float=0.070+0.009*float((i+style)%3)
        var h: float=0.105+0.012*float((i+style)%4)
        var thickness: float=(0.010 if sku==10 else 0.019)+0.004*float((i+style)%3)
        var cover: Color=colors[i%3]
        var edge: Color=Color("e4d8bd") if sku==1 else Color("eee6d2")
        var book:=Node3D.new()
        book.name="BookUnit_%d" % i
        body.add_child(book)
        if stacked:
            book.rotation.z=PI*0.5
            book.position=Vector3(0,offset+thickness*0.5,0)
            offset+=thickness
        else:
            book.position=Vector3(offset+thickness*0.5,h*0.5,0)
            offset+=thickness
        var page_size: Vector3=Vector3(thickness*0.78,h*0.93,w*0.94)
        var accent: Color=Color("d0b277") if sku==1 else cover.lightened(0.44)
        _book_finish_box(book,Vector3.ZERO,page_size,edge,"PageBlock",0,style,edge,0.94)
        for x in [-thickness*0.46,thickness*0.46]:
            _book_finish_box(book,Vector3(x,0,0),Vector3(thickness*0.10,h,w),cover,"BookCover",1,style,accent,0.84 if sku==1 else 0.62)
        _book_finish_box(book,Vector3(0,0,w*0.49),Vector3(thickness,h,0.004),cover.darkened(0.12),"BookSpine",2,style,accent,0.86 if sku==1 else 0.66)
        for y in [-h*0.35,h*0.35]:
            _box(book,Vector3(0,y,w*0.52),Vector3(thickness*0.80,0.003,0.002),accent,"SpineBand")
        _box(book,Vector3(0,h*0.10,w*0.52),Vector3(thickness*0.66,h*0.18,0.002),accent,"SpineTitlePanel")
        _box(book,Vector3(thickness*0.53,h*0.13,0),Vector3(0.001,h*0.26,w*0.65),accent,"CoverTitlePanel")
        var art_name: String="ComicArtPanel" if sku==10 else "BookEmblem"
        _book_finish_box(book,Vector3(thickness*0.54,-h*0.18,0),Vector3(0.001,h*0.24,w*0.58),cover.lightened(0.12),art_name,3,style,accent,0.78)
        _add_book_title(book,sku,style,i,thickness,h,w)
    return anchor

# Only authored pot surfaces are replaced; foliage and original geometry
# stay intact. Style zero restores the imported or existing refined finish.
# The upper rim and plant interface stay fixed; only the lower pot is shaped.
# Imported topology and surface identities are retained, with shared variant meshes.
func _ceramic_sculpt_mesh(source: ArrayMesh, surfaces: Array[int], bounds: AABB, style: int) -> ArrayMesh:
    var key: String="%d:%d" % [source.get_instance_id(),style]
    if ceramic_geometry_cache.has(key):
        return ceramic_geometry_cache[key] as ArrayMesh
    var result:=ArrayMesh.new()
    # Keep the existing four profile IDs. Refine the foot proportions and
    # shoulder transition without moving the authored rim or the foliage.
    var base_x: Array[float]=[0.76,0.90,0.80,0.64]
    var base_z: Array[float]=[0.76,0.64,0.80,0.76]
    var waist: Array[float]=[0.04,0.08,0.18,0.06]
    var bottom_x: float=base_x[style-6]
    var bottom_z: float=base_z[style-6]
    var center: Vector3=bounds.get_center()
    var taper_height: float=maxf(bounds.size.y*0.85,0.001)
    for i in range(source.get_surface_count()):
        var arrays: Array=source.surface_get_arrays(i)
        if i in surfaces:
            var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
            var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
            for j in range(vertices.size()):
                var p: Vector3=vertices[j]
                var t: float=clampf((p.y-bounds.position.y)/taper_height,0.0,1.0)
                # The entire upper attachment band remains byte-for-byte
                # unchanged. The waist curve has zero slope at both ends.
                if t>=1.0:
                    continue
                var fade: float=t*t*(3.0-2.0*t)
                var derivative: float=6.0*t*(1.0-t)/taper_height
                var belt: float=16.0*t*t*(1.0-t)*(1.0-t)
                var belt_slope: float=32.0*t*(1.0-t)*(1.0-2.0*t)/taper_height
                var sx: float=lerpf(bottom_x,1.0,fade)-waist[style-6]*belt
                var sz: float=lerpf(bottom_z,1.0,fade)-waist[style-6]*belt
                var dx: float=(1.0-bottom_x)*derivative-waist[style-6]*belt_slope
                var dz: float=(1.0-bottom_z)*derivative-waist[style-6]*belt_slope
                var rx: float=p.x-center.x
                var rz: float=p.z-center.z
                vertices[j]=Vector3(center.x+rx*sx,p.y,center.z+rz*sz)
                if normals.size()==vertices.size() and t<1.0:
                    var n: Vector3=normals[j]
                    normals[j]=Vector3(n.x/sx,n.y-rx*dx*n.x/sx-rz*dz*n.z/sz,n.z/sz).normalized()
            arrays[Mesh.ARRAY_VERTEX]=vertices
            if normals.size()==vertices.size():
                arrays[Mesh.ARRAY_NORMAL]=normals
            # Ceramic glaze uses geometry normals, not a tangent-space normal map.
            arrays[Mesh.ARRAY_TANGENT]=null
        result.add_surface_from_arrays(source.surface_get_primitive_type(i),arrays)
        result.surface_set_material(i,source.surface_get_material(i))
        result.surface_set_name(i,source.surface_get_name(i))
    ceramic_geometry_cache[key]=result
    return result

# Imported surfaces are immutable. Retain their resource key and profile so
# stock, reserve and preview instances need not rescan the same vertices.
func _ceramic_surface_profile(source: ArrayMesh) -> Dictionary:
    if ceramic_surface_profile_cache.has(source):
        return ceramic_surface_profile_cache[source]
    var surfaces: Array[int]=[]
    var bounds:=AABB()
    for i in range(source.get_surface_count()):
        var original: Material=source.surface_get_material(i)
        if original!=null and original.resource_name.to_lower() in ["wood","wooddark"]:
            var surface_bounds: AABB=_textile_surface_bounds(source,i)
            bounds=surface_bounds if surfaces.is_empty() else bounds.merge(surface_bounds)
            surfaces.append(i)
    var profile: Dictionary={"surfaces":surfaces,"bounds":bounds}
    ceramic_surface_profile_cache[source]=profile
    return profile

func _apply_ceramic_variant(root: Node3D, sku: int, variant: int) -> void:
    var style: int=clampi(variant,0,CERAMIC_APPEARANCE_COUNT-1)
    root.set_meta("ceramic_style",style)
    root.set_meta("textile_display_variant",style)
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.mesh==null:
            continue
        var source: ArrayMesh=mesh.get_meta("ceramic_source_mesh",mesh.mesh) as ArrayMesh
        if source==null:
            continue
        var profile: Dictionary=_ceramic_surface_profile(source)
        var surfaces: Array[int]=profile["surfaces"]
        var bounds: AABB=profile["bounds"]
        if surfaces.is_empty():
            continue
        mesh.set_meta("ceramic_source_mesh",source)
        var desired_mesh: ArrayMesh=_ceramic_sculpt_mesh(source,surfaces,bounds,style) if style>=6 else source
        if mesh.mesh!=desired_mesh:
            mesh.mesh=desired_mesh
        mesh.set_meta("ceramic_surfaces",surfaces)
        mesh.set_meta("ceramic_style",style)
        mesh.set_meta("ceramic_sku",sku)
        mesh.set_meta("ceramic_bounds",bounds)
        if not mesh.is_in_group("ceramic_variant_surface"):
            mesh.add_to_group("ceramic_variant_surface")
        _sync_one_ceramic_mesh(mesh)

func _ceramic_finish(sku: int, style: int, bounds: AABB) -> Material:
    var center: Vector3=bounds.get_center()
    var key: String="%d:%d:%.5f:%.5f:%.5f:%.5f:%.5f" % [sku,style,center.x,center.y,center.z,bounds.position.y,bounds.size.y]
    if not ceramic_finish_cache.has(key):
        var colors: Array[Color]=[Color("e5d7bd"),Color("81a58e"),Color("e1ded2"),Color("ae806b"),Color("718ba1"),Color("bda486"),Color("819995"),Color("c28c7e"),Color("637b87")]
        var accent: Array[Color]=[Color("ae9271"),Color("597c6b"),Color("53738d"),Color("755342"),Color("d7cbb6"),Color("8e6f4d"),Color("e0ded0"),Color("754d45"),Color("b9ccca")]
        var roughnesses: Array[float]=[0.22,0.32,0.28,0.79,0.45,0.42,0.30,0.68,0.36]
        var crazing: Array[float]=[0.06,0.18,0.035,0.0,0.10,0.08,0.12,0.025,0.16]
        var pooling: Array[float]=[0.065,0.085,0.025,0.055,0.070,0.05,0.08,0.06,0.09]
        var flecks: Array[float]=[0.025,0.015,0.0,0.12,0.045,0.035,0.02,0.09,0.03]
        if ceramic_glaze_shader==null:
            ceramic_glaze_shader=preload("res://scripts/ceramic_glaze.gdshader")
        var finish:=ShaderMaterial.new()
        finish.shader=ceramic_glaze_shader
        finish.set_shader_parameter("glaze_color",colors[style-1])
        finish.set_shader_parameter("accent_color",accent[style-1])
        finish.set_shader_parameter("glaze_roughness",roughnesses[style-1])
        finish.set_shader_parameter("pattern_id",1+posmod(style-1,5))
        finish.set_shader_parameter("crackle_strength",crazing[style-1])
        finish.set_shader_parameter("glaze_variation",pooling[style-1])
        finish.set_shader_parameter("patina_strength",1.0)
        finish.set_shader_parameter("speckle_strength",flecks[style-1])
        finish.set_shader_parameter("pot_center",center)
        finish.set_shader_parameter("pot_bottom",bounds.position.y)
        finish.set_shader_parameter("pot_height",maxf(bounds.size.y,0.001))
        var plain:=StandardMaterial3D.new()
        plain.albedo_color=colors[style-1]
        plain.roughness=0.78
        ceramic_finish_cache[key]=[finish,plain]
    var pair: Array=ceramic_finish_cache[key]
    return pair[1] if high_contrast else pair[0]

func _sync_one_ceramic_mesh(mesh: MeshInstance3D) -> void:
    var style: int=int(mesh.get_meta("ceramic_style",0))
    var sku: int=int(mesh.get_meta("ceramic_sku",4))
    var bounds: AABB=mesh.get_meta("ceramic_bounds",AABB())
    var original_finishes: Dictionary=mesh.get_meta("product_surface_finishes",{})
    for surface in mesh.get_meta("ceramic_surfaces",[]):
        var desired: Material=null
        if style>0:
            desired=_restored_surface(_ceramic_finish(sku,style,bounds),"ceramic",bool(mesh.get_meta("condition_restored_finish",false)))
        elif not high_contrast:
            desired=original_finishes.get(surface,null) as Material
        if mesh.get_surface_override_material(int(surface))!=desired:
            mesh.set_surface_override_material(int(surface),desired)

func _sync_ceramic_variant_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("ceramic_variant_surface"):
        if is_ancestor_of(node) and not node.is_queued_for_deletion() and node is MeshInstance3D:
            _sync_one_ceramic_mesh(node as MeshInstance3D)

# Five project-authored teddy profiles and the existing imported bear.
# Share a low-poly sphere and palette materials across every toy instance.
func _toy_part(parent: Node3D, label: String, at: Vector3, size: Vector3, color: Color, roughness: float = 0.92) -> MeshInstance3D:
    if toy_shared_sphere==null:
        toy_shared_sphere=SphereMesh.new()
        toy_shared_sphere.radius=0.5
        toy_shared_sphere.height=1.0
        toy_shared_sphere.radial_segments=16
        toy_shared_sphere.rings=8
    var kind: int=0
    if label.begins_with("Eye_"):
        kind=4
    elif label=="Nose":
        kind=-1
    elif label=="RepairPatch":
        kind=3
    elif label.begins_with("Bow"):
        kind=2
    elif label=="BellyPatch" or label=="Muzzle" or label.begins_with("InnerEar_") or label.begins_with("PawPatch_"):
        kind=1
    var key: String="%d:%s:%.2f" % [kind,color.to_html(),roughness]
    if not toy_material_cache.has(key):
        var plain:=StandardMaterial3D.new()
        plain.albedo_color=color
        plain.roughness=roughness
        var refined: Material=plain
        if kind>=0:
            var finish:=ShaderMaterial.new()
            finish.shader=preload("res://scripts/toy_fabric.gdshader")
            finish.set_shader_parameter("fabric_color",color)
            finish.set_shader_parameter("fabric_kind",kind)
            finish.set_shader_parameter("patina_strength",1.0)
            finish.set_shader_parameter("fabric_roughness",roughness)
            finish.set_shader_parameter("detail_strength",0.075 if kind==0 else (0.055 if kind<4 else 0.0))
            refined=finish
        toy_material_cache[key]=[refined,plain]
    var part:=MeshInstance3D.new()
    part.name=label
    part.mesh=toy_shared_sphere
    var pair: Array=toy_material_cache[key]
    part.material_override=pair[1] if high_contrast else pair[0]
    part.set_meta("toy_finish_key",key)
    part.set_meta("toy_finish_kind",kind)
    part.position=at
    part.scale=size
    parent.add_child(part)
    part.add_to_group("toy_finish_surface")
    return part

func _sync_toy_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("toy_finish_surface"):
        if not is_ancestor_of(node) or node.is_queued_for_deletion() or not node is MeshInstance3D:
            continue
        var mesh: MeshInstance3D=node as MeshInstance3D
        var key: String=str(mesh.get_meta("toy_finish_key",""))
        if toy_material_cache.has(key):
            _sync_one_toy_finish(mesh)

func _sync_one_toy_finish(mesh: MeshInstance3D) -> void:
    var key: String=str(mesh.get_meta("toy_finish_key",""))
    if not toy_material_cache.has(key):
        return
    var pair: Array=toy_material_cache[key]
    var kind: int=int(mesh.get_meta("toy_finish_kind",-1))
    var restored: bool=bool(mesh.get_meta("condition_restored_finish",false)) and kind in [0,1,2,3]
    mesh.material_override=_restored_surface(pair[1] if high_contrast else pair[0],"toy",restored)

func _make_toy_variant(parent: Node3D, location: Vector3, size_factor: float, variant: int) -> Node3D:
    var style: int=clampi(variant,0,TOY_APPEARANCE_COUNT-1)
    if style==0:
        var original: Node3D=_model(parent,"expanded/bear",location,size_factor)
        original.set_meta("textile_display_variant",0)
        original.set_meta("toy_style",0)
        return original
    var anchor:=Node3D.new()
    anchor.position=location
    parent.add_child(anchor)
    anchor.set_meta("textile_display_variant",style)
    anchor.set_meta("toy_style",style)
    var body:=Node3D.new()
    anchor.add_child(body)
    body.scale=Vector3.ONE*size_factor
    var colors: Array[Color]=[Color("a77956"),Color("d4c5aa"),Color("8c9d85"),Color("b88f99"),Color("77685f"),Color("c48b50"),Color("a0a0a0"),Color("e1cdb0"),Color("705244")]
    var contrast: Array[Color]=[Color("e0c6a0"),Color("efe2cc"),Color("c8d3b5"),Color("e9c6bf"),Color("cbb7a5"),Color("f0d9b3"),Color("d8d5cc"),Color("f6e8ce"),Color("b99b7b")]
    var heights: Array[float]=[0.25,0.31,0.23,0.29,0.34,0.27,0.35,0.21,0.32]
    var widths: Array[float]=[0.17,0.16,0.20,0.18,0.15,0.23,0.14,0.24,0.21]
    var h: float=heights[style-1]
    var w: float=widths[style-1]
    var fur: Color=colors[style-1]
    var trim: Color=contrast[style-1]
    var dark: Color=Color("3d3430")
    var torso_width: float=0.83 if style==6 else (0.60 if style==7 else 0.69)
    var torso_depth: float=0.76 if style==8 else 0.58
    _toy_part(body,"Torso",Vector3(0,h*0.39,0),Vector3(w*torso_width,h*0.52,w*torso_depth),fur)
    _toy_part(body,"BellyPatch",Vector3(0,h*0.38,w*(torso_depth*0.5-0.045)),Vector3(w*0.46,h*0.32,w*0.10),trim)
    _toy_part(body,"Head",Vector3(0,h*0.78,0),Vector3(w*0.80,h*0.40,w*0.68),fur)
    _toy_part(body,"Muzzle",Vector3(0,h*0.72,w*0.315),Vector3(w*0.38,h*0.15,w*0.20),trim)
    _toy_part(body,"Nose",Vector3(0,h*0.75,w*0.417),Vector3(w*0.105,h*0.045,w*0.065),dark,0.72)
    var ear_h: float=h*(0.18 if style==9 else (0.15 if style in [2,5] else 0.11))
    for side in [-1,1]:
        var suffix: String="L" if side<0 else "R"
        var x: float=float(side)
        _toy_part(body,"Ear_"+suffix,Vector3(x*w*0.30,h*0.91,0),Vector3(w*0.29,ear_h,w*0.23),fur)
        _toy_part(body,"InnerEar_"+suffix,Vector3(x*w*0.30,h*0.91,w*0.103),Vector3(w*0.16,ear_h*0.65,w*0.05),trim)
        _toy_part(body,"Eye_"+suffix,Vector3(x*w*0.16,h*0.81,w*0.325),Vector3(w*0.075,h*0.045,w*0.055),dark,0.65)
        var arm_length: float=0.42 if style==7 else (0.22 if style==3 else 0.30)
        var arm: MeshInstance3D=_toy_part(body,"Arm_"+suffix,Vector3(x*w*(0.46 if style==6 else 0.40),h*0.42,0),Vector3(w*0.24,h*arm_length,w*0.28),fur)
        arm.rotation.z=x*(0.65 if style==9 else (0.42 if style==6 else 0.24))
        var foot_depth: float=0.65 if style==8 else 0.47
        var foot_z: float=0.22 if style==8 else 0.15
        _toy_part(body,"Foot_"+suffix,Vector3(x*w*0.24,h*0.09,w*foot_z),Vector3(w*0.34,h*0.18,w*foot_depth),fur)
        _toy_part(body,"PawPatch_"+suffix,Vector3(x*w*0.24,h*0.09,w*(foot_z+foot_depth*0.5-0.025)),Vector3(w*0.20,h*0.10,w*0.08),trim)
    if style in [1,4,9]:
        for side in [-1,1]:
            _toy_part(body,"Bow_"+("L" if side<0 else "R"),Vector3(float(side)*w*0.12,h*0.57,w*0.29),Vector3(w*0.25,h*0.08,w*0.09),Color("8b5350"))
        _toy_part(body,"BowKnot",Vector3(0,h*0.57,w*0.34),Vector3(w*0.11,h*0.07,w*0.10),Color("8b5350"))
    if style in [5,7]:
        _toy_part(body,"RepairPatch",Vector3(w*0.17,h*0.32,w*0.26),Vector3(w*0.16,h*0.10,w*0.035),Color("a2937a"))
    return anchor

# All retail/held/checkout merchandise use one appearance constructor.
# Ordinal-dependent shelf presentation remains separate from SKU identity.
# Lamp finish library: five cloth profiles with a static plain fallback.
# Imported floor lamps retain geometry, including their original collision fit.
func _lamp_cloth_finish(tint: Color, style: int) -> Material:
    var key: String="%s:%d" % [tint.to_html(),style]
    if not lamp_cloth_cache.has(key):
        var finish:=ShaderMaterial.new()
        finish.shader=preload("res://scripts/merchandise_lamp_cloth.gdshader")
        finish.set_shader_parameter("cloth_color",tint)
        finish.set_shader_parameter("weave_strength",0.035 if style==3 else 0.055)
        finish.set_shader_parameter("cloth_pattern",1 if style in [2,5] else 0)
        finish.set_shader_parameter("patina_strength",1.0)
        var plain:=StandardMaterial3D.new()
        plain.albedo_color=tint
        plain.roughness=0.86
        lamp_cloth_cache[key]=[finish,plain]
    var pair: Array=lamp_cloth_cache[key]
    return pair[1] if high_contrast else pair[0]

func _floor_lamp_metal_finish(style: int) -> Material:
    if not floor_lamp_metal_cache.has(style):
        var colors: Array[Color]=[Color("ad8c55"),Color("65746e"),Color("d1bfa2"),Color("565958"),Color("a77e6c")]
        var material:=StandardMaterial3D.new()
        material.albedo_color=colors[style-1]
        material.metallic=0.48 if style in [1,4] else 0.15
        material.roughness=0.46 if style in [1,4] else 0.72
        var plain: StandardMaterial3D=material.duplicate() as StandardMaterial3D
        plain.metallic=0.0
        plain.roughness=0.8
        floor_lamp_metal_cache[style]=[material,plain]
    var pair: Array=floor_lamp_metal_cache[style]
    return pair[1] if high_contrast else pair[0]

func _apply_table_lamp_cloth(root: Node3D, tint: Color, style: int) -> void:
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.name in ["LampShade","ShadeCrown"] or mesh.get_parent().name in ["LampShade","ShadeCrown"]:
            mesh.set_meta("merchandise_lamp_tint",tint)
            mesh.set_meta("merchandise_lamp_style",style)
            mesh.add_to_group("merchandise_lamp_finish")
            mesh.material_override=_lamp_cloth_finish(tint,style)

# Four modular floor lamp silhouettes. Fit within the imported asset's
# original bounds so showroom and warehouse physics remain unchanged.
func _build_modular_floor_lamp(parent: Node3D, style: int) -> Node3D:
    var model:=Node3D.new()
    model.name="FloorLampModular"
    parent.add_child(model)
    var profile: int=style-6
    var shade_colors: Array[Color]=[Color("ded8bf"),Color("c69d8d"),Color("9cb1a0"),Color("e2caa2")]
    var base_colors: Array[Color]=[Color("ad8c55"),Color("a77e6c"),Color("65746e"),Color("d1bfa2")]
    var shade: Color=shade_colors[profile]
    var base: Color=base_colors[profile]
    var h: float=0.86
    var radius: float=0.073
    if style==7:
        _box(model,Vector3(0,0.014,0),Vector3(0.14,0.028,0.14),base,"FloorSquareBase")
    elif style==8:
        for angle in [0.0,TAU/3.0,TAU*2.0/3.0]:
            var leg: Node3D=_box(model,Vector3(cos(angle)*0.034,0.014,sin(angle)*0.034),Vector3(0.073,0.028,0.018),base,"FloorTripodFoot")
            leg.rotation.y=-angle
    else:
        _lamp_frustum(model,Vector3(0,0.015,0),0.055,0.073,0.03,base,0.35,0.65,"FloorRoundBase")
    if style==9:
        # Short offset segments suggest an arched upper stem.
        var points: Array[Vector3]=[Vector3(-0.034,0.03,0),Vector3(-0.034,0.52,0),Vector3(-0.022,0.61,0),Vector3(0.012,0.67,0),Vector3(0.046,0.69,0)]
        for i in range(points.size()-1):
            var a: Vector3=points[i]
            var b: Vector3=points[i+1]
            var delta: Vector3=b-a
            _lamp_frustum(model,(a+b)*0.5,0.007,0.007,delta.length(),base,0.35,0.55,"FloorArcSegment")
            var segment: MeshInstance3D=model.get_child(model.get_child_count()-1) as MeshInstance3D
            segment.quaternion=Quaternion(Vector3.UP,delta.normalized())
    else:
        _lamp_frustum(model,Vector3(0,0.36,0),0.008,0.011,0.66,base,0.35,0.55,"FloorStraightStem")
        if style==7:
            _lamp_frustum(model,Vector3(0,0.17,0),0.027,0.042,0.20,base,0.0,0.40,"FloorCeramicBody")
    var shade_x: float=0.046 if style==9 else 0.0
    if style==8:
        _box(model,Vector3(shade_x,h-0.09,0),Vector3(0.14,0.16,0.14),shade,"LampShade")
    else:
        var top_radius: float=radius if style==6 else radius*0.55
        _lamp_frustum(model,Vector3(shade_x,h-0.09,0),top_radius,radius,0.18,shade,0.0,0.86,"LampShade")
    _apply_table_lamp_cloth(model,shade,profile+1)
    return model

func _apply_floor_lamp_variant(root: Node3D, variant: int) -> void:
    var style: int=clampi(variant,0,FLOOR_LAMP_APPEARANCE_COUNT-1)
    if int(root.get_meta("lamp_style",-1))==style:
        return
    if not root.has_meta("floor_lamp_original_bounds"):
        root.set_meta("floor_lamp_original_bounds",_preview_mesh_bounds(root,Transform3D.IDENTITY))
    var old: Node3D=root.get_node_or_null("FloorLampModular") as Node3D
    if old!=null:
        root.remove_child(old)
        old.queue_free()
    for child in root.get_children():
        if child is Node3D:
            (child as Node3D).visible=style<6
    root.set_meta("lamp_style",style)
    root.set_meta("textile_display_variant",style)
    if style>=6:
        var envelope: AABB=root.get_meta("floor_lamp_original_bounds")
        var modular: Node3D=_build_modular_floor_lamp(root,style)
        var center: Vector3=envelope.get_center()
        _fit_reserve_model(modular,envelope.size,Vector3(center.x,envelope.position.y,center.z))
        return
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.mesh==null:
            continue
        var surfaces: Dictionary={}
        for surface in range(mesh.mesh.get_surface_count()):
            var original: Material=mesh.mesh.surface_get_material(surface)
            if original!=null and original.resource_name.to_lower() in ["metal","lamp"]:
                surfaces[surface]=original.resource_name.to_lower()
        if surfaces.is_empty():
            continue
        mesh.set_meta("floor_lamp_surfaces",surfaces)
        mesh.set_meta("merchandise_lamp_style",style)
        if not mesh.is_in_group("merchandise_lamp_finish"):
            mesh.add_to_group("merchandise_lamp_finish")
        _sync_one_merchandise_lamp(mesh)

func _sync_one_merchandise_lamp(mesh: MeshInstance3D) -> void:
    var style: int=int(mesh.get_meta("merchandise_lamp_style",0))
    if mesh.has_meta("floor_lamp_surfaces"):
        var shades: Array[Color]=[Color("e2caa2"),Color("9cb1a0"),Color("ded8bf"),Color("8b9b9d"),Color("c69d8d")]
        var surfaces: Dictionary=mesh.get_meta("floor_lamp_surfaces",{})
        for surface in surfaces:
            var desired: Material=null
            if style>0:
                desired=_restored_surface(_lamp_cloth_finish(shades[style-1],style),"lamp_cloth",bool(mesh.get_meta("condition_restored_finish",false))) if surfaces[surface]=="lamp" else _restored_surface(_floor_lamp_metal_finish(style),"metal",bool(mesh.get_meta("condition_restored_finish",false)))
            mesh.set_surface_override_material(int(surface),desired)
    elif style>0 and mesh.has_meta("merchandise_lamp_tint"):
        mesh.material_override=_restored_surface(_lamp_cloth_finish(mesh.get_meta("merchandise_lamp_tint"),style),"lamp_cloth",bool(mesh.get_meta("condition_restored_finish",false)))

func _sync_merchandise_lamp_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("merchandise_lamp_finish"):
        if is_ancestor_of(node) and not node.is_queued_for_deletion() and node is MeshInstance3D:
            _sync_one_merchandise_lamp(node as MeshInstance3D)

# Two procedural, periodic, mipmapped grayscale modulation maps. No imported
# texture replacement, per-item textures, screen reads or animated surface noise.
func _make_shell_patina_texture(strength: float) -> ImageTexture:
    var image: Image=Image.create_empty(64,64,false,Image.FORMAT_RGB8)
    for y in range(64):
        for x in range(64):
            var u: float=TAU*float(x)/64.0
            var v: float=TAU*float(y)/64.0
            var cloud: float=smoothstep(0.15,0.9,0.6*sin(2.0*u+v)+0.4*cos(3.0*v-u))
            var rub: float=smoothstep(0.48,0.95,sin(3.0*u-2.0*v+0.45*sin(v)))
            var tone: float=1.0-strength*(0.65*cloud+0.35*rub)
            image.set_pixel(x,y,Color(tone,tone,tone))
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

func _apply_shell_patina(finish: StandardMaterial3D) -> void:
    # Only audited opaque, untextured replacement surfaces. Do not alter
    # existing mapping or texture slots on imported resources.
    if finish.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or finish.albedo_texture!=null or finish.normal_texture!=null or finish.roughness_texture!=null or finish.metallic_texture!=null or finish.ao_texture!=null:
        return
    if shell_patina_texture==null:
        shell_patina_texture=_make_shell_patina_texture(0.26)
        shell_restored_texture=_make_shell_patina_texture(0.045)
    finish.albedo_texture=shell_patina_texture
    finish.uv1_triplanar=true
    finish.uv1_world_triplanar=false
    finish.uv1_scale=Vector3.ONE*3.5
    finish.texture_repeat=true
    finish.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

# The imported appliances keep their geometry, transparent glass, and metal trim.
# Recolor only the authored shell surfaces, not glazing, controls or handles.
func _kitchen_shell_surface(sku: int, source: Material) -> bool:
    return source!=null and source.resource_name.to_lower()==("metallight" if sku==17 else "metalmedium")
func _apply_kitchen_variant(root: Node3D, sku: int, variant: int) -> void:
    var style: int=clampi(variant,0,5)
    if int(root.get_meta("kitchen_style",-1))==style and int(root.get_meta("kitchen_sku",-1))==sku:
        return
    root.set_meta("kitchen_style",style)
    root.set_meta("kitchen_sku",sku)
    root.set_meta("textile_display_variant",style)
    var colors: Array[Color]=[Color("e3d4b5"),Color("839e8e"),Color("b47773"),Color("718d9d"),Color("655d51")]
    var roughness: Array[float]=[0.34,0.42,0.31,0.38,0.56]
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.mesh==null:
            continue
        var finishes: Dictionary={}
        var originals: Dictionary=mesh.get_meta("product_surface_finishes",{})
        for surface in range(mesh.mesh.get_surface_count()):
            var source: StandardMaterial3D=mesh.mesh.surface_get_material(surface) as StandardMaterial3D
            if not _kitchen_shell_surface(sku,source):
                continue
            if style==0:
                mesh.set_surface_override_material(surface,null if high_contrast else originals.get(surface,null) as Material)
                continue
            var lid: bool=sku==8 and str(mesh.name).to_lower()=="blendertop"
            var key: String="%d:%d:%d:%d" % [sku,style,source.get_instance_id(),int(lid)]
            if not kitchen_finish_cache.has(key):
                var finish: StandardMaterial3D=source.duplicate() as StandardMaterial3D
                finish.albedo_color=colors[style-1].darkened(0.12) if lid else colors[style-1]
                finish.metallic=0.0 if lid else 0.12
                finish.roughness=0.52 if lid else roughness[style-1]
                _apply_shell_patina(finish)
                kitchen_finish_cache[key]=finish
            finishes[surface]=[kitchen_finish_cache[key],originals.get(surface,null)]
        if not finishes.is_empty():
            mesh.set_meta("kitchen_variant_finishes",finishes)
            if not mesh.is_in_group("kitchen_variant_surface"):
                mesh.add_to_group("kitchen_variant_surface")
            _sync_one_kitchen_mesh(mesh)
        elif mesh.has_meta("kitchen_variant_finishes"):
            mesh.remove_meta("kitchen_variant_finishes")
            if mesh.is_in_group("kitchen_variant_surface"):
                mesh.remove_from_group("kitchen_variant_surface")

func _sync_one_kitchen_mesh(mesh: MeshInstance3D) -> void:
    var finishes: Dictionary=mesh.get_meta("kitchen_variant_finishes",{})
    for surface in finishes:
        var pair: Array=finishes[surface]
        var desired: Material=null if high_contrast else _restored_surface(pair[0],"kitchen_enamel",bool(mesh.get_meta("condition_restored_finish",false)))
        if mesh.get_surface_override_material(int(surface))!=desired:
            mesh.set_surface_override_material(int(surface),desired)

func _sync_kitchen_variant_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("kitchen_variant_surface"):
        if is_ancestor_of(node) and not node.is_queued_for_deletion() and node is MeshInstance3D:
            _sync_one_kitchen_mesh(node as MeshInstance3D)

# Imported material slots were audited: wood cabinetry or dark chassis only.
# Screen faces (metal), speaker grille and keyboard key surfaces remain original.
func _tech_shell_surface(sku: int, source: Material) -> bool:
    return source!=null and source.resource_name.to_lower()==("wood" if sku in [3,7] else "metaldark")

func _apply_tech_variant(root: Node3D, sku: int, variant: int) -> void:
    var style: int=clampi(variant,0,5)
    if int(root.get_meta("tech_style",-1))==style and int(root.get_meta("tech_sku",-1))==sku:
        return
    root.set_meta("tech_style",style)
    root.set_meta("tech_sku",sku)
    root.set_meta("textile_display_variant",style)
    var wood: bool=sku in [3,7]
    # Explicit typed assignments avoid Godot 4.4 returning an untyped Array from a ternary.
    var colors: Array[Color]=[Color("d9ccb5"),Color("8c9d97"),Color("71869b"),Color("7e6f68"),Color("b3a9a0")]
    var roughness: Array[float]=[0.52,0.55,0.40,0.62,0.46]
    if wood:
        colors.assign([Color("b38a60"),Color("76513c"),Color("55463a"),Color("c9b89b"),Color("8b9a83")])
        roughness.assign([0.68,0.60,0.75,0.73,0.66])
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.mesh==null:
            continue
        var finishes: Dictionary={}
        var originals: Dictionary=mesh.get_meta("product_surface_finishes",{})
        for surface in range(mesh.mesh.get_surface_count()):
            var source: StandardMaterial3D=mesh.mesh.surface_get_material(surface) as StandardMaterial3D
            if not _tech_shell_surface(sku,source):
                continue
            var original: Material=originals.get(surface,null) as Material
            if style==0:
                mesh.set_surface_override_material(surface,null if high_contrast else original)
                continue
            var key: String="%d:%d:%d" % [sku,style,source.get_instance_id()]
            if not tech_finish_cache.has(key):
                var finish: StandardMaterial3D=source.duplicate() as StandardMaterial3D
                finish.albedo_color=colors[style-1]
                finish.roughness=roughness[style-1]
                finish.metallic=0.0 if wood or sku==18 else 0.10
                _apply_shell_patina(finish)
                tech_finish_cache[key]=finish
            finishes[surface]=tech_finish_cache[key]
        if not finishes.is_empty():
            mesh.set_meta("tech_variant_finishes",finishes)
            mesh.set_meta("tech_restoration_profile","tech_wood" if wood else "tech_chassis")
            if not mesh.is_in_group("tech_variant_surface"):
                mesh.add_to_group("tech_variant_surface")
            _sync_one_tech_mesh(mesh)
        elif mesh.has_meta("tech_variant_finishes"):
            mesh.remove_meta("tech_variant_finishes")
            mesh.remove_meta("tech_restoration_profile")
            if mesh.is_in_group("tech_variant_surface"):
                mesh.remove_from_group("tech_variant_surface")

func _sync_one_tech_mesh(mesh: MeshInstance3D) -> void:
    var finishes: Dictionary=mesh.get_meta("tech_variant_finishes",{})
    var profile: String=str(mesh.get_meta("tech_restoration_profile","tech_chassis"))
    for surface in finishes:
        var desired: Material=null if high_contrast else _restored_surface(finishes[surface],profile,bool(mesh.get_meta("condition_restored_finish",false)))
        if mesh.get_surface_override_material(int(surface))!=desired:
            mesh.set_surface_override_material(int(surface),desired)

func _sync_tech_variant_finishes() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("tech_variant_surface"):
        if is_ancestor_of(node) and not node.is_queued_for_deletion() and node is MeshInstance3D:
            _sync_one_tech_mesh(node as MeshInstance3D)

func _make_merchandise_appearance(parent: Node3D, sku: int, location: Vector3, size_factor: float, style: int, ordinal: int = -1) -> Node3D:
    var visual: Node3D
    if sku==0:
        visual=_make_radio_variant(parent,location,size_factor,style)
    elif sku in [2,11]:
        visual=_make_lamp_variant(parent,sku,location,size_factor,style)
    elif sku==16:
        visual=_make_luggage_variant(parent,location,size_factor,style)
    elif sku in [1,10]:
        visual=_make_book_variant(parent,sku,location,size_factor,style)
    elif sku==19:
        visual=_make_toy_variant(parent,location,size_factor,style)
    elif sku==26 and ordinal>=0 and ordinal%2==1:
        visual=_make_rolled_rug_display(parent)
        visual.position=location
    else:
        visual=_model(parent,str(PRODUCTS[sku]["model"]),location,size_factor)
        if sku in TECH_APPEARANCE_SKUS:
            _apply_tech_variant(visual,sku,style)
        elif sku in KITCHEN_APPEARANCE_SKUS:
            _apply_kitchen_variant(visual,sku,style)
        elif sku in [4,13]:
            _apply_ceramic_variant(visual,sku,style)
        elif sku in WOOD_FURNITURE_SKUS:
            _apply_furniture_variant(visual,style)
        elif sku==20:
            _apply_floor_lamp_variant(visual,style)
    if sku==22 and ordinal>=0:
        _shape_cushion_display(visual,ordinal)
    if sku in [22,25,26]:
        _apply_textile_display_variant(visual,style)
    if sku in APPEARANCE_VARIANT_SKUS:
        visual.set_meta("textile_display_variant",style)
    return visual

func _appearance_variant_count(sku: int) -> int:
    if sku==16:
        return LUGGAGE_APPEARANCE_COUNT
    if sku==20:
        return FLOOR_LAMP_APPEARANCE_COUNT
    if sku==19:
        return TOY_APPEARANCE_COUNT
    if sku in [4,13]:
        return CERAMIC_APPEARANCE_COUNT
    return 6 if sku in APPEARANCE_VARIANT_SKUS else 0

func _textile_variant_for_unit(sku: int, unit: int) -> int:
    var sequence: Array=textile_stock_variants.get(str(sku),[])
    return int(sequence[unit]) if unit>=0 and unit<sequence.size() else (0 if sku in KITCHEN_APPEARANCE_SKUS or sku in TECH_APPEARANCE_SKUS else posmod(unit,6))

# Choose an under-represented colorway across displayed and reserve stock.
# Once purchased, keep its colorway even if a later transfer creates a duplicate.
func _choose_textile_variant(sku: int, shelf: Array, reserve: Array) -> int:
    if sku not in APPEARANCE_VARIANT_SKUS:
        return -1
    var count: int=_appearance_variant_count(sku)
    var counts: Array[int]=[]
    counts.resize(count)
    counts.fill(0)
    for sequence in [shelf,reserve]:
        for variant in sequence:
            if int(variant)>=0 and int(variant)<count:
                counts[int(variant)]+=1
    var minimum: int=int(counts.min())
    var available: Array[int]=[]
    for variant in range(count):
        if counts[variant]==minimum:
            available.append(variant)
    return available[textile_variant_rng.randi_range(0,available.size()-1)]

func _baseline_condition(sku: int) -> int:
    return maxi(0,ITEM_CONDITION_NAMES.find(str(PRODUCTS[sku].get("condition","Good"))))

func _new_condition(sku: int, ordinal: int=0) -> int:
    # Deterministic variation, independent of the appearance RNG and economy.
    return clampi(_baseline_condition(sku)+posmod(total_wholesale+sku+day+ordinal,3)-1,0,2)

func _held_condition_record() -> int:
    return held_condition if held_condition>=0 else (_baseline_condition(carrying) if carrying>=0 and carrying<PRODUCTS.size() else 0)

func _condition_label(record: int) -> String:
    return ITEM_CONDITION_NAMES[posmod(record,3)] if record>=3 else "NOT INSPECTED"

# Advisory valuation anchored to the catalogue base, not the mutable asking price.
# An unknown condition has no quote; actual checkout remains SKU-priced.
# Unit price is derived, never written back into the catalogue price.
# Consignment still has a SKU-level settlement ledger, so preserve its price.
func _condition_asking_price(sku: int, record: int) -> int:
    if sku<0 or sku>=prices.size():
        return 0
    return clampi(prices[sku]+_condition_price_adjustment(sku,record),1,999)

func _condition_price_adjustment(sku: int, record: int) -> int:
    if sku<0 or sku>=prices.size() or record<3 or not _valid_condition_record(record) or consignment_stock[sku]>0:
        return 0
    return int([-2,0,5][posmod(record,3)])

func _unit_asking_price(sku: int, ordinal: int) -> int:
    if sku<0 or sku>=prices.size():
        return 0
    if ordinal<0 or ordinal>=stock[sku]:
        return prices[sku]
    var records: Array=_condition_sequence(condition_shelf,sku,stock[sku])
    return _condition_asking_price(sku,int(records[ordinal]))

func _next_unit_price(sku: int) -> int:
    if sku<0 or sku>=prices.size():
        return 0
    return _unit_asking_price(sku,stock[sku]-1)

func _condition_estimate(sku: int, record: int) -> int:
    if sku<0 or sku>=PRODUCTS.size() or record<3 or not _valid_condition_record(record):
        return -1
    var adjustment: int=int([-2,0,5][posmod(record,3)])
    return clampi(int(PRODUCTS[sku]["base"])+adjustment,1,999)

func _condition_sequence(ledger: Dictionary, sku: int, count: int) -> Array:
    var raw: Array=ledger.get(str(sku),[])
    var sequence: Array=[]
    for i in range(maxi(0,count)):
        sequence.append(int(raw[i]) if i<raw.size() else _baseline_condition(sku))
    return sequence

func _valid_acquired_day(value: Variant) -> bool:
    return _valid_save_number(value) and float(value)==floorf(float(value)) and float(value)>=1.0 and float(value)<=float(day)

func _acquired_sequence(ledger: Dictionary, sku: int, count: int) -> Array:
    var sequence: Array=[]
    var raw: Variant=ledger.get(str(sku),[])
    var aligned: bool=raw is Array and raw.size()==count
    for i in range(maxi(0,count)):
        var value: Variant=raw[i] if aligned else -1
        sequence.append(int(value) if _valid_acquired_day(value) else -1)
    return sequence

func _write_acquired_sequence(ledger: Dictionary, sku: int, sequence: Array) -> void:
    for value in sequence:
        if int(value)>0:
            ledger[str(sku)]=sequence
            return
    ledger.erase(str(sku))

func _acquired_arrival(ledger: Dictionary, sku: int, count: int, amount: int, acquired_day: int) -> void:
    var sequence: Array=_acquired_sequence(ledger,sku,count-amount)
    for i in range(amount):
        sequence.append(acquired_day if _valid_acquired_day(acquired_day) else -1)
    _write_acquired_sequence(ledger,sku,sequence)

func _acquired_remove(ledger: Dictionary, sku: int, count: int, ordinal: int) -> int:
    var sequence: Array=_acquired_sequence(ledger,sku,count+1)
    if ordinal<0 or ordinal>=sequence.size():
        ledger.erase(str(sku))
        return -1
    var removed: int=int(sequence.pop_at(ordinal))
    _write_acquired_sequence(ledger,sku,sequence)
    return removed

func _restore_acquired_ledger(raw: Variant, counts: Array) -> Dictionary:
    var result: Dictionary={}
    if not raw is Dictionary:
        return result
    for sku in range(PRODUCTS.size()):
        _write_acquired_sequence(result,sku,_acquired_sequence(raw,sku,int(counts[sku])))
    return result

# Read-only signal: length of ownership is not proof of low demand.
func _oldest_stock_snapshot() -> Dictionary:
    var result: Dictionary={"sku":-1,"days":-1,"location":"","known":0,"unknown":0}
    for sku in range(PRODUCTS.size()):
        for location in ["display","reserve"]:
            var ledger: Dictionary=acquired_shelf if location=="display" else acquired_reserve
            var count: int=int(stock[sku]) if location=="display" else int(backroom_stock[sku])
            for acquired in _acquired_sequence(ledger,sku,count):
                if int(acquired)<1:
                    result["unknown"]+=1
                    continue
                result["known"]+=1
                var age: int=day-int(acquired)
                if age>int(result["days"]):
                    result["sku"]=sku
                    result["days"]=age
                    result["location"]=location
    if carrying>=0 and carrying<PRODUCTS.size():
        if _valid_acquired_day(held_acquired_day):
            result["known"]+=1
            if day-held_acquired_day>int(result["days"]):
                result["sku"]=carrying
                result["days"]=day-held_acquired_day
                result["location"]="in hand"
        else:
            result["unknown"]+=1
    return result

func _stock_age_tip() -> String:
    var oldest: Dictionary=_oldest_stock_snapshot()
    if int(oldest["sku"])<0 or int(oldest["days"])<3:
        return ""
    return "Stock check: %s held %d days." % [str(PRODUCTS[int(oldest["sku"])]["name"]),int(oldest["days"])]

func _condition_arrival(ledger: Dictionary, sku: int, count: int, amount: int, fixed: int=-1) -> void:
    var sequence: Array=_condition_sequence(ledger,sku,count-amount)
    for i in range(amount):
        sequence.append(fixed if fixed>=0 else _new_condition(sku,i))
    ledger[str(sku)]=sequence

func _condition_remove(ledger: Dictionary, sku: int, count: int, ordinal: int) -> int:
    var sequence: Array=_condition_sequence(ledger,sku,count+1)
    var record: int=int(sequence.pop_at(clampi(ordinal,0,sequence.size()-1)))
    if sequence.is_empty():
        ledger.erase(str(sku))
    else:
        ledger[str(sku)]=sequence
    return record

func _valid_condition_record(value: Variant) -> bool:
    if not _valid_save_number(value) or float(value)!=floorf(float(value)):
        return false
    return (float(value)>=0.0 and float(value)<=8.0) or float(value)==float(ITEM_REPAIRED_RECORD)

func _restore_condition_ledger(raw: Variant, counts: Array) -> Dictionary:
    var result: Dictionary={}
    if not raw is Dictionary:
        return result
    for sku in range(PRODUCTS.size()):
        var values: Variant=raw.get(str(sku),[])
        if not values is Array or values.is_empty() or values.size()!=int(counts[sku]):
            continue
        var sequence: Array=[]
        for value in values:
            if not _valid_condition_record(value):
                break
            sequence.append(int(value))
        if sequence.size()==values.size():
            result[str(sku)]=sequence
    return result

func _inspect_held_condition() -> bool:
    if carrying<0 or tutorial_active or control_practice_stage>0 or not _world_guides_available():
        return false
    var old: int=held_condition
    var record: int=_held_condition_record()
    if record>=3:
        _message("Already inspected: %s." % _condition_label(record))
        return false
    held_condition=record+3
    if not _save_game():
        held_condition=old
        _message("Inspection not saved. Please retry.")
        _request_ui_cue("error")
        _refresh_receiving_status()
        return false
    _refresh_held_condition_metadata()
    _refresh_receiving_status()
    _play_restoration_feedback()
    _message("Inspected: %s · %s." % [str(PRODUCTS[carrying]["name"]),_condition_label(held_condition)])
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

# Cleaning is a single care step, not a repair; the derived unit price follows the grade.
# One level of improvement only for Well-Loved items. Other grades stay the same.
func _clean_held_condition() -> bool:
    if carrying<0 or tutorial_active or control_practice_stage>0 or not _world_guides_available():
        return false
    var record: int=_held_condition_record()
    if record<3:
        _message("Inspect the item before cleaning.")
        return false
    if record>=6:
        _message("This item is already cleaned.")
        return false
    var old: int=held_condition
    held_condition=6+maxi(1,posmod(record,3))
    if not _save_game():
        held_condition=old
        _message("Cleaning not saved. Please retry.")
        _request_ui_cue("error")
        _refresh_receiving_status()
        return false
    _refresh_held_condition_metadata()
    _refresh_receiving_status()
    _play_restoration_feedback()
    _message("Cleaned: %s · %s." % [str(PRODUCTS[carrying]["name"]),_condition_label(held_condition)])
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

# Advisory marginal return, using the same actual asking-price rule as checkout.
# Not a sale forecast: the customer may negotiate or decline the item.
func _restoration_quote(sku: int, record: int) -> Dictionary:
    if sku<0 or sku>=prices.size() or record!=7:
        return {}
    var before: int=_condition_asking_price(sku,record)
    var after: int=_condition_asking_price(sku,ITEM_REPAIRED_RECORD)
    return {"before":before,"after":after,"cost":ITEM_REPAIR_COST,"net":after-before-ITEM_REPAIR_COST}

func _restoration_quote_hint() -> String:
    var quote: Dictionary=_restoration_quote(carrying,_held_condition_record())
    if quote.is_empty():
        return "Inspect and clean first"
    var net: int=int(quote["net"])
    var change: String=("+$%d" % net) if net>=0 else ("-$%d" % absi(net))
    return "$%d → $%d; net %s if sold" % [quote["before"],quote["after"],change]

func _repair_action_label() -> String:
    if carrying<0:
        return "BRING AN ITEM"
    var record: int=_held_condition_record()
    if record<3:
        return "INSPECT FIRST"
    if record<6:
        return "CLEAN FIRST"
    if record==ITEM_REPAIRED_RECORD:
        return "ALREADY RESTORED"
    if record==8:
        return "NO REPAIR NEEDED"
    if record!=7:
        return "NOT ELIGIBLE"
    if cash<ITEM_REPAIR_COST:
        return "NEED $%d" % ITEM_REPAIR_COST
    return "E / A · REPAIR $%d" % ITEM_REPAIR_COST

# Abstract minor restoration, not a simulation of real appliance repair.
# A cleaned Good unit may be restored once; its base SKU price is unchanged.
func _repair_held_condition() -> bool:
    if carrying<0 or tutorial_active or control_practice_stage>0 or not _world_guides_available():
        return false
    if _held_condition_record()!=7 or cash<ITEM_REPAIR_COST:
        _message(_repair_action_label())
        return false
    var old_condition: int=held_condition
    var old_cash: int=cash
    var old_day_cost: int=day_cost
    held_condition=ITEM_REPAIRED_RECORD
    cash-=ITEM_REPAIR_COST
    day_cost+=ITEM_REPAIR_COST
    if not _save_game():
        held_condition=old_condition
        cash=old_cash
        day_cost=old_day_cost
        _message("Restoration not saved. Please retry.")
        _request_ui_cue("error")
        _refresh_receiving_status()
        _refresh_ui()
        return false
    _refresh_held_condition_metadata()
    _refresh_receiving_status()
    _play_restoration_feedback()
    _message("Restored: %s · %s. Cost $%d." % [str(PRODUCTS[carrying]["name"]),_condition_label(held_condition),ITEM_REPAIR_COST])
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

# Apply restoration without changing appearance IDs, model dimensions or shared source assets.
func _condition_wear_count(record: int) -> int:
    if not _valid_condition_record(record):
        return 0
    if record==ITEM_REPAIRED_RECORD or posmod(record,3)==2:
        return 0
    if record>=6:
        return 1
    return 3 if posmod(record,3)==0 else 2

func _apply_item_condition_visual(root: Node3D, record: int) -> void:
    var restored: bool=record==ITEM_REPAIRED_RECORD
    root.set_meta("condition_record",record)
    root.set_meta("condition_cleaned",record>=6)
    root.set_meta("condition_repaired",restored)
    # Original wear accents remain part of the same model. Cleaning removes
    # minor scuffs, while excellent/restored units have no raised scuffs.
    var wear_count: int=_condition_wear_count(record)
    for mark in root.find_children("WearMark*","Node3D",true,false):
        var ordinal: int=int(str(mark.name).get_slice("_",1))
        (mark as Node3D).visible=ordinal<wear_count
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.has_meta("vintage_cloth_index"):
            mesh.set_meta("folded_care_stage",2 if restored else (1 if record>=6 else 0))
            _sync_one_vintage_cloth(mesh)
        if bool(mesh.get_meta("condition_restored_finish",false))==restored:
            continue
        mesh.set_meta("condition_restored_finish",restored)
        if mesh.has_meta("furniture_wood_surfaces"):
            var style: int=int(mesh.get_meta("furniture_style",0))
            var wood_bounds: Dictionary=mesh.get_meta("furniture_wood_bounds",{})
            for surface in mesh.get_meta("furniture_wood_surfaces",[]):
                var bounds: AABB=wood_bounds.get(surface,AABB())
                mesh.set_surface_override_material(int(surface),_furniture_finish(style,bounds,restored))
        if mesh.has_meta("radio_finish_key"):
            _sync_one_radio_finish(mesh)
        if mesh.has_meta("tech_variant_finishes"):
            _sync_one_tech_mesh(mesh)
        if mesh.has_meta("kitchen_variant_finishes"):
            _sync_one_kitchen_mesh(mesh)
        if mesh.has_meta("luggage_finish_key"):
            _sync_one_luggage_finish(mesh)
        if mesh.has_meta("ceramic_surfaces"):
            _sync_one_ceramic_mesh(mesh)
        if mesh.has_meta("toy_finish_key"):
            _sync_one_toy_finish(mesh)
        if mesh.has_meta("book_finish_key"):
            _sync_one_book_finish(mesh)
        if mesh.has_meta("floor_lamp_surfaces") or mesh.has_meta("merchandise_lamp_tint"):
            _sync_one_merchandise_lamp(mesh)
        if mesh.has_meta("display_textile_finishes"):
            _sync_one_display_textile(mesh)

func _refresh_held_condition_metadata() -> void:
    if held_item==null or carrying<0:
        return
    for visual in held_item.get_children():
        _apply_item_condition_visual(visual as Node3D,_held_condition_record())

func _current_textile_shelf(sku: int, count: int) -> Array:
    var sequence: Array=[]
    for unit in range(clampi(count,0,SHELF_CAPACITY)):
        sequence.append(_textile_variant_for_unit(sku,unit))
    return sequence

func _current_textile_reserve(sku: int, count: int) -> Array:
    var recorded: Array=textile_reserve_variants.get(str(sku),[])
    var sequence: Array=[]
    for unit in range(clampi(count,0,_active_backroom_capacity())):
        sequence.append(int(recorded[unit]) if unit<recorded.size() else -1)
    return sequence

func _new_textile_purchase(sku: int) -> int:
    if sku not in APPEARANCE_VARIANT_SKUS:
        return -1
    return _choose_textile_variant(sku,_current_textile_shelf(sku,stock[sku]),_current_textile_reserve(sku,backroom_stock[sku]))

func _record_textile_reserve_arrival(sku: int, fixed_variant: int = -1) -> void:
    if sku not in APPEARANCE_VARIANT_SKUS:
        return
    var sequence: Array=_current_textile_reserve(sku,backroom_stock[sku]-1)
    var variant: int=fixed_variant
    if variant<0:
        variant=_choose_textile_variant(sku,_current_textile_shelf(sku,stock[sku]),sequence)
    sequence.append(variant)
    textile_reserve_variants[str(sku)]=sequence

# Called just after the original quantity decrement. FIFO reserve order.
func _take_textile_reserve_variant(sku: int) -> int:
    if sku not in APPEARANCE_VARIANT_SKUS:
        return -1
    var sequence: Array=_current_textile_reserve(sku,backroom_stock[sku]+1)
    var variant: int=int(sequence.pop_front()) if not sequence.is_empty() else -1
    if sequence.is_empty():
        textile_reserve_variants.erase(str(sku))
    else:
        textile_reserve_variants[str(sku)]=sequence
    if variant<0:
        # Old luggage saves show the original model in reserve, so preserve it.
        variant=0 if sku in [1,4,10,13,16,19,20] or sku in WOOD_FURNITURE_SKUS or sku in KITCHEN_APPEARANCE_SKUS or sku in TECH_APPEARANCE_SKUS else _choose_textile_variant(sku,_current_textile_shelf(sku,stock[sku]),sequence)
    return variant

func _record_textile_arrival(sku: int, amount: int, fixed_variant: int = -1) -> void:
    if sku not in APPEARANCE_VARIANT_SKUS or amount<=0:
        return
    var previous_count: int=clampi(stock[sku]-amount,0,SHELF_CAPACITY)
    var sequence: Array=_current_textile_shelf(sku,previous_count)
    var reserve: Array=_current_textile_reserve(sku,backroom_stock[sku])
    for unit in range(previous_count,mini(stock[sku],SHELF_CAPACITY)):
        var variant: int=fixed_variant if amount==1 and fixed_variant>=0 else _choose_textile_variant(sku,sequence,reserve)
        sequence.append(variant)
    textile_stock_variants[str(sku)]=sequence

func _record_textile_sale(sku: int, selected_ordinal: int = -1) -> void:
    if sku not in APPEARANCE_VARIANT_SKUS:
        return
    var key: String=str(sku)
    var sequence: Array=_current_textile_shelf(sku,stock[sku]+1)
    if selected_ordinal>=0 and selected_ordinal<sequence.size():
        sequence.remove_at(selected_ordinal)
    sequence.resize(mini(sequence.size(),maxi(0,stock[sku])))
    textile_stock_variants[key]=sequence
    if sequence.is_empty():
        textile_stock_variants.erase(key)

# Reject malformed appearance metadata independently of the commerce save.
func _restore_textile_variants(saved: Variant) -> void:
    textile_stock_variants.clear()
    if not saved is Dictionary:
        return
    for sku in APPEARANCE_VARIANT_SKUS:
        var raw: Variant=saved.get(str(sku),[])
        if not raw is Array or raw.size()!=stock[sku] or raw.is_empty() or raw.size()>SHELF_CAPACITY:
            continue
        var sequence: Array=[]
        for entry in raw:
            if not _valid_save_number(entry) or float(entry)!=floorf(float(entry)) or float(entry)<0.0 or float(entry)>=float(_appearance_variant_count(sku)):
                break
            sequence.append(int(entry))
        if sequence.size()==raw.size():
            textile_stock_variants[str(sku)]=sequence

func _restore_textile_transfer_variants(saved_reserve: Variant, saved_held: Variant) -> void:
    textile_reserve_variants.clear()
    held_textile_variant=-1
    if carrying in APPEARANCE_VARIANT_SKUS and _valid_save_number(saved_held) and float(saved_held)==floorf(float(saved_held)) and float(saved_held)>=0.0 and float(saved_held)<float(_appearance_variant_count(carrying)):
        held_textile_variant=int(saved_held)
    if not saved_reserve is Dictionary:
        return
    for sku in APPEARANCE_VARIANT_SKUS:
        var raw: Variant=saved_reserve.get(str(sku),[])
        if not raw is Array or raw.size()!=backroom_stock[sku] or raw.is_empty() or raw.size()>_active_backroom_capacity():
            continue
        var sequence: Array=[]
        for entry in raw:
            if not _valid_save_number(entry) or float(entry)!=floorf(float(entry)) or float(entry)<-1.0 or float(entry)>=float(_appearance_variant_count(sku)):
                break
            sequence.append(int(entry))
        if sequence.size()==raw.size():
            textile_reserve_variants[str(sku)]=sequence

# Reserve cells reuse their visible folded-clothing model when SKU changes.
# Reset the old cached pair before applying another recorded colorway.
func _sync_reserved_folded_variant(root: Node3D, variant: int) -> void:
    if int(root.get_meta("textile_display_variant",0))==variant:
        return
    for node in root.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.has_meta("vintage_cloth_index"):
            var index: int=int(mesh.get_meta("vintage_cloth_index"))
            if mesh.has_meta("folded_variant_key"):
                mesh.remove_meta("folded_variant_key")
            _sync_one_vintage_cloth(mesh)
    _apply_textile_display_variant(root,variant)

func _apply_textile_display_variant(root: Node3D, variant: int) -> void:
    if variant<0 or variant>=TEXTILE_VARIANT_COLORS.size():
        return
    root.set_meta("textile_display_variant",variant)
    if variant==0:
        return
    var nodes: Array[Node]=root.find_children("*","MeshInstance3D",true,false)
    if root is MeshInstance3D:
        nodes.push_front(root)
    for node in nodes:
        var mesh: MeshInstance3D=node as MeshInstance3D
        var finishes: Dictionary=mesh.get_meta("display_textile_finishes",{})
        for surface in finishes:
            var base: ShaderMaterial=finishes[surface] as ShaderMaterial
            if base==null:
                continue
            var key: String="imported:%d:%d" % [base.get_instance_id(),variant]
            if not textile_variant_cache.has(key):
                var finish: ShaderMaterial=base.duplicate() as ShaderMaterial
                finish.set_shader_parameter("variant_color",TEXTILE_VARIANT_COLORS[variant])
                finish.set_shader_parameter("variant_mix",0.82)
                finish.set_shader_parameter("variant_pattern",TEXTILE_VARIANT_PATTERNS[variant])
                textile_variant_cache[key]=finish
            finishes[surface]=textile_variant_cache[key]
            mesh.set_surface_override_material(int(surface),null if high_contrast else finishes[surface])
        if not finishes.is_empty():
            mesh.set_meta("display_textile_finishes",finishes)
            _sync_one_display_textile(mesh)
        if mesh.has_meta("vintage_cloth_index"):
            var color_index: int=int(mesh.get_meta("vintage_cloth_index"))
            var key: String="folded:%d:%d" % [color_index,variant]
            if not textile_variant_cache.has(key):
                var cloth: ShaderMaterial=vintage_cloth_materials[color_index].duplicate() as ShaderMaterial
                var tint: Color=TEXTILE_VARIANT_COLORS[posmod(variant+color_index-1,5)+1]
                cloth.set_shader_parameter("cloth_color",tint)
                cloth.set_shader_parameter("variant_pattern",mini(2,int(TEXTILE_VARIANT_PATTERNS[variant])))
                var plain: StandardMaterial3D=vintage_cloth_plain[color_index].duplicate() as StandardMaterial3D
                plain.albedo_color=tint
                textile_variant_cache[key]=[cloth,plain]
            mesh.set_meta("folded_variant_key",key)
            _sync_one_vintage_cloth(mesh)

func _sync_display_textiles() -> void:
    if not is_inside_tree():
        return
    for node in get_tree().get_nodes_in_group("display_textile_surface"):
        if not is_ancestor_of(node) or node.is_queued_for_deletion():
            continue
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh==null:
            continue
        _sync_one_display_textile(mesh)

func _sync_one_display_textile(mesh: MeshInstance3D) -> void:
    var finishes: Dictionary=mesh.get_meta("display_textile_finishes",{})
    for i in finishes:
        var base: Material=finishes[i] as Material
        var desired: Material=null if high_contrast else _restored_surface(base,"textile",bool(mesh.get_meta("condition_restored_finish",false)))
        mesh.set_surface_override_material(int(i),desired)

# Retain the original decorative model and original floor location.
# Palette columns are an art interpretation of the imported mannequin.
func _create_mannequin_display(parent: Node3D) -> void:
    var packed: PackedScene=load("res://assets/curated_v0147/mini_shop/mannequin.glb") as PackedScene
    if packed==null:
        return
    mannequin_display=packed.instantiate() as Node3D
    if mannequin_display==null:
        return
    mannequin_display.name="FashionMannequin"
    parent.add_child(mannequin_display)
    mannequin_display.position=Vector3(-5.2,0.02,5.85)
    mannequin_display.scale=Vector3.ONE*2.3
    mannequin_surface=mannequin_display as MeshInstance3D
    if mannequin_surface==null:
        var candidates: Array[Node]=mannequin_display.find_children("*","MeshInstance3D",true,false)
        if not candidates.is_empty():
            mannequin_surface=candidates[0] as MeshInstance3D
    if mannequin_surface!=null:
        var separated: ArrayMesh=_partition_atlas_textile(mannequin_surface.mesh,[0.21875,0.46875,0.53125])
        if separated!=null:
            mannequin_surface.mesh=separated
            _sculpt_display_garment(mannequin_surface,3,true)
            var hard_source: StandardMaterial3D=separated.surface_get_material(0) as StandardMaterial3D
            if hard_source!=null:
                var resin: StandardMaterial3D=hard_source.duplicate() as StandardMaterial3D
                resin.roughness=0.72
                resin.metallic=0.0
                resin.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
                mannequin_surface.set_meta("display_textile_finishes",{0:resin})
            _register_display_textile(mannequin_surface,1,0)
            _apply_textile_display_variant(mannequin_surface,4)
    _add_textile_contact_shadow(mannequin_display,Vector3(0,-0.001,0),Vector2(0.30,0.30))

func _add_textile_contact_shadow(parent: Node3D, at: Vector3, footprint: Vector2) -> void:
    if textile_contact_mesh==null:
        textile_contact_mesh=PlaneMesh.new()
        textile_contact_mesh.size=Vector2.ONE
        textile_contact_material=ShaderMaterial.new()
        textile_contact_material.shader=preload("res://scripts/showroom_contact_shadow.gdshader")
    var contact:=MeshInstance3D.new()
    contact.name="TextileFixtureContact"
    contact.mesh=textile_contact_mesh
    contact.material_override=textile_contact_material
    contact.position=at
    contact.scale=Vector3(footprint.x,1.0,footprint.y)
    contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(contact)
    textile_contact_shadows.append(contact)
    _sync_textile_contact_shadows()

# Fixed visual-only masks live beside, not inside, the merchandise holder.
# A mask never contributes to stock bounds, quantity, physics or stock motion.
func _create_merchandise_contacts(body: Node3D, slot: int) -> void:
    if merchandise_contact_mesh==null:
        merchandise_contact_mesh=PlaneMesh.new()
        merchandise_contact_mesh.size=Vector2.ONE
        merchandise_contact_material=ShaderMaterial.new()
        merchandise_contact_material.shader=preload("res://scripts/showroom_contact_shadow.gdshader")
        merchandise_contact_material.set_shader_parameter("strength",0.10 if soft_lighting else 0.16)
    var masks: Array[MeshInstance3D]=[]
    for cell in range(SHELF_CAPACITY):
        var mask:=MeshInstance3D.new()
        mask.name="MerchandiseContact%d" % cell
        mask.mesh=merchandise_contact_mesh
        mask.material_override=merchandise_contact_material
        mask.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mask.visible=false
        mask.set_meta("occupied",false)
        body.add_child(mask)
        masks.append(mask)
    merchandise_contact_pools[slot]=masks

func _refresh_merchandise_contacts(slot: int) -> void:
    if not merchandise_contact_pools.has(slot):
        return
    var masks: Array=merchandise_contact_pools[slot]
    for mask in masks:
        mask.visible=false
        mask.set_meta("occupied",false)
    for visual in product_visuals[slot].get_children():
        var sku: int=int(visual.get_meta("stock_sku",-1))
        if sku<0 or sku>=PRODUCTS.size() or sku in [22,25,26]:
            continue
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        if cell<0 or cell>=masks.size():
            continue
        var fitted: AABB=visual.transform*_fixture_stock_bounds(visual)
        if fitted.size.length_squared()<=0.000001:
            continue
        var center: Vector3=fitted.get_center()
        var width: float=clampf(fitted.size.x+0.02,0.10,0.55)
        var depth: float=clampf(fitted.size.z+0.02,0.10,0.86)
        # Match the fitted platform footprint; clamp the soft mask within
        # the existing board depth, without moving the actual merchandise.
        var z: float=clampf(center.z,0.05+depth*0.5,0.91-depth*0.5)
        var mask: MeshInstance3D=masks[cell]
        mask.position=Vector3(center.x,float(visual.get_meta("fixture_support_y",fitted.position.y))+0.002,z)
        mask.scale=Vector3(width,1.0,depth)
        mask.set_meta("occupied",true)
        mask.visible=not high_contrast

func _sync_merchandise_contacts() -> void:
    if merchandise_contact_material==null:
        return
    var guarded: bool=_qa_atmosphere_resource_guard()
    var strength: float=0.10 if soft_lighting else 0.16
    if not guarded or not _atmosphere_shader_matches(merchandise_contact_material,"strength",strength):
        merchandise_contact_material.set_shader_parameter("strength",strength)
    for masks in merchandise_contact_pools.values():
        for mask in masks:
            var desired: bool=bool(mask.get_meta("occupied",false)) and not high_contrast
            if not guarded or mask.visible!=desired:
                mask.visible=desired

func _create_textile_shelf_shadows(body: Node3D, slot: int) -> void:
    var masks: Array[MeshInstance3D]=[]
    for cell in range(SHELF_CAPACITY):
        var mask:=MeshInstance3D.new()
        mask.name="TextileCellContact%d" % cell
        mask.mesh=textile_contact_mesh
        mask.material_override=textile_contact_material
        mask.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mask.visible=false
        mask.set_meta("occupied_textile",false)
        body.add_child(mask)
        masks.append(mask)
    textile_shelf_shadows[slot]=masks
    if slot==_product_shelf(26):
        _create_rug_display_supports(body)

# A small open-front cradle for each potential roll location. It is a
# visual fixture, not merchandise, a collider or a new storage cell.
func _create_rug_display_supports(body: Node3D) -> void:
    rug_support_side_mesh=BoxMesh.new()
    rug_support_side_mesh.size=Vector3(0.025,0.10,0.23)
    rug_support_back_mesh=BoxMesh.new()
    rug_support_back_mesh.size=Vector3(0.235,0.10,0.025)
    for cell in range(SHELF_CAPACITY):
        var cradle:=Node3D.new()
        cradle.name="RolledRugCradle%d" % cell
        body.add_child(cradle)
        cradle.visible=false
        for part in range(3):
            var rail:=MeshInstance3D.new()
            rail.name="RearRail" if part==2 else ("LeftRail" if part==0 else "RightRail")
            rail.mesh=rug_support_back_mesh if part==2 else rug_support_side_mesh
            rail.position=Vector3(0,0.05,-0.105) if part==2 else Vector3(-0.105 if part==0 else 0.105,0.05,0)
            rail.material_override=retail_support_plain if high_contrast else retail_support_material
            cradle.add_child(rail)
        rug_display_supports.append(cradle)

func _refresh_rug_display_supports(slot: int) -> void:
    if slot!=_product_shelf(26):
        return
    for cradle in rug_display_supports:
        cradle.visible=false
    for visual in product_visuals[slot].get_children():
        if int(visual.get_meta("stock_sku",-1))!=26 or not bool(visual.get_meta("rolled_rug_display",false)):
            continue
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        if cell<0 or cell>=rug_display_supports.size():
            continue
        var fitted: AABB=visual.transform*_fixture_stock_bounds(visual)
        var center: Vector3=fitted.get_center()
        var cradle: Node3D=rug_display_supports[cell]
        cradle.position=Vector3(center.x,float(visual.get_meta("fixture_support_y",fitted.position.y)),center.z)
        cradle.scale=Vector3.ONE*visual.scale.x
        cradle.visible=true

func _refresh_textile_shelf_shadows(slot: int) -> void:
    if not textile_shelf_shadows.has(slot):
        return
    var masks: Array=textile_shelf_shadows[slot]
    for mask in masks:
        mask.set_meta("occupied_textile",false)
        mask.visible=false
    for visual in product_visuals[slot].get_children():
        if int(visual.get_meta("stock_sku",-1)) not in [22,25,26]:
            continue
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        if cell<0 or cell>=masks.size():
            continue
        var fitted: AABB=visual.transform*_fixture_stock_bounds(visual)
        var mask: MeshInstance3D=masks[cell]
        var center: Vector3=fitted.get_center()
        mask.position=Vector3(center.x,float(visual.get_meta("fixture_support_y",fitted.position.y))+0.002,center.z)
        mask.scale=Vector3(clampf(fitted.size.x+0.03,0.10,0.55),1.0,clampf(fitted.size.z+0.03,0.10,0.87))
        mask.set_meta("occupied_textile",true)
        mask.visible=not high_contrast

func _sync_textile_contact_shadows() -> void:
    if textile_contact_material==null:
        return
    var guarded: bool=_qa_atmosphere_resource_guard()
    var strength: float=0.12 if soft_lighting else 0.18
    if not guarded or not _atmosphere_shader_matches(textile_contact_material,"strength",strength):
        textile_contact_material.set_shader_parameter("strength",strength)
    for contact in textile_contact_shadows:
        if is_instance_valid(contact):
            if not guarded or contact.visible!=(not high_contrast):
                contact.visible=not high_contrast
    for masks in textile_shelf_shadows.values():
        for mask in masks:
            var desired: bool=bool(mask.get_meta("occupied_textile",false)) and not high_contrast
            if not guarded or mask.visible!=desired:
                mask.visible=desired

func _split_clothing_rack(mesh: Mesh) -> Array[ArrayMesh]:
    var result: Array[ArrayMesh] = []
    if mesh == null or mesh.get_surface_count() != 1:
        return result
    var source: Array = mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
    var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
    if vertices.is_empty() or indices.is_empty() or indices.size() % 3 != 0:
        return result
    var parents: Array[int] = []
    var welded: Dictionary = {}
    for i in range(vertices.size()):
        parents.append(i)
        var key := Vector3i(roundi(vertices[i].x*100000.0),roundi(vertices[i].y*100000.0),roundi(vertices[i].z*100000.0))
        if welded.has(key):
            parents[i] = int(welded[key])
        else:
            welded[key] = i
    for i in range(0,indices.size(),3):
        var first: int = _rack_root(parents,indices[i])
        for j in [1,2]:
            var other: int = _rack_root(parents,indices[i+j])
            if other != first:
                parents[other] = first
    var bounds_by_root: Dictionary = {}
    for i in range(vertices.size()):
        var component: int = _rack_root(parents,i)
        var bounds: AABB = bounds_by_root.get(component,AABB(vertices[i],Vector3.ZERO))
        bounds_by_root[component] = bounds.expand(vertices[i])
    var component_partition: Dictionary = {}
    var counts: Array[int] = [0,0,0,0]
    for component in bounds_by_root:
        var bounds: AABB = bounds_by_root[component]
        var center: float = bounds.get_center().x
        var partition: int = 0
        if bounds.size.x <= 0.11 and bounds.position.y >= 0.28:
            var column: int = roundi((center+0.2)/0.2)
            if column >= 0 and column < 3 and absf(center-(-0.2+0.2*column)) < 0.025:
                partition = column+1
        component_partition[component] = partition
        counts[partition] += 1
    # Reject changed/unsupported source geometry instead of showing
    # phantom merchandise or silently dropping fixture triangles.
    if counts != [4,2,2,2]:
        return result
    var buckets: Array[Array] = [[],[],[],[]]
    for i in range(0,indices.size(),3):
        var partition: int = int(component_partition[_rack_root(parents,indices[i])])
        for j in range(3):
            buckets[partition].append(indices[i+j])
    for bucket in buckets:
        if bucket.is_empty():
            return []
        result.append(_rack_subset(source,PackedInt32Array(bucket),mesh.surface_get_material(0)))
    return result

func _create_clothing_sample_rack(body: Node3D) -> void:
    var packed: PackedScene = load("res://assets/curated_v0147/mini_shop/clothing-rack.glb") as PackedScene
    if packed == null:
        push_warning("Textile display source missing; folded stock remains available")
        return
    var imported: Node = packed.instantiate()
    var source: MeshInstance3D = imported as MeshInstance3D
    if source == null:
        var candidates: Array[Node] = imported.find_children("*","MeshInstance3D",true,false)
        if not candidates.is_empty():
            source = candidates[0] as MeshInstance3D
    var parts: Array[ArrayMesh] = []
    if source != null:
        parts = _split_clothing_rack(source.mesh)
    imported.free()
    if parts.size() != 4:
        push_warning("Textile rack source layout changed; folded stock remains available")
        return
    # Existing gap between the travel/clothing counter and home display.
    # This is a sample fixture, not an additional storage location.
    var rack := Node3D.new()
    rack.name = "ClothingSampleRack"
    rack.position = Vector3(1.90,-0.93,-1.10)
    rack.scale = Vector3.ONE*2.0
    body.add_child(rack)
    clothing_rack_frame = MeshInstance3D.new()
    clothing_rack_frame.name = "EmptyRackFrame"
    clothing_rack_frame.mesh = parts[0]
    # Preserve the imported frame texture, vertex colors and metallic settings.
    var original_frame_material: BaseMaterial3D = parts[0].surface_get_material(0) as BaseMaterial3D
    if original_frame_material!=null:
        clothing_rack_frame_finish=original_frame_material.duplicate() as BaseMaterial3D
        clothing_rack_frame_finish.roughness=0.68
    rack.add_child(clothing_rack_frame)
    _sync_clothing_rack_finish()
    for i in range(3):
        var sample := MeshInstance3D.new()
        sample.name = "GarmentSample%d" % (i+1)
        sample.mesh = parts[i+1]
        var separated: ArrayMesh = _partition_atlas_textile(sample.mesh,[0.46875,0.84375,0.21875])
        if separated!=null:
            sample.mesh=separated
            _sculpt_display_garment(sample,i,false)
            _register_display_textile(sample,1,0)
        _apply_textile_display_variant(sample,i+1)
        sample.visible = false
        rack.add_child(sample)
        clothing_rack_samples.append(sample)
    _add_textile_contact_shadow(rack,Vector3(0,0.012,0),Vector2(0.84,0.49))
    # Mount the sample notice above the existing rack rail on a small sign.
    _box(body,Vector3(1.90,0.78,-1.10),Vector3(0.075,0.24,0.07),Color("756c5b"),"SampleSignSupport")
    _box(body,Vector3(1.90,0.99,-1.05),Vector3(1.45,0.30,0.065),Color("962d31"),"SampleSignBacking")
    clothing_rack_label = Label3D.new()
    clothing_rack_label.name = "ClothingSampleCount"
    clothing_rack_label.position = Vector3(1.90,0.99,-1.0)
    clothing_rack_label.font_size = 24
    clothing_rack_label.pixel_size = 0.0028
    clothing_rack_label.outline_size = 0
    clothing_rack_label.modulate = Color("ffffff")
    body.add_child(clothing_rack_label)
    _refresh_clothing_sample_rack()

func _sync_clothing_rack_finish() -> void:
    if is_instance_valid(clothing_rack_frame) and clothing_rack_frame_finish!=null:
        clothing_rack_frame.material_override=null if high_contrast else clothing_rack_frame_finish

func _refresh_clothing_sample_rack() -> void:
    if clothing_rack_label == null or stock.size() <= 25:
        return
    var quantity: int = stock[25]
    for i in range(clothing_rack_samples.size()):
        clothing_rack_samples[i].visible = i < mini(quantity,3)
    # Hanging examples do not add units: the purchasable SKU stays folded.
    clothing_rack_label.text = "HANGING SAMPLES %d/3\n%d FOLDED BUNDLES · $%d" % [mini(quantity,3),quantity,_next_unit_price(25)] if quantity > 0 else "CLOTHES BUNDLES\nOUT OF STOCK"

# The six physical cells on each fixture have a common layout descriptor.
# This remains derived presentation data, not an additional stock ledger.
func _fixture_cell_layout(profile: String, offset: int, raised: bool = false) -> Vector3:
    var lower: bool = offset>=3
    var support_y: float = (-0.845 if profile=="open_display" else -0.645) if lower else 0.015
    var height: float = (0.78 if profile=="open_display" else 0.56) if lower else (0.56 if profile in ["bookcase","collectibles_case"] else 0.86)
    if raised and profile=="open_display":
        if lower:
            height=0.92
        else:
            support_y+=0.15
            height-=0.15
    return Vector3(-0.57+float(offset%3)*0.57,support_y,height)

func _create_retail_slot_rails(body: Node3D, profile: String) -> void:
    var labels: Array[Label3D] = []
    for tier in range(2):
        # Upper strip meets the existing aggregate price rail; the lower
        # strip sits at the original board edge, above floor level.
        var rail_y: float = _fixture_cell_layout(profile,tier*3).y-(0.155 if tier==0 else 0.045)
        var rail: Node3D = _box(body,Vector3(0,rail_y,0.985),Vector3(1.62,0.08,0.03),Color("e5d5b6"),"SlotPriceStrip%d" % tier)
        var surface: MeshInstance3D = rail.get_child(0) as MeshInstance3D
        surface.material_override = retail_slot_plain if high_contrast else retail_slot_paper
        retail_slot_rails.append(surface)
        for column in range(3):
            var offset: int = tier*3+column
            var label := Label3D.new()
            label.name = "CellPrice%d" % offset
            label.position = Vector3(_fixture_cell_layout(profile,offset).x,rail_y,1.006)
            label.font_size = 24
            label.pixel_size = 0.0019
            label.outline_size = 0
            label.modulate = Color("332c25")
            label.visible = false
            label.set_meta("stock_sku",-1)
            body.add_child(label)
            labels.append(label)
    retail_slot_labels.append(labels)

func _refresh_retail_slot_labels(slot: int) -> void:
    if slot<0 or slot>=retail_slot_labels.size() or slot>=product_visuals.size():
        return
    var labels: Array = retail_slot_labels[slot]
    for label in labels:
        label.visible = false
        label.text = ""
        label.set_meta("stock_sku",-1)
    for visual in product_visuals[slot].get_children():
        var offset: int = int(visual.get_meta("fixture_slot",-1))
        var sku: int = int(visual.get_meta("stock_sku",-1))
        if offset<0 or offset>=labels.size() or sku<0 or sku>=PRODUCTS.size():
            continue
        var label: Label3D = labels[offset]
        var cell: Vector3=_fixture_cell_layout(str(SHELF_FIXTURE_PROFILES[slot]),offset,slot in retail_raised_slots)
        label.position.x=float(visual.get_meta("fixture_display_x",cell.x))
        label.text = "#%02d  $%d" % [sku+1,_condition_asking_price(sku,int(visual.get_meta("condition_record",-1)))]
        label.set_meta("stock_sku",sku)
        label.visible = true

# Visual-only platforms live outside StockVisuals and are reused by cell.
# Match the existing fixture's material family. Tech benches use their
# painted finish; all other platforms follow the shelf's wood selection.
func _merchandising_riser_finish(slot: int) -> Material:
    if slot>=0 and slot<SHELF_FIXTURE_PROFILES.size() and str(SHELF_FIXTURE_PROFILES[slot])=="tech_bench":
        return retail_tech_plain if high_contrast else retail_tech_painted
    return _shelf_wood_finish_for_slot(slot)

func _create_merchandising_risers(body: Node3D) -> void:
    if merchandising_riser_mesh==null:
        merchandising_riser_mesh=BoxMesh.new()
        merchandising_riser_mesh.size=Vector3.ONE
    var slot: int=merchandising_risers.size()
    var risers: Array[MeshInstance3D]=[]
    for cell in range(SHELF_CAPACITY):
        var platform:=MeshInstance3D.new()
        platform.name="MerchandisingRiser%d" % cell
        platform.mesh=merchandising_riser_mesh
        platform.material_override=_merchandising_riser_finish(slot)
        platform.visible=false
        body.add_child(platform)
        risers.append(platform)
    merchandising_risers.append(risers)

func _refresh_merchandising_risers(slot: int) -> void:
    if slot<0 or slot>=merchandising_risers.size():
        return
    var risers: Array=merchandising_risers[slot]
    for platform in risers:
        platform.visible=false
    for visual in product_visuals[slot].get_children():
        var rise: float=float(visual.get_meta("fixture_riser_height",0.0))
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        if rise<=0.0 or cell<0 or cell>=risers.size():
            continue
        var fitted: AABB=visual.transform*_fixture_stock_bounds(visual)
        var platform: MeshInstance3D=risers[cell]
        var center: Vector3=fitted.get_center()
        platform.position=Vector3(center.x,fitted.position.y-rise*0.5,center.z)
        platform.scale=Vector3(clampf(fitted.size.x+0.02,0.10,0.55),rise,clampf(fitted.size.z+0.02,0.10,0.86))
        platform.visible=true

func _sync_merchandising_riser_finishes() -> void:
    for slot in range(merchandising_risers.size()):
        var desired: Material=_merchandising_riser_finish(slot)
        for platform in merchandising_risers[slot]:
            if is_instance_valid(platform) and platform.material_override!=desired:
                platform.material_override=desired

func _sync_retail_slot_finish() -> void:
    _sync_merchandising_riser_finishes()
    for cradle in rug_display_supports:
        if is_instance_valid(cradle):
            for rail in cradle.get_children():
                rail.material_override=retail_support_plain if high_contrast else retail_support_material
    _sync_retail_divider_finishes()
    for mesh in retail_support_meshes:
        if is_instance_valid(mesh):
            mesh.material_override = retail_support_plain if high_contrast else retail_support_material
    for panel in retail_tech_panels:
        if is_instance_valid(panel):
            panel.material_override = retail_tech_plain if high_contrast else retail_tech_painted
    for surface in retail_slot_rails:
        if is_instance_valid(surface):
            surface.material_override = retail_slot_plain if high_contrast else retail_slot_paper

# Optional, reversible two-height layout for the four open displays.
# Only the empty fixture may be adjusted; no new capacity or charge.
func _create_adjustable_fixture_parts(body: Node3D) -> void:
    var supports := Node3D.new()
    supports.name = "RaisedShelfSupports"
    body.add_child(supports)
    for x in [-0.995,0.995]:
        var part: Node3D = _box(supports,Vector3(x,0.0,0.43),Vector3(0.10,0.15,0.90),Color("665c4c"),"ShelfRiser")
        var mesh: MeshInstance3D = part.get_child(0) as MeshInstance3D
        mesh.material_override = retail_support_plain if high_contrast else retail_support_material
        retail_support_meshes.append(mesh)
    supports.visible=false
    var guide := Label3D.new()
    guide.name = "EmptyLayoutGuide"
    guide.position = Vector3(0,-0.03,1.025)
    guide.font_size = 24
    guide.pixel_size = 0.0033
    guide.outline_size = 0
    guide.modulate = Color("f6f0d5")
    body.add_child(guide)

func _sync_adjustable_fixture(slot: int) -> void:
    if slot<0 or slot>=shelves.size() or str(SHELF_FIXTURE_PROFILES[slot])!="open_display":
        return
    var body: Node3D = shelves[slot]
    var raised: bool = slot in retail_raised_slots
    var support: float = _fixture_cell_layout("open_display",0,raised).y
    (body.get_node("ShelfBoardUpper") as Node3D).position.y = support-0.045
    (body.get_node("ShelfPriceRail") as Node3D).position.y = support-0.045
    price_tags[slot].position.y = support-0.045
    (body.get_node("SlotPriceStrip0") as Node3D).position.y = support-0.155
    for i in range(3):
        (retail_slot_labels[slot][i] as Label3D).position.y = support-0.155
    (body.get_node("RaisedShelfSupports") as Node3D).visible = raised
    var guide: Label3D = body.get_node("EmptyLayoutGuide") as Label3D
    guide.position.y = support-0.045
    guide.text = "E / A · LOWER SHELF" if raised else "E / A · RAISE SHELF"
    guide.visible = _shelf_inventory_count(slot)==0
    _sync_retail_dividers(slot)

func _can_adjust_empty_fixture(slot: int) -> bool:
    return slot>=0 and slot<SHELF_POINTS.size() and str(SHELF_FIXTURE_PROFILES[slot])=="open_display" and carrying<0 and not tutorial_active and control_practice_stage==0 and _shelf_inventory_count(slot)==0 and _world_guides_available()

func _toggle_empty_fixture(slot: int) -> bool:
    if not _can_adjust_empty_fixture(slot):
        return false
    if slot in retail_raised_slots:
        retail_raised_slots.erase(slot)
    else:
        retail_raised_slots.append(slot)
        retail_raised_slots.sort()
    _sync_adjustable_fixture(slot)
    _message("Shelf raised for taller lower-tier goods." if slot in retail_raised_slots else "Shelf returned to standard height.")
    _save_game()
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

func _create_shelves() -> void:
    # Share one material across all 27 fixture wood surfaces. Keep a
    # conventional material for the high-contrast accessibility setting.
    shelf_wood_material = ShaderMaterial.new()
    shelf_wood_material.shader = preload("res://scripts/shelf_wood.gdshader")
    shelf_wood_material.set_shader_parameter("wood_color", Color("bea16e"))
    shelf_wood_material.set_shader_parameter("grain_strength", 0.09)
    shelf_wood_plain = StandardMaterial3D.new()
    shelf_wood_plain.albedo_color = Color("bea16e")
    shelf_wood_plain.roughness = 0.78
    for tint in RETAIL_FINISH_COLORS:
        var local: ShaderMaterial = shelf_wood_material.duplicate() as ShaderMaterial
        local.set_shader_parameter("wood_color",tint)
        retail_local_materials.append(local)
        var fallback: StandardMaterial3D = shelf_wood_plain.duplicate() as StandardMaterial3D
        fallback.albedo_color=tint
        retail_local_plain.append(fallback)
    retail_slot_paper = ShaderMaterial.new()
    retail_slot_paper.shader = preload("res://scripts/reserve_paper.gdshader")
    retail_slot_paper.set_shader_parameter("paper_color",Color("e5d5b6"))
    retail_slot_paper.set_shader_parameter("fibre_strength",0.015)
    retail_slot_plain = StandardMaterial3D.new()
    retail_slot_plain.albedo_color = Color("e5d5b6")
    retail_slot_plain.roughness = 0.94
    retail_slot_plain.metallic = 0.0
    retail_slot_plain.metallic_specular = 0.27
    retail_tech_plain = StandardMaterial3D.new()
    retail_tech_plain.albedo_color = Color("465e59")
    retail_tech_plain.roughness = 0.78
    retail_tech_painted = StandardMaterial3D.new()
    retail_tech_painted.albedo_color = Color("465e59")
    retail_tech_painted.metallic = 0.0
    retail_tech_painted.roughness = 0.62
    retail_tech_painted.metallic_specular = 0.5
    retail_support_material = StandardMaterial3D.new()
    retail_support_material.albedo_color = Color("665c4c")
    retail_support_material.metallic = 0.0
    retail_support_material.roughness = 0.62
    retail_support_plain = StandardMaterial3D.new()
    retail_support_plain.albedo_color = Color("665c4c")
    retail_support_plain.roughness = 0.78
    retail_divider_material=StandardMaterial3D.new()
    retail_divider_material.albedo_color=Color("89765d")
    retail_divider_material.metallic=0.35
    retail_divider_material.roughness=0.62
    retail_divider_plain=StandardMaterial3D.new()
    retail_divider_plain.albedo_color=Color("89765d")
    retail_divider_plain.roughness=0.78
    retail_divider_finishes.assign([retail_divider_material])
    retail_divider_comfort_finishes.assign([retail_divider_plain])
    for tint in [Color("705344"),Color("a5a39a"),Color("647572")]:
        var metal_finish: StandardMaterial3D=retail_divider_material.duplicate() as StandardMaterial3D
        metal_finish.albedo_color=tint
        retail_divider_finishes.append(metal_finish)
        var comfort_finish: StandardMaterial3D=retail_divider_plain.duplicate() as StandardMaterial3D
        comfort_finish.albedo_color=tint
        retail_divider_comfort_finishes.append(comfort_finish)
    for i in range(SHELF_POINTS.size()):
        var body := StaticBody3D.new()
        body.name = "ProductShelf_%02d" % (i+1)
        body.position = SHELF_POINTS[i]
        if i >= 6:
            body.rotation.y = -PI / 2.0
        elif i >= 3:
            body.rotation.y = PI / 2.0
        body.set_meta("item_index", i)
        body.set_meta("kind", "shelf")
        world.add_child(body)
        var collider := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = Vector3(2.1, 1.9, 0.8)
        collider.shape = shape
        body.add_child(collider)
        _build_retail_fixture(body, str(SHELF_FIXTURE_PROFILES[i]))
        var tag := Label3D.new()
        tag.name = "ProductSign"
        tag.text = str(SHELF_LABELS[i])
        tag.font_size = 36
        tag.pixel_size = 0.0035
        tag.position = Vector3(0,0.79,0.525) if str(SHELF_FIXTURE_PROFILES[i]) in ["bookcase","collectibles_case"] else Vector3(0,1.02,-0.16)
        tag.outline_size = 0
        tag.modulate = Color("f8f2e5")
        body.add_child(tag)
        var visuals := Node3D.new()
        visuals.name = "StockVisuals"
        body.add_child(visuals)
        product_visuals.append(visuals)
        _create_merchandising_risers(body)
        _create_merchandise_contacts(body,i)
        if i in [_product_shelf(22),_product_shelf(25),_product_shelf(26)]:
            _create_textile_shelf_shadows(body,i)
        # The middle board extends to z=0.97. Mount the price on a
        # physical front rail, not inside the board or in merchandise.
        # Visual-only backing; the existing shelf collider is unchanged.
        var rail_holder: Node3D = _box(body, Vector3(0, -0.03, 0.985), Vector3(1.62, 0.14, 0.03), Color("3a3028"), "ShelfPriceRail")
        var rail_mesh: MeshInstance3D = rail_holder.get_child(0) as MeshInstance3D
        var original_rail: StandardMaterial3D = rail_mesh.material_override as StandardMaterial3D
        var featured_rail: StandardMaterial3D = original_rail.duplicate() as StandardMaterial3D
        featured_rail.albedo_color = Color("962d31")
        rail_mesh.set_meta("standard_price_rail",original_rail)
        rail_mesh.set_meta("featured_price_rail",featured_rail)
        var placard := Label3D.new()
        placard.name = "PriceAndStock"
        placard.position = Vector3(0, -0.03, 1.025)
        placard.font_size = 26
        placard.pixel_size = 0.004
        placard.outline_size = 4
        placard.outline_modulate = Color("241d18")
        placard.no_depth_test = false
        placard.modulate = Color("f6f0d5")
        body.add_child(placard)
        price_tags.append(placard)
        _create_retail_slot_rails(body,str(SHELF_FIXTURE_PROFILES[i]))
        shelves.append(body)
        _create_retail_dividers(body)
        if str(SHELF_FIXTURE_PROFILES[i])=="open_display":
            _create_adjustable_fixture_parts(body)
        if i == _product_shelf(25):
            _create_clothing_sample_rack(body)
    _create_retail_fixed_board_batches()
    for i in range(SHELF_POINTS.size()):
        _refresh_shelf(i)
    stock_wayfinder = Label3D.new()
    stock_wayfinder.name = "CarriedItemTargetSign"
    stock_wayfinder.text = "▼\nE · PLACE"
    stock_wayfinder.font_size = 36
    stock_wayfinder.pixel_size = 0.005
    stock_wayfinder.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    stock_wayfinder.outline_size = 14
    stock_wayfinder.modulate = Color("ffefbd")
    stock_wayfinder.no_depth_test = false
    stock_wayfinder.visible = false
    world.add_child(stock_wayfinder)

func _product_shelf(index: int) -> int:
    return posmod(index, SHELF_POINTS.size())

func _shelf_inventory_count(slot: int) -> int:
    var count: int = 0
    for i in range(PRODUCTS.size()):
        if _product_shelf(i) == slot:
            count += stock[i]
    return count

# Reserve a place for an already paid-for carried item when another
# delivery would occupy the same display. Physical stock counts stay exact.
func _delivery_space(index: int) -> int:
    var slot: int = _product_shelf(index)
    var reserved: int = 1 if carrying >= 0 and _product_shelf(carrying) == slot else 0
    return maxi(0, SHELF_CAPACITY - _shelf_inventory_count(slot) - reserved)

# TR16 production-stock geometry migration diagnostic. Explicit QA only.
# Use actual current fitted model dimensions and the exact paid carried
# appearance at its prospective shelf scale, never the smaller hand model.
# This is a read-only candidate plan, not a new sale/stock capacity policy.
func _qa_measured_stock_plan(slot: int, include_paid: bool=true) -> Dictionary:
    if not qa_mode or slot<0 or slot>=product_visuals.size():
        return {"ok":false,"reason":"qa_or_slot"}
    if slot in retail_raised_slots or slot in retail_divided_slots:
        return {"ok":false,"reason":"fixed_fixture"}
    var profile: String=str(SHELF_FIXTURE_PROFILES[slot])
    var heights:=Vector2(_fixture_cell_layout(profile,0).z,_fixture_cell_layout(profile,3).z)
    var holder: Node3D=product_visuals[slot]
    var records: Array=[]
    var details: Array=[]
    var keys: Dictionary={}
    for node in holder.get_children():
        var visual: Node3D=node as Node3D
        if visual==null or visual.is_queued_for_deletion():
            return {"ok":false,"reason":"visual_missing"}
        var sku: int=int(visual.get_meta("stock_sku",-1))
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        if sku<0 or sku>=PRODUCTS.size() or _product_shelf(sku)!=slot or cell<0 or cell>=SHELF_CAPACITY or keys.has(cell):
            return {"ok":false,"reason":"visual_identity"}
        keys[cell]=true
        # Do not derive geometry from animated positions. The anchor
        # scale is the existing shelf fit; cached source bounds are local.
        var raw: AABB=_fixture_stock_bounds(visual)
        var size: Vector3=raw.size*visual.scale.abs()
        size.y+=float(visual.get_meta("fixture_riser_height",0.0))
        if not size.is_finite() or minf(size.x,minf(size.y,size.z))<=0.0:
            return {"ok":false,"reason":"invalid_stock_bounds"}
        var tier: int=0 if cell<3 else 1
        records.append({"key":cell,"sku":sku,"tier":tier,"size":size})
        details.append({"key":cell,"sku":sku,"tier":tier,"size":[size.x,size.y,size.z],"paid":false})
    if records.size()!=_shelf_inventory_count(slot):
        return {"ok":false,"reason":"stock_visual_mismatch"}
    var paid: bool=include_paid and carrying>=0 and _product_shelf(carrying)==slot
    if paid:
        var detached:=Node3D.new()
        var sku: int=carrying
        var scale_value: float=float(PRODUCTS[sku]["scale"])*float(DISPLAY_FIT_FACTORS.get(sku,1.0))
        var preview: Node3D=_make_merchandise_appearance(detached,sku,Vector3.ZERO,scale_value,maxi(0,held_textile_variant),stock[sku])
        var raw: AABB=_preview_mesh_bounds(preview,Transform3D.IDENTITY)
        # Use one conservative fit for both tiers; no after-plan shrink.
        var factor: float=_fixture_fit_scale(raw,minf(heights.x,heights.y),float(SHELF_COMPACT_SCALE_CAPS.get(sku,1.0)))
        if sku==22:
            factor=minf(factor,0.60/maxf(raw.size.z,0.001))
        var size: Vector3=raw.size*factor
        detached.free()
        if not size.is_finite() or minf(size.x,minf(size.y,size.z))<=0.0:
            return {"ok":false,"reason":"paid_bounds"}
        var tier: int=1 if sku in [15,17,20,23,24,26] else 0
        records.append({"key":SHELF_CAPACITY,"sku":sku,"tier":tier,"size":size})
        details.append({"key":SHELF_CAPACITY,"sku":sku,"tier":tier,"size":[size.x,size.y,size.z],"paid":true})
    var planned: Dictionary=RetailAdaptiveLayout.plan(records,heights,true)
    var poses: Array=[]
    if bool(planned.get("ok",false)):
        for key in planned["poses"]:
            var pose: Dictionary=planned["poses"][key]
            poses.append({"key":int(key),"x":float(pose["x"]),"tier":int(pose["tier"])})
    var widths: Vector2=planned.get("widths",Vector2.ZERO)
    return {"ok":true,"slot":slot,"stock_count":_shelf_inventory_count(slot),"paid":paid,"units":details,"geometry_fits":bool(planned.get("ok",false)),"geometry_reason":str(planned.get("reason","")),"poses":poses,"row_widths":[widths.x,widths.y],"legacy_capacity":SHELF_CAPACITY}

# Evaluate adding actual catalogue model instances, never clone a small
# test envelope or mutate supplier, carried or placed stock. A six-cell
# shop can report whether seven/eight candidates fit, but cannot sell
# them until every commerce/identity/save route is migrated.
func _qa_measured_capacity_probe(slot: int, sku: int) -> Dictionary:
    if not qa_mode or sku<0 or sku>=PRODUCTS.size() or _product_shelf(sku)!=slot:
        return {"ok":false,"reason":"qa_or_sku"}
    var current: Dictionary=_qa_measured_stock_plan(slot,false)
    if not bool(current.get("ok",false)):
        return current
    if bool(carrying>=0):
        return {"ok":false,"reason":"probe_requires_no_carried_unit"}
    var profile: String=str(SHELF_FIXTURE_PROFILES[slot])
    var heights:=Vector2(_fixture_cell_layout(profile,0).z,_fixture_cell_layout(profile,3).z)
    var records: Array=[]
    for entry in current["units"]:
        var values: Array=entry["size"]
        records.append({"key":int(entry["key"]),"sku":int(entry["sku"]),"tier":int(entry["tier"]),"size":Vector3(float(values[0]),float(values[1]),float(values[2]))})
    var cases: Array=[]
    var candidate_sizes: Array=[]
    var first_count: int=records.size()
    for extra in range(9-first_count):
        var ordinal: int=stock[sku]+extra
        var style: int=_textile_variant_for_unit(sku,ordinal) if sku in APPEARANCE_VARIANT_SKUS else 0
        var detached:=Node3D.new()
        var scale_value: float=float(PRODUCTS[sku]["scale"])*float(DISPLAY_FIT_FACTORS.get(sku,1.0))
        var preview: Node3D=_make_merchandise_appearance(detached,sku,Vector3.ZERO,scale_value,style,ordinal)
        var raw: AABB=_preview_mesh_bounds(preview,Transform3D.IDENTITY)
        var factor: float=_fixture_fit_scale(raw,minf(heights.x,heights.y),float(SHELF_COMPACT_SCALE_CAPS.get(sku,1.0)))
        if sku==22:
            factor=minf(factor,0.60/maxf(raw.size.z,0.001))
        var size: Vector3=raw.size*factor
        detached.free()
        if not size.is_finite() or minf(size.x,minf(size.y,size.z))<=0.0:
            return {"ok":false,"reason":"invalid_candidate_bounds"}
        var tier: int=1 if sku in [15,17,20,23,24,26] else 0
        records.append({"key":SHELF_CAPACITY+extra,"sku":sku,"tier":tier,"size":size})
        candidate_sizes.append({"sku":sku,"ordinal":ordinal,"style":style,"size":[size.x,size.y,size.z]})
        var plan: Dictionary=RetailAdaptiveLayout.plan(records,heights,true)
        var widths: Vector2=plan.get("widths",Vector2.ZERO)
        var placements: Array=[]
        if bool(plan.get("ok",false)):
            for record in records:
                var pose: Dictionary=plan["poses"][record["key"]]
                var size_value: Vector3=record["size"]
                var row: int=int(pose["tier"])
                var support: Vector3=_fixture_cell_layout(profile,0 if row==0 else 3)
                placements.append({"key":record["key"],"sku":record["sku"],"tier":row,"centre_x":float(pose["x"]),"support_y":support.y,"size":[size_value.x,size_value.y,size_value.z]})
        cases.append({"units":records.size(),"fits":bool(plan.get("ok",false)),"reason":str(plan.get("reason","")),"row_widths":[widths.x,widths.y],"tier_changes":int(plan.get("tier_changes",-1)),"placements":placements})
    return {"ok":true,"slot":slot,"sku":sku,"stock_count":first_count,"candidates":candidate_sizes,"cases":cases,"legacy_capacity":SHELF_CAPACITY,"scope":"geometry_only_not_commerce"}

# Stage a real seven/eight-unit expansion candidate without touching the
# current stock tree or save. Rebuild every prospective model, duplicate
# actual stock geometry, and verify the full plan before returning it.
# A QA staging result is not permission to bypass commerce limits.
func _qa_stage_catalogue_expansion(slot: int, sku: int, count: int) -> Dictionary:
    if not qa_mode or is_processing() or is_physics_processing() or count not in [7,8]:
        return {"ok":false,"reason":"qa_frozen_expansion_only"}
    var probe: Dictionary=_qa_measured_capacity_probe(slot,sku)
    if not bool(probe.get("ok",false)):
        return probe
    var selected: Dictionary={}
    for candidate in probe["cases"]:
        if int(candidate["units"])==count:
            selected=candidate
            break
    if selected.is_empty() or not bool(selected.get("fits",false)):
        return {"ok":false,"reason":"geometry_rejected"}
    var stage:=Node3D.new()
    stage.name="QACatalogueCapacityStage"
    var holder: Node3D=product_visuals[slot]
    var raw_nodes: Dictionary={}
    for live in holder.get_children():
        var key: int=int(live.get_meta("fixture_slot",-1))
        var copy: Node3D=live.duplicate(0) as Node3D
        if copy==null or raw_nodes.has(key):
            if copy!=null:
                copy.free()
            stage.free()
            return {"ok":false,"reason":"stock_copy"}
        stage.add_child(copy)
        copy.rotation=Vector3.ZERO
        raw_nodes[key]=copy
    var profile: String=str(SHELF_FIXTURE_PROFILES[slot])
    var heights:=Vector2(_fixture_cell_layout(profile,0).z,_fixture_cell_layout(profile,3).z)
    for extra in range(count-int(probe["stock_count"])):
        var entry: Dictionary=probe["candidates"][extra]
        var scale_value: float=float(PRODUCTS[sku]["scale"])*float(DISPLAY_FIT_FACTORS.get(sku,1.0))
        var visual: Node3D=_make_merchandise_appearance(stage,sku,Vector3.ZERO,scale_value,int(entry["style"]),int(entry["ordinal"]))
        var raw: AABB=_preview_mesh_bounds(visual,Transform3D.IDENTITY)
        var factor: float=_fixture_fit_scale(raw,minf(heights.x,heights.y),float(SHELF_COMPACT_SCALE_CAPS.get(sku,1.0)))
        if sku==22:
            factor=minf(factor,0.60/maxf(raw.size.z,0.001))
        visual.scale=Vector3.ONE*factor
        raw_nodes[SHELF_CAPACITY+extra]=visual
    var occupied: Array[AABB]=[]
    var actual_records: Array=[]
    for entry in selected["placements"]:
        var key: int=entry["key"]
        var visual: Node3D=raw_nodes[key]
        var raw: AABB=_preview_mesh_bounds(visual,Transform3D.IDENTITY)
        var scale_value: Vector3=visual.scale
        var fitted_size: Vector3=raw.size*scale_value.abs()
        var surface: float=entry["support_y"]
        var centre: Vector3=raw.get_center()
        # Stage on the board itself; existing riser allowance remains
        # conservative in the plan, no live cosmetic support is copied.
        visual.position=Vector3(float(entry["centre_x"])-centre.x*scale_value.x,surface-raw.position.y*scale_value.y,0.48-centre.z*scale_value.z)
        var actual: AABB=visual.transform*raw
        var max_height: float=heights.x if int(entry["tier"])==0 else heights.y
        var planned_size: Array=entry["size"]
        if not fitted_size.is_finite() or minf(fitted_size.x,minf(fitted_size.y,fitted_size.z))<=0.0 or actual.position.x< -0.861 or actual.end.x>0.861 or actual.position.z<0.058 or actual.end.z>0.902 or absf(actual.position.y-surface)>0.002 or actual.end.y>surface+max_height+0.002 or fitted_size.x>float(planned_size[0])+0.002 or fitted_size.y>float(planned_size[1])+0.002 or fitted_size.z>float(planned_size[2])+0.002:
            stage.free()
            return {"ok":false,"reason":"stage_actual_clearance"}
        for previous in occupied:
            if actual.intersects(previous):
                stage.free()
                return {"ok":false,"reason":"stage_overlap"}
        occupied.append(actual)
        actual_records.append({"key":key,"sku":entry["sku"],"tier":entry["tier"],"centre_x":actual.get_center().x,"size":[actual.size.x,actual.size.y,actual.size.z]})
    return {"ok":true,"stage":stage,"units":actual_records.size(),"records":actual_records,"scope":"detached_actual_catalogue_geometry_only"}

func _shelf_focus(slot: int) -> int:
    # Prefer something the customer can buy, or the original base item.
    for i in range(PRODUCTS.size()):
        if _product_shelf(i) == slot and stock[i] > 0:
            return i
    return slot

# The source retail fixture includes eight separate merchandise nodes.
# There is no handbag SKU: remove those meshes rather than imply free stock.
func _create_receiving_rack() -> void:
    var packed: PackedScene = load("res://assets/curated_v0147/mini_shop/shelf-bags.glb") as PackedScene
    if packed == null:
        return
    var rack: Node3D = packed.instantiate() as Node3D
    if rack == null:
        return
    var bag_nodes: Array[Node] = []
    for child in rack.find_children("*","MeshInstance3D",true,false):
        if str(child.name).to_lower().begins_with("bag"):
            bag_nodes.append(child)
    if bag_nodes.size() != 8:
        rack.free()
        push_warning("Receiving rack import differs; omit fixed bag merchandise")
        return
    for bag in bag_nodes:
        bag.free()
    rack.name = "ReceivingRack"
    rack.position = Vector3(7.80,0.02,-6.6)
    rack.scale = Vector3.ONE*2.0
    world.add_child(rack)
    rack.set_meta("non_sellable_fixture",true)

# Fit actual imported geometry, including models with off-centre origins.
# Cache local bounds per instance so repricing/refreshes do not reload meshes.
func _fixture_stock_bounds(visual: Node3D) -> AABB:
    if visual.has_meta("fixture_model_bounds"):
        return visual.get_meta("fixture_model_bounds")
    var bounds: AABB = _preview_mesh_bounds(visual,Transform3D.IDENTITY)
    visual.set_meta("fixture_model_bounds",bounds)
    return bounds

func _fixture_fit_scale(bounds: AABB, height: float, scale_cap: float=1.0) -> float:
    return minf(scale_cap,minf(0.53/maxf(bounds.size.x,0.001),minf(0.84/maxf(bounds.size.z,0.001),height/maxf(bounds.size.y,0.001))))

func _compact_shelf_forward(bounds: AABB, factor: float) -> float:
    # Keep actual front edge <=0.90 and rear edge >=0.06.
    return clampf(0.42-bounds.size.z*factor*0.5,0.0,SHELF_COMPACT_FORWARD_MAX)

# In the raised layout, prefer the available cell retaining the greatest
# original model scale. Preserve the previous SKU order on equal fits.
func _select_raised_fixture_cell(bounds: AABB, preference: Array, occupied: Array[int]) -> int:
    var best: int = -1
    var best_scale: float = -1.0
    for candidate in preference:
        var offset: int = int(candidate)
        if offset in occupied:
            continue
        var cell: Vector3 = _fixture_cell_layout("open_display",offset,true)
        var factor: float = _fixture_fit_scale(bounds,cell.z)
        if factor>best_scale+0.000001:
            best=offset
            best_scale=factor
    return best

# TR-16: keep mixed SKU groups together when possible without changing
# inventory order, prices, shelf capacity or the single-SKU legacy layouts.
# A whole group is moved only when a contiguous run fits on one tier.
func _mixed_fixture_group_cells(slot: int, sku: int, quantity: int, occupied: Array[int]) -> Array[int]:
    var result: Array[int]=[]
    if quantity<=0 or quantity>3:
        return result
    var profile: String=str(SHELF_FIXTURE_PROFILES[slot])
    var lower_first: bool=profile=="open_display" and sku in [15,17,20,23,24,26]
    var tiers: Array[int]=[0,3]
    if lower_first:
        tiers.assign([3,0])
    for tier in tiers:
        for start in range(tier,tier+4-quantity):
            var run: Array[int]=[]
            for cell in range(start,start+quantity):
                if cell in occupied:
                    break
                run.append(cell)
            if run.size()==quantity:
                return run
    return result

# Allocate the complete six-cell visual plan before fitting individual models.
# Prioritize whole three- and two-unit groups, then single units. Preserve
# original order for equal-sized groups and keep large-item tier preferences.
# Inventory, model order, unit ordinals and the saved state are untouched.
func _mixed_fixture_plan(slot: int, ordered_skus: Array[int]) -> Dictionary:
    var plan: Dictionary={}
    var occupied: Array[int]=[]
    for size in [3,2,1]:
        for sku in ordered_skus:
            if stock[sku]!=size:
                continue
            var run: Array[int]=_mixed_fixture_group_cells(slot,sku,size,occupied)
            if run.size()==size:
                plan[sku]=run
                occupied.append_array(run)
    # Oversize groups and unavoidable split groups consume the remaining
    # cells, using the same deterministic preference as the original layout.
    for sku in ordered_skus:
        if stock[sku]<=0 or plan.has(sku):
            continue
        var cells: Array[int]=[]
        var preference: Array[int]=[0,1,2,3,4,5]
        if str(SHELF_FIXTURE_PROFILES[slot])=="open_display" and sku in [15,17,20,23,24,26]:
            preference.assign([3,4,5,0,1,2])
        for cell in preference:
            if cells.size()>=stock[sku]:
                break
            if not cell in occupied:
                cells.append(cell)
                occupied.append(cell)
        plan[sku]=cells
    return plan

# Use only spare space after normal fitting. Never rescale a model to
# manufacture room for a presentation platform or a forward offset.
func _merchandising_rise(fitted_height: float, cell_height: float) -> float:
    var spare: float=cell_height-fitted_height-0.01
    if spare<MERCHANDISING_MIN_RISER_HEIGHT:
        return 0.0
    return minf(MERCHANDISING_RISER_HEIGHT,spare)

func _merchandising_forward_offset(fitted_depth: float, rise: float) -> float:
    if rise<=0.0:
        return 0.0
    # The platform includes a 20 mm border; keep the entire platform
    # inside the original shelf envelope (center .48, half depth .43).
    var platform_depth: float=clampf(fitted_depth+0.02,0.10,0.86)
    return clampf(0.428-platform_depth*0.5,0.0,MERCHANDISING_MAX_FORWARD)

func _fit_fixture_stock(visual: Node3D, slot: int, offset: int, allow_riser: bool = false) -> void:
    var profile: String = str(SHELF_FIXTURE_PROFILES[slot])
    var cell: Vector3 = _fixture_cell_layout(profile,offset,slot in retail_raised_slots)
    var center_x: float = cell.x
    visual.set_meta("fixture_display_x",center_x)
    var surface_y: float = cell.y
    var height: float = cell.z
    var center_z: float = 0.48
    var bounds: AABB = _fixture_stock_bounds(visual)
    visual.set_meta("fixture_riser_height",0.0)
    visual.set_meta("fixture_forward_offset",0.0)
    visual.set_meta("fixture_compact_forward",0.0)
    var sku: int=int(visual.get_meta("stock_sku",-1))
    if bounds.size.length_squared() <= 0.000001:
        visual.position = Vector3(center_x,surface_y,center_z)
        visual.set_meta("fixture_slot",offset)
        visual.set_meta("fixture_support_y",surface_y)
        return
    var factor: float = _fixture_fit_scale(bounds,height,float(SHELF_COMPACT_SCALE_CAPS.get(sku,1.0)))
    var rise: float=0.0
    # Compact groups receive a subtle platform and forward emphasis only
    # when the already-fitted model and platform fit the original cell.
    if allow_riser and int(visual.get_meta("stock_sku",-1)) in MERCHANDISING_RISER_SKUS:
        rise=_merchandising_rise(bounds.size.y*factor,height)
        surface_y+=rise
        var forward: float=_merchandising_forward_offset(bounds.size.z*factor,rise)
        center_z+=forward
        visual.set_meta("fixture_forward_offset",forward)
    visual.set_meta("fixture_riser_height",rise)
    # Compact objects without a riser face the aisle closer to the
    # shelf edge. Do not stack this offset with a riser or cushion offset.
    if SHELF_COMPACT_SCALE_CAPS.has(sku) and rise<=0.0:
        var compact_forward: float=_compact_shelf_forward(bounds,factor)
        center_z+=compact_forward
        visual.set_meta("fixture_compact_forward",compact_forward)
    # Two depth layers within each original cell. A narrowed depth envelope
    # leaves room for the offset, without crossing into another cell.
    if int(visual.get_meta("stock_sku",-1))==22:
        var style: int=int(visual.get_meta("cushion_display_style",0))
        factor=minf(factor,0.60/maxf(bounds.size.z,0.001))
        center_z+=(-0.12 if style%2==0 else 0.12)
    visual.scale = Vector3.ONE*factor
    var center: Vector3 = bounds.get_center()
    visual.position = Vector3(center_x-center.x*factor,surface_y-bounds.position.y*factor,center_z-center.z*factor)
    visual.set_meta("fixture_slot",offset)
    visual.set_meta("fixture_support_y",surface_y)

# Sparse single-SKU displays should occupy both visible tiers when a compact
# item fits at its existing size. Keep large-item lower-first and full/mixed
# grouping rules unchanged. This is presentation only, derived from stock.
func _sparse_fixture_cell(visual: Node3D, slot: int, unit: int, fallback: int, occupied: Array[int], target_override: int=-1) -> int:
    var profile: String=str(SHELF_FIXTURE_PROFILES[slot])
    var bounds: AABB=_fixture_stock_bounds(visual)
    if bounds.size.length_squared()<=0.000001:
        return fallback
    var target: int=target_override if target_override>=0 else int([1,3,5][unit])
    if target in occupied:
        return fallback
    var current: Vector3=_fixture_cell_layout(profile,fallback)
    var proposed: Vector3=_fixture_cell_layout(profile,target)
    var scale_cap: float=float(SHELF_COMPACT_SCALE_CAPS.get(int(visual.get_meta("stock_sku",-1)),1.0))
    if _fixture_fit_scale(bounds,proposed.z,scale_cap)+0.000001<_fixture_fit_scale(bounds,current.z,scale_cap):
        return fallback
    return target

func _refresh_shelf(index: int) -> Node3D:
    var slot: int = _product_shelf(index)
    if slot < 0 or slot >= product_visuals.size():
        return null
    var holder: Node3D = product_visuals[slot]
    # Restore a moving model before reusing, repositioning or removing it.
    if is_instance_valid(stock_motion_target) and stock_motion_target.get_parent() == holder:
        _cancel_stock_object_motion()
    var added_visual: Node3D = null
    _refresh_shelf_price_tag(slot)
    # Reuse existing merchandise of the same SKU. A sale or delivery
    # should not destroy every model on the shared display.
    var unused: Array[Node] = holder.get_children()
    var offset: int = 0
    var ordered_skus: Array[int] = []
    # Taller goods use the upper surface first without changing legacy stock.
    if str(SHELF_FIXTURE_PROFILES[slot]) != "bookcase":
        for tall in [3,12,20,23,24,15,17,26,16]:
            if _product_shelf(tall) == slot:
                ordered_skus.append(tall)
    for sku in range(PRODUCTS.size()):
        if _product_shelf(sku) == slot and not sku in ordered_skus:
            ordered_skus.append(sku)
    var occupied: Array[int] = []
    var active_groups: int=0
    for sku in ordered_skus:
        if stock[sku]>0:
            active_groups+=1
    # Raised fixtures retain their geometry-first placement logic.
    var mixed_plan: Dictionary={}
    if active_groups>1 and not slot in retail_raised_slots:
        mixed_plan=_mixed_fixture_plan(slot,ordered_skus)
    # A compact 2+1 group can otherwise occupy only the upper tier. Keep
    # the pair contiguous; the singleton can use the empty lower centre.
    var sparse_mixed: bool=active_groups==2 and mixed_plan.size()==2 and _shelf_inventory_count(slot)==3 and not slot in retail_raised_slots
    if sparse_mixed:
        for cells in mixed_plan.values():
            for cell in cells:
                if int(cell)>=3:
                    sparse_mixed=false
    for sku in ordered_skus:
        var group_cells: Array[int]=[]
        if mixed_plan.has(sku):
            group_cells.assign(mixed_plan[sku])
        for unit in range(stock[sku]):
            if offset >= SHELF_CAPACITY:
                break
            var display_offset: int = offset
            var preference: Array = [3,4,5,0,1,2] if sku in [15,17,20,23,24,26] else [0,1,2,3,4,5]
            if unit<group_cells.size():
                display_offset=group_cells[unit]
            else:
                if str(SHELF_FIXTURE_PROFILES[slot])!="open_display":
                    preference=[0,1,2,3,4,5]
                for candidate_offset in preference:
                    if not candidate_offset in occupied:
                        display_offset = int(candidate_offset)
                        break
            var location := Vector3.ZERO
            var visual: Node3D = null
            var has_appearance: bool=sku in APPEARANCE_VARIANT_SKUS
            var desired_variant: int=_textile_variant_for_unit(sku,unit) if has_appearance else 0
            for candidate in unused:
                if candidate is Node3D and not candidate.is_queued_for_deletion() and int(candidate.get_meta("stock_sku", -1)) == sku:
                    if has_appearance and (int(candidate.get_meta("textile_display_ordinal",-1))!=unit or int(candidate.get_meta("textile_display_variant",0))!=desired_variant):
                        continue
                    visual = candidate as Node3D
                    break
            if visual != null:
                unused.erase(visual)
                visual.position = location
            else:
                var fitted_scale: float = float(PRODUCTS[sku]["scale"]) * float(DISPLAY_FIT_FACTORS.get(sku, 1.0))
                visual=_make_merchandise_appearance(holder,sku,location,fitted_scale,desired_variant,unit)
                visual.set_meta("stock_sku",sku)
                if has_appearance:
                    visual.set_meta("textile_display_ordinal",unit)
                if sku == index:
                    added_visual = visual
            if slot in retail_raised_slots and str(SHELF_FIXTURE_PROFILES[slot])=="open_display":
                var preferred_cell: int = _select_raised_fixture_cell(_fixture_stock_bounds(visual),preference,occupied)
                if preferred_cell>=0:
                    display_offset=preferred_cell
            if active_groups==1 and stock[sku] in [2,3] and not slot in retail_raised_slots and not sku in [15,17,20,23,24,26]:
                display_offset=_sparse_fixture_cell(visual,slot,unit,display_offset,occupied)
            elif sparse_mixed and stock[sku]==1 and not sku in [15,17,20,23,24,26]:
                display_offset=_sparse_fixture_cell(visual,slot,unit,display_offset,occupied,4)
            occupied.append(display_offset)
            var record: int=int(_condition_sequence(condition_shelf,sku,stock[sku])[unit])
            _apply_item_condition_visual(visual,record)
            _fit_fixture_stock(visual,slot,display_offset,active_groups>1 and stock[sku]<=2 and not slot in retail_raised_slots)
            holder.move_child(visual, offset)
            offset += 1
    # Remove obsolete models from the rendered tree immediately, even
    # when several stock operations happen before the next frame.
    for item in unused:
        holder.remove_child(item)
        item.queue_free()
    # Width-aware grouping repositions only already-fitted real stock.
    # Keep logical cells for prices, sale ordinals and existing save rules.
    if offset in [5,6] and active_groups>1 and not slot in retail_raised_slots and not slot in retail_divided_slots and not (qa_mode and qa_fixed_shelf_presentation):
        _pack_dense_fixture(slot,holder)
    _refresh_merchandising_risers(slot)
    _refresh_merchandise_contacts(slot)
    _refresh_textile_shelf_shadows(slot)
    _refresh_rug_display_supports(slot)
    _refresh_retail_slot_labels(slot)
    return added_visual

# Two-phase validation: calculate the entire row plan before moving any
# merchandise. No scale, tier, depth, stock identity or logical cell change.
# Divided and height-adjusted fixtures retain their existing fixed cells.
func _pack_dense_fixture(slot: int, holder: Node3D) -> bool:
    var records: Array=[]
    var models: Dictionary={}
    var boxes: Dictionary={}
    var profile: String=str(SHELF_FIXTURE_PROFILES[slot])
    var heights:=Vector2(_fixture_cell_layout(profile,0).z,_fixture_cell_layout(profile,3).z)
    for cell in range(SHELF_CAPACITY):
        for node in holder.get_children():
            var visual: Node3D=node as Node3D
            if visual==null or int(visual.get_meta("fixture_slot",-1))!=cell:
                continue
            if models.has(cell):
                return false
            var fitted: AABB=visual.transform*_fixture_stock_bounds(visual)
            var size: Vector3=fitted.size
            size.y+=float(visual.get_meta("fixture_riser_height",0.0))
            records.append({"key":cell,"sku":int(visual.get_meta("stock_sku",-1)),"tier":0 if cell<3 else 1,"size":size})
            models[cell]=visual
            boxes[cell]=fitted
    if records.size()!=holder.get_child_count():
        return false
    var plan: Dictionary=RetailAdaptiveLayout.plan(records,heights)
    if not bool(plan.get("ok",false)):
        return false
    var staged: Dictionary={}
    var occupied: Array[AABB]=[]
    for cell in models:
        var fitted: AABB=boxes[cell]
        var pose: Dictionary=plan["poses"][cell]
        var centre: float=pose["x"]
        if int(pose["tier"])!=(0 if int(cell)<3 else 1):
            return false
        var dx: float=centre-fitted.get_center().x
        var moved:=AABB(fitted.position+Vector3(dx,0,0),fitted.size)
        if moved.position.x< -0.861 or moved.end.x>0.861:
            return false
        for other in occupied:
            if moved.intersects(other):
                return false
        occupied.append(moved)
        staged[cell]=Vector2(dx,centre)
    for cell in models:
        var visual: Node3D=models[cell]
        var delta: Vector2=staged[cell]
        visual.position.x+=delta.x
        visual.set_meta("fixture_display_x",delta.y)
    return true

# Stocking animation is limited to visual-only merchandise anchors.
func _stock_visual_has_collision(node: Node) -> bool:
    if node is CollisionObject3D or node is CollisionShape3D or node is CollisionPolygon3D:
        return true
    for child in node.get_children():
        if _stock_visual_has_collision(child):
            return true
    return false

func _cancel_stock_object_motion() -> void:
    if stock_motion_tween != null and stock_motion_tween.is_valid():
        stock_motion_tween.kill()
    stock_motion_tween = null
    if is_instance_valid(stock_motion_target) and not stock_motion_target.is_queued_for_deletion():
        stock_motion_target.position = stock_motion_home
    stock_motion_target = null

func _finish_stock_object_motion() -> void:
    stock_motion_tween = null
    if is_instance_valid(stock_motion_target) and not stock_motion_target.is_queued_for_deletion():
        stock_motion_target.position = stock_motion_home
    stock_motion_target = null

func _play_stock_object_motion(visual: Node3D) -> void:
    _cancel_stock_object_motion()
    if not is_instance_valid(visual) or not visual.is_visible_in_tree() or not _world_guides_available() or reduced_motion or high_contrast or control_practice_stage > 0 or tutorial_active:
        return
    if _stock_visual_has_collision(visual):
        return
    stock_motion_target = visual
    stock_motion_home = visual.position
    visual.position = stock_motion_home + Vector3(0.0, 0.025, 0.0)
    stock_motion_count += 1
    stock_motion_tween = create_tween()
    MotionProfile.append_stock_settle(stock_motion_tween, visual, stock_motion_home)
    stock_motion_tween.tween_callback(_finish_stock_object_motion)

func _sync_stock_object_motion(window_focused: bool) -> void:
    if stock_motion_tween == null:
        return
    if not is_instance_valid(stock_motion_target) or not stock_motion_target.is_visible_in_tree() or not window_focused or not _world_guides_available() or reduced_motion or high_contrast or tutorial_active or control_practice_stage > 0:
        _cancel_stock_object_motion()

# Repricing only changes the placard; never rebuild unchanged stock meshes.
func _refresh_shelf_price_tag(slot: int) -> void:
    _refresh_furniture_showroom(slot)
    if slot == _product_shelf(25):
        _refresh_clothing_sample_rack()
    if slot < 0 or slot >= price_tags.size():
        return
    var total: int = _shelf_inventory_count(slot)
    var focus: int = _shelf_focus(slot)
    if total == 0:
        price_tags[slot].text = ""
    elif total == stock[focus] and min_price_at_shelf(slot)==_max_price_at_shelf(slot):
        price_tags[slot].text = "$%d   |   %d/%d" % [min_price_at_shelf(slot), total, SHELF_CAPACITY]
    else:
        price_tags[slot].text = "%d/%d  ·  FROM $%d" % [total, SHELF_CAPACITY, min_price_at_shelf(slot)]
    price_tags[slot].visible = total > 0
    _refresh_featured_price_rail(slot)
    _sync_adjustable_fixture(slot)
    _refresh_retail_slot_labels(slot)

# Daily featured merchandise gets an honest red price rail, not a fictitious discount.
func _refresh_featured_price_rail(slot: int) -> void:
    if slot<0 or slot>=price_tags.size():
        return
    var total: int=_shelf_inventory_count(slot)
    var featured: bool=total>0
    for sku in range(PRODUCTS.size()):
        if _product_shelf(sku)==slot and stock[sku]>0 and not _is_featured_product(sku):
            featured=false
    var tag: Label3D=price_tags[slot]
    var rail: MeshInstance3D=tag.get_parent().get_node("ShelfPriceRail").get_child(0) as MeshInstance3D
    var desired: Material=rail.get_meta("featured_price_rail") as Material if featured else rail.get_meta("standard_price_rail") as Material
    if rail.material_override!=desired:
        rail.material_override=desired
    tag.set_meta("daily_featured_stock",featured)
    tag.modulate=Color("ffffff") if featured else Color("f6f0d5")
    if total==0:
        tag.text=""
    elif total==stock[_shelf_focus(slot)] and min_price_at_shelf(slot)==_max_price_at_shelf(slot):
        tag.text="$%d   |   %d/%d" % [min_price_at_shelf(slot),total,SHELF_CAPACITY]
    else:
        tag.text="%d/%d  ·  FROM $%d" % [total,SHELF_CAPACITY,min_price_at_shelf(slot)]
    if featured:
        tag.text="PICK · "+tag.text
    tag.font_size=24 if featured else 26

func min_price_at_shelf(slot: int) -> int:
    var lowest: int = 999
    for i in range(PRODUCTS.size()):
        if _product_shelf(i) == slot and stock[i] > 0:
            for ordinal in range(stock[i]):
                lowest = mini(lowest,_unit_asking_price(i,ordinal))
    return lowest

func _max_price_at_shelf(slot: int) -> int:
    var highest: int=0
    for i in range(PRODUCTS.size()):
        if _product_shelf(i)==slot:
            for ordinal in range(stock[i]):
                highest=maxi(highest,_unit_asking_price(i,ordinal))
    return highest

func _roll_day_event() -> void:
    # First two days are guaranteed calm for new players. Only one event can
    # occur per day; a minimum gap stops surprise-event fatigue.
    day_event_id = "none"
    if day < 3 or day - last_day_event_day < EVENT_MIN_GAP_DAYS:
        return
    if rng.randf() >= DAILY_EVENT_CHANCE:
        return
    var possibilities: Array[String] = []
    for candidate in DAY_EVENT_IDS:
        if candidate != last_day_event_id:
            possibilities.append(candidate)
    if possibilities.is_empty():
        return
    day_event_id = possibilities[rng.randi_range(0, possibilities.size() - 1)]
    last_day_event_id = day_event_id
    last_day_event_day = day
    event_days_total += 1

func _day_event_description() -> String:
    return str(DAY_EVENT_TITLES.get(day_event_id, DAY_EVENT_TITLES["none"]))

func _customer_arrival_time() -> float:
    var interval: float = rng.randf_range(6.5, 11.0)
    if secondhand_events != null:
        interval *= float(secondhand_events.call("visitor_interval_factor"))
    return interval * _day_visitor_interval_factor()

func _day_visitor_interval_factor() -> float:
    if day_event_id == "rain":
        return 1.45
    if day_event_id == "neighbour_tip":
        return 0.75
    return 1.0

func _daily_supplier_quota(index: int) -> int:
    # Small second-hand delivery batches; no endlessly replenished unique vintage pieces.
    # Legacy catalogue keeps a larger quota so the early-game economy still works.
    if index < SHELF_POINTS.size():
        return BASE_SUPPLIER_QUOTA
    var quota: int = 1 + posmod(index * 7 + day, 2)
    return maxi(0, quota + _day_uncommon_quota_delta())

func _day_uncommon_quota_delta() -> int:
    if day_event_id == "delivery_delay":
        return -1
    if day_event_id == "donation_day":
        return 1
    return 0

func _supplier_available(index: int) -> bool:
    if index < 0 or index >= PRODUCTS.size() or supplier_remaining.size() != PRODUCTS.size():
        return false
    if supplier_remaining[index] <= 0:
        return false
    # Uncommon second-hand finds are not available from every supplier every day.
    return index < SHELF_POINTS.size() or posmod(index + day, SUPPLIER_ROTATION) != 0

func _supplier_cost(index: int) -> int:
    var original: int = int(PRODUCTS[index]["cost"])
    if index < SHELF_POINTS.size():
        return original
    var condition: String = str(PRODUCTS[index].get("condition", "Good"))
    var multiplier: float = 0.84 if condition == "Well-Loved" else (1.22 if condition == "Excellent" else 1.0)
    return maxi(1, roundi(float(original) * multiplier))

func _roll_resident_offer() -> void:
    # The first day focuses on learning the shop; one local seller may visit
    # from day two onward. The offer is deterministic for a given day/progress
    # and the exact offer is persisted, so reloads cannot reroll for profit.
    resident_offer_index = -1
    resident_offer_cost = 0
    resident_offer_decided = false
    if day < 2:
        return
    var candidates: Array[int] = []
    for i in range(PRODUCTS.size()):
        if total_sales >= int(PRODUCTS[i]["unlock"]):
            candidates.append(i)
    if candidates.is_empty():
        return
    resident_offer_index = candidates[posmod(day * 7 + total_sales * 3, candidates.size())]
    var regular_cost: int = _supplier_cost(resident_offer_index)
    var discount: float = 0.63 + float(posmod(day + resident_offer_index * 3, 4)) * 0.06
    resident_offer_cost = clampi(roundi(float(regular_cost) * discount), 1, regular_cost)

func _resident_offer_available() -> bool:
    return day >= 2 and resident_offer_index >= 0 and resident_offer_index < PRODUCTS.size() and not resident_offer_decided

func _catalog_index(row: int) -> int:
    return desk_page * CATALOG_PAGE_SIZE + row

func _change_catalog_page(direction: int) -> void:
    var previous_page: int = desk_page
    var previous_focus: Control = get_viewport().gui_get_focus_owner()
    desk_page = clampi(desk_page + direction, 0, ceili(float(PRODUCTS.size()) / float(CATALOG_PAGE_SIZE)) - 1)
    if desk_page == previous_page:
        return
    _request_ui_cue("transition")
    _refresh_ui()
    # At a boundary, keep keyboard/controller focus on an available page
    # control rather than dropping it onto an unrelated header action.
    if previous_focus == desk_prev_button and desk_prev_button.disabled:
        _focus_menu_controls(desk_ui, "NEXT")
    elif previous_focus == desk_next_button and desk_next_button.disabled:
        _focus_menu_controls(desk_ui, "PREV")
    else:
        _focus_menu_controls(desk_ui, "", true)
    if spoken_ui and desk_ui.visible:
        _speak_short(desk_page_label.text + ". " + _desk_accessible_context())

func _handle_desk_page_shortcut(event: InputEvent) -> bool:
    if not event is InputEventKey or not event.pressed or event.echo:
        return false
    if not playing or desk_ui == null or not desk_ui.is_visible_in_tree() or _world_ui_blocks_gameplay():
        return false
    if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
        return false
    if _keyboard_action_matches("page_prev",event.keycode):
        _change_catalog_page(-1)
        return true
    if _keyboard_action_matches("page_next",event.keycode):
        _change_catalog_page(1)
        return true
    return false

# Three original low-poly wall pictures are earned with the existing
# display upgrades. They are decorative, never stock or collision objects.
func _create_upgrade_picture(level: int) -> Node3D:
    var picture := Node3D.new()
    picture.name = "UpgradePicture%d" % (level + 1)
    picture.position = Vector3(8.43, 2.34, [-2.5, 2.5, -7.1][level])
    picture.rotation.y = -PI / 2.0
    world.add_child(picture)
    picture.set_meta("upgrade_picture", level + 1)
    _box(picture, Vector3.ZERO, Vector3(1.32, 0.78, 0.08), Color("896548"), "WoodFrame")
    _box(picture, Vector3(0, 0, 0.05), Vector3(1.18, 0.64, 0.03), Color("f1e4c9"), "Paper")
    match level:
        0:
            # A miniature collection of books and a gold bookmark.
            for i in range(4):
                var height: float = [0.36, 0.47, 0.40, 0.30][i]
                var tone: Color = [Color("537968"), Color("b7835c"), Color("bfaa74"), Color("8c9eaa")][i]
                _box(picture, Vector3(-0.34 + i * 0.21, -0.24 + height * 0.5, 0.08), Vector3(0.17, height, 0.025), tone, "Book")
            _box(picture, Vector3(0, -0.25, 0.09), Vector3(0.96, 0.035, 0.025), Color("896548"), "BookLedge")
        1:
            # A small neighbourhood of homes, made from original shapes.
            for i in range(3):
                var x: float = -0.34 + i * 0.34
                _box(picture, Vector3(x, -0.08, 0.08), Vector3(0.25, 0.27, 0.025), [Color("af7458"), Color("d5b579"), Color("729487")][i], "House")
                var roof: Node3D = _box(picture, Vector3(x, 0.12, 0.09), Vector3(0.21, 0.21, 0.025), Color("755d4c"), "Roof")
                roof.rotation.z = PI / 4.0
                _box(picture, Vector3(x, -0.13, 0.10), Vector3(0.07, 0.14, 0.025), Color("f1e4c9"), "Door")
        2:
            # A growing plant represents a shop with a second life.
            _box(picture, Vector3(0, -0.18, 0.08), Vector3(0.28, 0.19, 0.03), Color("b77b57"), "Pot")
            _box(picture, Vector3(0, 0.02, 0.09), Vector3(0.035, 0.32, 0.025), Color("52745c"), "Stem")
            for i in range(4):
                var side: float = -1.0 if i % 2 == 0 else 1.0
                var leaf: Node3D = _box(picture, Vector3(side * 0.12, -0.02 + i * 0.07, 0.09), Vector3(0.23, 0.09, 0.025), Color("729487"), "Leaf")
                leaf.rotation.z = side * PI / 6.0
    return picture

# A small cumulative shopfront badge on the aisle-facing counter.
# Built entirely from existing primitives, without lights or collision.
func _create_counter_upgrade_badge(level: int) -> Node3D:
    var badge := Node3D.new()
    badge.name = "CounterUpgradeBadge%d" % (level + 1)
    badge.position = Vector3(3.37 + float(level) * 0.63, 0.89, 4.63)
    badge.rotation.y = PI
    world.add_child(badge)
    badge.set_meta("counter_upgrade_badge", level + 1)
    _box(badge, Vector3.ZERO, Vector3(0.50, 0.37, 0.06), Color("d1b17b"), "BrassBorder", false, 0.15)
    _box(badge, Vector3(0, 0, 0.04), Vector3(0.43, 0.30, 0.035), [Color("537968"), Color("af7458"), Color("729487")][level], "Enamel")
    var numeral := Label3D.new()
    numeral.text = ["I", "II", "III"][level]
    numeral.position = Vector3(0, 0, 0.068)
    numeral.font_size = 32
    numeral.pixel_size = 0.006
    numeral.modulate = Color("fff1ce")
    numeral.outline_size = 0
    badge.add_child(numeral)
    return badge

func _update_display_decor() -> void:
    for node in display_elements:
        if is_instance_valid(node):
            # Remove immediately: repeated refreshes must not display two
            # copies until the end of the next rendered frame.
            node.get_parent().remove_child(node)
            node.queue_free()
    display_elements.clear()
    for lvl in range(display_level):
        display_elements.append(_create_upgrade_picture(lvl))
        display_elements.append(_create_counter_upgrade_badge(lvl))
        var position_3d := Vector3(-4.5 + float(lvl) * 4.5, 2.8, -7.7)
        var node := _box(world, position_3d, Vector3(2.1, 0.11, 0.25), Color("bea16e"), "UpgradeLamp")
        display_elements.append(node)
        # Visible, cumulative wall improvements; decorative only, no collision.
        var x: float = position_3d.x
        var frame: Node3D = _box(world, Vector3(x, 2.98, -8.43), Vector3(2.65, 0.38, 0.07), Color("557363"), "DisplayUpgradePlaque")
        display_elements.append(frame)
        var label := Label3D.new()
        label.text = ["CURATED FINDS", "NEIGHBOURHOOD FAVOURITES", "OLD THINGS, NEW HOMES"][lvl]
        label.position = Vector3(x, 2.98, -8.37)
        label.font_size = 32
        label.pixel_size = 0.0035
        label.modulate = Color("fff1ce")
        label.outline_size = 0
        world.add_child(label)
        display_elements.append(label)
        for side in [-1, 1]:
            var trim: Node3D = _box(world, Vector3(x + float(side) * 1.22, 2.56, -8.42), Vector3(0.10, 0.46, 0.08), Color("bd9a62"), "DisplayUpgradeTrim")
            display_elements.append(trim)

func _create_player() -> void:
    player = CharacterBody3D.new()
    player.name = "ShopOwner"
    player.position = Vector3(0, 0.10, 5.2)
    add_child(player)
    var collider := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.30
    shape.height = 1.70
    collider.shape = shape
    collider.position.y = 0.86
    player.add_child(collider)
    head = Node3D.new()
    head.position.y = 1.55
    player.add_child(head)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 74.0
    head.add_child(camera)
    ray = RayCast3D.new()
    ray.target_position = Vector3(0, 0, -4.6)
    camera.add_child(ray)
    held_item = Node3D.new()
    held_item.position = Vector3(0.58, -0.45, -0.88)
    held_item.visible = false
    camera.add_child(held_item)

# Godot 4.4 supports runtime OGG and dynamic font loading from an OS path.
# Bundled sidecar media lives beside the exported EXE, not in the PCK.
# Full original source media notices stay available beside the game.
func _sidecar_root() -> String:
    var exe_root: String = OS.get_executable_path().get_base_dir().path_join("game_media")
    if DirAccess.dir_exists_absolute(exe_root):
        return exe_root
    var developer_root: String = ProjectSettings.globalize_path("res://" + "game_media")
    if DirAccess.dir_exists_absolute(developer_root):
        return developer_root
    return ""

func _sidecar_audio(file_name: String) -> AudioStreamOggVorbis:
    if sidecar_audio_cache.has(file_name):
        return sidecar_audio_cache[file_name] as AudioStreamOggVorbis
    var bundled_path: String = "res://game_media/audio/%s" % file_name
    if ResourceLoader.exists(bundled_path):
        var bundled_stream: AudioStreamOggVorbis = load(bundled_path) as AudioStreamOggVorbis
        if bundled_stream != null:
            sidecar_audio_cache[file_name] = bundled_stream
            return bundled_stream
    var root_path: String = _sidecar_root()
    if root_path.is_empty():
        return null
    var path_to_audio: String = root_path.path_join("audio").path_join(file_name)
    if not FileAccess.file_exists(path_to_audio):
        return null
    var stream: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path_to_audio)
    if stream != null:
        sidecar_audio_cache[file_name] = stream
    return stream

func _sidecar_font(file_name: String) -> FontFile:
    var bundled_path: String = "res://assets/fonts/%s" % file_name
    if ResourceLoader.exists(bundled_path):
        var bundled_font: FontFile = load(bundled_path) as FontFile
        if bundled_font != null:
            return bundled_font
    var root_path: String = _sidecar_root()
    if root_path.is_empty():
        return null
    var font_path: String = root_path.path_join("fonts").path_join(file_name)
    if not FileAccess.file_exists(font_path):
        return null
    var result_font := FontFile.new()
    if result_font.load_dynamic_font(font_path) != OK:
        return null
    return result_font

func _current_ui_font() -> FontFile:
    if font_mode == 1:
        if sidecar_font_clear == null:
            sidecar_font_clear = _sidecar_font("atkinson_regular.otf")
        return sidecar_font_clear
    if sidecar_font_inter == null:
        sidecar_font_inter = _sidecar_font("inter_regular.ttf")
    return sidecar_font_inter

func _make_brand_chime() -> AudioStreamWAV:
    # Original three-note wooden bell ident, generated locally; no third-party recording.
    var rate: int = 22050
    var pcm := PackedByteArray()
    pcm.resize(int(rate * 1.2) * 2)
    var notes: Array[float] = [392.0, 493.883, 587.330]
    for i in range(int(rate * 1.2)):
        var t: float = float(i) / rate
        var sample: float = 0.0
        for j in range(notes.size()):
            var age: float = t - float(j) * 0.22
            if age >= 0.0 and age < 0.65:
                var envelope: float = minf(age / 0.025, 1.0) * exp(-age * 7.0) * minf((0.65 - age) / 0.08, 1.0)
                sample += envelope * (sin(TAU * notes[j] * age) + 0.16 * sin(TAU * notes[j] * 2.0 * age)) * 0.19
        pcm.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = pcm
    return stream

func _make_ui_cue(notes: Array, note_seconds: float = 0.12) -> AudioStreamWAV:
    # Original quiet wooden-bell timbre; short attack and release.
    var rate: int = 22050
    var frames: int = int(rate * note_seconds * notes.size())
    var pcm := PackedByteArray()
    pcm.resize(frames * 2)
    for i in range(frames):
        var t: float = float(i) / rate
        var note: int = mini(int(t / note_seconds), notes.size() - 1)
        var age: float = t - float(note) * note_seconds
        var envelope: float = minf(age / 0.012, 1.0) * minf((note_seconds - age) / 0.035, 1.0) * exp(-age * 7.0)
        var phase: float = TAU * float(notes[note]) * age
        var sample: float = envelope * (sin(phase) + 0.12 * sin(phase * 2.0)) * 0.20
        pcm.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.stereo = false
    stream.data = pcm
    return stream

func _create_audio() -> void:
    audio_brand = AudioStreamPlayer.new()
    audio_brand.name = "OriginalLCGIdent"
    audio_brand.stream = _make_brand_chime()
    add_child(audio_brand)
    audio_music = AudioStreamPlayer.new()
    audio_music.stream = load(BG_MUSIC)
    if audio_music.stream is AudioStreamOggVorbis:
        (audio_music.stream as AudioStreamOggVorbis).loop = true
    audio_music.bus = "Master"
    add_child(audio_music)
    audio_click = AudioStreamPlayer.new()
    audio_click.stream = load("res://assets/selected_v015/audio/click_001.ogg")
    add_child(audio_click)
    audio_hover = AudioStreamPlayer.new()
    audio_hover.name = "OptionalQuietHover"
    audio_hover.stream = audio_click.stream
    add_child(audio_hover)
    audio_ui_cue = AudioStreamPlayer.new()
    audio_ui_cue.name = "QuietUICues"
    add_child(audio_ui_cue)
    ui_cues = {
        "confirm": _make_ui_cue([440.0, 587.33]),
        "cancel": _make_ui_cue([440.0, 349.23]),
        "transition": _make_ui_cue([392.0], 0.09),
        "notification": _make_ui_cue([523.25, 659.25]),
        "error": _make_ui_cue([293.66, 261.63], 0.11),
        "achievement": _make_ui_cue([392.0, 523.25, 659.25], 0.14)
    }
    audio_sale = AudioStreamPlayer.new()
    audio_sale.stream = load("res://assets/audio/ui_3.ogg")
    add_child(audio_sale)
    _load_ui_media()
    # Four new short, CC0 environmental effects. Loaded only into the same Godot runtime.
    for footstep_path in ["res://assets/curated_v0147/audio/footstep_wood_000.ogg", "res://assets/curated_v0147/audio/footstep_wood_001.ogg"]:
        var footstep_resource: Resource = load(footstep_path)
        if footstep_resource is AudioStream:
            footstep_streams.append(footstep_resource as AudioStream)
    audio_footstep = AudioStreamPlayer.new()
    if not footstep_streams.is_empty():
        audio_footstep.stream = footstep_streams[0]
    add_child(audio_footstep)
    audio_entry_bell = AudioStreamPlayer.new()
    audio_entry_bell.stream = load("res://assets/curated_v0147/audio/impactBell_heavy_000.ogg")
    add_child(audio_entry_bell)
    audio_stock = AudioStreamPlayer.new()
    audio_stock.stream = load("res://assets/curated_v0147/audio/impactGeneric_light_000.ogg")
    add_child(audio_stock)
    audio_customer_voice = AudioStreamPlayer.new()
    audio_customer_voice.name = "OptionalRecordedShopperVoice"
    add_child(audio_customer_voice)
    audio_shop_room = AudioStreamPlayer.new()
    audio_shop_room.name = "QuietOptionalRoomTone"
    audio_shop_room.stream = _sidecar_audio("low_fridge_room_tone.ogg")
    if audio_shop_room.stream is AudioStreamOggVorbis:
        (audio_shop_room.stream as AudioStreamOggVorbis).loop = true
    add_child(audio_shop_room)
    audio_outdoors = AudioStreamPlayer.new()
    audio_outdoors.name = "OptionalOutdoorAmbience"
    audio_outdoors.stream = _sidecar_audio("outdoor_ambience.ogg")
    if audio_outdoors.stream is AudioStreamOggVorbis:
        (audio_outdoors.stream as AudioStreamOggVorbis).loop = true
    add_child(audio_outdoors)
    audio_wrap = AudioStreamPlayer.new()
    audio_wrap.name = "OptionalPaperWrap"
    audio_wrap.stream = _sidecar_audio("paper_wrap.ogg")
    add_child(audio_wrap)
    _apply_audio()

func _load_ui_media() -> void:
    # Prefer supplied CC0 media, retaining original streams for old installs.
    ui_media_loaded.clear()
    ui_click_streams.clear()
    if audio_click.stream != null:
        ui_click_streams.append(audio_click.stream)
    for role in ["confirm", "cancel", "transition", "notification", "error", "achievement", "panel_open", "panel_close", "click_alt", "sale"]:
        var stream: AudioStreamOggVorbis = _sidecar_audio("ui_cc0_%s.ogg" % role)
        if stream == null or stream.get_length() <= 0.0:
            continue
        stream.loop = false
        ui_media_loaded[role] = true
        if role == "click_alt":
            ui_click_streams.append(stream)
        elif role == "sale":
            audio_sale.stream = stream
        else:
            ui_cues[role] = stream
    if not ui_cues.has("panel_open"):
        ui_cues["panel_open"] = ui_cues["transition"]
    if not ui_cues.has("panel_close"):
        ui_cues["panel_close"] = ui_cues["cancel"]

func _verify_bundled_ui_media() -> bool:
    # Internal standalone acceptance: sidecar fallbacks cannot satisfy this gate.
    for role in ["confirm", "cancel", "transition", "notification", "error", "achievement", "panel_open", "panel_close", "click_alt", "sale"]:
        var bundled_path: String = "res://game_media/audio/ui_cc0_%s.ogg" % role
        if not ResourceLoader.exists(bundled_path) or not ui_media_loaded.has(role):
            push_error("Bundled UI media missing: " + role)
            return false
        var bundled: AudioStreamOggVorbis = load(bundled_path) as AudioStreamOggVorbis
        if bundled == null or bundled.get_length() <= 0.0:
            push_error("Bundled UI media invalid: " + role)
            return false
    var required_licenses: Dictionary = {
        "UI_CC0_kenney_interface-sounds_License.txt": "f7966c773bbed0eca6a9c75081c44a178b38eae112724dbb5fdfbd4192d118a9",
        "UI_CC0_kenney_ui-audio_License.txt": "4f88ab3c885c87874834441a0d009cea8942f57461d7b870be65cf4e31362073",
        "UI_CC0_ui_cc0_manifest.txt": "3cf95c3f31bc762ccacb6811a759c0af078bae016bcf07741635e59d925cf355"
    }
    for name in required_licenses:
        var path: String = "res://licenses/" + str(name)
        if not FileAccess.file_exists(path):
            push_error("Bundled UI license missing: " + str(name))
            return false
        if FileAccess.get_sha256(path) != str(required_licenses[name]):
            push_error("Bundled UI license checksum mismatch: " + str(name))
            return false
    print("BUNDLED UI MEDIA PASS: 10/10 audio roles and 3/3 license records")
    return true

func _ui_sfx_enabled() -> bool:
    return master_volume > 0.001 and ui_volume > 0.001

func _sfx_enabled() -> bool:
    return master_volume > 0.001 and sfx_volume > 0.001

# Environmental loops follow the simulation, not the menu soundtrack.
# Optional recordings remain optional; absent files need no fallback decoder.
func _shop_ambience_allowed(window_focused: bool) -> bool:
    return playing and window_focused and control_practice_stage == 0 and not desk_ui.visible and not _world_ui_blocks_gameplay() and _sfx_enabled()

func _sync_shop_ambience(window_focused: bool) -> void:
    if qa_mode or DisplayServer.get_name() == "headless" or desk_ui == null:
        return
    var allowed: bool = _shop_ambience_allowed(window_focused)
    for ambience in [audio_shop_room, audio_outdoors]:
        if ambience == null or ambience.stream == null:
            continue
        if not allowed:
            if ambience.playing and not ambience.stream_paused:
                ambience.stream_paused = true
        else:
            if ambience.stream_paused:
                ambience.stream_paused = false
            if not ambience.playing:
                ambience.play()

func _apply_audio() -> void:
    if audio_brand != null:
        audio_brand.volume_db = linear_to_db(maxf(0.001, master_volume * sfx_volume * 0.35))
        if master_volume <= 0.001 or sfx_volume <= 0.001:
            audio_brand.stop()
    if audio_music != null:
        # Welcoming but not overpowering; remain under player Master/Music sliders.
        audio_music.volume_db = linear_to_db(maxf(0.001, music_volume * master_volume * (0.50 if playing else 0.43)))
    if audio_click != null:
        audio_click.volume_db = linear_to_db(maxf(0.001, ui_volume * master_volume * 0.42))
    if audio_hover != null:
        audio_hover.volume_db = linear_to_db(maxf(0.001, ui_volume * master_volume * 0.12))
        if not hover_sounds or not _ui_sfx_enabled():
            audio_hover.stop()
    if audio_ui_cue != null:
        audio_ui_cue.volume_db = linear_to_db(maxf(0.001, ui_volume * master_volume * 0.30))
    if audio_sale != null:
        audio_sale.volume_db = linear_to_db(maxf(0.001, sfx_volume * master_volume * (0.32 if ui_media_loaded.has("sale") else 0.46)))
    if audio_footstep != null:
        audio_footstep.volume_db = linear_to_db(maxf(0.001, sfx_volume * master_volume * 0.16))
    if audio_entry_bell != null:
        audio_entry_bell.volume_db = linear_to_db(maxf(0.001, sfx_volume * master_volume * 0.28))
    if audio_stock != null:
        audio_stock.volume_db = linear_to_db(maxf(0.001, sfx_volume * master_volume * 0.26))
    if audio_customer_voice != null:
        audio_customer_voice.volume_db = linear_to_db(maxf(0.001, recorded_voice_volume * master_volume * 0.60))
    if audio_shop_room != null:
        # The uploaded recording is a refrigerator drone, NOT a cheerful crowd ambience.
        # Keep it near inaudible and subject to the normal SFX and Master controls.
        audio_shop_room.volume_db = linear_to_db(maxf(0.001, sfx_volume * master_volume * 0.075))
    if audio_outdoors != null:
        audio_outdoors.volume_db = linear_to_db(maxf(0.001, sfx_volume * master_volume * 0.10))
    if audio_wrap != null:
        audio_wrap.volume_db = linear_to_db(maxf(0.001, sfx_volume * master_volume * 0.23))
    # Pause loops rather than restarting their tracks when unmuted.
    if audio_music != null:
        audio_music.stream_paused = master_volume <= 0.001 or music_volume <= 0.001
    if not _ui_sfx_enabled():
        for effect in [audio_click, audio_ui_cue]:
            if effect != null:
                effect.stop()
    if not _sfx_enabled():
        for effect in [audio_sale, audio_footstep, audio_entry_bell, audio_stock, audio_wrap]:
            if effect != null:
                effect.stop()
    if audio_customer_voice != null and (master_volume <= 0.001 or recorded_voice_volume <= 0.001):
        audio_customer_voice.stop()

# Keep menu music alive and choose among the four already-licensed ambient cues.
# No new third-party files and no audio playback during headless QA.
func _set_music_for_mode(is_shop: bool) -> void:
    if audio_music == null:
        return
    var path: String = SHOP_MUSIC_TRACKS[(day - 1) % SHOP_MUSIC_TRACKS.size()] if is_shop else BG_MUSIC
    if audio_music.get_meta("current_track", "") != path:
        audio_music.stop()
        audio_music.stream = load(path)
        if audio_music.stream is AudioStreamOggVorbis:
            (audio_music.stream as AudioStreamOggVorbis).loop = true
        audio_music.set_meta("current_track", path)
    _apply_audio()
    # Headless smoke tests have no physical audio endpoint; a lingering OGG
    # decoder can fail at process teardown despite clean gameplay.
    if not qa_mode and DisplayServer.get_name() != "headless" and audio_music.stream != null and not audio_music.playing:
        audio_music.play()
        audio_music.stream_paused = master_volume <= 0.001 or music_volume <= 0.001

func _recorded_shopper_line(kind: String, caption: String) -> void:
    # When the user opts into full OS read-aloud, prefer meaningful TTS over
    # overlapping short recorded greetings; never play both at once.
    if qa_mode or master_volume <= 0.001:
        return
    if spoken_ui and _system_english_voice_available():
        if audio_customer_voice != null:
            audio_customer_voice.stop()
        _speak_short(caption, false)
        return
    if audio_customer_voice == null or recorded_voice_volume <= 0.001:
        return
    # The supplied Alba MacKenna lines are performed by a female actor. Avoid
    # mismatching them with the two male Kenney character appearances; their
    # dialogue remains visible, and opt-in OS read-aloud works independently.
    if last_customer_appearance in [0, 5]:
        var male_line: AudioStreamOggVorbis = _sidecar_audio("male_customer_" + kind + ".ogg")
        if male_line != null:
            audio_customer_voice.stop()
            audio_customer_voice.stream = male_line
            _apply_audio()
            audio_customer_voice.play()
        return
    var file_name: String = ""
    var voice_variant: int = posmod(last_customer_appearance, 3)
    if kind == "hello":
        file_name = ["customer_hi_a.ogg", "customer_hi_b.ogg", "customer_hi_c.ogg"][voice_variant]
    elif kind == "thanks":
        file_name = ["customer_thanks_a.ogg", "customer_thanks_b.ogg", "customer_thanks_c.ogg"][voice_variant]
    elif kind == "later":
        file_name = "customer_later.ogg"
    elif kind == "bye":
        file_name = "customer_bye.ogg"
    var resource: AudioStreamOggVorbis = _sidecar_audio(file_name) if not file_name.is_empty() else null
    if resource != null:
        audio_customer_voice.stop()
        audio_customer_voice.stream = resource
        _apply_audio()
        audio_customer_voice.play()

func _play_click() -> void:
    _request_ui_cue("click")

func _request_ui_cue(kind: String) -> void:
    if not UI_CUE_PRIORITIES.has(kind):
        return
    if ui_action_active:
        if ui_pending_cue.is_empty() or int(UI_CUE_PRIORITIES[kind]) >= int(UI_CUE_PRIORITIES[ui_pending_cue]):
            ui_pending_cue = kind
        return
    _emit_ui_cue(kind)

func _next_ui_click_pitch() -> float:
    return ui_audio_rng.randf_range(UI_CLICK_PITCH_MIN, UI_CLICK_PITCH_MAX)

func _ui_cue_allowed(kind: String, now: int, semantic_playing: bool) -> bool:
    if not UI_CUE_PRIORITIES.has(kind):
        return false
    if kind == ui_last_cue and now - ui_last_cue_ms < UI_CUE_COOLDOWN_MS:
        return false
    if semantic_playing and int(UI_CUE_PRIORITIES[kind]) < int(UI_CUE_PRIORITIES.get(ui_last_cue, 0)):
        return false
    return true

func _emit_ui_cue(kind: String) -> void:
    if audio_click == null or audio_ui_cue == null or not _ui_sfx_enabled():
        return
    if qa_mode:
        qa_cue_history.append(kind)
        if kind == "click":
            qa_click_count += 1
        if qa_feedback_trace_enabled:
            qa_feedback_audio_started.emit(kind)
        return
    var now: int = Time.get_ticks_msec()
    if not _ui_cue_allowed(kind, now, audio_ui_cue.playing):
        return
    ui_last_cue = kind
    ui_last_cue_ms = now
    if audio_hover != null:
        audio_hover.stop()
    audio_click.stop()
    audio_ui_cue.stop()
    if kind == "click":
        if not ui_click_streams.is_empty():
            audio_click.stream = ui_click_streams[ui_click_index % ui_click_streams.size()]
            ui_click_index += 1
        # Variation is intentionally limited to ordinary clicks; meaningful
        # confirmation/error/navigation cues retain their original pitch.
        audio_click.pitch_scale = _next_ui_click_pitch()
        audio_click.play()
    elif ui_cues.has(kind):
        audio_ui_cue.stream = ui_cues[kind]
        audio_ui_cue.pitch_scale = 1.0
        audio_ui_cue.play()

func _activate_ui_button(action: Callable, button: Button = null) -> void:
    # Resolve the outcome first; play only its highest-priority cue.
    if ui_action_active:
        action.call()
        return
    var previous_generation: int = int(ui_vfx.call("semantic_feedback_generation")) if ui_vfx != null else 0
    ui_pending_cue = "click"
    ui_stock_sound_claimed = false
    ui_action_active = true
    action.call()
    ui_action_active = false
    var outcome: String = ui_pending_cue
    # A successful stock action already owns its physical feedback. Do not
    # layer an ordinary click over it, but preserve higher-priority outcomes.
    if not ui_stock_sound_claimed or outcome != "click":
        _emit_ui_cue(outcome)
    ui_stock_sound_claimed = false
    ui_pending_cue = ""
    if ui_vfx != null:
        ui_vfx.call("finish_button_feedback", button, _active_alternate_menu(), previous_generation, outcome)

func _sale_progress_cue(paid_total: int, paid_today: int, daily_target: int, new_neighbour_note: bool, collection_milestone: bool = false) -> String:
    # A completed sale may reach several milestones at once. Choose one
    # recognisable cue rather than stacking several celebratory sounds.
    if paid_total == 1 or paid_total == 5 or new_neighbour_note or collection_milestone:
        return "achievement"
    if daily_target > 0 and paid_today == daily_target:
        return "notification"
    return ""

func _play_sale(progress_cue: String = "") -> void:
    # On a milestone, replace the ordinary cash/packaging sound with one
    # meaningful UI cue. If UI audio is muted, preserve the existing sale
    # sound under the separate environmental sound volume preference.
    if not progress_cue.is_empty() and _ui_sfx_enabled():
        _request_ui_cue(progress_cue)
        return
    if audio_sale != null and audio_sale.stream != null and _sfx_enabled():
        if qa_mode:
            qa_sale_sound_count += 1
            if qa_feedback_trace_enabled:
                qa_feedback_audio_started.emit("physical_sale")
        else:
            audio_sale.play()
            if audio_wrap != null and audio_wrap.stream != null:
                audio_wrap.play()
    else:
        # A paid sale must remain distinguishable from navigation in UI-only mode.
        _request_ui_cue("confirm")

func _play_stock_sound() -> void:
    if audio_stock != null and audio_stock.stream != null and _sfx_enabled():
        if ui_action_active:
            ui_stock_sound_claimed = true
        if qa_mode:
            qa_stock_sound_count += 1
            if qa_feedback_trace_enabled:
                qa_feedback_audio_started.emit("physical_stock")
        else:
            audio_stock.play()
    else:
        # Retain meaningful UI feedback when world SFX is muted or absent.
        # The normal UI/master mute checks still apply.
        _request_ui_cue("confirm")

func _play_entry_bell() -> void:
    if audio_entry_bell != null and audio_entry_bell.stream != null and not qa_mode and _sfx_enabled():
        audio_entry_bell.play()

func _has_walked(displacement: Vector3, delta: float) -> bool:
    # Ignore gravity and collision jitter; footsteps follow actual floor travel.
    return delta > 0.0 and Vector2(displacement.x, displacement.z).length() > 0.10 * delta

func _update_footsteps(delta: float, is_moving: bool) -> void:
    # Audio is driven by actual floor movement and respects the existing SFX slider.
    # Headless QA has no real playback hardware; streams are still loaded and validated.
    if qa_mode:
        footstep_elapsed = 0.0
        return
    if not is_moving or footstep_streams.is_empty() or not _sfx_enabled():
        footstep_elapsed = 0.0
        return
    footstep_elapsed -= delta
    if footstep_elapsed <= 0.0 and audio_footstep != null:
        audio_footstep.stream = footstep_streams[footstep_index % footstep_streams.size()]
        audio_footstep.play()
        footstep_index += 1
        footstep_elapsed = 0.48

func _create_ui() -> void:
    # Menu cursor only; Godot automatically hides it while mouse is captured in-game.
    # No third-party typography or external service dependency is added.
    var cursor_resource: Resource = load("res://assets/third_party_kenney/ui/cursor_toon.png")
    if cursor_resource is Texture2D:
        Input.set_custom_mouse_cursor(cursor_resource as Texture2D, Input.CURSOR_ARROW, Vector2(4, 3))
    ui_layer = CanvasLayer.new()
    add_child(ui_layer)
    var ui_root := Control.new()
    ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_layer.add_child(ui_root)
    # The fullscreen UI canvas must not consume look/click events intended for
    # first-person gameplay. Interactive child buttons remain clickable.
    ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_ui = Control.new()
    hud_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_root.add_child(hud_ui)
    hud_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # Reserve a dedicated second row for actual paid-sale net credit.
    # It never overlaps the balance or contextual hint; no clickable overlay.
    var top := _panel(hud_ui, Vector2(16, 16), Vector2(434, 112), Color(0.12,0.095,0.064,0.88))
    top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_status = _text(top, Vector2(14, 9), Vector2(400, 42), 21, COZY_PALETTE[0])
    hud_status.autowrap_mode = TextServer.AUTOWRAP_OFF
    hud_credit = _text(top, Vector2(14, 59), Vector2(400, 34), UI_FONT_CAPTION, Color("f4d186"))
    hud_credit.autowrap_mode = TextServer.AUTOWRAP_OFF
    hud_credit.clip_text = false
    hud_credit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    for row in [hud_status, hud_credit]:
        row.grow_horizontal = Control.GROW_DIRECTION_END
        row.grow_vertical = Control.GROW_DIRECTION_END
    ui_vfx = preload("res://scripts/ui_vfx_manager.gd").new()
    add_child(ui_vfx)
    ui_vfx.call("configure", hud_credit)
    ui_vfx.call("configure_accent", ui_root, "press", Vector2.ZERO, Vector2(40, 30))
    ui_vfx.call("configure_accent", top, "burst", Vector2(14, 96), Vector2(400, 4))
    ui_vfx.call("configure_accent", top, "shop_opening", Vector2(420, 12), Vector2(10, 28))
    var help := _panel(hud_ui, Vector2(16, 136), Vector2(400, 58), Color(0.12,0.095,0.064,0.82))
    hud_help_panel = help
    help.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_hint = _text(help, Vector2(13, 8), Vector2(372, 41), 17, COZY_PALETTE[0])
    _layout_cash_hud()
    var bottom := _panel(hud_ui, Vector2(16, 652), Vector2(660, 50), Color(0.12,0.095,0.064,0.86))
    hud_bottom_panel = bottom
    bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_message = _text(bottom, Vector2(13, 6), Vector2(636, 38), 16, COZY_PALETTE[13])
    ui_vfx.call("configure_accent", bottom, "dust", Vector2(1, 5), Vector2(10, 40))
    ui_vfx.call("configure_accent", bottom, "notice_slide", Vector2(649, 9), Vector2(10, 32))
    _create_decoration_preview_hud(hud_ui)
    _create_first_sale_feedback(hud_ui)
    _create_memory_card(hud_ui)
    hud_crosshair = _text(hud_ui, Vector2(625, 345), Vector2(28, 28), 28, Color("fcfaf6"))
    hud_crosshair.text = "+"
    # A static two-tone reticle stays identifiable on both bright shelves and dark walls.
    # Its outline does not depend on theme, hue or a timed pulse.
    hud_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hud_crosshair.add_theme_color_override("font_outline_color", Color.BLACK)
    hud_crosshair.add_theme_constant_override("outline_size", 4)
    _create_context_action_hint(hud_ui)
    _create_picture_guides(hud_ui)
    _create_title_ui(ui_root)
    _create_desk_ui(ui_root)
    _create_resident_offer_ui(ui_root)
    _create_customer_bargain_ui(ui_root)
    _create_report_ui(ui_root)
    _create_day_end_confirm_ui(ui_root)
    _create_community_finale_ui(ui_root)
    _create_ledger_ui(ui_root)
    _create_pause_ui(ui_root)
    _create_renovation_catalog_ui(ui_root)
    _create_credits_ui(ui_root)
    _create_settings_ui(ui_root)
    _create_keyboard_ui(ui_root)
    _create_controller_ui(ui_root)
    _create_help_ui(ui_root)
    _create_tutorial_ui(ui_root)
    _create_new_game_confirm_ui(ui_root)
    _create_splash_ui(ui_root)
    _refresh_keyboard_guidance()
    _refresh_controller_guidance()
    healthy_play = HEALTHY_PLAY_SCRIPT.new() as Control
    healthy_play.call("configure", self)
    ui_root.add_child(healthy_play)
    privacy_safety = PRIVACY_SAFETY_SCRIPT.new() as Control
    privacy_safety.call("configure", self)
    ui_root.add_child(privacy_safety)
    secondhand_events = SECONDHAND_EVENTS_SCRIPT.new() as Control
    secondhand_events.call("configure", self)
    ui_root.add_child(secondhand_events)
    secondhand_events.set("entry_button", story_entry_button)
    secondhand_events.call("refresh_entry")
    hud_ui.visible = false

# A persistent, non-interactive reminder while examining unsaved decor.
# Same 1280x720 safe canvas, existing font/contrast pipeline, no animation.
func _create_decoration_preview_hud(parent: Node) -> void:
    decoration_preview_panel = _panel(parent, Vector2(920, 16), Vector2(344, 200), Color(0.12, 0.095, 0.064, 0.92))
    decoration_preview_panel.name = "DecorationPreviewStatus"
    decoration_preview_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    decoration_preview_title = _text(decoration_preview_panel, Vector2(14, 8), Vector2(316, 28), 19, Color("fff1ce"))
    decoration_preview_style_text = _text(decoration_preview_panel, Vector2(14, 38), Vector2(316, 24), 16, COZY_PALETTE[13])
    decoration_preview_details = _text(decoration_preview_panel, Vector2(14, 68), Vector2(316, 92), 16, COZY_PALETTE[0])
    decoration_preview_footer = _text(decoration_preview_panel, Vector2(14, 168), Vector2(316, 24), 15, COZY_PALETTE[0])
    for label in [decoration_preview_title, decoration_preview_style_text, decoration_preview_details, decoration_preview_footer]:
        label.autowrap_mode = TextServer.AUTOWRAP_OFF
    decoration_preview_footer.text = "Apply / cancel at decor boards"
    _layout_decoration_preview_hud()
    decoration_preview_panel.visible = false

# Only called by the existing finish synchronization path. No per-frame
# string rebuild, new save field, price, or independent input route.
func _refresh_decoration_preview_summary() -> void:
    if decoration_preview_panel == null:
        return
    if not decoration_preview_active:
        decoration_preview_panel.visible = false
        return
    var style: int = _decoration_style_index()
    var style_name: String = DECORATION_STYLE_NAMES[style] if style >= 0 else "CUSTOM"
    var changed: int = _decoration_change_count()
    decoration_preview_title.text = "PREVIEW · %d/4 CHANGED" % changed
    decoration_preview_style_text.text = "%s · %s" % [style_name, "NOT SAVED" if changed > 0 else "NO CHANGES"]
    decoration_preview_details.text = "WALL: %s\nFLOOR: %s\nWOOD: %s\nACCENTS: %s" % [INTERIOR_WALL_NAMES[decoration_draft_wall], INTERIOR_FLOOR_NAMES[decoration_draft_floor], RETAIL_FINISH_NAMES[decoration_draft_wood], ACCESSORY_NAMES[decoration_draft_accessory]]
    _layout_decoration_preview_hud()

# DEV146: reflow after actual text/font/mode changes, never shrink fonts to
# fit an arbitrary rectangle. Keep the right safe-canvas margin fixed.
func _layout_decoration_preview_hud() -> void:
    if decoration_preview_panel == null:
        return
    var full_detail: bool = not compact_hud
    decoration_preview_details.visible = full_detail
    var rows: Array[Label] = [decoration_preview_title, decoration_preview_style_text]
    if full_detail:
        rows.append(decoration_preview_details)
    rows.append(decoration_preview_footer)
    var content_width: float = 316.0
    for label in rows:
        content_width = maxf(content_width, ceilf(label.get_combined_minimum_size().x))
    var y: float = 8.0
    for label in rows:
        var minimum_height: float = 24.0
        if label == decoration_preview_title:
            minimum_height = 28.0
        elif label == decoration_preview_details:
            minimum_height = 92.0
        var row_height: float = maxf(minimum_height, ceilf(label.get_combined_minimum_size().y))
        label.position = Vector2(14, y)
        label.size = Vector2(content_width, row_height)
        y += label.size.y + 4.0
    var target_size := Vector2(content_width + 28.0, maxf(200.0 if full_detail else 96.0, y + 4.0))
    decoration_preview_panel.custom_minimum_size = target_size
    decoration_preview_panel.size = target_size
    decoration_preview_panel.position = Vector2(1264.0 - target_size.x, 16.0)

func _sync_decoration_preview_hud() -> void:
    if decoration_preview_panel == null:
        return
    var show_draft: bool = decoration_preview_active and not tutorial_active and control_practice_stage == 0 and _world_guides_available()
    if decoration_preview_panel.visible != show_draft:
        decoration_preview_panel.visible = show_draft
    if not show_draft:
        return
    if decoration_preview_details.visible != (not compact_hud):
        _layout_decoration_preview_hud()

# Short first-sale feedback, delivered through shape, text and existing SFX.
# No flashing or looping animation, and never prevents moving or pausing.
func _create_first_sale_feedback(parent: Node) -> void:
    first_sale_panel = _panel(parent, Vector2(410, 228), Vector2(460, 112), Color("6c402d"))
    first_sale_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    first_sale_home = first_sale_panel.position
    first_sale_panel.visibility_changed.connect(_first_sale_visibility_changed)
    first_sale_text = _text(first_sale_panel, Vector2(18, 11), Vector2(424, 90), 25, COZY_PALETTE[13])
    first_sale_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    first_sale_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    first_sale_text.text = "★ YOUR FIRST SALE!\nAn old find gets a new home."
    first_sale_panel.visible = false
    ui_vfx.call("configure_milestone", first_sale_panel)
    ui_vfx.call("configure_accent", first_sale_panel, "gold", Vector2(3, 0), Vector2(12, 112))

func _reset_first_sale_motion() -> void:
    if first_sale_intro != null and first_sale_intro.is_valid():
        first_sale_intro.kill()
    first_sale_intro = null
    if is_instance_valid(first_sale_panel):
        first_sale_panel.position = first_sale_home

func _first_sale_visibility_changed() -> void:
    if not first_sale_panel.is_visible_in_tree():
        _reset_first_sale_motion()

func _show_first_sale_feedback() -> void:
    if first_sale_panel == null:
        return
    _reset_first_sale_motion()
    first_sale_remaining = 50.0 if relaxed_mode or spoken_ui else 5.0
    first_sale_panel.visible = true
    # One small, non-flashing entrance for the existing paid-sale milestone.
    # No fading of readable text, no moving interactive hitboxes, no replay
    # on reopening a menu. Comfort settings retain the exact static card.
    if not reduced_motion and not high_contrast:
        first_sale_panel.position = first_sale_home + Vector2(0, 6)
        first_sale_intro = create_tween()
        MotionProfile.append_intro(first_sale_intro, first_sale_panel, first_sale_home)

# Optional, visual-first micro-story after a sale.
# Uses the exact product render already shipped in the game; no extra licensed media.
func _create_memory_card(parent: Node) -> void:
    memory_card = _panel(parent, Vector2(880, 474), Vector2(355, 150), Color("7e4e37"))
    memory_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    memory_card_image = TextureRect.new()
    memory_card_image.position = Vector2(13, 12)
    memory_card_image.size = Vector2(119, 116)
    memory_card_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    memory_card_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    memory_card_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    memory_card.add_child(memory_card_image)
    # Halo remains in the image margin; it does not cover the story text.
    ui_vfx.call("configure_accent", memory_card, "halo", Vector2(7, 6), Vector2(131, 128))
    memory_card_caption = _text(memory_card, Vector2(141, 10), Vector2(205, 137), 16, COZY_PALETTE[0])
    memory_card.visible = false

func _product_memory_line(index: int) -> String:
    # Original fictional vignettes, one per existing catalogue item.
    var lines: Array[String] = ["Morning music fills a new room.","Old pages, new bedtime stories.","A warm light for late reading.","Movie nights begin again.","A little green corner of home.","Toast for a slow Sunday.","Coffee shared with a neighbour.","Favourite songs find new ears.","Fresh juice, a fresh start.","A desk ready for new ideas.","A whole world between the pages.","A light for tomorrow's plans.","Room for another family film.","A tiny garden on the windowsill.","Warm leftovers, less waste.","A place for tea and books.","Ready for another little journey.","Cool drinks on a sunny day.","The next chapter starts here.","A soft friend for quiet days.","A gentle glow beside the sofa.","An old screen, a new purpose.","A softer seat after a long day.","A welcome spot for visitors' coats.","One more seat at the table.","A fresh wardrobe from old favourites.","A cosy corner underfoot."]
    if index < 0 or index >= lines.size():
        return "Another old find has a new home."
    return lines[index]

func _show_memory_card(index: int, featured_today: bool = false) -> void:
    if memory_card == null or index < 0 or index >= PRODUCT_PICTURE_TEXTURES.size():
        return
    # A reused card must never carry an older discovery's decoration.
    if ui_vfx != null:
        var old_halo: Control = ui_vfx.get("keepsake_accent") as Control
        if is_instance_valid(old_halo) and bool(old_halo.get("active")):
            old_halo.call("cancel")
    last_keepsake_index = index
    last_keepsake_featured = featured_today
    memory_card_image.texture = PRODUCT_PICTURE_TEXTURES[index]
    memory_card_caption.text = ("★ TODAY'S FIND\n" if featured_today else "★ NEW HOME\n") + str(PRODUCTS[index]["name"]) + "\n" + _product_memory_line(index) + "\n" + "%d/%d finds" % [discovered_keepsakes.size(), PRODUCTS.size()]
    # Non-modal and replayable; allow relaxed reading without blocking trading.
    memory_card_remaining = 0.0 if relaxed_mode or spoken_ui else 12.0
    memory_card.visible = true

func _create_context_action_hint(parent: Node) -> void:
    # Picture + one key + short caption. Anchored above the existing message bar.
    # Static colors: no pulses, timed flashes or screen-covering overlays.
    context_action_panel = _panel(parent, Vector2(440, 550), Vector2(400, 82), Color(0.10, 0.095, 0.066, 0.93))
    context_action_panel.anchor_left = 0.5
    context_action_panel.anchor_right = 0.5
    context_action_panel.offset_left = -200.0
    context_action_panel.offset_right = 200.0
    context_action_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    context_action_icon = TextureRect.new()
    context_action_icon.position = Vector2(12, 11)
    context_action_icon.size = Vector2(60, 60)
    context_action_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    context_action_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    context_action_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    context_action_panel.add_child(context_action_icon)
    context_action_key = _text(context_action_panel, Vector2(87, 7), Vector2(305, 32), 23, Color("fff2cd"))
    context_action_text = _text(context_action_panel, Vector2(87, 42), Vector2(300, 34), 16, Color("f1f0dd"))
    context_action_panel.visible = false

func _near_matching_shelf() -> bool:
    # Do not require pixel-perfect first-person aiming: approaching the right
    # shelf is enough, but never auto-stock from the counter or across the shop.
    if carrying < 0 or carrying >= PRODUCTS.size() or player == null:
        return false
    var slot: int = _product_shelf(carrying)
    if slot < 0 or slot >= shelves.size():
        return false
    var origin: Vector3 = player.global_position
    var target: Vector3 = shelves[slot].global_position
    return Vector2(origin.x, origin.z).distance_to(Vector2(target.x, target.z)) <= 2.25

func _world_request_item() -> int:
    if customer_phase == "needs_help" and customer_target >= 0 and customer_target < PRODUCTS.size():
        return customer_target
    return -1

# All in-world prompts share the same menu guard. Keep business status and
# narration separate so dismissing a menu does not lose player information.
func _world_guides_available() -> bool:
    return playing and desk_ui != null and not desk_ui.visible and not _world_ui_blocks_gameplay()

func _hide_world_guides(keep_tutorial: bool = false) -> void:
    for guide in [stock_wayfinder, context_action_panel, tutorial_panel, tutorial_world_arrow, pictogram_panel, hud_help_panel, decoration_preview_panel]:
        if guide != null and not (keep_tutorial and guide == tutorial_panel):
            guide.visible = false

func _refresh_world_wayfinder() -> void:
    if stock_wayfinder == null:
        return
    var item: int = carrying if carrying >= 0 else _world_request_item()
    var show_target: bool = _world_guides_available() and picture_guides and item >= 0
    stock_wayfinder.visible = show_target
    if show_target:
        stock_wayfinder.text = ("▼\n%s · PLACE" % _pad_label("use") if tutorial_uses_controller else "▼\n%s · PLACE" % _display_binding("interact","E")) if carrying >= 0 else "▼\nREQUEST"
        stock_wayfinder.position = SHELF_POINTS[_product_shelf(item)] + Vector3(0.0, 1.85, 0.0)
        stock_wayfinder.modulate = Color.WHITE if high_contrast else Color("ffefbd")

func _refresh_context_action_hint(hit: int = -2, at_counter: bool = false, at_reserve: bool = false, reserve_action: String = "BACKROOM", at_finish: bool = false, finish_action: String = "SHOP FINISH") -> void:
    if context_action_panel == null:
        return
    _refresh_world_wayfinder()
    if not _world_guides_available() or not picture_guides:
        context_action_panel.visible = false
        return
    # Standalone callers still obtain a fresh query; the full HUD refresh
    # supplies its own single-sample result. -2 is not a product index.
    if hit == -2:
        var collider: Object = _query_view_collider()
        hit = _shelf_from_view_collider(collider)
        at_counter = _counter_from_view_collider(collider)
        at_reserve = _backroom_from_collider(collider) and not tutorial_active
        reserve_action = _reserve_action_label(collider) if at_reserve else "BACKROOM"
        finish_action=_finish_control_action(collider)
        at_finish=not finish_action.is_empty()
    var use_key: String = _pad_label("use") if tutorial_uses_controller else _display_binding("interact","E")
    var desk_key: String = _pad_label("desk") if tutorial_uses_controller else _display_binding("desk","TAB")
    var icon_number: int = -1
    var key_line: String = ""
    var detail: String = ""
    if at_finish:
        icon_number=1
        key_line=use_key+"   "+finish_action
        detail=_decoration_control_hint(finish_action)
    elif at_reserve:
        icon_number = 0
        key_line = use_key + "   " + reserve_action
        detail = "Store the paid item without extra cost" if reserve_action=="STORE ITEM" else ("Inspect stored electronics" if reserve_action.contains("CABINET") else "Manage paid reserve stock")
        if reserve_action=="TAKE RESERVE":
            detail = "Collect one paid item for its sales display"
        elif reserve_action=="CLEAN ITEM":
            detail = "Clean the inspected item once, free of charge"
        elif reserve_action=="INSPECT FIRST":
            detail = "Use the inspection control before cleaning"
        elif reserve_action=="ALREADY CLEANED":
            detail = "This item has already been cleaned"
        elif reserve_action=="HANDS FULL":
            detail = "Place or store the item in hand first"
        elif reserve_action.begins_with("E / A · REPAIR"):
            key_line=use_key+"   REPAIR $%d" % ITEM_REPAIR_COST
            detail=_restoration_quote_hint()
        elif reserve_action.begins_with("NEED $"):
            detail="Need funds; "+_restoration_quote_hint()
        elif reserve_action=="CLEAN FIRST":
            detail="Clean the inspected item before repair"
        elif reserve_action=="NO REPAIR NEEDED":
            detail="Already excellent; no repair charge"
        elif reserve_action=="ALREADY RESTORED":
            detail="Restored once; ready for display"
    elif _near_matching_shelf() and not at_counter:
        icon_number = 1
        key_line = use_key + "   PLACE HERE"
        detail = "Put the item on this shelf"
    elif customer_phase == "needs_help" and _player_can_assist_customer():
        icon_number = 2
        if _requested_item_available() and not at_counter:
            key_line = use_key + "   FOUND IT"
            detail = desk_key + " for other choices"
        else:
            key_line = use_key + "   HELP"
            detail = "Restock, price or suggest"
    elif _can_use_sorting_display():
        icon_number = 2
        key_line = use_key + "   SORT"
        detail = "Review community donations"
    elif _can_read_community_notes():
        icon_number = 2
        key_line = use_key + "   READ NOTES"
        detail = "Read your community cards"
    elif at_counter:
        icon_number = 0
        key_line = use_key + "   SHOP DESK"
        detail = "Buy · price · manage goods"
    elif carrying >= 0:
        icon_number = 1
        if _near_matching_shelf():
            key_line = use_key + "   PLACE HERE"
            detail = "Put the item on this shelf"
        else:
            key_line = "▼   FIND SHELF"
            detail = "Follow the sign to place your item"
    elif hit >= 0 and _can_adjust_empty_fixture(_product_shelf(hit)):
        icon_number = 1
        key_line = use_key + "   ADJUST SHELF"
        detail = "Change empty shelf height"
    elif hit >= 0:
        icon_number = 1
        key_line = "%s   PRICE" % _pad_label("desk") if tutorial_uses_controller else "%s / %s   PRICE" % [_display_binding("price_up","+"),_display_binding("price_down","−")]
        detail = "Change price in the shop desk" if tutorial_uses_controller else "Change this shelf item's price"
    if icon_number < 0:
        context_action_panel.visible = false
        return
    _set_guide_texture(context_action_icon, "res://assets/ui_guides/guide_%d.png" % icon_number)
    var content_changed: bool = context_action_key.text != key_line or context_action_text.text != detail
    if content_changed:
        context_action_key.text = key_line
        context_action_text.text = detail
        _layout_context_action()
    context_action_panel.visible = true

# Avoid repeated resource lookups while the same prompt remains visible.
func _set_guide_texture(control: TextureRect, path: String) -> void:
    if control.texture != null and control.get_meta("guide_texture_path", "") == path:
        return
    var texture: Texture2D = load(path) as Texture2D
    if texture != null:
        control.texture = texture
        control.set_meta("guide_texture_path", path)

func _create_picture_guides(parent: Node) -> void:
    # Four static pictograms, not flashing prompts. Text is supplementary.
    pictogram_panel = _panel(parent, Vector2(0, 14), Vector2(350, 142), Color(0.055,0.14,0.12,0.92))
    pictogram_panel.anchor_left = 1.0
    pictogram_panel.anchor_right = 1.0
    pictogram_panel.offset_left = -366
    pictogram_panel.offset_right = -16
    pictogram_panel.offset_top = 14
    pictogram_panel.offset_bottom = 156
    pictogram_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for icon_id in range(4):
        var image := TextureRect.new()
        image.texture = load("res://assets/ui_guides/guide_%d.png" % icon_id)
        image.position = Vector2(20 + icon_id * 83, 8)
        image.size = Vector2(42, 42)
        image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        # The source pictograms are 96x96. Scale explicitly into the 42px slot;
        # keep-aspect rendering left their native size over the status captions.
        image.stretch_mode = TextureRect.STRETCH_SCALE
        image.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pictogram_panel.add_child(image)
        image.size = Vector2(42, 42)
        pictogram_icons.append(image)
        var caption := _text(pictogram_panel, Vector2(8 + icon_id * 83, 54), Vector2(75, 32), 11, Color("f5ecde"))
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        caption.autowrap_mode = TextServer.AUTOWRAP_OFF
        # Two-line captions stay within each 83px cell at both 720p and 1080p.
        caption.text = ["BUY\nOK", "PLACE\nWAIT", "SELL\nWAIT", "DAY\nOK"][icon_id]
        pictogram_labels.append(caption)
    pictogram_event = _text(pictogram_panel, Vector2(11, 115), Vector2(328, 22), 12, Color("f6e3ba"))
    pictogram_event.text = "QUIET SHOP DAY"

func _refresh_picture_guides() -> void:
    if pictogram_panel == null:
        return
    # The four-icon overview is optional, not a permanent wall of information.
    # Show it when an item is being carried; F1 still explains every control.
    pictogram_panel.visible = _world_guides_available() and picture_guides and carrying >= 0 and not tutorial_active
    if not pictogram_panel.visible:
        return
    var enabled: Array[bool] = [carrying < 0, carrying >= 0, customer_phase != "idle", true]
    for index in range(pictogram_icons.size()):
        var tint: Color = Color.WHITE if enabled[index] else Color(0.60,0.65,0.61,0.65)
        if pictogram_icons[index].modulate != tint:
            pictogram_icons[index].modulate = tint
        # Ready/WAIT words accompany icon opacity; no gameplay cue relies on
        # green-versus-red or a color-only change.
        var action: String = ["BUY", "PLACE", "SELL", "DAY"][index]
        var next_label: String = action + ("\nOK" if enabled[index] else "\nWAIT")
        if pictogram_labels[index].text != next_label:
            pictogram_labels[index].text = next_label
    var small_labels: Dictionary = {"none":"CALM DAY", "rain":"RAIN · SLOWER VISITS", "delivery_delay":"DELIVERY LATE", "neighbour_tip":"LOCAL RECOMMENDATION", "donation_day":"DONATIONS TODAY"}
    var next_event: String = str(small_labels.get(day_event_id, "CALM DAY"))
    if pictogram_event.text != next_event:
        pictogram_event.text = next_event

# Shared design tokens. Dense catalogue and tutorial labels retain their
# measured sizes rather than forcing a desktop heading into a small card.
const UI_FONT_BRAND: int = 34
const UI_FONT_PAGE: int = 30
const UI_FONT_SECTION: int = 22
const UI_FONT_BODY: int = 18
const UI_FONT_CAPTION: int = 16
const UI_FONT_SMALL: int = 14
const UI_LARGE_TEXT_FACTOR: float = 1.12
const UI_PANEL_RADIUS: int = 10
const UI_BUTTON_RADIUS: int = 8
const UI_FOCUS_WIDTH: int = 3
const UI_FOCUS_COLOR: Color = Color("f4d186")
const UI_FOCUS_CONTRAST_COLOR: Color = Color("fff19a")

func _panel(parent: Node, at: Vector2, size_2d: Vector2, color: Color) -> Panel:
    var panel := Panel.new()
    panel.position = at
    panel.custom_minimum_size = size_2d
    panel.size = size_2d
    var box := StyleBoxFlat.new()
    # Use a warm walnut base for the formerly teal overlay surfaces.
    # Preserve the exact chosen color as metadata for reversible contrast mode.
    var warm_color := Color(color.r * 1.35 + 0.018, color.g * 0.78 + 0.004, color.b * 0.55 + 0.003, color.a)
    box.bg_color = warm_color
    box.set_corner_radius_all(UI_PANEL_RADIUS)
    box.content_margin_left = 0
    box.content_margin_right = 0
    box.content_margin_top = 0
    box.content_margin_bottom = 0
    panel.add_theme_stylebox_override("panel", box)
    panel.set_meta("ui_original_background", warm_color)
    parent.add_child(panel)
    return panel

func _text(parent: Node, at: Vector2, size_2d: Vector2, font_size: int, tint: Color) -> Label:
    var lab := Label.new()
    lab.position = at
    lab.size = size_2d
    lab.add_theme_color_override("font_color", tint)
    lab.add_theme_font_size_override("font_size", font_size)
    lab.set_meta("ui_original_font_size", font_size)
    lab.set_meta("ui_original_color", tint)
    lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(lab)
    return lab

# Centralized semantic button palette. Roles are assigned by intent, not
# by matching the displayed text; translations can change labels safely.
const UI_BUTTON_COLORS: Dictionary = {
    "primary": ["46634a", "55745a", "304834"],
    "secondary": ["92503d", "a15b43", "653729"],
    "navigation": ["544a40", "62564a", "3d352e"],
    "caution": ["775022", "865a28", "503619"],
    "destructive": ["783b3c", "914747", "58292a"]
}

func _button(parent: Node, label_text: String, at: Vector2, size_2d: Vector2, on_press: Callable, role: String = "secondary") -> Button:
    var b := Button.new()
    b.text = label_text
    b.position = at
    b.custom_minimum_size = size_2d
    b.size = size_2d
    b.add_theme_font_size_override("font_size", UI_FONT_BODY)
    b.add_theme_color_override("font_color", Color("ffffff"))
    b.add_theme_color_override("font_hover_color", Color("ffffff"))
    b.add_theme_color_override("font_pressed_color", Color("ffffff"))
    b.tooltip_text = label_text
    b.set_meta("ui_original_font_size", UI_FONT_BODY)
    var resolved_role: String = role if UI_BUTTON_COLORS.has(role) else "secondary"
    var role_colors: Array = UI_BUTTON_COLORS[resolved_role]
    b.set_meta("ui_button_role", resolved_role)
    var normal_style := StyleBoxFlat.new()
    normal_style.bg_color = Color(str(role_colors[0]))
    normal_style.set_corner_radius_all(UI_BUTTON_RADIUS)
    normal_style.set_border_width_all(1)
    normal_style.border_color = Color("edbe86")
    b.add_theme_stylebox_override("normal", normal_style)
    var hover_style := normal_style.duplicate() as StyleBoxFlat
    hover_style.bg_color = Color(str(role_colors[1]))
    b.add_theme_stylebox_override("hover", hover_style)
    var pressed_style := normal_style.duplicate() as StyleBoxFlat
    pressed_style.bg_color = Color(str(role_colors[2]))
    b.add_theme_stylebox_override("pressed", pressed_style)
    # Disabled and keyboard-focused controls must be visually distinct,
    # especially for first-time and older players.
    var disabled_style := normal_style.duplicate() as StyleBoxFlat
    disabled_style.bg_color = Color("4d4540")
    disabled_style.border_color = Color("827367")
    b.add_theme_stylebox_override("disabled", disabled_style)
    b.add_theme_color_override("font_disabled_color", Color("b3b7ae"))
    var focus_style := StyleBoxFlat.new()
    focus_style.bg_color = Color(0, 0, 0, 0)
    focus_style.set_border_width_all(UI_FOCUS_WIDTH)
    focus_style.border_color = UI_FOCUS_COLOR
    focus_style.set_corner_radius_all(UI_BUTTON_RADIUS)
    # Keep the focus ring from changing the control's layout minimum.
    focus_style.content_margin_left = 0.0
    focus_style.content_margin_right = 0.0
    focus_style.content_margin_top = 0.0
    focus_style.content_margin_bottom = 0.0
    b.add_theme_stylebox_override("focus", focus_style)
    b.set_meta("ui_original_focus_style", focus_style.duplicate())
    # Preserve original soft green styles so the high-contrast toggle is reversible.
    b.set_meta("ui_original_button_styles", {
        "normal": normal_style.duplicate(),
        "hover": hover_style.duplicate(),
        "pressed": pressed_style.duplicate(),
        "disabled": disabled_style.duplicate()
    })
    b.focus_mode = Control.FOCUS_ALL
    parent.add_child(b)
    # Normal, hover, pressed and focus styles supply immediate feedback.
    # Keep every interactive hitbox stable across pointer and focus changes.
    b.pivot_offset = size_2d * 0.5
    b.mouse_entered.connect(_play_button_hover.bind(b))
    b.focus_entered.connect(_speak_button_focus.bind(b))
    b.pressed.connect(_activate_ui_button.bind(on_press, b))
    return b

func _hover_allowed(button: Button, now: int, primary_playing: bool) -> bool:
    return hover_sounds and _ui_sfx_enabled() and not ui_action_active and is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled and not button.button_pressed and not primary_playing and now - ui_last_hover_ms >= UI_HOVER_COOLDOWN_MS and now - ui_last_cue_ms >= UI_CUE_COOLDOWN_MS

func _play_button_hover(button: Button) -> void:
    if audio_hover == null or audio_hover.stream == null or audio_click == null or audio_ui_cue == null:
        return
    var now: int = Time.get_ticks_msec()
    if not _hover_allowed(button, now, audio_click.playing or audio_ui_cue.playing):
        return
    ui_last_hover_ms = now
    if qa_mode:
        qa_cue_history.append("hover")
        return
    audio_hover.play()

func _refresh_hover_sound_button() -> void:
    if hover_sound_button != null:
        hover_sound_button.text = "HOVER SOUND: " + ("ON" if hover_sounds else "OFF")
        _set_settings_detail(hover_sound_button,"Optional quiet sound when the mouse enters a button. Off by default. UI Sounds and Master volume apply.")

func _toggle_hover_sounds() -> void:
    hover_sounds = not hover_sounds
    _refresh_hover_sound_button()
    _apply_audio()
    _save_audio_settings()

func _focus_menu_controls(menu: Control, preferred_text: String = "", preserve_focus: bool = false) -> void:
    # Explicit Godot keyboard focus avoids relying on unstable automatic guessing.
    # The visible panel owns Tab / Shift+Tab; this never remaps gameplay keys.
    if menu == null or not menu.visible or not menu.is_inside_tree():
        return
    # Returning from Safety, Play Time or Credits must restore the page that
    # actually contains the requested control. Never focus an invisible button.
    if menu == title_ui and preferred_text in ["CREDITS / LICENCES", "HOW TO PLAY", "HOW TO PLAY  (F1)", "PLAY TIME", "SAFETY", "QUIT GAME"]:
        _set_title_extras(true)
    var focusables: Array[Control] = []
    var reflowed_settings: bool = menu == settings_ui and settings_zoom_layout_active
    var reflowed_desk: bool = menu == desk_ui and desk_zoom_active
    var candidates: Array = desk_zoom_focus_order.duplicate() if reflowed_desk else (settings_zoom_items.duplicate() if reflowed_settings else menu.get_children())
    if reflowed_settings:
        candidates.append(settings_zoom_button)
        candidates.append(settings_done_button)
    for item in candidates:
        if item is Control:
            var control: Control = item as Control
            if not control.visible or (reflowed_desk and not control.is_visible_in_tree()) or control.focus_mode == Control.FOCUS_NONE:
                continue
            if control is BaseButton and (control as BaseButton).disabled:
                continue
            focusables.append(control)
    if focusables.is_empty():
        return
    if not reflowed_settings and not reflowed_desk:
        focusables.sort_custom(func(a: Control, b: Control) -> bool:
            if absf(a.position.y - b.position.y) <= 8.0:
                return a.position.x < b.position.x
            return a.position.y < b.position.y
        )
    for index in range(focusables.size()):
        var control: Control = focusables[index]
        control.focus_next = control.get_path_to(focusables[(index + 1) % focusables.size()])
        control.focus_previous = control.get_path_to(focusables[(index - 1 + focusables.size()) % focusables.size()])
        if menu == settings_ui or reflowed_desk:
            # Explicit vertical neighbors follow the same order as Tab / D-pad.
            control.focus_neighbor_top = control.focus_previous
            control.focus_neighbor_bottom = control.focus_next
        elif menu == desk_ui:
            control.focus_neighbor_top = NodePath("")
            control.focus_neighbor_bottom = NodePath("")
    var target: Control = focusables[0]
    var current: Control = get_viewport().gui_get_focus_owner()
    if preserve_focus and current in focusables:
        target = current
    if not preferred_text.is_empty():
        for candidate in focusables:
            if candidate is Button and (candidate as Button).text == preferred_text:
                target = candidate
                break
    if target != current:
        target.grab_focus()
    if spoken_ui and narration_context_menu != menu:
        narration_context_menu = menu
        _speak_short(_focused_readout(target))

func _center_panel(panel: Panel) -> void:
    # Center modal menus independently from screen resolution or aspect ratio.
    # Child buttons retain their coordinates relative to the centered panel.
    var width: float = panel.size.x
    var height: float = panel.size.y
    panel.anchor_left = 0.5
    panel.anchor_right = 0.5
    panel.anchor_top = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -width * 0.5
    panel.offset_right = width * 0.5
    panel.offset_top = -height * 0.5
    panel.offset_bottom = height * 0.5

func _set_title_extras(open_extras: bool) -> void:
    # Primary page is deliberately short: choose Play, Continue or Options.
    # Credits, controls, safety and exit remain available behind MORE.
    title_extras_open = open_extras
    for item in title_primary_buttons:
        if is_instance_valid(item):
            item.visible = not open_extras
    for item in title_extra_buttons:
        if is_instance_valid(item):
            item.visible = open_extras
    if title_more_button != null:
        title_more_button.text = "← BACK" if open_extras else "MORE  ···"
        title_more_button.tooltip_text = "Return to play choices" if open_extras else "Credits, how to play, wellbeing, safety and quit"

func _toggle_title_extras() -> void:
    _set_title_extras(not title_extras_open)
    _focus_menu_controls(title_ui, "CREDITS / LICENCES" if title_extras_open else "NEW GAME")

func _create_title_ui(parent: Node) -> void:
    title_ui = _panel(parent, Vector2(355, 65), Vector2(570, 590), Color(0.055,0.12,0.11,0.97))
    _center_panel(title_ui)
    # Visual title and short subtitle; no competing instructions on the front page.
    var internal_mark := _text(title_ui, Vector2(96, 27), Vector2(378, 150), UI_FONT_BRAND, Color("e7c993"))
    internal_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    internal_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    internal_mark.text = "OLD THINGS,\nNEW DAYS"
    var access_hint := _text(title_ui,Vector2(70,179),Vector2(430,25),15,COZY_PALETTE[0])
    access_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    keyboard_title_hint = access_hint
    access_hint.text = "%s: READ ALOUD  ·  %s: READ FOCUS" % [_display_binding("toggle_read","F6"),_display_binding("read","F2")]
    var headline := _text(title_ui, Vector2(56, 204), Vector2(468, 70), 27, Color("f4eee1"))
    headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    headline.text = "A COZY SECONDHAND SHOP"
    var subtitle := _text(title_ui, Vector2(80, 268), Vector2(420, 32), UI_FONT_CAPTION, Color("d1be8e"))
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.text = "Little Cozy Games"
    title_status = _text(title_ui, Vector2(46, 301), Vector2(477, 23), UI_FONT_SMALL, Color("f7d1a2"))
    title_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_status.text = ""

    var start_icon := TextureRect.new()
    start_icon.texture = load("res://assets/selected_v015/ui/icon_checkmark.png")
    start_icon.position = Vector2(105, 331)
    start_icon.size = Vector2(34, 34)
    start_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    start_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    title_ui.add_child(start_icon)
    title_primary_buttons.append(start_icon)
    title_primary_buttons.append(_button(title_ui, "NEW GAME", Vector2(144, 325), Vector2(283, 48), _request_new_game, "primary"))

    var continue_icon := TextureRect.new()
    continue_icon.texture = load("res://assets/selected_v015/ui/icon_circle.png")
    continue_icon.position = Vector2(107, 391)
    continue_icon.size = Vector2(30, 30)
    continue_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    title_ui.add_child(continue_icon)
    title_primary_buttons.append(continue_icon)
    title_continue = _button(title_ui, "CONTINUE", Vector2(144, 381), Vector2(283, 48), _continue_game, "primary")
    title_primary_buttons.append(title_continue)
    title_primary_buttons.append(_button(title_ui, "OPTIONS  ⚙", Vector2(144, 438), Vector2(283, 48), _open_settings_menu))

    title_extra_buttons.append(_button(title_ui, "CREDITS / LICENCES", Vector2(144, 325), Vector2(283, 45), _show_credits))
    keyboard_title_help = _button(title_ui, "HOW TO PLAY  (F1)", Vector2(144, 379), Vector2(283, 45), _open_help)
    title_extra_buttons.append(keyboard_title_help)
    title_extra_buttons.append(_button(title_ui, "PLAY TIME", Vector2(144, 433), Vector2(136, 45), _open_healthy_play))
    var safety_entry: Button = _button(title_ui, "SAFETY", Vector2(291, 433), Vector2(136, 45), _open_privacy_safety)
    safety_entry.tooltip_text = "Privacy, family safety and local save controls"
    title_extra_buttons.append(safety_entry)
    var exit_button: Button = _button(title_ui, "QUIT GAME", Vector2(144, 488), Vector2(283, 45), _quit_desktop, "navigation")
    exit_button.tooltip_text = "Save and quit to desktop"
    title_extra_buttons.append(exit_button)
    title_more_button = _button(title_ui, "MORE  ···", Vector2(144, 538), Vector2(283, 42), _toggle_title_extras, "navigation")
    _set_title_extras(false)

func _create_desk_ui(parent: Node) -> void:
    # Reserve a separate, generously sized status row below the desk actions.
    # The 690px panel remains within the 720px design viewport.
    desk_ui = _panel(parent, Vector2(168, 15), Vector2(942, 690), Color(0.06,0.125,0.115,0.98))
    _center_panel(desk_ui)
    var title := _text(desk_ui, Vector2(24, 16), Vector2(86, 38), 23, COZY_PALETTE[0])
    title.text = "SHOP"
    title.size.x = 68.0
    desk_zoom_title = title
    # The compact header's old static SHOP marker becomes an actionable control.
    desk_zoom_title.hide()
    desk_zoom_button = _button(desk_ui,"200%",Vector2(24,17),Vector2(65,39),_toggle_desk_zoom,"navigation")
    desk_zoom_button.add_theme_font_size_override("font_size",14)
    desk_zoom_button.set_meta("ui_original_font_size",14)
    desk_zoom_button.tooltip_text = "Shop catalogue: switch to 200% text and vertical scrolling."
    # Reserve extra width for LOCAL OFFER and COMMUNITY DAY at the existing
    # large-type scale; keep actual button rectangles separate from CLOSE.
    story_entry_button = _button(desk_ui, "SORT -", Vector2(201, 17), Vector2(116, 39), func(): secondhand_events.call("open"))
    story_entry_button.icon = preload("res://assets/ui_story_icons/sort.svg")
    story_entry_button.add_theme_constant_override("icon_max_width", 31)
    story_entry_button.add_theme_constant_override("h_separation", 3)
    story_entry_button.add_theme_font_size_override("font_size", 15)
    story_entry_button.set_meta("ui_original_font_size", 15)
    story_entry_button.tooltip_text = "Picture-first, optional shop sorting activity"
    var resident_button := _button(desk_ui, "LOCAL OFFER", Vector2(323, 17), Vector2(116, 39), _open_resident_offer)
    resident_button.add_theme_font_size_override("font_size", 15)
    resident_button.set_meta("ui_original_font_size", 15)
    # F1 remains Help. Focus mode limits the initial desk view to three
    # large product cards; the complete nine remain one click away.
    desk_show_all_button = _button(desk_ui, "ALL 9", Vector2(445, 17), Vector2(83, 39), _toggle_desk_show_all)
    desk_show_all_button.add_theme_font_size_override("font_size", 14)
    desk_show_all_button.set_meta("ui_original_font_size", 14)
    desk_show_all_button.tooltip_text = "Show all nine items on this page. F1 for help."
    var ledger_button := _button(desk_ui, "LEDGER", Vector2(532, 17), Vector2(94, 39), _open_ledger)
    community_finale_access = _button(desk_ui, "COMMUNITY DAY", Vector2(630, 17), Vector2(176, 39), _open_community_finale)
    desk_close_button = _button(desk_ui, "CLOSE / TAB", Vector2(813, 17), Vector2(116, 39), _toggle_desk, "navigation")
    desk_stats = _text(desk_ui, Vector2(24, 65), Vector2(490, 40), 19, COZY_PALETTE[0])
    desk_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desk_price_legend = _text(desk_ui, Vector2(530, 65), Vector2(390, 40), 15, COZY_PALETTE[0])
    desk_price_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    desk_price_legend.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    desk_stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    desk_price_legend.text = "CARD PRICES: COST > ASKING PRICE"
    desk_price_legend.tooltip_text = "Card prices: supplier cost > asking price."
    desk_backroom_button = _button(desk_ui,"BACKROOM",Vector2(95,17),Vector2(100,39),_toggle_backroom_desk)
    desk_backroom_button.add_theme_font_size_override("font_size",12)
    desk_backroom_button.set_meta("ui_original_font_size",12)
    desk_backroom_button.add_theme_constant_override("outline_size",0)
    for state in ["normal","hover","pressed","disabled","focus"]:
        var style: StyleBoxFlat = (desk_backroom_button.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
        style.content_margin_left = 3.0
        style.content_margin_right = 3.0
        style.content_margin_top = 0.0
        style.content_margin_bottom = 0.0
        desk_backroom_button.add_theme_stylebox_override(state,style)
    var original_styles: Dictionary = desk_backroom_button.get_meta("ui_original_button_styles")
    for state in ["normal","hover","pressed","disabled"]:
        original_styles[state] = desk_backroom_button.get_theme_stylebox(state).duplicate()
    desk_backroom_button.set_meta("ui_original_button_styles",original_styles)
    desk_backroom_button.set_meta("ui_original_focus_style",desk_backroom_button.get_theme_stylebox("focus").duplicate())
    desk_backroom_button.custom_minimum_size = Vector2(100,39)
    desk_backroom_button.size = Vector2(100,39)
    desk_price_legend.autowrap_mode = TextServer.AUTOWRAP_OFF
    desk_tutorial_label = _text(desk_ui, Vector2(24, 117), Vector2(565, 25), 15, COZY_PALETTE[13])
    desk_find_request = _button(desk_ui, "FIND ITEM", Vector2(430, 110), Vector2(164, 30), _jump_to_customer_request)
    desk_find_request.add_theme_font_size_override("font_size", 14)
    desk_find_request.set_meta("ui_original_font_size", 14)
    desk_find_request.visible = false
    desk_page_label = _text(desk_ui, Vector2(605, 114), Vector2(113, 25), 16, Color("eedab5"))
    desk_prev_button = _button(desk_ui, "PREV", Vector2(715, 108), Vector2(100, 36), func(): _change_catalog_page(-1), "navigation")
    desk_next_button = _button(desk_ui, "NEXT", Vector2(818, 108), Vector2(100, 36), func(): _change_catalog_page(1), "navigation")
    desk_prev_button.tooltip_text = "Previous catalogue page (Page Up)."
    desk_next_button.tooltip_text = "Next catalogue page (Page Down)."
    desk_prev_button.disabled = true
    # Nine illustrated product cards, not spreadsheet-style rows.
    # 3 x 3 preserves the old nine-items-per-page save/index logic.
    for i in range(CATALOG_PAGE_SIZE):
        var n: int = i
        var col: int = i % 3
        var card_row: int = i / 3
        var card_x: float = 24.0 + float(col) * 302.0
        var card_y: float = 146.0 + float(card_row) * 145.0
        var card := _panel(desk_ui, Vector2(card_x, card_y), Vector2(286, 144), COZY_PALETTE[9])
        card.mouse_filter = Control.MOUSE_FILTER_PASS
        var product_picture := TextureRect.new()
        product_picture.position = Vector2(card_x + 8, card_y + 31)
        product_picture.size = Vector2(76, 40)
        product_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        product_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        product_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
        desk_ui.add_child(product_picture)
        var category_icon := TextureRect.new()
        category_icon.position = Vector2(card_x + 261, card_y + 7)
        category_icon.size = Vector2(18, 18)
        category_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        category_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        category_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        desk_ui.add_child(category_icon)
        # Two independent columns below the title. Keep supplier status
        # under the picture, not underneath the two large inventory lines.
        var product_name := _text(desk_ui, Vector2(card_x + 8, card_y + 4), Vector2(248, 25), 15, COZY_PALETTE[8])
        var price_line := _text(desk_ui, Vector2(card_x + 8, card_y + 70), Vector2(104, 36), 15, COZY_PALETTE[8])
        var information := _text(desk_ui, Vector2(card_x + 115, card_y + 70), Vector2(163, 36), 15, COZY_PALETTE[8])
        var supplier_label := _text(desk_ui, Vector2(card_x + 92, card_y + 40), Vector2(184, 20), 11, COZY_PALETTE[8])
        for field in [product_name, price_line, information, supplier_label]:
            field.autowrap_mode = TextServer.AUTOWRAP_OFF
            field.clip_text = true
        supplier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        # Keep the dense five-action layout inside the same illustrated card.
        # A 40px minimum in the 1280x720 design viewport is a project target,
        # not a claim of universal touch accessibility.
        var buy := _button(desk_ui, "BUY", Vector2(card_x + 6, card_y + 102), Vector2(58, 40), func(): _desk_buy_action(_catalog_index(n)))
        var stock_btn := _button(desk_ui, "STOCK", Vector2(card_x + 68, card_y + 102), Vector2(78, 40), func(): _desk_stock_action(_catalog_index(n)))
        var minus_btn := _button(desk_ui, "−", Vector2(card_x + 150, card_y + 102), Vector2(40, 40), func(): _change_price(_catalog_index(n),-1))
        var plus_btn := _button(desk_ui, "+", Vector2(card_x + 194, card_y + 102), Vector2(40, 40), func(): _change_price(_catalog_index(n),1))
        var bulk_btn := _button(desk_ui, "×3", Vector2(card_x + 238, card_y + 102), Vector2(42, 40), func(): _buy_bulk(_catalog_index(n)))
        for action_button in [buy, stock_btn, minus_btn, plus_btn, bulk_btn]:
            action_button.add_theme_font_size_override("font_size", 13)
            action_button.set_meta("ui_original_font_size", 13)
            # Generic buttons are initialized at 18px. Catalogue actions use
            # their own smaller font and must discard that initial larger rect.
            action_button.set_meta("catalogue_action_size", action_button.custom_minimum_size)
            action_button.set_meta("catalogue_action_offset", action_button.position - Vector2(card_x, card_y))
            action_button.set_meta("catalogue_action", true)
            action_button.add_theme_constant_override("outline_size", 0)
            action_button.add_theme_constant_override("h_separation", 2)
            for state in ["normal", "hover", "pressed", "disabled", "focus"]:
                var action_style: StyleBoxFlat = (action_button.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
                action_style.content_margin_top = 0.0
                action_style.content_margin_bottom = 0.0
                action_style.content_margin_left = 2.0
                action_style.content_margin_right = 2.0
                action_button.add_theme_stylebox_override(state, action_style)
            var originals: Dictionary = action_button.get_meta("ui_original_button_styles")
            for state in ["normal", "hover", "pressed", "disabled"]:
                originals[state] = action_button.get_theme_stylebox(state).duplicate()
            action_button.set_meta("ui_original_button_styles", originals)
        # Primary catalogue actions use a distinct, restrained sage tone.
        # Persist role styles so switching high contrast off restores them.
        for primary in [buy, stock_btn]:
            var primary_originals: Dictionary = primary.get_meta("ui_original_button_styles")
            for state in ["normal", "hover", "pressed"]:
                var role_style: StyleBoxFlat = (primary.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
                role_style.bg_color = Color("46634a") if state == "normal" else (Color("55745a") if state == "hover" else Color("304834"))
                primary.add_theme_stylebox_override(state, role_style)
                primary_originals[state] = role_style.duplicate()
            primary.set_meta("ui_original_button_styles", primary_originals)
        buy.icon = preload("res://assets/ui_symbols_v0162/buy.png")
        stock_btn.icon = preload("res://assets/ui_symbols_v0162/shelf.png")
        for icon_button in [buy, stock_btn]:
            icon_button.add_theme_constant_override("icon_max_width", 16)
            icon_button.add_theme_constant_override("h_separation", 2)
        buy.tooltip_text = "Buy this item from a supplier"
        stock_btn.tooltip_text = "Place the carried item on a shelf"
        bulk_btn.tooltip_text = "Three-unit bundle · unlocked after your third sale"
        desk_rows.append({"card":card,"name":product_name,"price":price_line,"label":information,"supplier":supplier_label,"picture":product_picture,"icon":category_icon,"buy":buy,"stock":stock_btn,"minus":minus_btn,"plus":plus_btn,"bulk":bulk_btn})
    # A spacious illustrated feature replaces six tiny cards in focus mode.
    # The pictured product comes from the current catalogue page.
    desk_feature_panel = _panel(desk_ui, Vector2(24, 305), Vector2(890, 256), COZY_PALETTE[11])
    # The generic warm-surface transform made this large card bright orange.
    # Use a stable muted oat colour: calmer behind the featured artwork.
    var feature_style: StyleBoxFlat = (desk_feature_panel.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
    feature_style.bg_color = Color("dac9aa")
    desk_feature_panel.add_theme_stylebox_override("panel", feature_style)
    desk_feature_panel.set_meta("ui_original_background", Color("dac9aa"))
    desk_feature_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    desk_feature_picture = TextureRect.new()
    desk_feature_picture.position = Vector2(24, 17)
    desk_feature_picture.size = Vector2(238, 220)
    desk_feature_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    desk_feature_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    desk_feature_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    desk_feature_panel.add_child(desk_feature_picture)
    desk_feature_caption = _text(desk_feature_panel, Vector2(290, 37), Vector2(560, 176), 26, COZY_PALETTE[8])
    desk_next_alternative = _button(desk_ui, "OTHER ITEM", Vector2(590, 510), Vector2(220, 38), _cycle_desk_alternative)
    desk_next_alternative.visible = false
    desk_assist_button = _button(desk_ui, "HELP SHOPPER", Vector2(314, 510), Vector2(260, 38), _assist_from_desk)
    desk_assist_button.tooltip_text = "Suggest an affordable in-stock alternative without walking to the shopper. No automatic charge."
    desk_assist_button.visible = false
    desk_upgrade_button = _button(desk_ui, "UPGRADE", Vector2(23, 585), Vector2(163, 48), _desk_upgrade_action)
    desk_advanced_button = _button(desk_ui, "MORE", Vector2(194, 585), Vector2(145, 48), _toggle_desk_advanced)
    desk_advanced_button.tooltip_text = "Show selling-price controls and 3-item supplier bundles only when needed."
    desk_consignment_button = _button(desk_ui, "CONSIGNMENT", Vector2(355, 585), Vector2(175, 48), _request_consignment)
    var close_day_button := _button(desk_ui, "CLOSE DAY", Vector2(547, 585), Vector2(174, 48), _request_finish_day, "caution")
    var main_menu_button := _button(desk_ui, "MAIN MENU", Vector2(736, 585), Vector2(174, 48), _back_to_menu, "navigation")
    # Desk-local status keeps transaction feedback clear of the world HUD.
    desk_notice_label = _text(desk_ui, Vector2(24, 642), Vector2(890, 40), 15, COZY_PALETTE[13])
    desk_notice_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    desk_notice_label.clip_text = true
    desk_notice_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    desk_notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    desk_notice_label.mouse_filter = Control.MOUSE_FILTER_PASS
    desk_notice_label.grow_horizontal = Control.GROW_DIRECTION_END
    desk_notice_label.grow_vertical = Control.GROW_DIRECTION_END
    _layout_desk_notice()
    desk_notice_label.visible = false
    desk_zoom_top.assign([desk_backroom_button,desk_show_all_button,desk_advanced_button])
    desk_zoom_bottom.assign([desk_upgrade_button,desk_consignment_button,ledger_button,story_entry_button,resident_button,community_finale_access,close_day_button,main_menu_button])
    _prepare_desk_zoom()
    # Reserve the bottom margin BELOW the notice. Footer buttons may grow
    # beyond their nominal 48px height due to font minimum sizes.
    # The notice ends at y=682; the accent occupies y=684..688 within 690.
    ui_vfx.call("configure_accent", desk_ui, "sweep", Vector2(24, 684), Vector2(890, 4))
    ui_vfx.call("configure_accent", desk_ui, "confetti", Vector2(6, 155), Vector2(14, 240))
    ui_vfx.call("configure_accent", desk_rows[0]["card"], "border", Vector2.ZERO, Vector2(286, 144))
    desk_ui.visible = false

# A reversible layout of the live desk controls. No duplicate transaction
# callbacks or second inventory model. Page size and focus-mode rules persist.
func _remember_desk_zoom_control(control: Control) -> void:
    var spec: Dictionary = {"parent":control.get_parent(),"position":control.position,"size":control.size,"minimum":control.custom_minimum_size,"pivot":control.pivot_offset}
    if control is Label:
        spec["wrap"] = control.autowrap_mode
        spec["clip"] = control.clip_text
        spec["overrun"] = control.text_overrun_behavior
    if control is Button and control.icon != null:
        spec["icon_width"] = control.get_theme_constant("icon_max_width")
    desk_zoom_originals[control] = spec

func _make_desk_zoom_scroll(at: Vector2, dimensions: Vector2, focusable: bool) -> ScrollContainer:
    var scroll := ScrollContainer.new()
    scroll.position = at
    scroll.size = dimensions
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
    scroll.follow_focus = not focusable
    scroll.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
    scroll.draw_focus_border = focusable
    desk_ui.add_child(scroll)
    scroll.get_v_scroll_bar().focus_mode = Control.FOCUS_NONE
    scroll.get_h_scroll_bar().focus_mode = Control.FOCUS_NONE
    _apply_desk_zoom_scroll_theme(scroll)
    scroll.hide()
    return scroll

func _apply_desk_zoom_scroll_theme(scroll: ScrollContainer) -> void:
    var bar: VScrollBar = scroll.get_v_scroll_bar()
    bar.add_theme_stylebox_override("scroll",_settings_zoom_scroll_style(Color("333333")))
    bar.add_theme_stylebox_override("grabber",_settings_zoom_scroll_style(Color("b8b8b8") if high_contrast else Color("9baa9f")))
    bar.add_theme_stylebox_override("grabber_highlight",_settings_zoom_scroll_style(UI_FOCUS_CONTRAST_COLOR))
    bar.add_theme_stylebox_override("grabber_pressed",_settings_zoom_scroll_style(Color.WHITE))
    var ring := StyleBoxFlat.new()
    ring.bg_color = Color.TRANSPARENT
    ring.border_color = UI_FOCUS_CONTRAST_COLOR
    ring.set_border_width_all(3)
    scroll.add_theme_stylebox_override("focus",ring)

func _prepare_desk_zoom() -> void:
    for child in desk_ui.get_children():
        if child is Control:
            _remember_desk_zoom_control(child as Control)
    _remember_desk_zoom_control(desk_feature_picture)
    _remember_desk_zoom_control(desk_feature_caption)
    desk_zoom_scroll = _make_desk_zoom_scroll(Vector2(24,82),Vector2(1112,500),false)
    desk_zoom_content = Control.new()
    desk_zoom_content.custom_minimum_size = Vector2(1094,500)
    desk_zoom_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    desk_zoom_scroll.add_child(desk_zoom_content)
    desk_zoom_notice_scroll = _make_desk_zoom_scroll(Vector2(24,594),Vector2(1112,84),true)
    desk_zoom_notice_content = VBoxContainer.new()
    desk_zoom_notice_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    desk_zoom_notice_scroll.add_child(desk_zoom_notice_content)
    for row in desk_rows:
        for action in ["buy","stock","minus","plus","bulk"]:
            var button: Button = row[action] as Button
            button.focus_entered.connect(_queue_desk_zoom_card.bind(button,row["card"] as Control))

func _toggle_desk_zoom() -> void:
    if not desk_ui.is_visible_in_tree() or _world_ui_blocks_gameplay():
        return
    desk_zoom_200 = not desk_zoom_200
    _layout_desk_zoom()
    _apply_accessibility_node(desk_ui)
    _refresh_ui()
    _focus_menu_controls(desk_ui,desk_zoom_button.text)
    _save_audio_settings()

func _layout_desk_zoom() -> void:
    if desk_zoom_scroll == null or desk_zoom_200 == desk_zoom_active:
        return
    desk_zoom_active = desk_zoom_200
    var dimensions := Vector2(1160,690) if desk_zoom_active else Vector2(942,690)
    desk_ui.custom_minimum_size = dimensions
    desk_ui.size = dimensions
    _center_panel(desk_ui)
    if desk_zoom_active:
        var fixed: Array[Control] = [desk_zoom_title,desk_zoom_button,desk_close_button,desk_page_label,desk_prev_button,desk_next_button]
        for item in desk_zoom_originals:
            var control: Control = item as Control
            var spec: Dictionary = desk_zoom_originals[control]
            if control == desk_notice_label:
                control.reparent(desk_zoom_notice_content,false)
            elif spec["parent"] == desk_ui and not control in fixed:
                control.reparent(desk_zoom_content,false)
            if control is Label:
                control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                control.clip_text = false
                control.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
            if control is Button and spec.has("icon_width"):
                control.add_theme_constant_override("icon_max_width",2*int(spec["icon_width"]))
        desk_zoom_title.show()
        desk_zoom_button.text = "200%: ON"
        desk_zoom_button.tooltip_text = "Restore the compact shop catalogue."
        desk_zoom_scroll.show()
        desk_zoom_notice_scroll.visible = desk_notice_label.visible
        _apply_accessibility_node(desk_ui)
        _layout_desk_zoom_content()
        ui_vfx.call("cancel_recommendation")
        ui_vfx.call("cancel_confetti")
        ui_vfx.call("cancel_stock_dust")
        ui_vfx.call("cancel_notice_slide")
    else:
        desk_zoom_scroll.hide()
        desk_zoom_notice_scroll.hide()
        for item in desk_zoom_originals:
            var control: Control = item as Control
            var spec: Dictionary = desk_zoom_originals[control]
            if control.get_parent() != spec["parent"]:
                control.reparent(spec["parent"],false)
            if control is Label:
                control.autowrap_mode = spec["wrap"]
                control.clip_text = spec["clip"]
                control.text_overrun_behavior = spec["overrun"]
            if control is Button and spec.has("icon_width"):
                control.add_theme_constant_override("icon_max_width",int(spec["icon_width"]))
        desk_zoom_title.hide()
        desk_zoom_button.text = "200%"
        desk_zoom_button.tooltip_text = "Shop catalogue: switch to 200% text and vertical scrolling."
        _apply_accessibility_node(desk_ui)
        for item in desk_zoom_originals:
            var control: Control = item as Control
            var spec: Dictionary = desk_zoom_originals[control]
            control.custom_minimum_size = spec["minimum"]
            control.position = spec["position"]
            control.size = spec["size"]
            control.pivot_offset = spec["pivot"]
        desk_zoom_scroll.set_deferred("scroll_vertical",0)
        desk_zoom_notice_scroll.set_deferred("scroll_vertical",0)
        desk_zoom_focus_order.clear()

func _desk_zoom_rect(control: Control, at: Vector2, dimensions: Vector2) -> void:
    control.custom_minimum_size = Vector2.ZERO
    control.position = at
    control.size = dimensions
    if control is Button:
        control.custom_minimum_size = dimensions
        control.pivot_offset = control.size * 0.5

func _desk_zoom_label(label: Label, at: Vector2, width: float, min_height: float = 0.0) -> float:
    _desk_zoom_rect(label,at,Vector2(width,0))
    var h: float = maxf(min_height,label.get_combined_minimum_size().y)
    label.size = Vector2(width,h)
    return label.size.y

func _desk_zoom_button_grid(buttons: Array[Button], y: float) -> float:
    var visible_index: int = 0
    for button in buttons:
        if not button.visible:
            continue
        var at := Vector2(float(visible_index%3)*368.0,y+float(visible_index/3)*68.0)
        _desk_zoom_rect(button,at,Vector2(358,58))
        desk_zoom_focus_order.append(button)
        visible_index+=1
    return y+ceilf(float(visible_index)/3.0)*68.0

func _layout_desk_zoom_card(row: Dictionary, y: float) -> float:
    var card: Panel = row["card"] as Panel
    var origin := Vector2(0,y)
    var heading_height: float = _desk_zoom_label(row["name"] as Label,origin+Vector2(16,8),1020,42)
    _desk_zoom_rect(row["icon"] as Control,origin+Vector2(1042,10),Vector2(36,36))
    var body_y: float = heading_height+18.0
    _desk_zoom_rect(row["picture"] as Control,origin+Vector2(16,body_y),Vector2(152,90))
    var money_height: float = _desk_zoom_label(row["price"] as Label,origin+Vector2(188,body_y),410,40)
    var stock_height: float = _desk_zoom_label(row["label"] as Label,origin+Vector2(610,body_y),466,40)
    var supplier_top: float = body_y+maxf(money_height,stock_height)+8.0
    var supplier_height: float = _desk_zoom_label(row["supplier"] as Label,origin+Vector2(188,supplier_top),888,30)
    var action_top: float = maxf(body_y+90.0,supplier_top+supplier_height)+12.0
    var actions: Array[String] = ["buy","stock","minus","plus","bulk"]
    for i in range(actions.size()):
        var button: Button = row[actions[i]] as Button
        _desk_zoom_rect(button,origin+Vector2(16+float(i)*214.0,action_top),Vector2(204,60))
        if button.visible:
            desk_zoom_focus_order.append(button)
    var height: float = action_top+72.0
    _desk_zoom_rect(card,origin,Vector2(1094,height))
    return y+height+12.0

func _layout_desk_zoom_content() -> void:
    if not desk_zoom_active:
        return
    _desk_zoom_label(desk_zoom_title,Vector2(24,12),150,56)
    _desk_zoom_label(desk_page_label,Vector2(180,18),190,44)
    _desk_zoom_rect(desk_prev_button,Vector2(380,12),Vector2(125,58))
    _desk_zoom_rect(desk_next_button,Vector2(515,12),Vector2(125,58))
    _desk_zoom_rect(desk_zoom_button,Vector2(650,12),Vector2(230,58))
    _desk_zoom_rect(desk_close_button,Vector2(890,12),Vector2(246,58))
    desk_zoom_focus_order.assign([desk_prev_button,desk_next_button,desk_zoom_button,desk_close_button])
    var y: float = 0.0
    y+=_desk_zoom_label(desk_stats,Vector2(0,y),1094,52)+6.0
    y+=_desk_zoom_label(desk_price_legend,Vector2(0,y),1094,42)+8.0
    y=_desk_zoom_button_grid(desk_zoom_top,y)
    y+=_desk_zoom_label(desk_tutorial_label,Vector2(0,y),1094,42)+6.0
    if desk_find_request.visible:
        _desk_zoom_rect(desk_find_request,Vector2(0,y),Vector2(358,58))
        desk_zoom_focus_order.append(desk_find_request)
        y+=68.0
    for row in desk_rows:
        if (row["card"] as Control).visible:
            y=_layout_desk_zoom_card(row,y)
    if desk_feature_panel.visible:
        _desk_zoom_rect(desk_feature_picture,Vector2(24,20),Vector2(238,220))
        var feature_height: float = _desk_zoom_label(desk_feature_caption,Vector2(285,20),780,220)+40.0
        _desk_zoom_rect(desk_feature_panel,Vector2(0,y),Vector2(1094,maxf(260.0,feature_height)))
        y+=desk_feature_panel.size.y+12.0
        if desk_assist_button.visible:
            _desk_zoom_rect(desk_assist_button,Vector2(0,y),Vector2(536,64))
            desk_zoom_focus_order.append(desk_assist_button)
        if desk_next_alternative.visible:
            _desk_zoom_rect(desk_next_alternative,Vector2(548,y),Vector2(546,64))
            desk_zoom_focus_order.append(desk_next_alternative)
        if desk_assist_button.visible or desk_next_alternative.visible:
            y+=74.0
    y=_desk_zoom_button_grid(desk_zoom_bottom,y)
    desk_zoom_content.custom_minimum_size = Vector2(1094,maxf(500.0,y))
    desk_zoom_content.size = desk_zoom_content.custom_minimum_size
    desk_zoom_focus_order.append(desk_zoom_notice_scroll)

func _queue_desk_zoom_card(button: Button, card: Control) -> void:
    if desk_zoom_active:
        _reveal_desk_zoom_card.call_deferred(button,card)

func _reveal_desk_zoom_card(button: Button, card: Control) -> void:
    if not desk_zoom_active or not desk_zoom_scroll.is_visible_in_tree() or not button.has_focus():
        return
    if card.size.y <= desk_zoom_scroll.size.y:
        desk_zoom_scroll.ensure_control_visible(card)
    else:
        desk_zoom_scroll.ensure_control_visible(button)

func _jump_to_customer_request() -> void:
    if not playing or not desk_ui.visible or _world_ui_blocks_gameplay() or customer_phase != "needs_help" or customer_target < 0 or customer_target >= PRODUCTS.size():
        return
    desk_backroom_mode = false
    desk_backroom_preview = false
    desk_backroom_confirm_quote.clear()
    var target_page: int = floori(float(customer_target) / float(CATALOG_PAGE_SIZE))
    if desk_show_all and desk_page == target_page:
        # A reversible shortcut back to the illustrated service choices.
        desk_show_all = false
        _refresh_ui()
        _focus_menu_controls(desk_ui)
        if desk_assist_button.visible and not desk_assist_button.disabled:
            desk_assist_button.grab_focus()
        return
    desk_page = target_page
    desk_show_all = true
    if stock[customer_target] > 0 and _next_unit_price(customer_target) > customer_budget:
        desk_advanced = true
    _refresh_ui()
    _focus_menu_controls(desk_ui)
    var action: String = "stock" if carrying == customer_target else ("minus" if stock[customer_target] > 0 and _next_unit_price(customer_target) > customer_budget else "buy")
    if not _focus_desk_product(customer_target, action):
        desk_find_request.grab_focus()
    if spoken_ui:
        _speak_short(_customer_request_summary(), false)

func _toggle_desk_advanced() -> void:
    if desk_backroom_mode:
        if not playing or not desk_ui.visible or _world_ui_blocks_gameplay() or tutorial_active or control_practice_stage > 0:
            return
        desk_backroom_preview = not desk_backroom_preview
        desk_backroom_confirm_quote.clear()
        _refresh_ui()
        _focus_menu_controls(desk_ui, "", true)
        if spoken_ui:
            _speak_short(desk_price_legend.text, false)
        return
    desk_advanced = not desk_advanced
    _refresh_ui()
    _focus_menu_controls(desk_ui, "", true)

func _toggle_desk_show_all() -> void:
    desk_show_all = not desk_show_all
    _refresh_ui()
    _focus_menu_controls(desk_ui, "", true)

func _create_resident_offer_ui(parent: Node) -> void:
    resident_offer_ui = _panel(parent, Vector2(294, 163), Vector2(692, 394), Color(0.055, 0.125, 0.105, 0.99))
    _center_panel(resident_offer_ui)
    var heading := _text(resident_offer_ui, Vector2(30, 22), Vector2(630, 52), UI_FONT_PAGE, Color("f4e8d3"))
    heading.text = "LOCAL SECOND-HAND OFFER"
    resident_offer_description = _text(resident_offer_ui, Vector2(35, 91), Vector2(620, 186), 20, Color("eadfcd"))
    resident_offer_accept_button = _button(resident_offer_ui, "BUY FROM RESIDENT", Vector2(34, 288), Vector2(296, 55), _accept_resident_offer)
    resident_offer_decline_button = _button(resident_offer_ui, "DECLINE TODAY", Vector2(346, 288), Vector2(155, 55), _decline_resident_offer)
    _button(resident_offer_ui, "BACK", Vector2(516, 288), Vector2(139, 55), _close_resident_offer)
    resident_offer_ui.visible = false

func _create_customer_bargain_ui(parent: Node) -> void:
    customer_bargain_ui = _panel(parent, Vector2(295, 188), Vector2(690, 345), Color(0.055,0.13,0.12,0.99))
    _center_panel(customer_bargain_ui)
    var heading: Label = _text(customer_bargain_ui, Vector2(28, 26), Vector2(628, 56), UI_FONT_PAGE, Color("f3e2c1"))
    heading.text = "A CUSTOMER MAKES AN OFFER"
    customer_bargain_description = _text(customer_bargain_ui, Vector2(33, 95), Vector2(624, 133), UI_FONT_SECTION, Color("f6efe3"))
    customer_bargain_accept = _button(customer_bargain_ui, "ACCEPT OFFER", Vector2(39, 252), Vector2(294, 53), _accept_customer_bargain)
    _button(customer_bargain_ui, "KEEP ORIGINAL PRICE", Vector2(353, 252), Vector2(294, 53), _decline_customer_bargain)
    customer_bargain_ui.visible = false

func _can_offer_bargain() -> bool:
    # Player is offered one optional price discussion at most per day. It is
    # only offered when the buyer is slightly below the shelf price, not broke.
    if day < 2 or day_bargain_offers >= 1 or customer_target < 0:
        return false
    var asking: int = _next_unit_price(customer_target)
    var supplier_due: int = int(PRODUCTS[customer_target]["cost"]) if consignment_stock[customer_target] > 0 else 0
    return stock[customer_target] > 0 and asking > customer_budget and customer_budget > supplier_due and customer_budget >= maxi(1, roundi(float(asking) * 0.80))

func _open_customer_bargain() -> void:
    if not _can_offer_bargain() or customer_bargain_ui == null:
        return
    customer_bargain_offer = customer_budget
    customer_agreed_price = -1
    day_bargain_offers += 1
    customer_phase = "negotiating"
    customer_bargain_description.text = "%s\nShelf price: $%d   |   Visitor offers: $%d\n\nYou may accept or politely keep your original price." % [str(PRODUCTS[customer_target]["name"]),_next_unit_price(customer_target),customer_bargain_offer]
    customer_bargain_accept.text = "ACCEPT $%d" % customer_bargain_offer
    customer_bargain_ui.visible = true
    _play_customer_animation("idle")
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(customer_bargain_ui, "KEEP ORIGINAL PRICE")
    if spoken_ui:
        _speak_short(customer_bargain_description.text + ". Keep original price is selected.")

func _accept_customer_bargain() -> void:
    if customer_bargain_ui == null or not customer_bargain_ui.visible or customer_phase != "negotiating":
        return
    if stock[customer_target] <= 0 or customer_bargain_offer <= 0:
        _decline_customer_bargain()
        return
    if consignment_stock[customer_target] > 0 and customer_bargain_offer <= int(PRODUCTS[customer_target]["cost"]):
        _decline_customer_bargain()
        return
    customer_agreed_price = mini(_next_unit_price(customer_target), customer_bargain_offer)
    day_bargain_accepted += 1
    customer_bargain_ui.visible = false
    _begin_customer_pickup()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _message("Offer accepted. Visitor will pay $%d at the checkout." % customer_agreed_price)
    _save_game()

func _decline_customer_bargain() -> void:
    if customer_bargain_ui == null or not customer_bargain_ui.visible:
        return
    customer_bargain_ui.visible = false
    day_bargain_rejected += 1
    customer_agreed_price = -1
    customer_bargain_offer = -1
    customer_phase = "decline"
    customer_wait = 0.5
    _play_customer_animation("emote-no")
    # A refusal must never settle a purchase even if the asking price changed.
    _complete_sale(false)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _save_game()

func _refresh_resident_offer_ui() -> void:
    if resident_offer_description == null:
        return
    if day < 2:
        resident_offer_description.text = "Local residents begin bringing items from DAY 2.\n\nRun your store normally and return tomorrow."
    elif resident_offer_decided:
        resident_offer_description.text = "Today's resident offer has already been handled.\n\nA new neighbour may bring another item tomorrow."
    elif not _resident_offer_available():
        resident_offer_description.text = "No local item is available today.\n\nTry the usual supplier catalogue."
    else:
        var product: Dictionary = PRODUCTS[resident_offer_index]
        var condition: String = str(product.get("condition", "Good"))
        resident_offer_description.text = "A neighbour offers one pre-owned item:\n\n%s  ·  %s condition\nAsking $%d  (normal supply $%d)\n\nBuy once, then place it on the shared display." % [str(product["name"]), condition, resident_offer_cost, _supplier_cost(resident_offer_index)]
    var enough_space: bool = _resident_offer_available() and _shelf_inventory_count(_product_shelf(resident_offer_index)) < SHELF_CAPACITY
    resident_offer_accept_button.disabled = not enough_space or carrying != -1 or cash < resident_offer_cost
    resident_offer_decline_button.disabled = not _resident_offer_available()
    if _resident_offer_available() and cash < resident_offer_cost:
        resident_offer_accept_button.tooltip_text = "Not enough cash for the resident's asking price"
    elif _resident_offer_available() and carrying != -1:
        resident_offer_accept_button.tooltip_text = "First place the item you are carrying"
    elif _resident_offer_available() and not enough_space:
        resident_offer_accept_button.tooltip_text = "Shared display is full"
    else:
        resident_offer_accept_button.tooltip_text = "Buy this one local second-hand find"

func _open_resident_offer() -> void:
    if not playing or paused or report_ui.visible or settings_ui.visible or community_finale_ui.visible:
        return
    desk_ui.visible = false
    resident_offer_ui.visible = true
    _refresh_resident_offer_ui()
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(resident_offer_ui, "BACK")
    if spoken_ui:
        _speak_short(resident_offer_description.text + ". Back is selected.")

func _close_resident_offer() -> void:
    resident_offer_ui.visible = false
    if playing and not paused:
        desk_ui.visible = true
    _refresh_ui()
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if desk_ui.visible:
        _focus_menu_controls(desk_ui, "", true)

func _accept_resident_offer() -> void:
    if not _resident_offer_available() or carrying != -1:
        _refresh_resident_offer_ui()
        return
    var index: int = resident_offer_index
    if _shelf_inventory_count(_product_shelf(index)) >= SHELF_CAPACITY:
        _message("The shared display is full. Sell goods before accepting an offer.")
        _refresh_resident_offer_ui()
        return
    if cash < resident_offer_cost:
        _message("Not enough cash for this neighbour's asking price.")
        _refresh_resident_offer_ui()
        return
    var before: Dictionary = _procurement_snapshot(index)
    var previous_decision: bool = resident_offer_decided
    var previous_purchases: int = resident_purchases_total
    var previous_spending: int = resident_purchase_spending
    var paid: int = resident_offer_cost
    cash -= paid
    day_cost += paid
    total_wholesale += paid
    carrying = index
    held_textile_variant=_new_textile_purchase(index)
    held_condition=_new_condition(index)
    held_acquired_day=day
    resident_offer_decided = true
    resident_purchases_total += 1
    resident_purchase_spending += paid
    if not _save_game():
        resident_offer_decided=previous_decision
        resident_purchases_total=previous_purchases
        resident_purchase_spending=previous_spending
        _rollback_procurement(index,before)
        _refresh_resident_offer_ui()
        return
    _set_carried_model(index)
    _play_click()
    _close_resident_offer()
    _message("Local trade-in bought: %s for $%d. Place it on its display." % [str(PRODUCTS[index]["name"]), paid])
    _refresh_ui()

func _decline_resident_offer() -> void:
    if not _resident_offer_available():
        _close_resident_offer()
        return
    resident_offer_decided = true
    if not _save_game():
        resident_offer_decided=false
        _message("Offer decision not saved. Please retry.")
        _request_ui_cue("error")
        _refresh_resident_offer_ui()
        return
    _close_resident_offer()
    _message("You passed on today's local offer. Another neighbour may visit tomorrow.")

func _show_community_finale_stage() -> void:
    if community_finale_stage != null and is_instance_valid(community_finale_stage):
        return
    community_finale_stage = Node3D.new()
    community_finale_stage.name = "CommunityDayDecorations"
    world.add_child(community_finale_stage)
    _box(community_finale_stage, Vector3(0.0, 2.7, -8.18), Vector3(5.6, 0.58, 0.09), Color("536f5c"), "CommunityBanner")
    var banner: Label3D = Label3D.new()
    banner.name = "CommunityDayBannerText"
    banner.text = "OLD THINGS · NEW STORIES"
    banner.font_size = 37
    banner.pixel_size = 0.0048
    banner.position = Vector3(0.0, 2.7, -8.09)
    banner.modulate = Color("f7e8c9")
    community_finale_stage.add_child(banner)
    # Three locals greet visitors during the finale, using bundled CC0 actors.
    # These temporary models do not affect live customer queues or commerce.
    var guest_specs: Array[Dictionary] = [
        {"model":"character-female-a", "where":Vector3(-2.45,0.0,0.9), "facing":180.0},
        {"model":"character-male-a", "where":Vector3(1.95,0.0,-1.1), "facing":160.0},
        {"model":"character-female-c", "where":Vector3(4.25,0.0,1.6), "facing":190.0},
    ]
    for guest_data in guest_specs:
        var guest: Node3D = _model(community_finale_stage, str(guest_data["model"]), guest_data["where"], 2.05)
        guest.rotation_degrees.y = float(guest_data["facing"])
        var player_anim: AnimationPlayer = _find_customer_animation_player(guest)
        if player_anim != null:
            for candidate in player_anim.get_animation_list():
                if str(candidate) == "emote-yes" or str(candidate).ends_with("/emote-yes"):
                    player_anim.play(candidate)
                    break

func _clear_community_finale_stage() -> void:
    if community_finale_stage != null and is_instance_valid(community_finale_stage):
        community_finale_stage.queue_free()
    community_finale_stage = null

func _community_finale_unlocked() -> bool:
    return community_finale_seen or (day >= 4 and total_sales >= 8 and display_level >= 1)

func _create_community_finale_ui(parent: Node) -> void:
    community_finale_ui = _panel(parent, Vector2(235, 106), Vector2(810, 508), Color(0.04,0.115,0.095,0.985))
    _center_panel(community_finale_ui)
    var ribbon: Label = _text(community_finale_ui, Vector2(45, 21), Vector2(720, 40), 17, Color("d8bd85"))
    ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ribbon.text = "LITTLE COZY GAMES  ·  AN OPTIONAL SHOP FINALE"
    community_finale_heading = _text(community_finale_ui, Vector2(48, 75), Vector2(714, 65), 34, Color("f6ecda"))
    community_finale_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    community_finale_body = _text(community_finale_ui, Vector2(62, 154), Vector2(686, 205), 23, Color("f1e7d4"))
    community_finale_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    community_finale_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    community_finale_progress = _text(community_finale_ui, Vector2(280, 366), Vector2(250, 35), 17, Color("d8bd85"))
    community_finale_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    community_finale_next = _button(community_finale_ui, "NEXT", Vector2(417, 419), Vector2(328, 56), _advance_community_finale)
    _button(community_finale_ui, "BACK TO SHOP", Vector2(65, 419), Vector2(326, 56), _close_community_finale)
    community_finale_ui.visible = false

func _open_community_finale() -> void:
    if not playing or community_finale_ui.visible or not _community_finale_unlocked():
        return
    community_finale_page = 0
    community_finale_ui.visible = true
    _show_community_finale_stage()
    desk_ui.visible = false
    _refresh_community_finale_page()
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _request_ui_cue("transition")

func _refresh_community_finale_page() -> void:
    var scene_data: Dictionary = COMMUNITY_FINALE_SCENES[community_finale_page]
    community_finale_heading.text = str(scene_data["title"])
    community_finale_body.text = str(scene_data["body"])
    community_finale_progress.text = "%d  /  %d" % [community_finale_page + 1, COMMUNITY_FINALE_SCENES.size()]
    community_finale_next.text = "FINISH & KEEP SHOPPING" if community_finale_page == COMMUNITY_FINALE_SCENES.size() - 1 else "NEXT CHAPTER"

func _advance_community_finale() -> void:
    if not community_finale_ui.visible:
        return
    if community_finale_page < COMMUNITY_FINALE_SCENES.size() - 1:
        community_finale_page += 1
        _refresh_community_finale_page()
        _request_ui_cue("transition")
        return
    var first_completion: bool = not community_finale_seen
    community_finale_seen = true
    if not _save_game():
        # Do not announce a durable milestone on a failed save. Retain the
        # last chapter and let the same button retry without duplicate rewards.
        community_finale_seen = not first_completion
        _refresh_community_finale_page()
        community_finale_body.text += "\n\nSave failed. Check storage and retry."
        community_finale_next.text = "RETRY SAVE"
        _request_ui_cue("error")
        if spoken_ui:
            _speak_short("Save failed. Check storage and retry.")
        return
    _close_community_finale()
    _message("Community Day complete. Your shop stays open; carry on whenever you like.")
    _request_ui_cue("achievement" if first_completion else "confirm")
    # The saved completion flag prevents repeat celebration on replays.
    if first_completion and ui_vfx != null and playing and desk_ui.is_visible_in_tree() and not desk_zoom_active and not _world_ui_blocks_gameplay():
        ui_vfx.call("play_accent", "confetti")

func _close_community_finale() -> void:
    community_finale_ui.visible = false
    _clear_community_finale_stage()
    if playing:
        desk_ui.visible = true
    _refresh_ui()
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _create_day_end_confirm_ui(parent: Node) -> void:
    # Closing a business day is a consequential action. A stray N key must
    # never skip a day without a clear, reversible confirmation.
    close_day_confirm_ui = _panel(parent, Vector2(360, 204), Vector2(560, 314), Color(0.05, 0.12, 0.11, 0.99))
    _center_panel(close_day_confirm_ui)
    var heading := _text(close_day_confirm_ui, Vector2(38, 20), Vector2(484, 66), 29, Color("f5ead8"))
    heading.text = "CLOSE THE SHOP FOR TODAY?"
    var picture := TextureRect.new()
    picture.texture = load("res://assets/ui_guides/guide_3.png")
    picture.position = Vector2(33, 105)
    picture.size = Vector2(78, 78)
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    close_day_confirm_ui.add_child(picture)
    var hint := _text(close_day_confirm_ui, Vector2(130, 104), Vector2(396, 94), UI_FONT_BODY, Color("f3e7d0"))
    hint.text = "Finish today's trading and view your day report.\nYou can return now without losing progress."
    keyboard_day_cancel = _button(close_day_confirm_ui, "KEEP SHOPPING / ESC", Vector2(26, 230), Vector2(242, 52), _cancel_finish_day, "primary")
    _button(close_day_confirm_ui, "YES, CLOSE DAY", Vector2(285, 230), Vector2(248, 52), _confirm_finish_day, "caution")
    close_day_confirm_ui.visible = false

func _request_finish_day() -> void:
    if control_practice_stage > 0:
        return
    if not playing or report_ui.visible or paused or close_day_confirm_ui.visible or settings_ui.visible or community_finale_ui.visible or resident_offer_ui.visible or customer_bargain_ui.visible or help_ui.visible or ledger_ui.visible:
        return
    close_day_return_to_desk = desk_ui.visible
    desk_ui.visible = false
    close_day_confirm_ui.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _refresh_tutorial_ui()
    _focus_menu_controls(close_day_confirm_ui,keyboard_day_cancel.text)

func _cancel_finish_day() -> void:
    if close_day_confirm_ui == null or not close_day_confirm_ui.visible:
        return
    close_day_confirm_ui.visible = false
    _request_ui_cue("cancel")
    desk_ui.visible = close_day_return_to_desk
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if close_day_return_to_desk else Input.MOUSE_MODE_CAPTURED
    _refresh_tutorial_ui()
    _refresh_ui()
    if desk_ui.visible:
        _focus_menu_controls(desk_ui,"CLOSE DAY")

func _confirm_finish_day() -> void:
    if close_day_confirm_ui == null or not close_day_confirm_ui.visible:
        return
    close_day_confirm_ui.visible = false
    close_day_return_to_desk = false
    _finish_day()

func _create_report_ui(parent: Node) -> void:
    report_ui = _panel(parent, Vector2(315, 130), Vector2(650, 460), Color(0.06,0.13,0.11,0.99))
    _center_panel(report_ui)
    report_title = _text(report_ui, Vector2(28, 20), Vector2(600, 64), UI_FONT_PAGE, Color("f4e6cf"))
    # Screenshot QA revealed the three report pictograms overlapped the first
    # line at y=105. Reserve the full 81-120px icon row, then begin readable
    # summary below it. Keep the next-day promise in its own region.
    report_text = _text(report_ui, Vector2(35, 142), Vector2(585, 126), 23, COZY_PALETTE[0])
    report_tomorrow = _text(report_ui, Vector2(35, 277), Vector2(582, 70), 18, COZY_PALETTE[13])
    # One visual summary for quick understanding. Full figures stay in LEDGER.
    for item in [
        {"path":"res://assets/ui_story_icons/check.svg","at":Vector2(35,81)},
        {"path":"res://assets/ui_story_icons/cash.svg","at":Vector2(235,81)},
        {"path":"res://assets/ui_story_icons/care.svg","at":Vector2(435,81)}
    ]:
        var symbol := TextureRect.new()
        # Set IGNORE_SIZE before assigning the texture; the texture's
        # native minimum must never inflate the requested 39px icon.
        symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
        symbol.texture = load(str(item["path"]))
        report_ui.add_child(symbol)
        symbol.position = item["at"]
        symbol.size = Vector2(39, 39)
    report_continue = _button(report_ui, "CONTINUE SHOPPING", Vector2(181, 362), Vector2(290, 50), _close_report, "primary")
    # Dedicated footer below the Continue button; no icon/reading overlap.
    ui_vfx.call("configure_accent", report_ui, "report_reveal", Vector2(35, 437), Vector2(582, 7))
    report_ui.visible = false

func _create_pause_ui(parent: Node) -> void:
    pause_ui = _panel(parent, Vector2(383, 95), Vector2(514, 530), Color(0.055, 0.12, 0.11, 0.98))
    _center_panel(pause_ui)
    var title := _text(pause_ui, Vector2(30, 12), Vector2(460, 49), UI_FONT_PAGE, Color("f4eee1"))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.text = "PAUSED"
    var info := _text(pause_ui, Vector2(34, 64), Vector2(446, 39), UI_FONT_SMALL, Color("d9d6c9"))
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.text = "Trading stops while paused."
    pause_status_label = info
    relaxed_button = _button(pause_ui, "", Vector2(120, 104), Vector2(274, 34), _toggle_relaxed_mode)
    relaxed_button.add_theme_font_size_override("font_size", 15)
    relaxed_button.set_meta("ui_original_font_size", 15)
    relaxed_button.tooltip_text = "No automatic closing timer; manually end the day with N or CLOSE DAY. Existing save and economy remain."
    _update_relaxed_button()
    _button(pause_ui, "RESUME", Vector2(120, 145), Vector2(274, 43), _resume_pause, "primary")
    _button(pause_ui, "SAVE PROGRESS", Vector2(120, 191), Vector2(274, 43), _pause_save)
    _button(pause_ui, "AUDIO + ACCESSIBILITY", Vector2(120, 237), Vector2(274, 43), _open_settings_menu)
    _button(pause_ui, "CONTROLS / TUTORIAL", Vector2(120, 283), Vector2(274, 43), _open_help)
    _button(pause_ui, "HEALTHY PLAY / FAMILY", Vector2(120, 329), Vector2(274, 43), _open_healthy_play)
    _button(pause_ui, "PRIVACY / SAFETY", Vector2(120, 375), Vector2(274, 43), _open_privacy_safety)
    _button(pause_ui, "SAVE & MAIN MENU", Vector2(120, 421), Vector2(274, 43), _pause_to_menu, "navigation")
    renovation_entry_button = _button(pause_ui, "RENOVATION CATALOG", Vector2(120, 467), Vector2(274, 43), _open_renovation_catalog, "navigation")
    renovation_entry_button.tooltip_text = "Browse decoration models. No purchases or save changes."
    pause_ui.visible = false

# DEV148: preview-only catalogue reached through the existing paused menu.
# All controls are direct children so the existing keyboard/controller focus
# loop, font scaling, contrast, spoken button feedback and cues apply.
func _create_renovation_catalog_ui(parent: Node) -> void:
    renovation_catalog_ui = _panel(parent, Vector2(160, 50), Vector2(960, 620), Color(0.055, 0.12, 0.11, 0.98))
    _center_panel(renovation_catalog_ui)
    renovation_heading = _text(renovation_catalog_ui, Vector2(24, 18), Vector2(510, 46), 28, Color("f4eee1"))
    renovation_heading.text = "RENOVATION CATALOG"
    renovation_owned_button = _button(renovation_catalog_ui, "OWNED ITEMS", Vector2(550, 17), Vector2(222, 46), _toggle_renovation_owned_mode, "navigation")
    renovation_owned_button.tooltip_text = ""
    var back := _button(renovation_catalog_ui, "BACK / ESC", Vector2(788, 17), Vector2(148, 46), _close_renovation_catalog, "navigation")
    keyboard_reno_back = back
    back.tooltip_text = ""
    var titles: Array[String] = ["ALL","LIGHTING","FURNITURE","TABLETOP","GREENERY"]
    for index in range(RenovationCatalog.CATEGORIES.size()):
        var category: String = RenovationCatalog.CATEGORIES[index]
        var filter := _button(renovation_catalog_ui, titles[index], Vector2(24 + index * 184, 72), Vector2(174, 46), _filter_renovation_catalog.bind(category), "navigation")
        filter.toggle_mode = true
        filter.tooltip_text = ""
        renovation_category_buttons.append(filter)
    for index in range(RenovationCatalog.PAGE_SIZE):
        var item := _button(renovation_catalog_ui, "", Vector2(24, 140 + index * 63), Vector2(304, 53), _select_renovation_index.bind(index))
        item.tooltip_text = ""
        renovation_item_buttons.append(item)
    renovation_prev_button = _button(renovation_catalog_ui, "PREV", Vector2(24, 396), Vector2(94, 43), _change_renovation_catalog_page.bind(-1), "navigation")
    renovation_prev_button.tooltip_text = ""
    renovation_next_button = _button(renovation_catalog_ui, "NEXT", Vector2(234, 396), Vector2(94, 43), _change_renovation_catalog_page.bind(1), "navigation")
    renovation_next_button.tooltip_text = ""
    renovation_page_label = _text(renovation_catalog_ui, Vector2(124, 396), Vector2(104, 43), 18, Color("eedab5"))
    renovation_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    renovation_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    renovation_catalog_status = _text(renovation_catalog_ui, Vector2(24, 452), Vector2(304, 146), 19, Color("eedab5"))
    renovation_preview_image = TextureRect.new()
    renovation_preview_image.position = Vector2(348, 136)
    renovation_preview_image.size = Vector2(588, 330)
    renovation_preview_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    renovation_preview_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    renovation_preview_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    renovation_catalog_ui.add_child(renovation_preview_image)
    renovation_preview_caption = _text(renovation_catalog_ui, Vector2(348, 474), Vector2(588, 82), 19, Color("f4eee1"))
    renovation_rotate_button = _button(renovation_catalog_ui, "ROTATE 90°", Vector2(348, 563), Vector2(198, 43), _rotate_renovation_preview, "navigation")
    renovation_rotate_button.tooltip_text = ""
    renovation_reset_button = _button(renovation_catalog_ui, "RESET VIEW", Vector2(558, 563), Vector2(198, 43), _reset_renovation_preview, "navigation")
    renovation_reset_button.tooltip_text = ""
    renovation_angle_label = _text(renovation_catalog_ui, Vector2(768, 563), Vector2(168, 43), 19, Color("eedab5"))
    renovation_angle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    renovation_angle_label.text = "View: 0°"
    renovation_catalog_ui.visible = false

func _open_renovation_catalog() -> bool:
    if renovation_catalog_ui == null or not playing or not paused or not pause_ui.visible or tutorial_active or decoration_preview_active or control_practice_stage > 0 or _active_controller_menu() != pause_ui:
        return false
    pause_ui.visible = false
    renovation_catalog_ui.visible = true
    renovation_owned_mode = false
    _sync_renovation_mode()
    renovation_category = "all"
    renovation_selected_id = ""
    _filter_renovation_catalog("all")
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(renovation_catalog_ui, "", true)
    renovation_category_buttons[0].grab_focus()
    _request_ui_cue("panel_open")
    return true

func _hide_renovation_catalog() -> void:
    _discard_renovation_qa_quote()
    _clear_renovation_preview()
    renovation_visible_entries.clear()
    renovation_filtered_entries.clear()
    renovation_page = 0
    renovation_selected_id = ""
    renovation_owned_mode = false
    if renovation_catalog_ui != null:
        renovation_catalog_ui.visible = false

func _close_renovation_catalog() -> void:
    if renovation_catalog_ui == null or not renovation_catalog_ui.visible:
        return
    if renovation_confirmation_active:
        _qa_cancel_renovation_confirmation()
        return
    _hide_renovation_catalog()
    if playing and paused:
        pause_ui.visible = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _focus_menu_controls(pause_ui, "RENOVATION CATALOG")
    _refresh_tutorial_ui()
    _request_ui_cue("panel_close")

# DEV148: no production purchase action or production price table.
func _renovation_player_eligibility(catalog_id: String) -> Dictionary:
    return RenovationPurchaseGuard.player_eligibility(catalog_id)

func _discard_renovation_qa_quote() -> void:
    _renovation_quote.clear()
    _renovation_quote_disk = ""
    _restore_renovation_confirmation_controls()

func _renovation_qa_purchase_block(catalog_id: String) -> String:
    if not qa_mode or not qa_enable_renovation_purchase or qa_isolated_save_path != RenovationPurchaseGuard.QA_PATH:
        return "qa_disabled_or_wrong_path"
    if _renovation_commit_busy:
        return "busy"
    if not playing or not paused or renovation_catalog_ui == null or not renovation_catalog_ui.visible or _active_controller_menu() != renovation_catalog_ui or renovation_owned_mode:
        return "unsafe_modal"
    if tutorial_active or decoration_preview_active or control_practice_stage > 0 or carrying >= 0 or report_save_pending or report_next_day_pending or not keyboard_pending.is_empty():
        return "protected_game_state"
    if renovation_selected_id != catalog_id or RenovationCatalog.lookup(catalog_id).is_empty():
        return "selection_changed"
    return ""

# Read only the newest committed primary/pending. A draft or backup is
# never permission to start a transaction; require a matching current save.
# Exact serialized bytes deliberately fail closed on external edits, even
# harmless formatting changes. Single-process synchronous QA, not an OS lock.
func _renovation_qa_committed_bytes() -> String:
    if not qa_mode or not qa_enable_renovation_purchase or qa_isolated_save_path != RenovationPurchaseGuard.QA_PATH:
        return ""
    var path: String = RenovationPurchaseGuard.QA_PATH
    var pending: String = path + SAVE_PENDING_SUFFIX
    if _has_blocking_ownership_file(path) or _has_blocking_ownership_file(pending) or _has_blocking_ownership_file(path + ".bak"):
        return ""
    var newest: String = pending if FileAccess.file_exists(pending) else path
    var data: Dictionary = _read_save_data(newest)
    if data.is_empty() or not bool(RenovationOwnership.decode_live_payload(data).get("ok", false)):
        return ""
    return FileAccess.get_file_as_string(newest)

func _qa_begin_renovation_purchase_quote(catalog_id: String, fixture_cost: Variant) -> Dictionary:
    if renovation_confirmation_active:
        return RenovationPurchaseGuard.fail("confirmation_already_open")
    if _renovation_commit_busy:
        return RenovationPurchaseGuard.fail("busy")
    _discard_renovation_qa_quote()
    var block: String = _renovation_qa_purchase_block(catalog_id)
    if not block.is_empty():
        return RenovationPurchaseGuard.fail(block)
    var before: Dictionary = _build_save_payload()
    var committed: String = _renovation_qa_committed_bytes()
    if committed.is_empty() or committed != JSON.stringify(before):
        return RenovationPurchaseGuard.fail("stale_or_missing_committed_save")
    var policy: Dictionary = qa_renovation_budget_policy.duplicate(true)
    var staged: Dictionary = RenovationAccounting.stage_qa(before, catalog_id, fixture_cost, policy, qa_mode and qa_enable_renovation_purchase)
    if not bool(staged.get("ok", false)):
        return staged
    if _renovation_quote_token >= RenovationOwnership.MAX_EXACT_INT:
        return RenovationPurchaseGuard.fail("quote_token_exhausted")
    var totals: Dictionary = staged["accounting"]
    _renovation_quote = {"ok": true, "token": _renovation_quote_token, "catalog_id": catalog_id, "fixture_cost": int(fixture_cost), "balance_after": staged["balance_after"], "policy": policy, "daily_outflow_after": totals["daily_outflow"], "lifetime_outflow_after": totals["lifetime_outflow"], "daily_budget_remaining": int(policy["daily_cap"]) - int(totals["daily_outflow"])}
    _renovation_quote_token += 1
    _renovation_quote_disk = committed
    return _renovation_quote.duplicate(true)

func _qa_cancel_renovation_purchase_quote(token: int) -> bool:
    if _renovation_commit_busy or not qa_mode or _renovation_quote.is_empty() or token != int(_renovation_quote["token"]):
        return false
    _discard_renovation_qa_quote()
    return true

func _qa_confirm_renovation_purchase_quote(token: int) -> Dictionary:
    if _renovation_commit_busy or _renovation_quote.is_empty() or token != int(_renovation_quote["token"]):
        return RenovationPurchaseGuard.fail("busy_or_stale_quote")
    var quote: Dictionary = _renovation_quote.duplicate(true)
    var expected: String = _renovation_quote_disk
    # Consume before checking/publishing. A failed attempt requires a new
    # quote; a second press can never reuse this token.
    _discard_renovation_qa_quote()
    var block: String = _renovation_qa_purchase_block(str(quote["catalog_id"]))
    if not block.is_empty():
        return RenovationPurchaseGuard.fail(block)
    var before: Dictionary = _build_save_payload()
    if expected.is_empty() or expected != JSON.stringify(before) or expected != _renovation_qa_committed_bytes():
        return RenovationPurchaseGuard.fail("stale_snapshot")
    # Recalculate from current cash/ownership and explicit current policy.
    # A changed policy (even a more permissive one) requires a fresh quote.
    var policy: Dictionary = qa_renovation_budget_policy.duplicate(true)
    var staged: Dictionary = RenovationAccounting.stage_qa(before, str(quote["catalog_id"]), quote["fixture_cost"], policy, qa_mode and qa_enable_renovation_purchase)
    if not bool(staged.get("ok", false)):
        return staged
    if policy != quote["policy"]:
        return RenovationPurchaseGuard.fail("qa_policy_changed")
    var totals: Dictionary = staged["accounting"]
    if staged["balance_after"] != quote["balance_after"] or totals["daily_outflow"] != quote["daily_outflow_after"] or totals["lifetime_outflow"] != quote["lifetime_outflow_after"] or int(policy["daily_cap"]) - int(totals["daily_outflow"]) != int(quote["daily_budget_remaining"]):
        return RenovationPurchaseGuard.fail("qa_budget_quote_mismatch")
    var payload: Dictionary = staged["payload"]
    var ownership: Dictionary = RenovationOwnership.decode_live_payload(payload)
    if not _valid_save_core(payload) or not bool(ownership.get("ok", false)) or qa_force_save_failure:
        return RenovationPurchaseGuard.fail("save_validation_or_fault")
    _renovation_commit_busy = true
    var published: bool = _write_save_safely(RenovationPurchaseGuard.QA_PATH, payload)
    if published:
        # Publication of verified pending is the commit point. No mutation
        # until then; a failed promotion is a committed transaction.
        cash = int(payload["cash"])
        renovation_ownership_state = ownership["state"]
        renovation_ownership_present = true
    _renovation_commit_busy = false
    if not published:
        return RenovationPurchaseGuard.fail("not_published")
    return {"ok": true, "instance_id": staged["instance_id"], "balance_after": cash, "daily_outflow_after": totals["daily_outflow"], "lifetime_outflow_after": totals["lifetime_outflow"], "daily_budget_remaining": int(policy["daily_cap"]) - int(totals["daily_outflow"])}

# The same catalog panel owns both substates. Hidden browse controls cannot
# receive focus or pointer input; no separate modal can bypass the guard.
# Controls are created once in a successfully authorized QA session only.
func _create_renovation_confirmation_controls() -> void:
    if not renovation_confirmation_controls.is_empty():
        return
    var heading := _text(renovation_catalog_ui, Vector2(36, 24), Vector2(888, 52), 29, Color("f4eee1"))
    heading.text = "QA PURCHASE CONFIRMATION"
    var notice := _text(renovation_catalog_ui, Vector2(72, 90), Vector2(816, 36), 19, Color("eedab5"))
    notice.text = "ISOLATED TEST ONLY · Player purchases are closed"
    renovation_confirmation_item = _text(renovation_catalog_ui, Vector2(72, 145), Vector2(816, 60), 28, Color("f4eee1"))
    renovation_confirmation_amounts = _text(renovation_catalog_ui, Vector2(72, 220), Vector2(816, 145), 25, Color("f4eee1"))
    renovation_confirmation_note = _text(renovation_catalog_ui, Vector2(72, 385), Vector2(816, 96), 20, Color("eedab5"))
    renovation_confirmation_note.text = "Fixture amounts are not player prices.\nCancel changes nothing. Confirm writes only the isolated QA save."
    renovation_confirmation_cancel = _button(renovation_catalog_ui, "CANCEL", Vector2(72, 510), Vector2(392, 66), _qa_cancel_renovation_confirmation, "navigation")
    renovation_confirmation_confirm = _button(renovation_catalog_ui, "CONFIRM TEST", Vector2(496, 510), Vector2(392, 66), _qa_confirm_renovation_confirmation, "primary")
    renovation_confirmation_cancel.tooltip_text = ""
    renovation_confirmation_confirm.tooltip_text = ""
    renovation_confirmation_controls.assign([heading, notice, renovation_confirmation_item, renovation_confirmation_amounts, renovation_confirmation_note, renovation_confirmation_cancel, renovation_confirmation_confirm])
    for control in renovation_confirmation_controls:
        control.visible = false
        _apply_accessibility_node(control)
    renovation_confirmation_cancel.disabled = true
    renovation_confirmation_confirm.disabled = true

# No ordinary player button calls this entry. The native QA harness must
# supply the fixture amount and the existing exact isolated path/flag gate.
func _qa_open_renovation_confirmation(catalog_id: String, fixture_cost: Variant) -> bool:
    if renovation_confirmation_active:
        return false
    var quote: Dictionary = _qa_begin_renovation_purchase_quote(catalog_id, fixture_cost)
    if not bool(quote.get("ok", false)):
        return false
    _create_renovation_confirmation_controls()
    _renovation_browse_visibility.clear()
    for child in renovation_catalog_ui.get_children():
        if child is Control and not child in renovation_confirmation_controls:
            var browse: Control = child as Control
            _renovation_browse_visibility[browse] = browse.visible
            browse.visible = false
    renovation_confirmation_active = true
    renovation_confirmation_token = int(quote["token"])
    var entry: Dictionary = RenovationCatalog.lookup(catalog_id)
    renovation_confirmation_item.text = str(entry["title"])
    renovation_confirmation_amounts.text = "Current balance: $%d\nQA test amount: $%d\nBalance after test: $%d" % [cash, int(quote["fixture_cost"]), int(quote["balance_after"])]
    for control in renovation_confirmation_controls:
        control.visible = true
    renovation_confirmation_cancel.disabled = false
    renovation_confirmation_confirm.disabled = false
    _focus_menu_controls(renovation_catalog_ui, "CANCEL")
    _request_ui_cue("panel_open")
    return true

# Also used by the existing quote-discard path on hide, reset, successful
# load, cancel and confirm. No new save or price change occurs here.
func _restore_renovation_confirmation_controls() -> void:
    if not renovation_confirmation_active:
        return
    renovation_confirmation_active = false
    renovation_confirmation_token = 0
    renovation_confirmation_cancel.disabled = true
    renovation_confirmation_confirm.disabled = true
    for control in renovation_confirmation_controls:
        control.visible = false
    renovation_confirmation_item.text = ""
    renovation_confirmation_amounts.text = ""
    for key in _renovation_browse_visibility:
        if is_instance_valid(key):
            var browse: Control = key as Control
            browse.visible = bool(_renovation_browse_visibility[key])
    _renovation_browse_visibility.clear()
    if renovation_catalog_ui != null and renovation_catalog_ui.is_visible_in_tree():
        _focus_menu_controls(renovation_catalog_ui, "", true)
        for index in range(renovation_visible_entries.size()):
            if _renovation_entry_key(renovation_visible_entries[index]) == renovation_selected_id:
                renovation_item_buttons[index].grab_focus()
                break

func _qa_cancel_renovation_confirmation() -> bool:
    if not renovation_confirmation_active:
        return false
    var token: int = renovation_confirmation_token
    if not _qa_cancel_renovation_purchase_quote(token):
        _discard_renovation_qa_quote()
    renovation_catalog_status.text = "QA TEST CANCELED\nNo new charge or item.\nPlayer purchases closed."
    _request_ui_cue("panel_close")
    return true

func _qa_confirm_renovation_confirmation() -> bool:
    if not renovation_confirmation_active:
        return false
    var token: int = renovation_confirmation_token
    var result: Dictionary = _qa_confirm_renovation_purchase_quote(token)
    # Defensive cleanup even if an invalid token was supplied by a test.
    if renovation_confirmation_active:
        _discard_renovation_qa_quote()
    if not bool(result.get("ok", false)):
        renovation_catalog_status.text = "QA TEST NOT COMMITTED\nNo new charge or item.\nNew quote required."
        _request_ui_cue("error")
        return false
    var pending_retained: bool = FileAccess.file_exists(RenovationPurchaseGuard.QA_PATH + SAVE_PENDING_SUFFIX)
    renovation_catalog_status.text = "QA TEST COMMITTED\nInstance #%d · Balance $%d\n%s" % [int(result["instance_id"]), int(result["balance_after"]), "Pending recovery retained." if pending_retained else "Player purchases closed."]
    _request_ui_cue("confirm")
    return true

func _sync_renovation_purchase_status() -> void:
    if renovation_owned_mode or renovation_confirmation_active:
        return
    var eligibility: Dictionary = _renovation_player_eligibility(renovation_selected_id)
    var availability: String = "Purchases not open." if eligibility.get("reason") == "player_purchases_disabled" else "Browse only."
    var count: int = renovation_filtered_entries.size()
    renovation_catalog_status.text = "%d %s · %s\n\n%s\nPreview only. No placement." % [count, "item" if count == 1 else "items", renovation_category.capitalize(), availability]

# Same guarded modal, same input routing, independent list identity.
# This toggle cannot grant, transfer, place, price or sell a decoration.
func _sync_renovation_mode() -> void:
    renovation_heading.text = "OWNED DECORATIONS" if renovation_owned_mode else "RENOVATION CATALOG"
    renovation_owned_button.text = "BROWSE CATALOG" if renovation_owned_mode else "OWNED ITEMS"

func _toggle_renovation_owned_mode() -> bool:
    if renovation_confirmation_active or renovation_catalog_ui == null or not renovation_catalog_ui.visible or not paused or not playing or tutorial_active or _active_controller_menu() != renovation_catalog_ui:
        return false
    _discard_renovation_qa_quote()
    renovation_owned_mode = not renovation_owned_mode
    _clear_renovation_preview()
    renovation_selected_id = ""
    _sync_renovation_mode()
    _filter_renovation_catalog("all")
    renovation_owned_button.grab_focus()
    return true

# Read only a validated snapshot. Catalog lookup returns independent copies.
# Instance identity remains separate from the model/cache's catalog ID.
func _owned_renovation_entries(category: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if not category in RenovationCatalog.CATEGORIES:
        return result
    var decoded: Dictionary = RenovationOwnership.decode_live_payload(_build_save_payload())
    if not bool(decoded.get("ok", false)):
        return result
    for record in decoded["state"]["records"]:
        var entry: Dictionary = RenovationCatalog.lookup(str(record["catalog_id"]))
        if entry.is_empty() or (category != "all" and entry["category"] != category):
            continue
        entry["owned_instance_id"] = int(record["instance_id"])
        entry["owned_acquired_day"] = int(record["acquired_day"])
        result.append(entry)
    result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["owned_instance_id"]) < int(b["owned_instance_id"]))
    return result

func _renovation_entry_key(entry: Dictionary) -> String:
    if entry.has("owned_instance_id"):
        return "owned:%d" % int(entry["owned_instance_id"])
    return str(entry["id"])

func _renovation_entry_label(entry: Dictionary) -> String:
    if not entry.has("owned_instance_id"):
        return str(entry["title"])
    var identity: String = "#%d" % int(entry["owned_instance_id"])
    # Long IDs get their own line of readable text; the full name remains
    # visible in the selection caption. Never truncate the identity itself.
    if identity.length() > 7:
        return identity
    # Keep one line and enough space for the large-text setting. The
    # caption always carries the full title, including long catalog names.
    var name: String = str(entry["title"])
    if name.length() > 18:
        name = name.left(16) + "…"
    return "%s · %s" % [identity, name]

func _filter_renovation_catalog(category: String) -> bool:
    if renovation_confirmation_active or renovation_catalog_ui == null or not renovation_catalog_ui.visible or not category in RenovationCatalog.CATEGORIES:
        return false
    _discard_renovation_qa_quote()
    renovation_category = category
    renovation_page = 0
    renovation_filtered_entries = _owned_renovation_entries(category) if renovation_owned_mode else RenovationCatalog.entries(category)
    for index in range(renovation_category_buttons.size()):
        var selected: bool = RenovationCatalog.CATEGORIES[index] == category
        var filter: Button = renovation_category_buttons[index]
        filter.set_pressed_no_signal(selected)
        # Mark selection in text, not only with focus or colour.
        filter.text = ("✓ " if selected else "") + str(RenovationCatalog.CATEGORIES[index]).to_upper()
    _refresh_renovation_catalog_page()
    renovation_category_buttons[RenovationCatalog.CATEGORIES.find(category)].grab_focus()
    return true

# Four large buttons per page keep the existing large-text and focus spacing.
# Filtering resets to the first page; page navigation never changes category.
func _renovation_page_count() -> int:
    return maxi(1, ceili(float(renovation_filtered_entries.size()) / float(RenovationCatalog.PAGE_SIZE)))

func _change_renovation_catalog_page(delta: int) -> bool:
    if renovation_confirmation_active or renovation_catalog_ui == null or not renovation_catalog_ui.visible or not delta in [-1, 1]:
        return false
    var next_page: int = renovation_page + delta
    if next_page < 0 or next_page >= _renovation_page_count():
        return false
    _discard_renovation_qa_quote()
    renovation_page = next_page
    _refresh_renovation_catalog_page()
    if not renovation_visible_entries.is_empty():
        renovation_item_buttons[0].grab_focus()
    return true

func _refresh_renovation_catalog_page() -> void:
    if renovation_confirmation_active:
        return
    renovation_visible_entries.clear()
    var start: int = renovation_page * RenovationCatalog.PAGE_SIZE
    for index in range(start, mini(start + RenovationCatalog.PAGE_SIZE, renovation_filtered_entries.size())):
        renovation_visible_entries.append(renovation_filtered_entries[index])
    renovation_prev_button.disabled = renovation_page == 0
    renovation_next_button.disabled = renovation_page + 1 >= _renovation_page_count()
    renovation_page_label.text = "%d / %d" % [renovation_page + 1, _renovation_page_count()]
    var keep_id: bool = false
    for index in range(renovation_item_buttons.size()):
        var item: Button = renovation_item_buttons[index]
        item.visible = index < renovation_visible_entries.size()
        item.disabled = not item.visible
        if item.visible:
            var entry: Dictionary = renovation_visible_entries[index]
            item.text = _renovation_entry_label(entry)
            item.tooltip_text = ""
            if _renovation_entry_key(entry) == renovation_selected_id:
                keep_id = true
    var count: int = renovation_filtered_entries.size()
    if renovation_owned_mode:
        renovation_catalog_status.text = "%d owned · %s\n\nInspect your own items.\nNo buying, selling or placement." % [count, renovation_category.capitalize()]
    if not keep_id:
        renovation_selected_id = ""
        if not renovation_visible_entries.is_empty():
            _select_renovation_index(0)
        else:
            _clear_renovation_preview()
            renovation_preview_caption.text = "No owned decorations yet." if renovation_owned_mode and renovation_category == "all" else ("No owned items in this category." if renovation_owned_mode else "No items in this category.")
            renovation_rotate_button.disabled = true
            renovation_reset_button.disabled = true
    _sync_renovation_purchase_status()
    _sync_renovation_selection()
    _focus_menu_controls(renovation_catalog_ui, "", true)

func _sync_renovation_selection() -> void:
    for index in range(renovation_visible_entries.size()):
        var entry: Dictionary = renovation_visible_entries[index]
        renovation_item_buttons[index].text = ("✓ " if _renovation_entry_key(entry) == renovation_selected_id else "") + _renovation_entry_label(entry)

func _select_renovation_index(index: int) -> bool:
    if renovation_confirmation_active or renovation_catalog_ui == null or not renovation_catalog_ui.visible or index < 0 or index >= renovation_visible_entries.size():
        return false
    var entry: Dictionary = renovation_visible_entries[index]
    var key: String = _renovation_entry_key(entry)
    if renovation_selected_id == key and is_instance_valid(renovation_preview_viewport):
        return true
    _discard_renovation_qa_quote()
    renovation_selected_id = key
    var ok: bool = _build_renovation_preview(entry)
    if entry.has("owned_instance_id"):
        renovation_preview_caption.text = "%s\nInstance #%d\nOwned · In storage · %s" % [entry["title"], int(entry["owned_instance_id"]), "Preview only" if ok else "Preview unavailable"]
    else:
        renovation_preview_caption.text = "%s\n%s · %s\nKenney · CC0 1.0 · %s" % [entry["title"], str(entry["category"]).capitalize(), entry["surface"], "Preview only" if ok else "Preview unavailable"]
    renovation_rotate_button.disabled = not ok
    renovation_reset_button.disabled = not ok
    _sync_renovation_purchase_status()
    _sync_renovation_selection()
    _focus_menu_controls(renovation_catalog_ui, "", true)
    if spoken_ui:
        _speak_short(renovation_preview_caption.text, false)
    return ok

# An isolated render-only viewport, created on demand and freed on selection
# change or close. No physics bodies, shop camera changes, or persistent state.
func _clear_renovation_preview() -> void:
    if renovation_preview_image != null:
        renovation_preview_image.texture = null
    if is_instance_valid(renovation_preview_viewport):
        renovation_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
        renovation_preview_viewport.free()
    renovation_preview_viewport = null
    renovation_preview_pivot = null
    renovation_turns = 0
    if renovation_angle_label != null:
        renovation_angle_label.text = "View: 0°"

# Use material-bearing, preview-only mesh resources rather than short-lived
# per-instance surface overrides. The registered GLBs and world furnishings
# are untouched. Cache keys are limited to the three colored catalogue IDs.
# Holding the meshes also holds their material RIDs while old instances exit.
func _apply_renovation_preview_palette(anchor: Node3D, entry: Dictionary) -> bool:
    var palette: Array = entry["palette"]
    if palette.is_empty():
        return true
    var id: String = str(entry["id"])
    if not id in ["DeskLamp", "EntryPlantStand", "EntryPlant"]:
        return false
    var meshes := anchor.find_children("*", "MeshInstance3D", true, false)
    if meshes.size() != 1 or palette.size() != 2:
        return false
    var visual: MeshInstance3D = meshes[0] as MeshInstance3D
    var source_mesh: ArrayMesh = visual.mesh as ArrayMesh
    if source_mesh == null or source_mesh.get_surface_count() != palette.size():
        return false
    var preview_mesh: ArrayMesh = renovation_preview_mesh_cache.get(id) as ArrayMesh
    if preview_mesh == null:
        preview_mesh = source_mesh.duplicate() as ArrayMesh
        if preview_mesh == null or preview_mesh == source_mesh:
            return false
        for surface in range(palette.size()):
            var source: StandardMaterial3D = source_mesh.surface_get_material(surface) as StandardMaterial3D
            if source == null:
                return false
            var local: StandardMaterial3D = _decor_profile_material(source, Color(str(palette[surface])))
            if local == null:
                return false
            preview_mesh.surface_set_material(surface, local)
        renovation_preview_mesh_cache[id] = preview_mesh
    visual.mesh = preview_mesh
    return true

# MAT-D01: transient scene instances reuse the bounded, material-bearing
# catalogue mesh cache. Keep the resource alive across removal/rotation;
# the three fixed furnishings still have their original local overrides.
# No imported mesh or cached finish is ever edited by a staged instance.
func _apply_decor_staged_palette(anchor: Node3D, id: String) -> bool:
    if not is_instance_valid(anchor):
        return false
    var entry: Dictionary = RenovationCatalog.lookup(id)
    return not entry.is_empty() and _apply_renovation_preview_palette(anchor, entry)

func _build_renovation_preview(entry: Dictionary) -> bool:
    _clear_renovation_preview()
    var packed: PackedScene = load(str(entry["asset"])) as PackedScene
    if packed == null:
        return false
    var anchor := Node3D.new()
    var model: Node3D = packed.instantiate() as Node3D
    if model == null:
        anchor.free()
        return false
    anchor.add_child(model)
    var bounds: AABB = _preview_mesh_bounds(anchor, Transform3D.IDENTITY)
    var extent: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
    if extent <= 0.001 or _stock_visual_has_collision(anchor) or not anchor.find_children("*", "Light3D", true, false).is_empty():
        anchor.free()
        return false
    if not _apply_renovation_preview_palette(anchor, entry):
        anchor.free()
        return false
    var factor: float = 1.75 / extent
    anchor.scale = Vector3.ONE * factor
    anchor.position = -bounds.get_center() * factor
    var viewport := SubViewport.new()
    viewport.name = "RenovationPreview"
    viewport.size = Vector2i(588, 330)
    viewport.own_world_3d = true
    viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
    viewport.gui_disable_input = true
    renovation_catalog_ui.add_child(viewport)
    renovation_preview_viewport = viewport
    var environment := WorldEnvironment.new()
    var ambient := Environment.new()
    ambient.background_mode = Environment.BG_COLOR
    ambient.background_color = Color("d5cbbc")
    ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    ambient.ambient_light_color = Color("fff4e0")
    ambient.ambient_light_energy = 0.65
    environment.environment = ambient
    viewport.add_child(environment)
    var key := DirectionalLight3D.new()
    key.rotation_degrees = Vector3(-50, -35, 0)
    key.light_energy = 0.80
    key.shadow_enabled = false
    viewport.add_child(key)
    var camera_preview := Camera3D.new()
    camera_preview.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera_preview.size = 2.8
    camera_preview.position = Vector3(3.0, 2.0, 3.0)
    viewport.add_child(camera_preview)
    camera_preview.look_at(Vector3.ZERO, Vector3.UP)
    camera_preview.make_current()
    renovation_preview_pivot = Node3D.new()
    renovation_preview_pivot.name = "PreviewModel"
    viewport.add_child(renovation_preview_pivot)
    renovation_preview_pivot.add_child(anchor)
    renovation_preview_image.texture = viewport.get_texture()
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    return true

func _rotate_renovation_preview() -> void:
    if renovation_confirmation_active or renovation_catalog_ui == null or not renovation_catalog_ui.visible or not is_instance_valid(renovation_preview_pivot) or not is_instance_valid(renovation_preview_viewport):
        return
    renovation_turns = (renovation_turns + 1) % 4
    _sync_renovation_rotation()

func _reset_renovation_preview() -> void:
    if renovation_confirmation_active or renovation_catalog_ui == null or not renovation_catalog_ui.visible or not is_instance_valid(renovation_preview_pivot) or not is_instance_valid(renovation_preview_viewport):
        return
    renovation_turns = 0
    _sync_renovation_rotation()

func _sync_renovation_rotation() -> void:
    renovation_preview_pivot.rotation.y = float(renovation_turns) * PI / 2.0
    renovation_angle_label.text = "View: %d°" % (renovation_turns * 90)
    renovation_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _update_relaxed_button() -> void:
    if relaxed_button != null:
        relaxed_button.text = "RELAXED DAY: " + ("ON" if relaxed_mode else "OFF")

func _toggle_relaxed_mode() -> void:
    relaxed_mode = not relaxed_mode
    _update_relaxed_button()
    _save_audio_settings()
    if pause_status_label != null:
        pause_status_label.text = "No countdown · press N to end day." if relaxed_mode else "Standard day timer enabled."

func _open_healthy_play() -> void:
    if healthy_play != null:
        healthy_play.call("open_panel")

func _open_privacy_safety() -> void:
    if privacy_safety != null:
        privacy_safety.call("open_panel")

func _create_ledger_ui(parent: Node) -> void:
    ledger_ui = _panel(parent, Vector2(255, 76), Vector2(770, 565), Color(0.05, 0.12, 0.115, 0.98))
    _center_panel(ledger_ui)
    ledger_heading = _text(ledger_ui, Vector2(30, 18), Vector2(495, 53), UI_FONT_PAGE, Color("f4eee1"))
    ledger_heading.text = "BUSINESS LEDGER"
    _button(ledger_ui, "BACK TO DESK", Vector2(535, 20), Vector2(202, 41), _close_ledger, "navigation")
    ledger_text = _text(ledger_ui, Vector2(32, 88), Vector2(706, 405), 19, Color("eee8d8"))
    keepsake_album_tab = _button(ledger_ui, "OLD THINGS ALBUM", Vector2(32, 507), Vector2(250, 42), _toggle_keepsake_album)
    keepsake_album_picture = TextureRect.new()
    # Leave a wider reading lane for the full six-shopper memory, while
    # keeping the actual product illustration and original readable font.
    keepsake_album_picture.position = Vector2(32, 112)
    keepsake_album_picture.size = Vector2(208, 300)
    keepsake_album_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    keepsake_album_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    keepsake_album_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ledger_ui.add_child(keepsake_album_picture)
    # The story can grow as all six visitors acquire the same item. Keep
    # the navigation outside a clipped, independently scrollable reading area.
    keepsake_album_scroll = ScrollContainer.new()
    keepsake_album_scroll.position = Vector2(256, 92)
    keepsake_album_scroll.size = Vector2(482, 398)
    keepsake_album_scroll.focus_mode = Control.FOCUS_ALL
    keepsake_album_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    keepsake_album_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
    keepsake_album_scroll.clip_contents = true
    # Story text is already visible and available through explicit read-aloud.
    # Do not place a hover popup over this reading surface.
    keepsake_album_scroll.tooltip_text = ""
    ledger_ui.add_child(keepsake_album_scroll)
    keepsake_album_caption = _text(keepsake_album_scroll, Vector2.ZERO, Vector2(450, 0), 23, Color("eee8d8"))
    keepsake_album_caption.custom_minimum_size.x = 450.0
    keepsake_album_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    keepsake_album_prev = _button(ledger_ui, "PREVIOUS", Vector2(302, 507), Vector2(207, 42), _turn_keepsake_page.bind(-1))
    keepsake_album_next = _button(ledger_ui, "NEXT", Vector2(529, 507), Vector2(208, 42), _turn_keepsake_page.bind(1))
    notice_history_tab = _button(ledger_ui, "NOTICES", Vector2(302, 507), Vector2(207, 42), _toggle_notice_history)
    ledger_trend_button = _button(ledger_ui, "CASH FLOW", Vector2(529, 507), Vector2(208, 42), _toggle_ledger_trend)
    ledger_trend_button.tooltip_text = "View up to seven completed business days. Cash movement, not accounting profit."
    ledger_trend_chart = preload("res://scripts/ledger_cash_flow.gd").new() as Control
    ledger_trend_chart.position = Vector2(32, 88)
    ledger_trend_chart.size = Vector2(706, 405)
    ledger_ui.add_child(ledger_trend_chart)
    ledger_trend_chart.hide()
    ledger_stock_button = _button(ledger_ui, "STOCK", Vector2(302, 507), Vector2(207, 42), _toggle_ledger_stock)
    ledger_stock_button.tooltip_text = "Display capacity, including reserved carrying space."
    ledger_stock_chart = preload("res://scripts/ledger_display_stock.gd").new() as Control
    ledger_stock_chart.position = Vector2(32, 88)
    ledger_stock_chart.size = Vector2(706, 405)
    ledger_ui.add_child(ledger_stock_chart)
    ledger_stock_chart.hide()
    ledger_stock_button.hide()
    ledger_market_button = _button(ledger_ui, "MARKET", Vector2(32, 507), Vector2(250, 42), _toggle_ledger_market)
    ledger_market_button.tooltip_text = "Scheduled featured categories and actual featured sales in completed days."
    ledger_market_chart = preload("res://scripts/ledger_market.gd").new() as Control
    ledger_market_chart.position = Vector2(32, 88)
    ledger_market_chart.size = Vector2(706, 405)
    ledger_ui.add_child(ledger_market_chart)
    ledger_market_chart.hide()
    ledger_market_button.hide()
    ledger_customer_button = _button(ledger_ui, "SHOPPER", Vector2(392,507), Vector2(165,42), _toggle_ledger_customer)
    ledger_customer_button.tooltip_text = "Current shopper snapshot; does not advance or change their decision."
    ledger_customer_chart = preload("res://scripts/ledger_customer.gd").new() as Control
    ledger_customer_chart.position = Vector2(32,88)
    ledger_customer_chart.size = Vector2(706,405)
    ledger_ui.add_child(ledger_customer_chart)
    ledger_customer_chart.hide()
    ledger_customer_button.hide()
    ledger_memory_button = _button(ledger_ui, "MEMORY", Vector2(380,20), Vector2(145,41), _toggle_ledger_memory, "navigation")
    ledger_memory_button.tooltip_text = "Read the six shoppers' recorded visits, purchases and preferences."
    ledger_memory_button.hide()
    ledger_memory_panel = Control.new()
    ledger_memory_panel.position = Vector2(32,88)
    ledger_memory_panel.size = Vector2(706,405)
    ledger_memory_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ledger_memory_panel.clip_contents = true
    ledger_ui.add_child(ledger_memory_panel)
    for i in range(SHOPPER_NAMES.size()):
        for j in range(4):
            var lab: Label = _text(ledger_memory_panel, Vector2.ZERO, Vector2(300,31), 16 if j >= 2 else 17, Color("eee8d8"))
            lab.autowrap_mode = TextServer.AUTOWRAP_OFF
            lab.clip_text = true
            lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
            ledger_memory_labels.append(lab)
    _layout_ledger_memory()
    ledger_memory_panel.hide()
    ledger_day_button = _button(ledger_ui, "DAY", Vector2(380,20), Vector2(145,41), _toggle_ledger_day, "navigation")
    ledger_day_button.tooltip_text = "Read the current business day, clock and sales target."
    ledger_day_button.hide()
    ledger_day_panel = Control.new()
    ledger_day_panel.position = Vector2(32,88)
    ledger_day_panel.size = Vector2(706,405)
    ledger_day_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ledger_ui.add_child(ledger_day_panel)
    for i in range(7):
        var y: float = [0.0,44.0,100.0,184.0,268.0,310.0,352.0][i]
        var lab: Label = _text(ledger_day_panel, Vector2(0,y), Vector2(706,40), 20, Color("eee8d8"))
        lab.clip_text = true
        lab.autowrap_mode = TextServer.AUTOWRAP_OFF
        lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        ledger_day_labels.append(lab)
    for y in [149.0,233.0]:
        var bar := ProgressBar.new()
        bar.position = Vector2(0,y)
        bar.size = Vector2(706,16)
        bar.show_percentage = false
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        bar.focus_mode = Control.FOCUS_NONE
        bar.min_value = 0.0
        bar.max_value = 1.0
        bar.step = 0.0
        ledger_day_panel.add_child(bar)
        ledger_day_bars.append(bar)
    _style_ledger_day_bars()
    ledger_day_panel.hide()
    ledger_world_button = _button(ledger_ui, "WORLD", Vector2(380,20), Vector2(145,41), _toggle_ledger_world, "navigation")
    ledger_world_button.tooltip_text = "Current weather, daily event and supplier conditions."
    ledger_world_button.hide()
    ledger_world_panel = Control.new()
    ledger_world_panel.position = Vector2(32,88)
    ledger_world_panel.size = Vector2(706,405)
    ledger_world_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ledger_ui.add_child(ledger_world_panel)
    for i in range(9):
        var lab: Label = _text(ledger_world_panel, Vector2(0,float(i)*44.0), Vector2(706,40), 19, Color("eee8d8"))
        lab.autowrap_mode = TextServer.AUTOWRAP_OFF
        lab.clip_text = true
        lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        ledger_world_labels.append(lab)
    ledger_world_panel.hide()
    ledger_events_button = _button(ledger_ui, "EVENTS", Vector2(380,20), Vector2(145,41), _toggle_ledger_events, "navigation")
    ledger_events_button.tooltip_text = "Read optional resale incidents, storage and goodwill."
    ledger_events_button.hide()
    ledger_events_panel = Control.new()
    ledger_events_panel.position = Vector2(32,88)
    ledger_events_panel.size = Vector2(706,405)
    ledger_events_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ledger_ui.add_child(ledger_events_panel)
    for i in range(8):
        var y: float = 352.0 if i == 7 else float(i)*40.0
        var h: float = 104.0 if i == 6 else 40.0
        var lab: Label = _text(ledger_events_panel, Vector2(0,y), Vector2(706,h), 18 if i == 6 else 19, Color("eee8d8"))
        lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if i == 6 else TextServer.AUTOWRAP_OFF
        lab.clip_text = i != 6
        lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP if i == 6 else VERTICAL_ALIGNMENT_CENTER
        ledger_events_labels.append(lab)
    ledger_events_panel.hide()
    ledger_product_button=_button(ledger_ui,"PRODUCTS",Vector2(215,20),Vector2(155,41),_toggle_ledger_products,"navigation")
    ledger_product_button.tooltip_text="Review recorded demand and inventory age for each product."
    ledger_product_button.hide()
    ledger_product_panel=Control.new()
    ledger_product_panel.position=Vector2(32,88)
    ledger_product_panel.size=Vector2(706,350)
    ledger_product_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ledger_product_panel.clip_contents=true
    ledger_ui.add_child(ledger_product_panel)
    for i in range(8):
        var lab: Label=_text(ledger_product_panel,Vector2(0,i*42),Vector2(706,40),20 if i==0 else 18,Color("eee8d8"))
        lab.autowrap_mode=TextServer.AUTOWRAP_OFF
        lab.clip_text=true
        lab.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        ledger_product_labels.append(lab)
    ledger_product_panel.hide()
    ledger_product_prev=_button(ledger_ui,"PREVIOUS ITEM",Vector2(32,449),Vector2(250,40),_turn_ledger_product.bind(-1),"navigation")
    ledger_product_next=_button(ledger_ui,"NEXT ITEM",Vector2(488,449),Vector2(250,40),_turn_ledger_product.bind(1),"navigation")
    ledger_product_priority=_button(ledger_ui,"PRIORITY",Vector2(294,449),Vector2(182,40),_jump_ledger_priority,"navigation")
    ledger_product_priority.tooltip_text="Review actionable empty displays with recorded missing requests. Owned stock first; not a demand forecast."
    ledger_product_priority.hide()
    ledger_product_prev.hide()
    ledger_product_next.hide()
    ui_vfx.call("configure_accent", ledger_ui, "paper", Vector2(32, 420), Vector2(208, 64))
    ui_vfx.call("configure_accent", ledger_ui, "album_fade", Vector2(32, 96), Vector2(208, 8))
    ui_vfx.call("configure_accent", ledger_ui, "ledger_bookmark", Vector2(13, 88), Vector2(8, 52))
    _refresh_keepsake_album()
    ledger_ui.visible = false

func _open_ledger() -> void:
    if not playing or report_ui.visible or paused:
        return
    var was_visible: bool = ledger_ui.is_visible_in_tree()
    desk_ui.visible = false
    ledger_ui.visible = true
    _request_ui_cue("transition")
    keepsake_album_mode = false
    notice_history_mode = false
    ledger_trend_mode = false
    ledger_stock_mode = false
    ledger_market_mode = false
    ledger_customer_mode = false
    ledger_memory_mode = false
    ledger_day_mode = false
    ledger_world_mode = false
    ledger_events_mode = false
    ledger_product_mode=false
    _refresh_keepsake_album()
    _refresh_ledger()
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(ledger_ui)
    if not was_visible and ui_vfx != null and _active_alternate_menu() == ledger_ui:
        ui_vfx.call("play_accent", "ledger_bookmark")

func _close_ledger() -> void:
    ledger_ui.visible = false
    _request_ui_cue("cancel")
    if playing and not paused:
        desk_ui.visible = true
        _refresh_ui()
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if playing and not paused:
        _focus_menu_controls(desk_ui)

func _toggle_ledger_trend() -> void:
    if not ledger_ui.is_visible_in_tree() or keepsake_album_mode or notice_history_mode:
        return
    ledger_trend_mode = not ledger_trend_mode
    ledger_stock_mode = false
    ledger_market_mode = false
    ledger_customer_mode = false
    ledger_memory_mode = false
    ledger_day_mode = false
    ledger_world_mode = false
    ledger_events_mode = false
    ledger_product_mode=false
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui, ledger_trend_button.text, true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _toggle_ledger_stock() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or keepsake_album_mode or notice_history_mode:
        return
    ledger_stock_mode = not ledger_stock_mode
    ledger_market_mode = false
    ledger_customer_mode = false
    ledger_memory_mode = false
    ledger_day_mode = false
    ledger_world_mode = false
    ledger_events_mode = false
    ledger_product_mode=false
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui, ledger_stock_button.text, true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _toggle_ledger_market() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or keepsake_album_mode or notice_history_mode:
        return
    ledger_market_mode = not ledger_market_mode
    ledger_stock_mode = false
    ledger_customer_mode = false
    ledger_memory_mode = false
    ledger_day_mode = false
    ledger_world_mode = false
    ledger_events_mode = false
    ledger_product_mode=false
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui, ledger_market_button.text, true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _toggle_ledger_customer() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or keepsake_album_mode or notice_history_mode:
        return
    ledger_customer_mode = not ledger_customer_mode
    ledger_memory_mode = false
    ledger_day_mode = false
    ledger_world_mode = false
    ledger_events_mode = false
    ledger_product_mode=false
    ledger_stock_mode = false
    ledger_market_mode = false
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui, ledger_customer_button.text, true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _toggle_ledger_events() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or not ledger_stock_mode:
        return
    ledger_events_mode = not ledger_events_mode
    ledger_product_mode=false
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui,ledger_events_button.text,true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _toggle_ledger_products() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or not ledger_stock_mode:
        return
    ledger_product_mode=not ledger_product_mode
    ledger_events_mode=false
    if ledger_product_mode:
        ledger_product_index=0
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui,ledger_product_button.text,true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _turn_ledger_product(delta: int) -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_product_mode or not ledger_stock_mode or not ledger_trend_mode:
        return
    ledger_product_index=posmod(ledger_product_index+delta,PRODUCTS.size())
    _refresh_ledger_products()
    if spoken_ui:
        _speak_short(ledger_text.text)

# Prior closed days are separate from today's partial day. Legacy days
# without item records are excluded rather than assigned invented zeros.
func _product_analytics_snapshot(sku: int) -> Dictionary:
    if sku<0 or sku>=PRODUCTS.size():
        return {}
    var key: String=str(sku)
    var observed: Dictionary=_decode_product_demand(day_product_demand)
    var today: Dictionary=observed.get(key,{})
    var totals: Dictionary={"sold":0,"missing":0,"expensive":0}
    var coverage: int=0
    var window: int=mini(7,daily_history.size())
    for i in range(daily_history.size()-window,daily_history.size()):
        var record: Dictionary=daily_history[i]
        if not record.has("product_demand") or not record["product_demand"] is Dictionary:
            continue
        coverage+=1
        var history: Dictionary=_decode_product_demand(record["product_demand"])
        var counts: Dictionary=history.get(key,{})
        for outcome in totals.keys():
            totals[outcome]+=int(counts.get(outcome,0))
    var dates: Array=_acquired_sequence(acquired_shelf,sku,stock[sku])
    dates.append_array(_acquired_sequence(acquired_reserve,sku,backroom_stock[sku]))
    if carrying==sku:
        dates.append(held_acquired_day)
    var oldest: int=-1
    var unknown: int=0
    for value in dates:
        if _valid_acquired_day(value):
            oldest=maxi(oldest,day-int(value))
        else:
            unknown+=1
    return {"sku":sku,"name":str(PRODUCTS[sku]["name"]),"display":stock[sku],"reserve":backroom_stock[sku],
        "held":1 if carrying==sku else 0,"today":today,"history":totals,"coverage":coverage,"window":window,
        "oldest":oldest,"unknown":unknown,"total_units":dates.size()}

# Eligibility mirrors the actual inventory actions. An already owned unit
# takes precedence over a new purchase; never suggest buying duplicate reserve.
func _product_restock_action(sku: int) -> String:
    if sku<0 or sku>=PRODUCTS.size() or stock[sku]>0:
        return "none"
    if _shelf_inventory_count(_product_shelf(sku))>=SHELF_CAPACITY:
        return "full"
    if carrying==sku:
        return "place"
    if carrying>=0:
        return "carrying"
    if backroom_stock[sku]>0:
        if tutorial_active or control_practice_stage>0:
            return "guide"
        return "refill" if _delivery_space(sku)>0 else "full"
    var block: String=_catalogue_buy_block(sku)
    return "buy" if block.is_empty() else block

func _product_recommendation(snap: Dictionary) -> String:
    if snap.is_empty():
        return "No product record."
    var today: Dictionary=snap["today"]
    var past: Dictionary=snap["history"]
    var missing: int=int(today.get("missing",0))+int(past.get("missing",0))
    var expensive: int=int(today.get("expensive",0))+int(past.get("expensive",0))
    if int(snap["display"])==0 and missing>0:
        match _product_restock_action(int(snap["sku"])):
            "place": return "Review: place the item in hand."
            "refill": return "Review: refill from paid reserve."
            "buy": return "Review: supplier purchase available."
            "full": return "Review: display full; make room first."
            "carrying": return "Review: place or store held goods first."
            "guide": return "Review: finish the opening guide first."
            "locked": return "Review: product tier still locked."
            "cash": return "Review: funds insufficient for purchase."
            "supply": return "Review: supplier unavailable today."
            _: return "Review: missing demand; no restock now."
    if int(snap["display"])>0 and expensive>0:
        if consignment_stock[int(snap["sku"])]>0:
            return "Review price; keep supplier minimum."
        return "Review price; shoppers exceeded budget."
    if int(snap["oldest"])>=3:
        return "Review stock age; demand is not guaranteed."
    return "Recorded outcomes only; not a demand forecast."

# Scan once on request, not per rendered frame. Only actual missing
# outcomes count; historical sales or old stock alone do not imply demand.
func _restock_priority_sku() -> int:
    var missing: Dictionary={}
    var sources: Array=[day_product_demand]
    var window: int=mini(7,daily_history.size())
    for i in range(daily_history.size()-window,daily_history.size()):
        var record: Dictionary=daily_history[i]
        if record.has("product_demand"):
            sources.append(record["product_demand"])
    for raw in sources:
        var observed: Dictionary=_decode_product_demand(raw)
        for key in observed.keys():
            var entry: Dictionary=observed[key]
            missing[key]=int(missing.get(key,0))+int(entry.get("missing",0))
    var selected: int=-1
    var best_group: int=-1
    var best_count: int=0
    for sku in range(PRODUCTS.size()):
        var count: int=int(missing.get(str(sku),0))
        if count<=0:
            continue
        var action: String=_product_restock_action(sku)
        var group: int=1 if action in ["place","refill"] else (0 if action=="buy" else -1)
        if group<0:
            continue
        if group>best_group or (group==best_group and count>best_count):
            selected=sku
            best_group=group
            best_count=count
    return selected

func _jump_ledger_priority() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or not ledger_stock_mode or not ledger_product_mode:
        return
    var selected: int=_restock_priority_sku()
    if selected>=0:
        ledger_product_index=selected
    _refresh_ledger_products(selected<0)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _layout_ledger_products() -> void:
    for i in range(ledger_product_labels.size()):
        ledger_product_labels[i].position=Vector2(0,i*42)
        ledger_product_labels[i].set_size(Vector2(706,40))

func _refresh_ledger_products(no_priority: bool=false) -> void:
    var snap: Dictionary=_product_analytics_snapshot(ledger_product_index)
    if snap.is_empty() or ledger_product_labels.size()!=8:
        return
    var today: Dictionary=snap["today"]
    var past: Dictionary=snap["history"]
    ledger_product_labels[0].text="%d / %d  |  %s" % [ledger_product_index+1,PRODUCTS.size(),snap["name"]]
    ledger_product_labels[1].text="Display %d  |  Reserve %d  |  In hand %d" % [snap["display"],snap["reserve"],snap["held"]]
    ledger_product_labels[2].text="Today recorded: sold %d | missing %d | over budget %d" % [today.get("sold",0),today.get("missing",0),today.get("expensive",0)]
    ledger_product_labels[3].text="Closed-day records: %d of %d recent days" % [snap["coverage"],snap["window"]]
    ledger_product_labels[4].text="Recorded: sold %d | missing %d | over budget %d" % [past["sold"],past["missing"],past["expensive"]] if int(snap["coverage"])>0 else "No item-level closed-day records."
    ledger_product_labels[5].text="Oldest known holding: %d days" % snap["oldest"] if int(snap["oldest"])>=0 else "No known acquisition date."
    ledger_product_labels[6].text="Unknown dates: %d of %d units" % [snap["unknown"],snap["total_units"]]
    ledger_product_labels[7].text="No actionable restock priority." if no_priority else _product_recommendation(snap)
    var spoken: PackedStringArray=[]
    for lab in ledger_product_labels:
        spoken.append(lab.text)
    ledger_text.text=". ".join(spoken)
    _layout_ledger_products()

# Avoid a per-label clip region when the full single-line text safely fits.
# Overflow retains the previous clipping behaviour. Re-evaluate with the
# actual active font and size, including large text and alternate fonts.
# The enclosing panel and every label's existing text remain intact.
func _layout_ledger_single_line(lab: Label, at: Vector2, extent: Vector2) -> void:
    var font: Font=lab.get_theme_font("font")
    var font_size: int=lab.get_theme_font_size("font_size")
    var needs_clip: bool=true
    if font!=null and lab.autowrap_mode==TextServer.AUTOWRAP_OFF and not lab.text.contains("\n"):
        var measured: float=font.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
        # Leave a small margin for font shaping and theme outlines.
        needs_clip=measured+4.0>extent.x
    if lab.clip_text!=needs_clip:
        lab.clip_text=needs_clip
    if lab.position!=at:
        lab.position=at
    if lab.size!=extent:
        lab.set_size(extent)

func _layout_ledger_events() -> void:
    for i in range(ledger_events_labels.size()):
        var lab: Label = ledger_events_labels[i]
        var at:=Vector2(0,352.0 if i == 7 else float(i)*40.0)
        var extent:=Vector2(706,104 if i == 6 else 40)
        if i==6:
            # The existing wrapped outcome text is deliberately unchanged.
            if lab.position!=at:
                lab.position=at
            if lab.size!=extent:
                lab.set_size(extent)
        else:
            _layout_ledger_single_line(lab,at,extent)

func _refresh_ledger_events() -> void:
    if secondhand_events == null:
        return
    var snap: Dictionary = secondhand_events.call("overview_snapshot")
    ledger_events_labels[0].text = "Today's incident: " + str(snap["incident"])
    ledger_events_labels[1].text = "Status: " + str(snap["status"])
    ledger_events_labels[2].text = "Available decision: " + str(snap["next"])
    ledger_events_labels[3].text = "Backroom storage: %d / %d boxes" % [snap["boxes"],snap["box_limit"]]
    ledger_events_labels[4].text = "Neighbour goodwill: %d / %d" % [snap["goodwill"],snap["goodwill_limit"]]
    var change: int = roundi((float(snap["arrival_factor"])-1.0)*100.0)
    ledger_events_labels[5].text = "Goodwill: normal visitor intervals" if change == 0 else "Goodwill: visitor interval %+d%%" % change
    var result_text: String = str(snap["outcome"])
    ledger_events_labels[6].text = ("Save pending. " if snap["save_pending"] else "") + ("No decision result recorded today." if result_text.is_empty() else "Latest result: " + result_text)
    ledger_events_labels[7].text = "Return to desk and choose SORT to act." if snap["available"] else "No optional decision available now."
    var spoken: PackedStringArray = []
    for lab in ledger_events_labels:
        spoken.append(lab.text)
    ledger_text.text = ". ".join(spoken)
    _layout_ledger_events()

func _toggle_ledger_world() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or not ledger_market_mode:
        return
    ledger_world_mode = not ledger_world_mode
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui,ledger_world_button.text,true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _world_overview_snapshot() -> Dictionary:
    var offers: int = 0
    var units: int = 0
    for i in range(SHELF_POINTS.size(),PRODUCTS.size()):
        if total_sales >= int(PRODUCTS[i]["unlock"]) and _supplier_available(i):
            offers += 1
            units += supplier_remaining[i]
    var known_event: String = day_event_id if day_event_id in DAY_EVENT_IDS else "none"
    return {"day":day, "event":known_event, "rain":known_event == "rain",
        "arrival_factor":_day_visitor_interval_factor(), "quota_delta":_day_uncommon_quota_delta(),
        "offers":offers,"units":units,"visitors":day_visitors}

func _layout_ledger_world() -> void:
    for lab in ledger_world_labels:
        lab.set_size(Vector2(706,40))

func _refresh_ledger_world() -> void:
    var snap: Dictionary = _world_overview_snapshot()
    var event_names: Dictionary = {"none":"Quiet shop day","rain":"Rainy weather","delivery_delay":"Delayed delivery","neighbour_tip":"Neighbour referral","donation_day":"Community clear-out"}
    ledger_world_labels[0].text = "DAY %d | Weather: %s" % [snap["day"],"Rain" if snap["rain"] else "No rain"]
    ledger_world_labels[1].text = "Event: " + str(event_names[snap["event"]])
    var factor: float = float(snap["arrival_factor"])
    var change: int = roundi((factor-1.0)*100.0)
    ledger_world_labels[2].text = "Day event: normal visitor intervals" if change == 0 else "Day event: visitor interval %+d%%" % change
    ledger_world_labels[3].text = "Actual visitors today: %d" % snap["visitors"]
    var delta: int = int(snap["quota_delta"])
    ledger_world_labels[4].text = "Uncommon daily quota: unchanged" if delta == 0 else "Uncommon daily quota: %+d per item" % delta
    ledger_world_labels[5].text = "Unlocked uncommon supplier offers: %d" % snap["offers"]
    ledger_world_labels[6].text = "Units left in those offers: %d" % snap["units"]
    ledger_world_labels[7].text = "Rotation and unlock rules still apply."
    ledger_world_labels[8].text = "Intervals are not a guaranteed visitor count."
    var spoken: PackedStringArray = []
    for lab in ledger_world_labels:
        spoken.append(lab.text)
    ledger_text.text = ". ".join(spoken)
    _layout_ledger_world()

func _toggle_ledger_day() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or ledger_customer_mode or ledger_stock_mode or ledger_market_mode or keepsake_album_mode or notice_history_mode:
        return
    ledger_day_mode = not ledger_day_mode
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui, ledger_day_button.text, true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _day_overview_snapshot() -> Dictionary:
    var duration: float = DAY_SECONDS
    var elapsed: float = clampf(day_clock, 0.0, duration)
    var target: int = _daily_sales_target()
    return {"day":day, "relaxed":relaxed_mode, "elapsed":elapsed, "duration":duration,
        "remaining":ceili(duration-elapsed), "clock_fraction":elapsed/duration,
        "sales":day_sales, "target":target, "goal_fraction":clampf(float(day_sales)/float(target),0.0,1.0),
        "goal_awarded":day_goal_awarded, "visitors":day_visitors,
        "missing":day_no_stock, "over_budget":day_over_budget,
        "featured":str(CATEGORY_NAMES[_featured_category()])}

func _style_ledger_day_bars() -> void:
    for bar in ledger_day_bars:
        var track := StyleBoxFlat.new()
        track.bg_color = Color("202c28") if not high_contrast else Color.BLACK
        track.border_color = Color("cbb99f") if not high_contrast else Color.WHITE
        track.set_border_width_all(1)
        track.set_corner_radius_all(3)
        var fill := StyleBoxFlat.new()
        fill.bg_color = Color("a7c6a2") if not high_contrast else Color.WHITE
        fill.set_corner_radius_all(3)
        bar.add_theme_stylebox_override("background",track)
        bar.add_theme_stylebox_override("fill",fill)

func _layout_ledger_day() -> void:
    if ledger_day_panel == null:
        return
    for lab in ledger_day_labels:
        lab.set_size(Vector2(706,40))
    _style_ledger_day_bars()

func _refresh_ledger_day() -> void:
    var snap: Dictionary = _day_overview_snapshot()
    ledger_day_labels[0].text = "DAY %d | Shop open" % snap["day"]
    ledger_day_labels[1].text = "Trading paused while reading this ledger."
    ledger_day_labels[2].text = "Relaxed day: close manually" if snap["relaxed"] else "Trading time left: %d seconds" % snap["remaining"]
    ledger_day_bars[0].visible = not bool(snap["relaxed"])
    ledger_day_bars[0].set_value_no_signal(float(snap["clock_fraction"]))
    ledger_day_labels[3].text = "Daily goal: %d / %d sales" % [snap["sales"],snap["target"]]
    ledger_day_bars[1].set_value_no_signal(float(snap["goal_fraction"]))
    ledger_day_labels[4].text = "Goal reward recorded" if snap["goal_awarded"] else ("Goal reached; reward at close" if snap["sales"] >= snap["target"] else "Goal in progress")
    ledger_day_labels[5].text = "Visits: %d | Missing: %d | Over budget: %d" % [snap["visitors"],snap["missing"],snap["over_budget"]]
    ledger_day_labels[6].text = "Today's feature: " + str(snap["featured"])
    var spoken: PackedStringArray = []
    for lab in ledger_day_labels:
        spoken.append(lab.text)
    ledger_text.text = ". ".join(spoken)

func _toggle_ledger_memory() -> void:
    if not ledger_ui.is_visible_in_tree() or not ledger_trend_mode or not ledger_customer_mode:
        return
    ledger_memory_mode = not ledger_memory_mode
    _refresh_keepsake_album()
    _refresh_ledger()
    _focus_menu_controls(ledger_ui, ledger_memory_button.text, true)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _customer_memory_snapshot() -> Array[Dictionary]:
    var rows: Array[Dictionary] = []
    for i in range(SHOPPER_NAMES.size()):
        var last: int = customer_last_purchase[i]
        var pref: int = customer_favourite_categories[i]
        rows.append({
            "name": str(SHOPPER_NAMES[i]),
            "visits": customer_visit_counts[i],
            "purchases": customer_purchase_counts[i],
            "preference": str(CATEGORY_NAMES[pref]) if pref >= 0 and pref < CATEGORY_NAMES.size() else "Not recorded",
            "last_item": str(PRODUCTS[last]["name"]) if last >= 0 and last < PRODUCTS.size() else "Not recorded",
            "has_purchase": last >= 0 and last < PRODUCTS.size(),
            "helped": last >= 0 and last < PRODUCTS.size() and customer_last_purchase_helped[i]
        })
    return rows

func _layout_ledger_memory() -> void:
    if ledger_memory_panel == null:
        return
    for i in range(SHOPPER_NAMES.size()):
        var y: float = float(i) * 66.0
        var base: int = i * 4
        _layout_ledger_single_line(ledger_memory_labels[base],Vector2(0,y),Vector2(405,31))
        _layout_ledger_single_line(ledger_memory_labels[base+1],Vector2(410,y),Vector2(296,31))
        _layout_ledger_single_line(ledger_memory_labels[base+2],Vector2(0,y+32),Vector2(317,31))
        _layout_ledger_single_line(ledger_memory_labels[base+3],Vector2(322,y+32),Vector2(384,31))

func _refresh_ledger_memory() -> void:
    var rows: Array[Dictionary] = _customer_memory_snapshot()
    var summary: PackedStringArray = []
    for i in range(rows.size()):
        var row: Dictionary = rows[i]
        var base: int = i * 4
        var assistance: String = "No recorded buy"
        if row["has_purchase"]:
            assistance = "Helped last buy" if row["helped"] else "Last buy: no help"
        ledger_memory_labels[base].text = "%s | %d visits | %d buys" % [row["name"], row["visits"], row["purchases"]]
        ledger_memory_labels[base+1].text = assistance
        ledger_memory_labels[base+2].text = "Preference: " + str(row["preference"])
        ledger_memory_labels[base+3].text = "Last item: " + str(row["last_item"])
        for j in range(4):
            summary.append(ledger_memory_labels[base+j].text)
    ledger_text.text = ". ".join(summary)
    _layout_ledger_memory()

func _layout_ledger_analytics_buttons() -> void:
    if ledger_customer_button == null:
        return
    if ledger_trend_mode:
        var buttons: Array[Button] = [ledger_market_button, ledger_stock_button, ledger_customer_button, ledger_trend_button]
        for i in range(buttons.size()):
            var b: Button = buttons[i]
            b.position = Vector2(32.0 + float(i) * 180.0,507)
            b.custom_minimum_size = Vector2(165,42)
            b.set_size(Vector2(165,42))
            b.pivot_offset = b.size * 0.5
    else:
        ledger_trend_button.position = Vector2(529,507)
        ledger_trend_button.custom_minimum_size = Vector2(208,42)
        ledger_trend_button.set_size(Vector2(208,42))
        ledger_trend_button.pivot_offset = ledger_trend_button.size * 0.5

# Read-only advice based on existing stock and transaction guards. Never
# procure, reprice, change a shopper's budget or advance their visit here.
func _retail_request_advice(sku: int, status: String) -> String:
    if status=="selection_missing":
        return "Selected unit lost. Await checkout result."
    if status=="supplier_minimum":
        return "Review price above supplier cost."
    if stock[sku]>0:
        if status=="over_budget":
            if consignment_stock[sku]>0 and customer_budget<=int(PRODUCTS[sku]["cost"]):
                return "Budget below consignment minimum."
            return "Review price or offer a suitable alternative."
        return ""
    if _shelf_inventory_count(_product_shelf(sku))>=SHELF_CAPACITY:
        return "Display full. Make room before restocking."
    if carrying==sku:
        return "Requested item in hand. Place on display."
    if carrying>=0:
        return "Place or store held item first."
    if backroom_stock[sku]>0 and not tutorial_active and control_practice_stage==0:
        var record: int=int(_condition_sequence(condition_reserve,sku,backroom_stock[sku])[0])
        var price: int=_condition_asking_price(sku,record)
        return "Reserve: %d. Refill; review price." % backroom_stock[sku] if price>customer_budget else "Reserve: %d. Refill from backroom." % backroom_stock[sku]
    if str(_catalogue_buy_block(sku)).is_empty():
        return "Supplier available. Buy and stock if desired."
    if _find_customer_alternative()>=0:
        return "Affordable alternative available."
    return "No immediate restock. Review supplier."

func _customer_insight_snapshot() -> Dictionary:
    if not is_instance_valid(customer) or customer_phase == "idle":
        return {"active":false}
    var shopper_name: String = str(SHOPPER_NAMES[last_customer_appearance]) if last_customer_appearance >= 0 and last_customer_appearance < SHOPPER_NAMES.size() else "A shopper"
    var result: Dictionary = {"active":true, "name":shopper_name, "phase":customer_phase}
    if customer_target < 0 or customer_target >= PRODUCTS.size():
        return result
    result["item"] = str(PRODUCTS[customer_target]["name"])
    # The reaction state can follow a failed checkout; exit can follow either outcome.
    # Do not infer a sale from these states, or treat post-checkout stock as a refusal.
    if customer_phase in ["paid_reaction","decline","exit"]:
        result["condition"] = str(customer.get_meta("visit_outcome_text","Visit ending. Check the shop ledger for completed sales."))
        return result
    result["budget"] = customer_budget
    result["price"] = _customer_asking_price()
    result["stock"] = stock[customer_target]
    if customer_agreed_price >= 0:
        result["quote"] = _customer_checkout_price()
    var effective_price: int = _customer_checkout_price()
    var status: String = str(_checkout_assessment().get("status","invalid")) if bool(customer.get_meta("checkout_selection_started",false)) else ("out_of_stock" if stock[customer_target]<=0 else ("over_budget" if effective_price>customer_budget else "ready"))
    if status=="out_of_stock":
        result["condition"] = "Requested item is out of stock."
    elif status=="selection_missing":
        result.erase("price")
        result.erase("quote")
        result["condition"] = "Selected item is no longer available."
    elif status=="supplier_minimum":
        result["condition"] = "Price is below supplier settlement minimum."
    elif status=="over_budget":
        result["condition"] = "Current checkout price exceeds budget."
    else:
        result["condition"] = "In stock and within budget; purchase not guaranteed."
    result["reserve"] = backroom_stock[customer_target]
    if customer_phase == "negotiating" and customer_bargain_offer >= 0:
        result["assistance"] = "Current offer: $%d" % customer_bargain_offer
    else:
        var advice: String = _retail_request_advice(customer_target,status)
        if not advice.is_empty():
            result["assistance"] = advice
        elif customer_phase=="needs_help":
            result["assistance"] = "Help: " + _customer_help_recovery_hint()
    return result

func _toggle_keepsake_album() -> void:
    ledger_market_mode = false
    ledger_customer_mode = false
    ledger_memory_mode = false
    ledger_day_mode = false
    ledger_world_mode = false
    ledger_events_mode = false
    ledger_product_mode=false
    ledger_stock_mode = false
    ledger_trend_mode = false
    if notice_history_mode:
        notice_history_mode = false
        keepsake_album_mode = false
        _refresh_keepsake_album()
        _refresh_ledger()
        _focus_menu_controls(ledger_ui)
        return
    keepsake_album_mode = not keepsake_album_mode
    if keepsake_album_mode:
        keepsake_album_index = maxi(0, last_keepsake_index)
    _refresh_keepsake_album()
    _focus_menu_controls(ledger_ui, "", true)
    if ledger_ui.is_visible_in_tree() and keepsake_album_mode and keepsake_album_index in discovered_keepsakes:
        _request_ui_cue("transition")
        if ui_vfx != null:
            ui_vfx.call("play_accent", "album_fade")
    if spoken_ui and keepsake_album_mode:
        _speak_short(keepsake_album_caption.text)

func _turn_keepsake_page(direction: int) -> void:
    if notice_history_mode:
        notice_history_index = clampi(notice_history_index + direction, 0, maxi(0, notice_history.size() - 1))
        _refresh_notice_history()
        if spoken_ui:
            _speak_short(ledger_text.text)
        return
    var previous_index: int = keepsake_album_index
    keepsake_album_index = posmod(keepsake_album_index + direction, PRODUCTS.size())
    _refresh_keepsake_album()
    # Only an intentional page change to an already discovered story.
    # Ordinary refresh, locked pages and reopening the ledger are quiet.
    if ledger_ui.is_visible_in_tree() and keepsake_album_mode and keepsake_album_index != previous_index and keepsake_album_index in discovered_keepsakes:
        _request_ui_cue("transition")
        if ui_vfx != null:
            ui_vfx.call("play_accent", "paper")
    if spoken_ui:
        _speak_short(keepsake_album_caption.text)

func _toggle_notice_history() -> void:
    ledger_market_mode = false
    ledger_customer_mode = false
    ledger_memory_mode = false
    ledger_day_mode = false
    ledger_world_mode = false
    ledger_events_mode = false
    ledger_product_mode=false
    ledger_stock_mode = false
    ledger_trend_mode = false
    notice_history_mode = not notice_history_mode
    keepsake_album_mode = false
    notice_history_index = maxi(0, notice_history.size() - 1)
    _refresh_keepsake_album()
    if notice_history_mode:
        _refresh_notice_history()
    else:
        _refresh_ledger()
    _focus_menu_controls(ledger_ui)
    if spoken_ui:
        _speak_short(ledger_text.text)

func _refresh_notice_history() -> void:
    if notice_history.is_empty():
        ledger_text.text = "RECENT NOTICES\n\nNo notices yet."
    else:
        notice_history_index = clampi(notice_history_index, 0, notice_history.size() - 1)
        ledger_text.text = "RECENT NOTICES  %d / %d\n\n%s\n\nUse Previous and Next to review. No reading deadline." % [notice_history_index + 1, notice_history.size(), notice_history[notice_history_index]]

# Use only the most recent completed purchase remembered for each shopper.
# Older saves and shoppers who have since bought something else must not
# manufacture a recipient for an item.
func _keepsake_recipient_line(index: int) -> String:
    if not index in discovered_keepsakes:
        return ""
    var names := PackedStringArray()
    var helped := PackedStringArray()
    for buyer in range(SHOPPER_NAMES.size()):
        if customer_last_purchase[buyer] != index:
            continue
        names.append(str(SHOPPER_NAMES[buyer]))
        if customer_last_purchase_helped[buyer]:
            helped.append(str(SHOPPER_NAMES[buyer]))
    if names.is_empty():
        return ""
    var line: String = "Latest find for: " + ", ".join(names)
    if not helped.is_empty():
        line += "\nYou helped: " + ", ".join(helped)
    return line

func _refresh_keepsake_album() -> void:
    if ui_vfx != null:
        ui_vfx.call("cancel_paper")
        ui_vfx.call("cancel_album_fade")
        ui_vfx.call("cancel_ledger_bookmark")
    if keepsake_album_caption == null:
        return
    ledger_heading.text = ("SHOPPER MEMORY" if ledger_memory_mode else "CUSTOMER INSIGHT") if ledger_customer_mode else ("MARKET OVERVIEW" if ledger_market_mode else ("DISPLAY STOCK" if ledger_stock_mode else ("CASH FLOW TREND" if ledger_trend_mode else ("RECENT NOTICES" if notice_history_mode else ("OLD THINGS ALBUM" if keepsake_album_mode else "BUSINESS LEDGER")))))
    var day_navigation: bool = ledger_trend_mode and not ledger_customer_mode and not ledger_stock_mode and not ledger_market_mode and not keepsake_album_mode and not notice_history_mode
    if day_navigation:
        ledger_heading.text = "DAY OVERVIEW" if ledger_day_mode else "CASH FLOW"
    var world_navigation: bool = ledger_trend_mode and ledger_market_mode and not keepsake_album_mode and not notice_history_mode
    if world_navigation and ledger_world_mode:
        ledger_heading.text = "WORLD OVERVIEW"
    var events_navigation: bool = ledger_trend_mode and ledger_stock_mode and not keepsake_album_mode and not notice_history_mode
    if events_navigation:
        ledger_heading.text="PRODUCTS" if ledger_product_mode else ("EVENTS" if ledger_events_mode else "STOCK")
    ledger_heading.set_size(Vector2(175 if events_navigation else (345 if ledger_customer_mode or day_navigation or world_navigation else 495),53))
    if ledger_product_button!=null:
        ledger_product_button.visible=events_navigation
        ledger_product_button.text="STOCK" if ledger_product_mode else "PRODUCTS"
        ledger_product_panel.visible=events_navigation and ledger_product_mode
        ledger_product_prev.visible=ledger_product_panel.visible
        ledger_product_next.visible=ledger_product_panel.visible
        ledger_product_priority.visible=ledger_product_panel.visible
    if ledger_events_button != null:
        ledger_events_button.visible = events_navigation
        ledger_events_button.text = "STOCK" if ledger_events_mode else "EVENTS"
    if ledger_events_panel != null:
        ledger_events_panel.visible = events_navigation and ledger_events_mode
    if ledger_world_button != null:
        ledger_world_button.visible = world_navigation
        ledger_world_button.text = "MARKET" if ledger_world_mode else "WORLD"
    if ledger_world_panel != null:
        ledger_world_panel.visible = world_navigation and ledger_world_mode
    if ledger_day_button != null:
        ledger_day_button.visible = day_navigation
        ledger_day_button.text = "CASH FLOW" if ledger_day_mode else "DAY"
    if ledger_day_panel != null:
        ledger_day_panel.visible = day_navigation and ledger_day_mode
    if ledger_memory_button != null:
        ledger_memory_button.visible = ledger_trend_mode and ledger_customer_mode
        ledger_memory_button.text = "INSIGHT" if ledger_memory_mode else "MEMORY"
    if ledger_memory_panel != null:
        ledger_memory_panel.visible = ledger_trend_mode and ledger_customer_mode and ledger_memory_mode
    ledger_text.visible = not keepsake_album_mode and not ledger_trend_mode
    if ledger_trend_chart != null:
        ledger_trend_chart.visible = ledger_trend_mode and not ledger_stock_mode and not ledger_market_mode and not ledger_customer_mode and not ledger_day_mode
    if ledger_customer_chart != null:
        ledger_customer_chart.visible = ledger_trend_mode and ledger_customer_mode and not ledger_memory_mode
    if ledger_customer_button != null:
        ledger_customer_button.visible = ledger_trend_mode and not keepsake_album_mode and not notice_history_mode
        ledger_customer_button.text = "CASH FLOW" if ledger_customer_mode else "SHOPPER"
    if ledger_market_chart != null:
        ledger_market_chart.visible = ledger_trend_mode and ledger_market_mode and not ledger_world_mode
    if ledger_market_button != null:
        ledger_market_button.visible = ledger_trend_mode and not keepsake_album_mode and not notice_history_mode
        ledger_market_button.text = "CASH FLOW" if ledger_market_mode else "MARKET"
    if ledger_stock_chart != null:
        ledger_stock_chart.visible = ledger_trend_mode and ledger_stock_mode and not ledger_events_mode and not ledger_product_mode
    if ledger_stock_button != null:
        ledger_stock_button.visible = ledger_trend_mode and not keepsake_album_mode and not notice_history_mode
        ledger_stock_button.text = "CASH FLOW" if ledger_stock_mode else "STOCK"
    if ledger_trend_button != null:
        ledger_trend_button.visible = not keepsake_album_mode and not notice_history_mode
        ledger_trend_button.text = "LEDGER" if ledger_trend_mode else "CASH FLOW"
    _layout_ledger_analytics_buttons()
    keepsake_album_tab.visible = not ledger_trend_mode
    keepsake_album_scroll.visible = keepsake_album_mode
    keepsake_album_caption.visible = keepsake_album_mode
    keepsake_album_prev.visible = keepsake_album_mode or notice_history_mode
    keepsake_album_next.visible = keepsake_album_mode or notice_history_mode
    if notice_history_tab != null:
        notice_history_tab.visible = not keepsake_album_mode and not notice_history_mode and not ledger_trend_mode
    if notice_history_mode:
        keepsake_album_picture.visible = false
        keepsake_album_tab.text = "BUSINESS LEDGER"
        keepsake_album_prev.tooltip_text = "Previous notice"
        keepsake_album_next.tooltip_text = "Next notice"
        return
    keepsake_album_tab.text = "BUSINESS LEDGER" if keepsake_album_mode else "OLD THINGS ALBUM"
    var index: int = clampi(keepsake_album_index, 0, PRODUCTS.size() - 1)
    var found: bool = index in discovered_keepsakes
    keepsake_album_picture.visible = keepsake_album_mode and found
    if found and index < PRODUCT_PICTURE_TEXTURES.size():
        keepsake_album_picture.texture = PRODUCT_PICTURE_TEXTURES[index]
    else:
        keepsake_album_picture.texture = null
    keepsake_album_caption.text = "OLD THINGS, NEW HOMES\n%d / %d discovered\nItem %d of %d\n%s\n%s" % [discovered_keepsakes.size(), PRODUCTS.size(), index + 1, PRODUCTS.size(), str(PRODUCTS[index]["name"]), _product_memory_line(index) if found else "Story undiscovered. Sell this item to find its new-home story."]
    var recipients: String = _keepsake_recipient_line(index)
    if not recipients.is_empty():
        keepsake_album_caption.text += "\n" + recipients
    # Reset to the beginning of each story; the scroll container, rather
    # than a fixed Label rectangle, manages text growth and clipping.
    keepsake_album_scroll.scroll_vertical = 0
    # The navigation labels already describe the action. Duplicating the
    # complete current story in a hover tooltip obscures the reading area.
    # F2 / Y still reads the current story and focused button explicitly.
    keepsake_album_prev.tooltip_text = ""
    keepsake_album_next.tooltip_text = ""

func _refresh_ledger() -> void:
    if ledger_text == null or notice_history_mode:
        return
    if ledger_trend_mode and ledger_stock_mode and ledger_product_mode:
        _refresh_ledger_products()
        return
    if ledger_trend_mode and ledger_stock_mode and ledger_events_mode:
        _refresh_ledger_events()
        return
    if ledger_trend_mode and ledger_market_mode and ledger_world_mode:
        _refresh_ledger_world()
        return
    if ledger_trend_mode and ledger_day_mode:
        _refresh_ledger_day()
        return
    if ledger_trend_mode and ledger_customer_mode and ledger_memory_mode:
        _refresh_ledger_memory()
        return
    if ledger_trend_mode and ledger_customer_mode and ledger_customer_chart != null:
        ledger_customer_chart.call("set_snapshot", _customer_insight_snapshot(), high_contrast)
        ledger_text.text = str(ledger_customer_chart.call("readable_summary"))
        return
    if ledger_trend_mode and ledger_market_mode and ledger_market_chart != null:
        var featured: int = _featured_category()
        var units: int = 0
        for i in range(PRODUCTS.size()):
            if int(PRODUCT_CATEGORIES[i]) == featured:
                units += stock[i]
        ledger_market_chart.call("set_snapshot", str(CATEGORY_NAMES[featured]), str(CATEGORY_NAMES[_featured_category(day + 1)]), units, daily_history, high_contrast)
        ledger_text.text = str(ledger_market_chart.call("readable_summary"))
        return
    if ledger_trend_mode and ledger_stock_mode and ledger_stock_chart != null:
        var snapshot: Array[Dictionary] = []
        for slot in range(SHELF_POINTS.size()):
            var occupied: int = _shelf_inventory_count(slot)
            var reserved: int = 1 if carrying >= 0 and _product_shelf(carrying) == slot else 0
            snapshot.append({"stock":occupied, "reserved":reserved, "free":_delivery_space(slot)})
        ledger_stock_chart.call("set_snapshot", snapshot, SHELF_CAPACITY, high_contrast)
        ledger_text.text = str(ledger_stock_chart.call("readable_summary"))
        return
    if ledger_trend_mode and ledger_trend_chart != null:
        if renovation_ownership_present:
            var projected: Array[Dictionary] = RenovationAccounting.project_history(_build_save_payload(), daily_history)
            ledger_trend_chart.call("set_history", projected, high_contrast, true)
        else:
            ledger_trend_chart.call("set_history", daily_history, high_contrast)
        ledger_text.text = str(ledger_trend_chart.call("readable_summary"))
        return
    var goods_value := 0
    for i in range(PRODUCTS.size()):
        goods_value += (stock[i] - consignment_stock[i]) * int(PRODUCTS[i]["cost"])
    var summary := "Cash $%d    |    Owned stock at supplier cost $%d    |    Sales %d\n" % [cash, goods_value, total_sales]
    summary += "Revenue $%d    |    Goods purchases $%d\n" % [total_revenue, total_wholesale]
    summary += "Local trade-ins %d | Cash spent $%d (included in goods purchases)\n" % [resident_purchases_total, resident_purchase_spending]
    summary += "Substitute suggestions: %d | Assisted sales: %d\n" % [total_assisted_shoppers, total_helped_sales]
    summary += "Supplier-funded items are not counted as owned inventory.\n"
    summary += _demand_message() + "\n\n"
    var financial_payload: Dictionary = {}
    if renovation_ownership_present:
        financial_payload = _build_save_payload()
        var totals: Dictionary = RenovationAccounting.summarize(financial_payload)
        if bool(totals.get("ok", false)):
            summary += "Decor: today $%d | lifetime $%d\n" % [int(totals["daily_outflow"]), int(totals["lifetime_outflow"])]
        else:
            summary += "Decor costs unavailable\n"
    # One optional coaching line, preferring observed demand over age alone.
    var coaching: String=""
    if not daily_history.is_empty():
        var latest: Dictionary = daily_history.back()
        var feedback: Variant = latest.get("feedback", {})
        if feedback is Dictionary:
            var tip: String = _day_coaching_tip(int(feedback.get("missing", 0)), int(feedback.get("expensive", 0)), int(latest.get("unserved_at_close", 0)))
            var specific: String=""
            if tip=="Tip: restock requested goods.":
                specific=_product_issue_tip(latest.get("product_demand",{}),"missing")
            elif tip=="Tip: review shelf prices.":
                specific=_product_issue_tip(latest.get("product_demand",{}),"expensive")
            if not tip.is_empty():
                coaching=specific if not specific.is_empty() else tip
    if coaching.is_empty():
        coaching=_stock_age_tip()
    if not coaching.is_empty():
        summary += coaching + "\n"
    summary += ("RECENT DAYS · operating / decor / total cash (not profit)\n" if renovation_ownership_present else "RECENT CLOSED DAYS   (cash movement, not accounting profit)\n")
    if daily_history.is_empty():
        summary += "No completed days yet. Close a business day to add a report."
    else:
        var start: int = maxi(0, daily_history.size() - 7)
        for i in range(daily_history.size() - 1, start - 1, -1):
            var entry: Dictionary = daily_history[i]
            if renovation_ownership_present:
                var projection: Dictionary = RenovationAccounting.project_day(financial_payload, entry)
                if bool(projection.get("ok", false)):
                    summary += "Day %d | %d sales | Op $%+d | Decor $-%d | Total $%+d\n" % [int(projection["day"]), int(entry.get("sales", 0)), int(projection["operating_cash_change"]), int(projection["decoration_outflow"]), int(projection["total_cash_change"])]
                else:
                    summary += "Day %s | Financial projection unavailable\n" % str(entry.get("day", "—"))
            else:
                summary += "Day %d | %s | %d visitors | %d sales (%d hot) | assisted sales %d | revenue $%d | cash %d\n" % [int(entry.get("day",0)),str(entry.get("trend","—")),int(entry.get("visitors",0)),int(entry.get("sales",0)),int(entry.get("hot_sales",0)),int(entry.get("helped_sales",0)),int(entry.get("revenue",0)),int(entry.get("cash_change",0))]
    ledger_text.text = summary

func _open_pause() -> void:
    if not playing or report_ui.visible or settings_ui.visible or resident_offer_ui.visible or customer_bargain_ui.visible:
        return
    control_practice_stage = 0
    paused = true
    desk_ui.visible = false
    ledger_ui.visible = false
    resident_offer_ui.visible = false
    pause_ui.visible = true
    if pause_status_label != null:
        pause_status_label.text = "No countdown · press N to end day." if relaxed_mode else "Trading stops while paused."
    _update_relaxed_button()
    if renovation_entry_button != null:
        renovation_entry_button.disabled = tutorial_active or decoration_preview_active
        renovation_entry_button.tooltip_text = "Finish the tutorial or cancel/apply the decoration draft first." if renovation_entry_button.disabled else "Browse decoration models. No purchases or save changes."
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(pause_ui, "RESUME")

func _resume_pause() -> void:
    if renovation_catalog_ui != null and renovation_catalog_ui.visible:
        return
    paused = false
    pause_ui.visible = false
    if playing:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        _refresh_ui()
    _refresh_tutorial_ui()

func _pause_save() -> void:
    var ok: bool = _save_game()
    if pause_status_label != null:
        pause_status_label.text = "Progress saved locally." if ok else "Save failed. Stay here, check disk space and try again."
    _message("Progress saved locally." if ok else "Save failed. Your shop is still open in pause mode.")
    _request_ui_cue("confirm" if ok else "error")

func _pause_to_menu() -> void:
    if not _save_game():
        if pause_status_label != null:
            pause_status_label.text = "SAVE FAILED. Still in the shop; please try again."
        _message("Save failed; main menu was not opened. Check storage and retry.")
        return
    paused = false
    pause_ui.visible = false
    _show_title()

func _create_credits_ui(parent: Node) -> void:
    credits_ui = _panel(parent, Vector2(201, 77), Vector2(878, 566), Color(0.06,0.12,0.11,0.99))
    _center_panel(credits_ui)
    var title := _text(credits_ui, Vector2(27, 16), Vector2(821, 52), 28, Color("f4e6cf"))
    title.text = "CREDITS · SOURCES · LICENCES"
    var scroll := ScrollContainer.new()
    scroll.position = Vector2(27, 82)
    scroll.size = Vector2(823, 406)
    credits_ui.add_child(scroll)
    credits_scroll = scroll
    var legal := RichTextLabel.new()
    legal.scroll_active = false
    legal.fit_content = false
    legal.add_theme_font_size_override("normal_font_size", 18)
    # One source of truth: the player-facing notice is rebuilt from the media ledger.
    # Do not maintain a second hardcoded credits list in this script.
    var notice_text: String = FileAccess.get_file_as_string("res://licenses/PLAYER_THIRD_PARTY_NOTICES.txt")
    var godot_license: String = FileAccess.get_file_as_string("res://licenses/GODOT_ENGINE_MIT_LICENSE_NOTICE.txt")
    if notice_text.is_empty():
        notice_text = "Credits file unavailable; please consult the bundled THIRD-PARTY notices."
    if godot_license.is_empty():
        godot_license = "Godot Engine MIT terms: https://godotengine.org/license/"
    var ai_note: String = FileAccess.get_file_as_string("res://licenses/AI_ASSISTED_PRODUCTION_NOTICE.txt")
    credits_default_text = notice_text + "\n\n" + godot_license
    var asset_usage_guide: String = FileAccess.get_file_as_string("res://licenses/ASSET_USAGE_GUIDE.txt")
    if not asset_usage_guide.is_empty():
        credits_default_text += "\n\n" + asset_usage_guide
    var media_source_path: String = _sidecar_root()
    if not media_source_path.is_empty():
        var external_credits: String = FileAccess.get_file_as_string(media_source_path.path_join("AUDIO_CREDITS.txt"))
        if not external_credits.is_empty():
            credits_default_text += "\n\n" + external_credits
    if not ai_note.is_empty():
        credits_default_text += "\n\n" + ai_note
    legal.text = credits_default_text
    credits_legal_label = legal
    var legal_lines: int = 0
    for part in legal.text.split("\n"):
        legal_lines += maxi(1, ceili(float(part.length()) / 70.0))
    var legal_height: float = maxf(790.0, float(legal_lines) * 29.0)
    legal.custom_minimum_size = Vector2(771.0, legal_height)
    legal.size = Vector2(771.0, legal_height)
    scroll.add_child(legal)
    _button(credits_ui, "ABOUT", Vector2(27, 505), Vector2(115, 45), _show_about_game)
    _button(credits_ui, "HELP", Vector2(150, 505), Vector2(110, 45), _show_player_support)
    _button(credits_ui, "ASSET CREDITS", Vector2(268, 505), Vector2(190, 45), _show_media_licenses)
    _button(credits_ui, "ENGINE LICENCES", Vector2(466, 505), Vector2(225, 45), _show_engine_component_licenses)
    _button(credits_ui, "BACK", Vector2(699, 505), Vector2(146, 45), _close_credits)
    credits_ui.visible = false

func _create_settings_ui(parent: Node) -> void:
    settings_ui = _panel(parent, Vector2(230, 20), Vector2(820, 680), Color(0.06,0.125,0.115,0.99))
    _center_panel(settings_ui)
    var title := _text(settings_ui, Vector2(30, 16), Vector2(500, 47), 29, Color("f4e6cf"))
    title.text = "AUDIO & ACCESSIBILITY"
    settings_zoom_title = title
    var descriptions := ["MASTER", "MUSIC", "SOUNDS", "VOICES", "UI SOUNDS"]
    var values := [master_volume, music_volume, sfx_volume, recorded_voice_volume, ui_volume]
    for i in range(5):
        var index: int = i
        var lab := _text(settings_ui, Vector2(35, 64 + i*43), Vector2(460, 22), 17, Color("f4efe6"))
        lab.text = "%s  ·  %d%%" % [descriptions[i], roundi(values[i]*100.0)]
        volume_labels.append(lab)
        var slider := HSlider.new()
        slider.position = Vector2(35, 87 + i*43)
        slider.size = Vector2(475, 18)
        slider.min_value = 0.0
        slider.max_value = 1.0
        slider.step = 0.05
        slider.value = values[i]
        slider.set_meta("read_aloud_label", descriptions[i])
        slider.tooltip_text = "Drag or use Left/Right arrows or D-pad. Each step is 5%."
        settings_ui.add_child(slider)
        _apply_volume_slider_theme(slider)
        slider.value_changed.connect(func(value: float): _change_volume(index,value))
        slider.focus_entered.connect(_speak_range_focus.bind(slider))
        volume_sliders.append(slider)
    voice_button = _button(settings_ui, "", Vector2(35, 284), Vector2(475, 27), _toggle_spoken_ui)
    voice_button.icon = load("res://assets/ui_accessibility/sound.svg")
    voice_button.add_theme_constant_override("icon_max_width", 21)
    voice_button.add_theme_font_size_override("font_size", 14)
    voice_button.set_meta("ui_original_font_size", 14)
    voice_button.tooltip_text = "Optional system voice reads focused controls and shopper greetings. Subtitles are always visible."
    _refresh_voice_button()
    mouse_speed_button = _button(settings_ui, "", Vector2(45, 314), Vector2(280, 38), _cycle_mouse_speed)
    var keys_button := _button(settings_ui, "KEYS", Vector2(334, 314), Vector2(177, 38), _open_keyboard_ui)
    keys_button.icon = load("res://assets/ui_accessibility/keys.svg")
    keys_button.add_theme_constant_override("icon_max_width", 24)
    keys_button.tooltip_text = "Choose extra or replacement keyboard shortcuts."
    mouse_speed_button.icon = load("res://assets/ui_accessibility/speed.svg")
    mouse_speed_button.add_theme_constant_override("icon_max_width", 23)
    mouse_speed_button.add_theme_font_size_override("font_size", 14)
    mouse_speed_button.set_meta("ui_original_font_size", 14)
    mouse_speed_button.tooltip_text = "Mouse-look speed: slow, standard (original), or fast. No flashing."
    for i in range(7):
        var n: int = i
        var b: Button = _button(settings_ui, "", Vector2(32 + (i % 2) * 250, 361 + int(i / 2) * 55), Vector2(242, 47), func(): _toggle_accessibility(n))
        b.add_theme_font_size_override("font_size", 14)
        b.set_meta("ui_original_font_size", 14)
        b.icon = load("res://assets/ui_accessibility/%s.svg" % ["text","contrast","motion","picture","hud","camera","light"][i])
        b.add_theme_constant_override("icon_max_width", 24)
        b.add_theme_constant_override("h_separation", 15)
        b.alignment = HORIZONTAL_ALIGNMENT_LEFT
        accessibility_buttons.append(b)
    narration_rate_button = _button(settings_ui, "", Vector2(282, 526), Vector2(242, 47), _cycle_narration_rate)
    narration_rate_button.add_theme_font_size_override("font_size", 14)
    narration_rate_button.set_meta("ui_original_font_size", 14)
    font_style_button = _button(settings_ui, "", Vector2(34, 584), Vector2(232, 37), _toggle_ui_font)
    narration_pitch_button = _button(settings_ui, "", Vector2(282, 584), Vector2(242, 37), _cycle_narration_pitch)
    narration_pitch_button.add_theme_font_size_override("font_size", 14)
    narration_pitch_button.set_meta("ui_original_font_size", 14)
    font_style_button.icon = load("res://assets/ui_accessibility/text.svg")
    font_style_button.add_theme_constant_override("icon_max_width", 24)
    font_style_button.tooltip_text = "Choose Atkinson Hyperlegible Next or Inter. Both fonts are bundled in the game."
    _refresh_font_button()
    hover_sound_button = _button(settings_ui, "", Vector2(34, 628), Vector2(232, 43), _toggle_hover_sounds)
    hover_sound_button.add_theme_font_size_override("font_size", 14)
    hover_sound_button.set_meta("ui_original_font_size", 14)
    _refresh_hover_sound_button()
    settings_done_button = _button(settings_ui, "DONE", Vector2(282, 628), Vector2(242, 43), _close_settings)
    # Independent speech channel; shares the focus loop in each layout.
    var speech_heading := _text(settings_ui, Vector2(565, 23), Vector2(230, 35), 21, COZY_PALETTE[0])
    speech_heading.text = "NARRATION"
    narration_volume_label = _text(settings_ui, Vector2(565, 68), Vector2(230, 29), 16, COZY_PALETTE[0])
    narration_volume_slider = HSlider.new()
    narration_volume_slider.position = Vector2(565, 104)
    narration_volume_slider.size = Vector2(222, 24)
    narration_volume_slider.min_value = 0.0
    narration_volume_slider.max_value = 1.0
    narration_volume_slider.step = 0.05
    narration_volume_slider.value = narration_volume
    narration_volume_slider.set_meta("read_aloud_label","NARRATION VOLUME")
    narration_volume_slider.tooltip_text = "Independent system speech. Drag or use arrows / D-pad. Each step is 5%."
    settings_ui.add_child(narration_volume_slider)
    _apply_volume_slider_theme(narration_volume_slider)
    narration_volume_slider.focus_entered.connect(_speak_range_focus.bind(narration_volume_slider))
    narration_volume_slider.value_changed.connect(_change_narration_volume)
    _refresh_narration_volume()
    keyboard_speech_help = _text(settings_ui, Vector2(565, 154), Vector2(230, 193), 16, COZY_PALETTE[0])
    var detail_heading := _text(settings_ui,Vector2(565,357),Vector2(230,30),17,COZY_PALETTE[0])
    detail_heading.text = "CONTROL DETAILS"
    settings_zoom_detail_heading = detail_heading
    settings_detail_label = _text(settings_ui,Vector2(565,393),Vector2(230,184),16,COZY_PALETTE[0])
    settings_detail_label.text = "Select a control to read its purpose."
    var pad_settings := _button(settings_ui, "CONTROLLER", Vector2(565, 588), Vector2(230, 46), _open_controller_ui)
    pad_settings.tooltip_text = "Configure standard gamepad buttons, stick assignment, axis inversion, dead zone and look speed."
    settings_zoom_button = _button(settings_ui,"SETTINGS 200%: OFF",Vector2(565,640),Vector2(230,32),_toggle_settings_zoom)
    settings_zoom_button.add_theme_font_size_override("font_size",14)
    settings_zoom_button.set_meta("ui_original_font_size",14)
    settings_zoom_button.tooltip_text = "Double text size in this settings page only. Other menus retain the separate Large Type preference."
    _connect_settings_details()
    _prepare_settings_zoom(speech_heading,keys_button,pad_settings)
    _refresh_keyboard_guidance()
    settings_ui.visible = false
    _refresh_accessibility_buttons()
    _refresh_voice_button()

# Keep existing native controls, signals, state, narration and transactions.
# Only layout changes; the old compact mode remains available at all times.
func _prepare_settings_zoom(speech_heading: Label, keys_button: Button, pad_settings: Button) -> void:
    for child in settings_ui.get_children():
        if child is Control:
            var control: Control = child as Control
            settings_zoom_originals[control] = {"position":control.position,"size":control.size,"minimum":control.custom_minimum_size}
            if control is Button and control.icon != null:
                settings_zoom_originals[control]["icon_width"] = control.get_theme_constant("icon_max_width")
    for i in range(volume_labels.size()):
        settings_zoom_items.append(volume_labels[i])
        settings_zoom_items.append(volume_sliders[i])
    settings_zoom_items.append_array([speech_heading,narration_volume_label,narration_volume_slider,voice_button,keyboard_speech_help,narration_rate_button,narration_pitch_button,hover_sound_button,mouse_speed_button,keys_button,pad_settings])
    for button in accessibility_buttons:
        settings_zoom_items.append(button)
    settings_zoom_items.append(font_style_button)
    settings_zoom_scroll = ScrollContainer.new()
    settings_zoom_scroll.name = "SettingsTextScroll"
    settings_zoom_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    settings_zoom_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
    settings_zoom_scroll.follow_focus = true
    settings_zoom_scroll.focus_mode = Control.FOCUS_NONE
    settings_zoom_scroll.set_position(Vector2(24,94))
    settings_zoom_scroll.set_size(Vector2(630,509))
    settings_ui.add_child(settings_zoom_scroll)
    settings_zoom_scroll.get_v_scroll_bar().focus_mode = Control.FOCUS_NONE
    settings_zoom_scroll.get_h_scroll_bar().focus_mode = Control.FOCUS_NONE
    _apply_settings_zoom_scroll_theme()
    for slider in volume_sliders:
        slider.focus_entered.connect(_queue_settings_slider_pair.bind(slider))
    narration_volume_slider.focus_entered.connect(_queue_settings_slider_pair.bind(narration_volume_slider))
    settings_zoom_column = VBoxContainer.new()
    settings_zoom_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    settings_zoom_column.add_theme_constant_override("separation",12)
    settings_zoom_scroll.add_child(settings_zoom_column)
    settings_zoom_scroll.hide()
    keyboard_speech_help.focus_entered.connect(_settings_zoom_guide_focus.bind(true))
    keyboard_speech_help.focus_exited.connect(_settings_zoom_guide_focus.bind(false))
    _layout_settings_zoom()

func _settings_zoom_scroll_style(tint: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = tint
    style.set_corner_radius_all(4)
    style.content_margin_left = 9.0
    style.content_margin_right = 9.0
    style.content_margin_top = 4.0
    style.content_margin_bottom = 4.0
    return style

func _apply_settings_zoom_scroll_theme() -> void:
    if settings_zoom_scroll == null:
        return
    var bar: VScrollBar = settings_zoom_scroll.get_v_scroll_bar()
    bar.add_theme_stylebox_override("scroll",_settings_zoom_scroll_style(Color("333333")))
    bar.add_theme_stylebox_override("grabber",_settings_zoom_scroll_style(Color("b8b8b8") if high_contrast else Color("9baa9f")))
    bar.add_theme_stylebox_override("grabber_highlight",_settings_zoom_scroll_style(UI_FOCUS_CONTRAST_COLOR))
    bar.add_theme_stylebox_override("grabber_pressed",_settings_zoom_scroll_style(Color.WHITE))

func _queue_settings_slider_pair(slider: HSlider) -> void:
    # Native follow_focus reveals the focused slider, but not its separate
    # heading. After layout/scroll follow, keep both in the viewport.
    if settings_zoom_layout_active:
        _reveal_settings_slider_pair.call_deferred(slider)

func _reveal_settings_slider_pair(slider: HSlider) -> void:
    if not settings_zoom_layout_active or not settings_zoom_scroll.is_visible_in_tree() or not slider.has_focus():
        return
    var heading: Label = narration_volume_label
    var index: int = volume_sliders.find(slider)
    if index >= 0:
        heading = volume_labels[index]
    var lane: Rect2 = settings_zoom_scroll.get_global_rect()
    var pair: Rect2 = heading.get_global_rect().merge(slider.get_global_rect())
    if pair.position.y < lane.position.y:
        settings_zoom_scroll.scroll_vertical += floori(pair.position.y-lane.position.y)
    elif pair.end.y > lane.end.y:
        settings_zoom_scroll.scroll_vertical += ceili(pair.end.y-lane.end.y)

func _settings_zoom_guide_focus(focused: bool) -> void:
    if focused:
        var mark := StyleBoxFlat.new()
        mark.bg_color = Color("292929")
        mark.border_color = UI_FOCUS_CONTRAST_COLOR
        mark.set_border_width_all(3)
        mark.content_margin_top = 0.0
        mark.content_margin_bottom = 0.0
        mark.content_margin_left = 0.0
        mark.content_margin_right = 0.0
        keyboard_speech_help.add_theme_stylebox_override("normal",mark)
        _focus_ui_detail(keyboard_speech_help)
        if spoken_ui:
            _speak_short(keyboard_speech_help.text)
    else:
        keyboard_speech_help.remove_theme_stylebox_override("normal")

func _settings_scale_for(node: Node) -> float:
    if settings_zoom_200 and settings_ui != null and settings_ui.is_ancestor_of(node):
        return 2.0
    if desk_zoom_200 and desk_ui != null and desk_ui.is_ancestor_of(node):
        return 2.0
    return UI_LARGE_TEXT_FACTOR if large_text else 1.0

func _toggle_settings_zoom() -> void:
    settings_zoom_200 = not settings_zoom_200
    _layout_settings_zoom()
    _apply_accessibility_node(settings_ui)
    _focus_menu_controls(settings_ui,settings_zoom_button.text)
    _focus_ui_detail(settings_zoom_button)
    _save_audio_settings()

func _settings_set_rect(control: Control, at: Vector2, dimensions: Vector2) -> void:
    control.custom_minimum_size = Vector2.ZERO
    control.position = at
    control.size = dimensions

func _layout_settings_zoom() -> void:
    if settings_zoom_scroll == null:
        return
    settings_zoom_button.text = "SETTINGS 200%: " + ("ON" if settings_zoom_200 else "OFF")
    if settings_zoom_200 == settings_zoom_layout_active:
        return
    settings_zoom_layout_active = settings_zoom_200
    var active_size := Vector2(1160,680) if settings_zoom_200 else Vector2(820,680)
    settings_ui.custom_minimum_size = active_size
    settings_ui.size = active_size
    _center_panel(settings_ui)
    if settings_zoom_200:
        for control in settings_zoom_items:
            control.reparent(settings_zoom_column,false)
            control.custom_minimum_size = Vector2(0,64) if control is Button else (Vector2(0,40) if control is HSlider else Vector2.ZERO)
            control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            if control is Button and settings_zoom_originals[control].has("icon_width"):
                control.add_theme_constant_override("icon_max_width",2 * int(settings_zoom_originals[control]["icon_width"]))
        _settings_set_rect(settings_zoom_title,Vector2(24,12),Vector2(1110,76))
        _settings_set_rect(settings_zoom_detail_heading,Vector2(676,94),Vector2(460,48))
        _settings_set_rect(settings_detail_label,Vector2(676,150),Vector2(460,447))
        _settings_set_rect(settings_zoom_button,Vector2(24,615),Vector2(630,52))
        _settings_set_rect(settings_done_button,Vector2(676,615),Vector2(460,52))
        keyboard_speech_help.focus_mode = Control.FOCUS_ALL
        settings_zoom_scroll.show()
    else:
        settings_zoom_scroll.hide()
        keyboard_speech_help.focus_mode = Control.FOCUS_NONE
        for control in settings_zoom_items:
            control.reparent(settings_ui,false)
        # Remove doubled font minimums before restoring compact coordinates.
        _apply_accessibility_node(settings_ui)
        for control in settings_zoom_originals:
            var original: Dictionary = settings_zoom_originals[control]
            control.custom_minimum_size = original["minimum"]
            control.position = original["position"]
            control.size = original["size"]
            if control is Button and original.has("icon_width"):
                control.add_theme_constant_override("icon_max_width",int(original["icon_width"]))
        settings_zoom_scroll.set_deferred("scroll_vertical",0)

# Optional alternate keys for players who cannot comfortably reach the default
# keyboard layout. Essential original controls and arrow movement remain.
# No mouse precision is required to use the mapping panel.
# Fixed description area replaces hover popups across the dense settings UI.
# Keep explanations accessible to the explicit read command.
func _set_settings_detail(control: Control, detail: String) -> void:
    control.set_meta("input_detail",detail)
    control.tooltip_text = ""
    if control == settings_detail_owner:
        _show_settings_detail(control)

func _connect_settings_details() -> void:
    for child in settings_ui.get_children():
        if child is Button or child is HSlider:
            var control: Control = child as Control
            _set_settings_detail(control,str(control.get_meta("input_detail",control.tooltip_text)))
            control.focus_entered.connect(_focus_ui_detail.bind(control))
            control.gui_input.connect(_ui_detail_pointer_event.bind(control))
            control.mouse_exited.connect(_ui_detail_pointer_exit.bind(control))

func _show_settings_detail(control: Control) -> void:
    if settings_detail_label == null or control == null or not control.is_visible_in_tree():
        return
    settings_detail_owner = control
    settings_zoom_detail_heading.text = "POINTER PREVIEW" if ui_detail_pointer_preview else "FOCUSED CONTROL"
    if control == keyboard_speech_help:
        settings_detail_label.text = "SPEECH SHORTCUTS\nRead these instructions or use the read-focus shortcut. Tab continues to the next setting."
        return
    var detail: String = str(control.get_meta("input_detail",""))
    var label: String = ""
    if control is HSlider:
        var slider: HSlider = control as HSlider
        label = "%s · %d%%" % [str(slider.get_meta("read_aloud_label","VOLUME")),roundi(slider.value*100.0)]
    elif control is Button:
        label = (control as Button).text
    settings_detail_label.text = label if detail.is_empty() or detail == label else label + "\n" + detail

func _create_keyboard_ui(parent: Node) -> void:
    keyboard_ui = _panel(parent, Vector2(175, 30), Vector2(930, 660), Color("594232"))
    _center_panel(keyboard_ui)
    var header := _text(keyboard_ui, Vector2(24, 15), Vector2(880, 49), 27, COZY_PALETTE[0])
    header.text = "KEYBOARD SHORTCUTS"
    keyboard_status = _text(keyboard_ui, Vector2(28, 67), Vector2(871, 53), 17, COZY_PALETTE[13])
    keyboard_status.text = _keyboard_mode_description()
    for i in range(KEYBOARD_ACTIONS.size()):
        var key_name: String = str(KEYBOARD_ACTIONS[i][0])
        var key_text: String = str(KEYBOARD_ACTIONS[i][1])
        var col: int = i % 3
        var rr: int = int(i / 3)
        var new_key := _button(keyboard_ui, "", Vector2(24 + col * 300, 120 + rr * 48), Vector2(282, 44), _choose_keyboard_key.bind(key_name))
        new_key.icon = load("res://assets/ui_accessibility/keys.svg")
        new_key.add_theme_constant_override("icon_max_width", 22)
        new_key.add_theme_font_size_override("font_size", 16)
        new_key.set_meta("ui_original_font_size", 16)
        new_key.set_meta("key_display", key_text)
        new_key.set_meta("default_display",str(KEYBOARD_ACTIONS[i][2]))
        keyboard_buttons[key_name] = new_key
    keyboard_mode_button = _button(keyboard_ui, "", Vector2(24, 507), Vector2(882, 36), _toggle_keyboard_replacement)
    _button(keyboard_ui, "LEFT HAND", Vector2(24, 546), Vector2(431, 42), _apply_keyboard_preset.bind("left"))
    _button(keyboard_ui, "RIGHT HAND", Vector2(475, 546), Vector2(431, 42), _apply_keyboard_preset.bind("right"))
    _button(keyboard_ui, "RESET", Vector2(24, 599), Vector2(431, 42), _reset_keyboard_keys)
    _button(keyboard_ui, "BACK", Vector2(475, 599), Vector2(431, 42), _close_keyboard_ui)
    _connect_input_details(keyboard_ui)
    _refresh_keyboard_keys()
    keyboard_ui.visible = false

# Input editing is a separate modal with stable recovery navigation. Selecting
# an action opens an explicit button picker; it never captures an accidental press.
func _create_controller_ui(parent: Node) -> void:
    controller_ui = _panel(parent,Vector2(175,30),Vector2(930,660),Color("594232"))
    _center_panel(controller_ui)
    var heading := _text(controller_ui,Vector2(24,15),Vector2(880,46),27,COZY_PALETTE[0])
    heading.text = "CONTROLLER BUTTONS"
    controller_status = _text(controller_ui,Vector2(24,66),Vector2(882,50),16,COZY_PALETTE[13])
    controller_status.text = "Choose an action. Directions also navigate menus. Editor: default A, B and D-pad."
    for i in range(PAD_PROFILE.ACTIONS.size()):
        var action: String = str(PAD_PROFILE.ACTIONS[i][0])
        var b := _button(controller_ui,"",Vector2(24+(i%3)*300,120+int(i/3)*48),Vector2(282,44),_open_controller_picker.bind(action))
        b.add_theme_font_size_override("font_size",16)
        b.set_meta("ui_original_font_size",16)
        controller_action_buttons[action] = b
    _button(controller_ui,"STICKS & SENSITIVITY",Vector2(24,513),Vector2(882,43),_open_controller_sticks)
    _button(controller_ui,"RESET ALL",Vector2(24,578),Vector2(431,48),_reset_controller_profile)
    _button(controller_ui,"BACK",Vector2(475,578),Vector2(431,48),_close_controller_ui)
    controller_pick_ui = _panel(parent,Vector2(175,107),Vector2(930,506),Color("594232"))
    _center_panel(controller_pick_ui)
    var picker_heading := _text(controller_pick_ui,Vector2(24,15),Vector2(880,46),27,COZY_PALETTE[0])
    picker_heading.text = "CHOOSE A BUTTON"
    controller_pick_status = _text(controller_pick_ui,Vector2(24,67),Vector2(882,62),17,COZY_PALETTE[13])
    var choices: Array = PAD_PROFILE.BUTTONS.duplicate()
    choices.append([-1,"UNBOUND"])
    for i in range(choices.size()):
        var code: int = int(choices[i][0])
        var b := _button(controller_pick_ui,"",Vector2(24+(i%3)*300,137+int(i/3)*53),Vector2(282,46),_choose_controller_button.bind(code))
        b.add_theme_font_size_override("font_size",16)
        b.set_meta("ui_original_font_size",16)
        controller_choice_buttons[code] = b
    _button(controller_pick_ui,"CANCEL",Vector2(24,428),Vector2(882,48),_close_controller_picker)
    controller_sticks_ui = _panel(parent,Vector2(215,100),Vector2(850,520),Color("594232"))
    _center_panel(controller_sticks_ui)
    var stick_heading := _text(controller_sticks_ui,Vector2(24,16),Vector2(800,48),27,COZY_PALETTE[0])
    stick_heading.text = "STICKS & SENSITIVITY"
    var stick_note := _text(controller_sticks_ui,Vector2(24,70),Vector2(802,65),17,COZY_PALETTE[0])
    stick_note.text = "Swap walking and looking sticks, invert each axis, and adjust stick response. These settings do not change mouse or keyboard input."
    var entries: Array = ["swap_sticks","move_invert_x","move_invert_y","look_invert_x","look_invert_y","deadzone","look_speed"]
    for i in range(entries.size()):
        var key: String = str(entries[i])
        var b := _button(controller_sticks_ui,"",Vector2(24+(i%2)*407,150+int(i/2)*65),Vector2(395,54),_cycle_controller_axis.bind(key))
        b.add_theme_font_size_override("font_size",16)
        b.set_meta("ui_original_font_size",16)
        controller_axis_buttons[key] = b
    _button(controller_sticks_ui,"BACK",Vector2(24,440),Vector2(802,48),_close_controller_sticks)
    for panel in [controller_ui,controller_pick_ui,controller_sticks_ui]:
        _connect_input_details(panel)
    _refresh_controller_controls()
    _hide_controller_settings()

# Dense input menus use an in-panel status lane instead of popups that can
# cover other bindings after a resize or pointer hover. F2 keeps full detail.
func _set_input_detail(button: Button, description: String) -> void:
    button.set_meta("input_detail",description)
    button.tooltip_text = ""

func _connect_input_details(panel: Control) -> void:
    for child in panel.get_children():
        if child is Button:
            var button: Button = child as Button
            _set_input_detail(button,button.tooltip_text)
            button.focus_entered.connect(_focus_ui_detail.bind(button))
            button.gui_input.connect(_ui_detail_pointer_event.bind(button))
            button.mouse_exited.connect(_ui_detail_pointer_exit.bind(button))

func _show_input_detail(button: Button) -> void:
    if not button.is_visible_in_tree():
        return
    var detail: String = str(button.get_meta("input_detail",""))
    if detail.is_empty() or detail == button.text:
        if ui_detail_pointer_preview:
            return
        detail = button.text
        if button.get_parent() == keyboard_ui:
            detail += ". " + _keyboard_mode_description()
        elif button.get_parent() == controller_ui:
            detail += ". Editor: default A, B and D-pad."
    var prefix: String = "Preview: " if ui_detail_pointer_preview else "Focus: "
    if button.get_parent() == keyboard_ui and keyboard_pending.is_empty():
        keyboard_status.text = prefix + detail
    elif button.get_parent() == controller_ui:
        controller_status.text = prefix + detail
    # The picker and sticks retain their fixed instructions; current and
    # occupied choices are labelled, and the read command supplies detail.

# Detail lanes distinguish pointer preview from focus. Never move focus just
# because a pointer passes over a control; native activation is unchanged.
func _detail_panel() -> Control:
    var panel: Control = _active_controller_menu()
    if panel == keyboard_ui and not keyboard_pending.is_empty():
        return null
    return panel if panel != null and panel in [settings_ui,keyboard_ui,controller_ui] else null

func _detail_control_valid(control: Control, panel: Control) -> bool:
    return is_instance_valid(control) and panel != null and panel.is_ancestor_of(control) and control.is_visible_in_tree() and (control.has_meta("input_detail") or control == keyboard_speech_help)

func _render_ui_detail(control: Control, panel: Control) -> void:
    if not _detail_control_valid(control,panel):
        return
    if panel == settings_ui:
        _show_settings_detail(control)
    elif control is Button:
        _show_input_detail(control)

func _focus_ui_detail(control: Control) -> void:
    var panel: Control = _detail_panel()
    if not _detail_control_valid(control,panel):
        return
    ui_detail_generation += 1
    ui_detail_pointer_preview = false
    ui_detail_preview_control = null
    _render_ui_detail(control,panel)

func _restore_ui_detail_focus() -> void:
    # Invalidate earlier previews on navigation. Preserve successful remap
    # feedback if there was no pointer preview to restore.
    ui_detail_generation += 1
    if not ui_detail_pointer_preview:
        return
    ui_detail_pointer_preview = false
    ui_detail_preview_control = null
    var panel: Control = _detail_panel()
    var focused: Control = get_viewport().gui_get_focus_owner()
    if _detail_control_valid(focused,panel):
        _render_ui_detail(focused,panel)
    elif panel == settings_ui and panel != null:
        settings_detail_owner = null
        settings_zoom_detail_heading.text = "CONTROL DETAILS"
        settings_detail_label.text = "Select a control to read its purpose."

func _preview_ui_detail(control: Control, generation: int) -> void:
    if generation != ui_detail_generation:
        return
    var panel: Control = _detail_panel()
    if not _detail_control_valid(control,panel):
        _restore_ui_detail_focus()
        return
    if control == get_viewport().gui_get_focus_owner():
        _restore_ui_detail_focus()
        return
    # Buttons without supplemental descriptions shouldn't replace a
    # useful remap instruction with a redundant preview.
    if panel != settings_ui and control is Button and str(control.get_meta("input_detail","")) in ["",control.text]:
        _restore_ui_detail_focus()
        return
    ui_detail_pointer_preview = true
    ui_detail_preview_control = control
    _render_ui_detail(control,panel)

func _ui_detail_pointer_event(event: InputEvent, control: Control) -> void:
    # Actual GUI mouse movement is hit-tested by Godot (including clipping
    # and modal bounds). A passive mouse_entered signal is not input intent.
    if event is InputEventMouseMotion and event.relative.length_squared() > 0.0:
        ui_detail_generation += 1
        _preview_ui_detail(control,ui_detail_generation)

func _ui_detail_pointer_exit(control: Control) -> void:
    if ui_detail_pointer_preview and ui_detail_preview_control == control:
        _restore_ui_detail_focus()

func _track_ui_detail_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed:
        _restore_ui_detail_focus()

func _hide_controller_settings() -> void:
    for panel in [controller_ui,controller_pick_ui,controller_sticks_ui]:
        if panel != null:
            panel.visible = false
    controller_pending = ""

func _controller_settings_active() -> bool:
    return (controller_ui != null and controller_ui.visible) or (controller_pick_ui != null and controller_pick_ui.visible) or (controller_sticks_ui != null and controller_sticks_ui.visible)

func _pad_label(action: String) -> String:
    return PAD_PROFILE.button_label(int(controller_profile["bindings"].get(action,-1)))

func _pad_action(code: int, recovery: bool = false) -> String:
    if recovery:
        # The editor always uses a known standard layout even if a player
        # changes the live Select/Back buttons.
        return PAD_PROFILE.owner(PAD_PROFILE.defaults()["bindings"],code)
    return PAD_PROFILE.owner(controller_profile["bindings"],code)

func _controller_axis_label(key: String) -> String:
    var labels: Dictionary = {"move_invert_x":"MOVE INVERT X","move_invert_y":"MOVE INVERT Y","look_invert_x":"LOOK INVERT X","look_invert_y":"LOOK INVERT Y"}
    if key == "swap_sticks":
        return "WALK: RIGHT / LOOK: LEFT" if bool(controller_profile[key]) else "WALK: LEFT / LOOK: RIGHT"
    if key == "deadzone":
        return "DEAD ZONE: %d%%" % roundi(float(PAD_PROFILE.DEADZONES[int(controller_profile[key])])*100.0)
    if key == "look_speed":
        return "LOOK SPEED: " + str(["SLOW","STANDARD","FAST"][int(controller_profile[key])])
    return str(labels.get(key,key)) + (": ON" if bool(controller_profile[key]) else ": OFF")

func _pad_short_action(action: String) -> String:
    # Avoid repeating D-pad/menu direction words within one narrow button.
    # Full purpose stays in the detail lane and spoken readout.
    var compact: Dictionary = {"up":"MOVE UP","down":"MOVE DOWN","left":"MOVE LEFT","right":"MOVE RIGHT","read_catalogue":"CATALOGUE","toggle_read":"TOGGLE SPEECH","page_prev":"PREV PAGE","page_next":"NEXT PAGE","memory":"KEEPSAKE","notice":"NOTICE","use":"SELECT","desk":"SHOP DESK"}
    return str(compact.get(action,PAD_PROFILE.action_label(action)))

func _refresh_controller_controls() -> void:
    for action in controller_action_buttons:
        var b: Button = controller_action_buttons[action]
        b.text = "%s   %s" % [_pad_short_action(action) if action in ["up","down","left","right"] else PAD_PROFILE.action_label(action),_pad_label(action)]
        _set_input_detail(b,PAD_PROFILE.action_label(action) + ": " + _pad_label(action) + ". Select to change. Editor uses default A, B and D-pad.")
    for key in controller_axis_buttons:
        var b: Button = controller_axis_buttons[key]
        b.text = _controller_axis_label(key)

func _open_controller_ui() -> void:
    _hide_controller_settings()
    settings_ui.visible = false
    controller_ui.visible = true
    controller_status.text = "Choose an action. Directions also navigate menus. Editor: default A, B and D-pad."
    _refresh_controller_controls()
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(controller_ui,"BACK")

func _close_controller_ui() -> void:
    _hide_controller_settings()
    settings_ui.visible = true
    _refresh_tutorial_ui()
    _focus_menu_controls(settings_ui,"CONTROLLER")

func _open_controller_picker(action: String) -> void:
    if not controller_action_buttons.has(action):
        return
    controller_pending = action
    controller_ui.visible = false
    controller_pick_ui.visible = true
    controller_pick_status.text = "%s: %s. Select a button. Occupied buttons swap; locked choices would leave a required action unbound." % [PAD_PROFILE.action_label(action),_pad_label(action)]
    var bindings: Dictionary = controller_profile["bindings"]
    for code in controller_choice_buttons:
        var b: Button = controller_choice_buttons[code]
        var other: String = PAD_PROFILE.owner(bindings,int(code))
        var name_text: String = PAD_PROFILE.button_label(int(code))
        b.text = name_text if other.is_empty() or other == action else name_text + " / " + _pad_short_action(other)
        if other == action:
            b.text += " (CURRENT)"
        b.disabled = PAD_PROFILE.rebind(bindings,action,int(code)).is_empty()
        _set_input_detail(b,name_text + (" / " + PAD_PROFILE.action_label(other) if not other.is_empty() else "") + (". Current binding." if other == action else "") + (". Cannot leave a required action unbound." if b.disabled else ". Select to confirm binding."))
    _focus_menu_controls(controller_pick_ui,"CANCEL")

func _close_controller_picker() -> void:
    var previous: String = controller_pending
    controller_pending = ""
    controller_pick_ui.visible = false
    controller_ui.visible = true
    _refresh_controller_controls()
    _focus_menu_controls(controller_ui,(controller_action_buttons[previous] as Button).text if controller_action_buttons.has(previous) else "BACK")

func _choose_controller_button(code: int) -> bool:
    var changed: Dictionary = PAD_PROFILE.rebind(controller_profile["bindings"],controller_pending,code)
    if changed.is_empty():
        return false
    var action: String = controller_pending
    controller_profile["bindings"] = changed
    _save_audio_settings()
    _refresh_controller_guidance()
    _close_controller_picker()
    controller_status.text = "%s: %s. Valid occupied bindings swapped." % [PAD_PROFILE.action_label(action),_pad_label(action)]
    return true

func _open_controller_sticks() -> void:
    controller_ui.visible = false
    controller_sticks_ui.visible = true
    _refresh_controller_controls()
    _focus_menu_controls(controller_sticks_ui,"BACK")

func _close_controller_sticks() -> void:
    controller_sticks_ui.visible = false
    controller_ui.visible = true
    _focus_menu_controls(controller_ui,"STICKS & SENSITIVITY")

func _cycle_controller_axis(key: String) -> void:
    if not controller_axis_buttons.has(key):
        return
    if key in ["deadzone","look_speed"]:
        controller_profile[key] = (int(controller_profile[key])+1)%3
    else:
        controller_profile[key] = not bool(controller_profile[key])
    _refresh_controller_controls()
    _refresh_controller_guidance()
    _save_audio_settings()
    if spoken_ui:
        _speak_short(_controller_axis_label(key))

func _reset_controller_profile() -> void:
    controller_profile = PAD_PROFILE.defaults()
    controller_status.text = "Controller defaults restored."
    _refresh_controller_controls()
    _refresh_controller_guidance()
    _save_audio_settings()

func _pad_stick_name(walking: bool) -> String:
    return "RIGHT STICK" if walking == bool(controller_profile["swap_sticks"]) else "LEFT STICK"

func _controller_controls_guide() -> String:
    return "CONTROLLER\n%s: walk. %s: look. %s: desk. %s: use or select. %s: read. %s: pause. %s: back. %s: toggle speech.\n%s and %s: catalogue pages.\n%s / %s / %s / %s: move or navigate menus. Left/right assignments also adjust sliders and scroll.\nMore optional actions can be assigned in Options > Controller. Editing always uses default A, B and D-pad." % [_pad_stick_name(true),_pad_stick_name(false),_pad_label("desk"),_pad_label("use"),_pad_label("read"),_pad_label("pause"),_pad_label("back"),_pad_label("toggle_read"),_pad_label("page_prev"),_pad_label("page_next"),_pad_label("up"),_pad_label("down"),_pad_label("left"),_pad_label("right")]

func _refresh_controller_guidance() -> void:
    if help_guide_text != null:
        var old: String = help_guide_text.text
        var start: int = old.find("CONTROLLER")
        var finish: int = old.find("\n\nMORE HELP",start)
        if start >= 0 and finish > start:
            help_guide_text.text = old.substr(0,start) + _controller_controls_guide() + old.substr(finish)
    _refresh_keyboard_guidance()
    if tutorial_panel != null:
        _refresh_tutorial_ui()
    if show_me_active:
        _refresh_show_me()

func _refresh_keyboard_keys() -> void:
    for action_name in keyboard_buttons.keys():
        var button: Button = keyboard_buttons[action_name] as Button
        var number: int = int(alternate_keys.get(action_name, 0))
        var defaults: String = str(button.get_meta("default_display"))
        var custom: String = _alternate_key_label(number) if _is_supported_alternate_key(number) else ""
        button.text = "%s   %s" % [str(button.get_meta("key_display")), (custom if not custom.is_empty() else defaults)]
        var description: String = "Default active." if custom.is_empty() else ("Replacement: "+custom if replace_original_keys else "Extra: "+custom)
        _set_input_detail(button,"%s. Original: %s. %s" % [str(button.get_meta("key_display")),defaults,description])
    if keyboard_mode_button != null:
        keyboard_mode_button.text = "MODE: REPLACE ORIGINALS" if replace_original_keys else "MODE: KEEP ORIGINALS"
        _set_input_detail(keyboard_mode_button,"Replace removes originals for assigned actions. Tab, Enter and arrows still navigate menus. Reset restores defaults.")
    _refresh_keyboard_guidance()

func _open_keyboard_ui() -> void:
    keyboard_pending = ""
    settings_ui.visible = false
    keyboard_ui.visible = true
    keyboard_status.text = _keyboard_mode_description()
    _refresh_keyboard_keys()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(keyboard_ui, "BACK")

func _close_keyboard_ui() -> void:
    keyboard_pending = ""
    keyboard_ui.visible = false
    settings_ui.visible = true
    _focus_menu_controls(settings_ui, "KEYS")

func _choose_keyboard_key(action_name: String) -> void:
    if not keyboard_buttons.has(action_name):
        return
    keyboard_pending = action_name
    var selected: Button = keyboard_buttons[action_name] as Button
    var action_label: String = str(selected.get_meta("key_display"))
    keyboard_status.text = "EDIT " + action_label + " · FREE KEY · DEL CLEAR · ESC CANCEL"
    selected.grab_focus()
    if spoken_ui:
        _speak_short("Choose an unused key for " + action_label + ". Delete restores the default if free. Escape cancels.")

# Presets change only optional shortcuts, never mandatory menu navigation.
func _apply_keyboard_preset(side: String) -> bool:
    var preset: Dictionary
    if side == "left":
        # WASD stays active in the world; two extra nearby keys also navigate menus.
        preset = {"forward": KEY_2, "backward": KEY_X, "interact": KEY_R, "desk": KEY_F, "end_day": KEY_V, "turn_left": KEY_Q, "turn_right": KEY_T, "look_up": KEY_3, "look_down": KEY_C, "read": KEY_G}
    elif side == "right":
        preset = {"forward": KEY_KP_8, "backward": KEY_KP_2, "left": KEY_KP_4, "right": KEY_KP_6, "interact": KEY_KP_5, "desk": KEY_KP_0, "end_day": KEY_KP_1, "turn_left": KEY_KP_7, "turn_right": KEY_KP_9, "look_up": KEY_U, "look_down": KEY_KP_3, "read": KEY_O}
    else:
        return false
    var old_keys: Dictionary = alternate_keys.duplicate()
    alternate_keys.clear()
    for action_name in preset:
        if not _assign_keyboard_key(str(action_name), int(preset[action_name])):
            alternate_keys = old_keys
            return false
    keyboard_pending = ""
    _refresh_keyboard_keys()
    keyboard_status.text = ("Left-hand" if side == "left" else "Right-hand keypad") + " shortcuts applied. Move keys navigate menus."
    _save_audio_settings()
    if spoken_ui:
        _speak_short(keyboard_status.text)
    return true

func _reset_keyboard_keys() -> void:
    alternate_keys.clear()
    replace_original_keys = false
    keyboard_pending = ""
    _refresh_keyboard_keys()
    keyboard_status.text = "Original controls restored."
    _save_audio_settings()

func _is_supported_alternate_key(code: int) -> bool:
    # Native menu focus and capture recovery keys remain reserved.
    return (code >= KEY_A and code <= KEY_Z) or (code >= KEY_0 and code <= KEY_9) or (code >= KEY_KP_0 and code <= KEY_KP_9) or (code >= KEY_F1 and code <= KEY_F12) or code in [KEY_COMMA,KEY_PERIOD,KEY_SEMICOLON,KEY_APOSTROPHE,KEY_SLASH,KEY_BACKSLASH,KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_MINUS,KEY_EQUAL,KEY_KP_ADD,KEY_KP_SUBTRACT,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END,KEY_INSERT]

func _alternate_key_label(code: int) -> String:
    if code >= KEY_KP_0 and code <= KEY_KP_9:
        return "NUM " + str(code - KEY_KP_0)
    return OS.get_keycode_string(code)

func _keyboard_controls_guide() -> String:
    return "KEYBOARD AND MOUSE\nWalk: %s, %s, %s, %s.\nLook: mouse or %s, %s, %s, %s.\n%s: desk. %s: use. %s: end day. %s: pause / back.\n%s / %s: price. %s / %s: catalogue pages.\n%s: help. %s: read. %s: stop speech. %s: keepsake. %s: repeat notice.\n%s: toggle speech. %s: read catalogue.\nOpen the desk without walking. Buy, stock and price items; close the desk to let customers shop.\nTab and Shift+Tab: move menu focus. Enter: select. Custom move and interact keys also work in supported menus." % [_display_binding("forward","W / UP"),_display_binding("backward","S / DOWN"),_display_binding("left","A / LEFT"),_display_binding("right","D / RIGHT"),_display_binding("turn_left","J"),_display_binding("turn_right","L"),_display_binding("look_up","I"),_display_binding("look_down","K"),_display_binding("desk","TAB"),_display_binding("interact","E"),_display_binding("end_day","N"),_display_binding("back","ESC"),_display_binding("price_up","+ / ="),_display_binding("price_down","-"),_display_binding("page_prev","PAGE UP"),_display_binding("page_next","PAGE DOWN"),_display_binding("help","F1"),_display_binding("read","F2"),_display_binding("stop_read","F4"),_display_binding("memory","F3"),_display_binding("notice","F5"),_display_binding("toggle_read","F6"),_display_binding("read_catalogue","F7")]

func _refresh_keyboard_guidance() -> void:
    if keyboard_title_hint != null:
        keyboard_title_hint.text = "SPEECH: %s / PAD %s  ·  READ: %s" % [_display_binding("toggle_read","F6"),_pad_label("toggle_read"),_display_binding("read","F2")]
    if keyboard_splash_hint != null:
        keyboard_splash_hint.text = "OLD THINGS, NEW DAYS · INTERNAL PLAYTEST ONLY\nPress %s or pad %s to enable read aloud." % [_display_binding("toggle_read","F6"),_pad_label("toggle_read")]
    if keyboard_speech_help != null:
        keyboard_speech_help.text = "%s / PAD %s: toggle speech (also at title).\n%s / PAD %s: read focus.\n%s: read current catalogue.\n%s: stop speech." % [_display_binding("toggle_read","F6"),_pad_label("toggle_read"),_display_binding("read","F2"),_pad_label("read"),_display_binding("read_catalogue","F7"),_display_binding("stop_read","F4")]
    if help_guide_text != null:
        var old_text: String = help_guide_text.text
        var start: int = old_text.find("KEYBOARD AND MOUSE")
        var finish: int = old_text.find("\n\nCONTROLLER",start)
        if start >= 0 and finish > start:
            help_guide_text.text = old_text.substr(0,start) + _keyboard_controls_guide() + old_text.substr(finish)
    if desk_close_button != null:
        desk_close_button.text = "CLOSE" if alternate_keys.has("desk") else "CLOSE / TAB"
        desk_close_button.tooltip_text = "Close the desk. Desk key: " + _display_binding("desk","TAB")
    if keyboard_day_cancel != null:
        keyboard_day_cancel.text = "KEEP SHOPPING" if alternate_keys.has("back") else "KEEP SHOPPING / ESC"
        keyboard_day_cancel.tooltip_text = "Cancel day closure. Back key: " + _display_binding("back","ESC")
    if keyboard_reno_back != null:
        keyboard_reno_back.text = "BACK" if alternate_keys.has("back") else "BACK / ESC"
        keyboard_reno_back.tooltip_text = "Return. Back key: " + _display_binding("back","ESC")
    if keyboard_title_help != null:
        keyboard_title_help.text = "HOW TO PLAY" if alternate_keys.has("help") else "HOW TO PLAY  (F1)"
    if keyboard_help_heading != null:
        keyboard_help_heading.text = "HOW TO PLAY · CONTROLS  (%s)" % _display_binding("help","F1")
    if voice_button != null:
        _refresh_voice_button()

func _keyboard_mode_description() -> String:
    return "Custom keys replace defaults. Tab and Enter still navigate menus." if replace_original_keys else "Custom keys are extra shortcuts. Original keys remain active."

func _valid_keyboard_configuration(bindings: Dictionary, replacing: bool) -> bool:
    for action_name in bindings:
        if not KEYBOARD_DEFAULTS.has(action_name) or not _is_supported_alternate_key(int(bindings[action_name])):
            return false
    var used: Dictionary = {}
    for action_name in KEYBOARD_DEFAULTS:
        var codes: Array = []
        if not replacing or not bindings.has(action_name):
            codes.append_array(KEYBOARD_DEFAULTS[action_name])
        if bindings.has(action_name):
            codes.append(int(bindings[action_name]))
        for code in codes:
            if used.has(code) and used[code] != action_name:
                return false
            used[code] = action_name
    return true

func _toggle_keyboard_replacement() -> bool:
    var next_mode: bool = not replace_original_keys
    if not _valid_keyboard_configuration(alternate_keys, next_mode):
        keyboard_status.text = "Conflict: restore the reused keys first, or Reset all."
        if spoken_ui:
            _speak_short(keyboard_status.text)
        return false
    replace_original_keys = next_mode
    _refresh_keyboard_keys()
    keyboard_status.text = _keyboard_mode_description()
    _save_audio_settings()
    if spoken_ui:
        _speak_short(keyboard_status.text)
    return true

func _clear_alternate_key(action_name: String) -> bool:
    if not KEYBOARD_DEFAULTS.has(action_name):
        return false
    var candidate: Dictionary = alternate_keys.duplicate()
    candidate.erase(action_name)
    if not _valid_keyboard_configuration(candidate, replace_original_keys):
        return false
    alternate_keys = candidate
    return true

func _assign_keyboard_key(action_name: String, new_code: int) -> bool:
    if not KEYBOARD_DEFAULTS.has(action_name) or not _is_supported_alternate_key(new_code):
        return false
    var candidate: Dictionary = alternate_keys.duplicate()
    candidate[action_name] = new_code
    if not _valid_keyboard_configuration(candidate, replace_original_keys):
        return false
    alternate_keys = candidate
    return true

func _keyboard_action_matches(action_name: String, code: int) -> bool:
    if _alternate_pressed(action_name, code):
        return true
    if replace_original_keys and alternate_keys.has(action_name):
        return false
    return code in KEYBOARD_DEFAULTS.get(action_name, [])

func _keyboard_action_down(action_name: String) -> bool:
    if _alternate_down(action_name):
        return true
    if replace_original_keys and alternate_keys.has(action_name):
        return false
    for code in KEYBOARD_DEFAULTS.get(action_name, []):
        if Input.is_key_pressed(int(code)):
            return true
    return false

# Validate the complete set, not insertion order. In replacement mode a
# retired default can legitimately be assigned to another action.
func _restore_keyboard_preferences(prefs: Dictionary) -> void:
    var stored: Variant = prefs.get("alternate_keys", {})
    var replacing: bool = prefs.get("replace_original_keys", false) == true
    var candidate: Dictionary = {}
    if stored is Dictionary:
        for action_name in stored:
            if stored[action_name] is int or stored[action_name] is float:
                candidate[str(action_name)] = int(stored[action_name])
    if _valid_keyboard_configuration(candidate,replacing):
        alternate_keys = candidate
        replace_original_keys = replacing
    else:
        alternate_keys.clear()
        replace_original_keys = false

func _alternate_pressed(action_name: String, event_code: int) -> bool:
    return int(alternate_keys.get(action_name, 0)) == event_code and event_code > 0

func _alternate_down(action_name: String) -> bool:
    var code: int = int(alternate_keys.get(action_name, 0))
    return code > 0 and Input.is_key_pressed(code)

func _display_binding(action_name: String, original: String) -> String:
    var custom: int = int(alternate_keys.get(action_name,0))
    return _alternate_key_label(custom) if _is_supported_alternate_key(custom) else original

# Legacy shortcut lookup for diagnostics/compatibility. Runtime dispatch now
# matches the action directly so an original key can be disabled safely.
func _resolved_extra_key(event: InputEventKey) -> int:
    if not event.pressed or event.echo or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
        return event.keycode
    for action_name in EXTRA_KEY_DEFAULT_EVENTS:
        if _alternate_pressed(str(action_name),event.keycode):
            return int(EXTRA_KEY_DEFAULT_EVENTS[action_name])
    return event.keycode

# Capture before normal GUI or gameplay dispatch. A rejected key or a key
# already bound to another action must not activate that action during editing.
func _capture_keyboard_binding(event: InputEvent) -> bool:
    if keyboard_ui == null or not keyboard_ui.visible or keyboard_pending.is_empty() or not event is InputEventKey:
        return false
    if not event.pressed or event.echo:
        return true
    if event.keycode == KEY_ESCAPE:
        keyboard_pending = ""
        keyboard_status.text = "Changed nothing."
    elif event.keycode == KEY_DELETE or event.keycode == KEY_BACKSPACE:
        if _clear_alternate_key(keyboard_pending):
            keyboard_status.text = "Default restored."
            keyboard_pending = ""
            _save_audio_settings()
        else:
            keyboard_status.text = "EDIT " + str(keyboard_buttons[keyboard_pending].get_meta("key_display")) + " · DEFAULT IN USE · RESET OR REBIND FIRST"
    elif not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed) and _assign_keyboard_key(keyboard_pending,event.keycode):
        keyboard_status.text = "Saved replacement." if replace_original_keys else "Saved extra shortcut."
        keyboard_pending = ""
        _save_audio_settings()
    else:
        keyboard_status.text = "EDIT " + str(keyboard_buttons[keyboard_pending].get_meta("key_display")) + " · KEY IN USE OR RESERVED · TRY ANOTHER"
    _refresh_keyboard_keys()
    return true

func _refresh_accessibility_buttons() -> void:
    if accessibility_buttons.size() != 7:
        return
    # Pictogram + short predictable state; explanations stay in the detail lane.
    var feature_names := ["LARGE TYPE", "CONTRAST", "LESS MOTION", "PICTURE HINTS", "SMALL HUD", "CALM CAMERA", "SOFT LIGHT"]
    var feature_states := [large_text, high_contrast, reduced_motion, picture_guides, compact_hud, gentle_camera, soft_lighting]
    var feature_details := [
        "Slightly larger text across existing menus. For double text in this page, use SETTINGS 200%.", "White text and dark surfaces",
        "Turns off cosmetic motion", "Shows illustrated prompts",
        "Smaller on-screen text panels", "Softer mouse camera movement",
        "Gentler world lighting"
    ]
    for i in range(accessibility_buttons.size()):
        accessibility_buttons[i].text = "%s     %s" % [feature_names[i], "ON" if feature_states[i] else "OFF"]
        _set_settings_detail(accessibility_buttons[i],feature_details[i])
    if mouse_speed_button != null:
        mouse_speed_button.text = "MOUSE LOOK SPEED:  " + str(LOOK_SPEED_LABELS[mouse_speed_mode])

func _refresh_font_button() -> void:
    if font_style_button != null:
        font_style_button.text = "TYPEFACE: " + ("CLEAR" if font_mode == 1 else "STANDARD")
        _set_settings_detail(font_style_button,"CLEAR uses Atkinson Hyperlegible Next. STANDARD uses Inter. The default font is retained if a font resource is unavailable.")

func _toggle_ui_font(qa_ui_only: bool = false) -> void:
    font_mode = 1 - font_mode
    _refresh_font_button()
    _apply_accessibility(qa_ui_only)
    _save_audio_settings()

func _cycle_narration_rate() -> void:
    narration_rate_index = (narration_rate_index + 1) % NARRATION_RATES.size()
    _refresh_voice_button()
    _save_audio_settings()
    if spoken_ui:
        _speak_short(narration_rate_button.text)

func _cycle_narration_pitch() -> void:
    narration_pitch_index = (narration_pitch_index + 1) % NARRATION_PITCHES.size()
    _refresh_voice_button()
    _save_audio_settings()
    if spoken_ui:
        _speak_short(narration_pitch_button.text)

func _refresh_voice_button() -> void:
    if narration_rate_button != null:
        narration_rate_button.text = "SPEECH SPEED: %s" % ["SLOW", "NORMAL", "FAST", "FASTER"][narration_rate_index]
        _set_settings_detail(narration_rate_button,"Change narration speed. Enter cycles through four speeds.")
    if narration_pitch_button != null:
        narration_pitch_button.text = "SPEECH PITCH: %s" % ["LOW", "NORMAL", "HIGH"][narration_pitch_index]
        _set_settings_detail(narration_pitch_button,"Change narration pitch. Enter cycles through three pitches.")
    if voice_button != null:
        var voice_available: bool = _system_english_voice_available()
        voice_button.text = "READ ALOUD    %s" % ("ON" if spoken_ui else "OFF")
        _set_settings_detail(voice_button,"Optional English system voice. Turn off anytime. %s repeats focused information. %s stops narration." % [_display_binding("read","F2"),_display_binding("stop_read","F4")])
        if not voice_available and not qa_mode and DisplayServer.get_name() != "headless":
            voice_button.text += " · NO SYSTEM VOICE"
            _set_settings_detail(voice_button,"No English system voice found. Install an English voice in your operating system. Pictures and captions remain available.")

func _system_english_voice_available() -> bool:
    if qa_mode or DisplayServer.get_name() == "headless":
        return false
    if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
        return false
    return not DisplayServer.tts_get_voices_for_language("en").is_empty()

func _toggle_spoken_ui() -> void:
    spoken_ui = not spoken_ui
    _refresh_voice_button()
    if not spoken_ui and not qa_mode and DisplayServer.get_name() != "headless" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
        DisplayServer.tts_stop()
    _save_audio_settings()
    narration_context_menu = null
    if spoken_ui:
        _speak_short("Read aloud on. %s reads focused information. %s reads the shop catalogue. %s stops speech. %s turns read aloud off." % [_display_binding("read","F2"),_display_binding("read_catalogue","F7"),_display_binding("stop_read","F4"),_display_binding("toggle_read","F6")])

func _effective_narration_volume() -> int:
    return roundi(65.0 * clampf(master_volume,0.0,1.0) * clampf(narration_volume,0.0,1.0))

func _refresh_narration_volume() -> void:
    if narration_volume_label != null:
        narration_volume_label.text = "VOLUME  ·  %d%%" % roundi(narration_volume * 100.0)
    if narration_volume_slider != null:
        narration_volume_slider.set_value_no_signal(narration_volume)
        if settings_detail_owner == narration_volume_slider:
            _show_settings_detail(narration_volume_slider)

func _change_narration_volume(value: float) -> void:
    narration_volume = clampf(value,0.0,1.0)
    _refresh_narration_volume()
    _save_audio_settings()
    if _effective_narration_volume() == 0:
        if _system_english_voice_available():
            DisplayServer.tts_stop()
    elif spoken_ui and narration_volume_slider != null:
        _speak_short(_accessible_range_description(narration_volume_slider))

func _speak_range_focus(control: Range) -> void:
    if spoken_ui and control != null and control.is_visible_in_tree():
        _speak_short(_accessible_range_description(control))

func _speak_short(text_to_read: String, interrupt: bool = true) -> void:
    var loudness: int = _effective_narration_volume()
    if text_to_read.is_empty() or loudness <= 0:
        return
    narration_generation += 1
    last_narration_text = text_to_read
    if qa_mode:
        qa_narration_requests += 1
        return
    if not _system_english_voice_available():
        return
    var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("en")
    if voices.is_empty():
        return
    DisplayServer.tts_speak(text_to_read, voices[0], loudness, NARRATION_PITCHES[narration_pitch_index], NARRATION_RATES[narration_rate_index], 0, interrupt)

func _announce_latest_notice(text_to_read: String, prior_generation: int) -> void:
    if not spoken_ui or not playing or text_to_read.is_empty() or last_status_message != text_to_read:
        return
    # Explicit transaction narration may already have spoken the exact notice.
    # Otherwise queue the latest update after synchronous focus changes.
    if narration_generation != prior_generation and last_narration_text == text_to_read:
        return
    _speak_short(text_to_read, false)

func _accessible_button_description(button: Button) -> String:
    # Explicit F2 gives both the short visible label and its purpose. Automatic
    # focus announcements stay short to avoid overwhelming auditory navigation.
    if button == null:
        return ""
    var label: String = button.text.strip_edges()
    var explanation: String = str(button.get_meta("input_detail",button.tooltip_text)).strip_edges()
    var description: String = label
    if not explanation.is_empty() and explanation != label:
        description = explanation if label.is_empty() else label + ". " + explanation
    if button.disabled:
        description += ". Unavailable."
    return description

func _accessible_range_description(control: Range) -> String:
    if control == null:
        return ""
    var title: String = str(control.get_meta("read_aloud_label", "ADJUSTMENT"))
    var percent: int = roundi(control.value * 100.0)
    return "%s: %d percent. Use left or right arrows or the directional pad to adjust." % [title, percent]

func _desk_accessible_context() -> String:
    var context: String = "Day %d. Cash %d dollars. Sales %d of %d. Catalogue page %d of %d." % [day, cash, day_sales, _daily_sales_target(), desk_page + 1, ceili(float(PRODUCTS.size()) / float(CATALOG_PAGE_SIZE))]
    context += " Sales catalogue." if not desk_backroom_mode else " Reserve catalogue. %d of %d paid reserve spaces occupied." % [_backroom_total(),_active_backroom_capacity()]
    if carrying >= 0:
        context += " Carrying %s. Choose Stock to place it or Store in the reserve catalogue." % str(PRODUCTS[carrying]["name"])
    if customer_phase in ["enter", "face_shelf", "browse", "needs_help", "pickup", "checkout", "face_checkout", "place_basket", "pay"]:
        context += " " + _customer_request_summary()
        if customer_phase == "needs_help":
            context += " Choose Find Item to locate the requested product. Back to Help returns to Help Shopper, Other Item, Use Requested Item, or Let Shopper Go, as available."
    if tutorial_active and tutorial_step >= 0 and tutorial_step < TUTORIAL_INSTRUCTIONS.size():
        context += " " + _tutorial_instruction(true)
    context += " %s reads all nine items on this page. %s and %s change page. Controller %s and %s also change page; %s reads focused information. All 9 reveals every action on the page. Close the desk to let shoppers continue." % [_display_binding("read_catalogue","F7"),_display_binding("page_prev","Page Up"),_display_binding("page_next","Page Down"),_pad_label("page_prev"),_pad_label("page_next"),_pad_label("read")]
    return context

# A focus-independent catalogue description includes products whose disabled
# actions cannot receive keyboard focus. No transaction, time or camera change.
func _desk_catalogue_readout() -> String:
    var result: PackedStringArray = []
    result.append(_desk_accessible_context())
    for row_index in range(CATALOG_PAGE_SIZE):
        var i: int = _catalog_index(row_index)
        if i < 0 or i >= PRODUCTS.size():
            continue
        var name: String = str(PRODUCTS[i]["name"])
        var price_text: String = "Next unit %d dollars" % _next_unit_price(i) if stock[i] > 0 else "No unit on sale; asking price %d dollars" % prices[i]
        var available: String = "Buy: " + _backroom_explanation(i,_backroom_buy_block(i)) if desk_backroom_mode else "Buy: " + _catalogue_buy_explanation(i,_catalogue_buy_block(i))
        var item: String = "%d. %s. Cost %d dollars. %s. %d on display, %d in reserve. Shared display %d of %d. %s" % [row_index+1,name,_supplier_cost(i),price_text,stock[i],backroom_stock[i],_shelf_inventory_count(_product_shelf(i)),SHELF_CAPACITY,available]
        if not desk_show_all and row_index >= 3:
            item += " Reveal with All 9."
        result.append(item)
    return "\n".join(result)

# On-demand spoken world information, independent of picture-guide visibility.
# Read actual sale quantities and condition-adjusted prices without changing
# inventory, targeting, timing, interaction permissions or the save schema.
func _spoken_shelf_summary(slot: int) -> String:
    if slot<0 or slot>=SHELF_LABELS.size():
        return ""
    var summary: String="Shelf %d. %s. %d of %d places occupied." % [slot+1,SHELF_LABELS[slot],_shelf_inventory_count(slot),SHELF_CAPACITY]
    for sku in range(PRODUCTS.size()):
        if _product_shelf(sku)!=slot or stock[sku]<=0:
            continue
        var low: int=999
        var high: int=0
        for ordinal in range(stock[sku]):
            var asking: int=_unit_asking_price(sku,ordinal)
            low=mini(low,asking)
            high=maxi(high,asking)
        var cost_text: String="%d dollars each" % low if low==high else "%d to %d dollars each" % [low,high]
        summary+=" %s, %d available, %s." % [PRODUCTS[sku]["name"],stock[sku],cost_text]
    if _shelf_inventory_count(slot)==0:
        summary+=" Empty shelf."
    return summary

func _spoken_world_target(collider: Object) -> String:
    var result: String=""
    var finish_action: String=_finish_control_action(collider)
    var use_key: String=_pad_label("use") if tutorial_uses_controller else _display_binding("interact","E")
    var desk_key: String=_pad_label("desk") if tutorial_uses_controller else _display_binding("desk","Tab")
    if not finish_action.is_empty():
        result="Decoration station. %s. %s. Press %s to interact." % [finish_action,_decoration_control_hint(finish_action),use_key]
    elif _backroom_from_collider(collider) and not tutorial_active:
        result="Stockroom. %s. Reserve %d of %d. Use %s to manage stock at the desk." % [_reserve_action_label(collider),_backroom_total(),_active_backroom_capacity(),desk_key]
    elif _counter_from_view_collider(collider):
        result="Shop counter. Press %s or %s for the shop desk." % [use_key,desk_key]
    else:
        var sku: int=_shelf_from_view_collider(collider)
        if collider is StaticBody3D and collider.has_meta("item_index"):
            result=_spoken_shelf_summary(int(collider.get_meta("item_index",-1)))
        elif sku>=0 and sku<PRODUCTS.size():
            result=_spoken_shelf_summary(_product_shelf(sku))
    if carrying>=0 and carrying<PRODUCTS.size():
        var destination: int=_product_shelf(carrying)
        if _near_matching_shelf():
            result+=" Matching shelf nearby. Press %s to place the item, or use Stock at the desk." % use_key
        else:
            result+=" Target shelf %d, %s. You can open the desk with %s and choose Stock without aiming at a shelf." % [destination+1,SHELF_LABELS[destination],desk_key]
    if result.is_empty():
        result="No display in view. Press %s for the shop desk." % desk_key
    return result.strip_edges()

# Direct visible labels, rather than the focused action alone, explain
# confirmations and other dialogs. Specific dense panels use readable summaries.
func _menu_context_text(menu: Control) -> String:
    if menu == null:
        return ""
    if menu == desk_ui:
        return _desk_accessible_context()
    if menu == ledger_ui:
        return (keepsake_album_caption.text if keepsake_album_mode else ledger_text.text)
    if menu == renovation_catalog_ui:
        if renovation_confirmation_active:
            return renovation_confirmation_item.text + ". " + renovation_confirmation_amounts.text + ". " + renovation_confirmation_note.text
        return renovation_catalog_status.text + ". " + renovation_preview_caption.text
    if menu == settings_ui:
        return "Audio and accessibility settings. Use Tab to move between controls. %s toggles read aloud; %s reads the selected value; %s stops speech." % [_display_binding("toggle_read","F6"),_display_binding("read","F2"),_display_binding("stop_read","F4")]
    if menu == keyboard_ui:
        return "Keyboard shortcuts. " + keyboard_status.text
    if menu == controller_ui:
        return "Controller buttons. " + controller_status.text
    if menu == controller_pick_ui:
        return "Choose a controller button. " + controller_pick_status.text
    if menu == controller_sticks_ui:
        return "Sticks and sensitivity. Choose an option to change it. Controller editing uses default A, B and directional pad."
    if menu == help_ui:
        return "How to play. Select the guide and press %s or controller %s to read its instructions." % [_display_binding("read","F2"),_pad_label("read")]
    if menu == title_ui:
        return "Old Things, New Days. Main menu. " + title_status.text + ". %s or controller %s toggles read aloud. Tab moves focus, Enter selects." % [_display_binding("toggle_read","F6"),_pad_label("toggle_read")]
    var fields: PackedStringArray = []
    for item in menu.get_children():
        if item is Label and (item as Label).is_visible_in_tree():
            var content: String = (item as Label).text.strip_edges()
            if not content.is_empty():
                fields.append(content)
        elif item is RichTextLabel and item.is_visible_in_tree():
            var content: String = (item as RichTextLabel).get_parsed_text().strip_edges()
            if not content.is_empty():
                fields.append(content)
    return ". ".join(fields)

func _focused_readout(focused: Control = null) -> String:
    var active: Control = _active_controller_menu()
    if focused == null:
        focused = get_viewport().gui_get_focus_owner()
    if focused != null and (not focused.is_visible_in_tree() or (active != null and not active.is_ancestor_of(focused))):
        focused = null
    if splash_ui != null and splash_ui.visible:
        return "Old Things, New Days. Enter skips the opening. %s toggles read aloud." % _display_binding("toggle_read","F6")
    if focused == desk_zoom_notice_scroll and focused != null:
        return "Latest shop notice. " + desk_notice_label.text
    if focused == keyboard_speech_help and focused != null:
        return keyboard_speech_help.text
    if focused == help_guide_scroll and focused != null and help_guide_text != null:
        return help_guide_text.text
    if focused == keepsake_album_scroll and focused != null and keepsake_album_caption != null:
        return keepsake_album_caption.text + ". Left or right scrolls the story. Tab or up and down changes focus."
    if focused is Range:
        return _accessible_range_description(focused as Range)
    if active == desk_ui and (focused == desk_page_label or focused == desk_show_all_button or focused == desk_prev_button or focused == desk_next_button):
        var action: String = _accessible_button_description(focused as Button) if focused is Button else ""
        return _desk_catalogue_readout() + ". " + action
    if active != null:
        var context: String = _menu_context_text(active)
        if focused is Button:
            var button_info: String = _accessible_button_description(focused as Button)
            return (context + ". " if not context.is_empty() else "") + "Selected: " + button_info
        return context + ". Use Tab or the directional pad to select a control."
    if focused is Button:
        return _accessible_button_description(focused as Button)
    if playing:
        var status: String = "Day %d. Cash %d dollars. %d sales today." % [day, cash, day_sales]
        if customer_target >= 0 and customer_phase != "idle":
            status += " " + _customer_request_summary()
            if last_customer_appearance >= 0:
                status += " " + _shopper_story(last_customer_appearance)
        if carrying >= 0:
            status += " Carrying %s." % str(PRODUCTS[carrying]["name"])
        if tutorial_active and tutorial_step >= 0 and tutorial_step < TUTORIAL_INSTRUCTIONS.size():
            status += " " + _tutorial_instruction(true)
        elif _world_guides_available():
            status += " " + _spoken_world_target(_query_view_collider())
        if not last_status_message.is_empty():
            status += " Latest notice: " + last_status_message
        if memory_card != null and memory_card.visible:
            status += " A keepsake is available. Press %s to read or dismiss it." % _display_binding("memory","F3")
        status += " Press %s or controller %s to open the shop desk without walking." % [_display_binding("desk","Tab"),_pad_label("desk")]
        return status
    return "Old Things, New Days. %s toggles read aloud. Tab moves focus." % _display_binding("toggle_read","F6")

func _read_focused_control() -> void:
    if show_me_active and help_ui.visible:
        _read_show_me()
        return
    if control_practice_stage > 0 and _world_guides_available():
        _speak_tutorial_step()
        return
    _speak_short(_focused_readout())

# F6 also works at launch and before normal GUI navigation. F7 is read-only
# and only valid for the actual open shop catalogue, never an obscured modal.
func _handle_accessible_global_hotkey(event: InputEvent) -> bool:
    if not event is InputEventKey or not event.pressed or event.echo or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
        return false
    if keyboard_ui != null and keyboard_ui.visible and not keyboard_pending.is_empty():
        return false
    if _keyboard_action_matches("toggle_read",event.keycode):
        _toggle_spoken_ui()
        if spoken_ui and splash_ui != null and splash_ui.visible:
            _skip_splash()
        return true
    if _keyboard_action_matches("read_catalogue",event.keycode) and playing and desk_ui != null and desk_ui.is_visible_in_tree() and not _world_ui_blocks_gameplay():
        _speak_short(_desk_catalogue_readout())
        return true
    return false

# Process F2 before modal-specific early returns. Previously read-aloud worked
# in the shop but silently failed in Help, bargaining, confirmation dialogs and
# the keyboard-shortcut panel. It must remain reachable inside all these UIs.
func _handle_read_aloud_hotkey(event: InputEvent) -> bool:
    if event is InputEventKey and event.pressed and not event.echo and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed):
        if _keyboard_action_matches("read", event.keycode):
            _read_focused_control()
            get_viewport().set_input_as_handled()
            return true
        if _keyboard_action_matches("notice",event.keycode) and playing:
            if not last_status_message.is_empty():
                if hud_message != null:
                    hud_message.text = last_status_message
                    _layout_world_notice()
                message_time = 60.0 if relaxed_mode or spoken_ui else 6.0
                if spoken_ui:
                    _speak_short(last_status_message)
            get_viewport().set_input_as_handled()
            return true
        if _keyboard_action_matches("stop_read",event.keycode):
            if _system_english_voice_available():
                DisplayServer.tts_stop()
            get_viewport().set_input_as_handled()
            return true
    return false

func _speak_button_focus(button: Button) -> void:
    if spoken_ui and button != null and button.is_visible_in_tree():
        _speak_short(_accessible_button_description(button) if desk_ui != null and desk_ui.visible and desk_ui.is_ancestor_of(button) else button.text)

func _cycle_mouse_speed() -> void:
    mouse_speed_mode = (mouse_speed_mode + 1) % LOOK_SPEED_MULTIPLIERS.size()
    _refresh_accessibility_buttons()
    _save_audio_settings()

func _toggle_accessibility(which: int, qa_ui_only: bool = false) -> void:
    if which == 0:
        large_text = not large_text
    elif which == 1:
        high_contrast = not high_contrast
    elif which == 2:
        reduced_motion = not reduced_motion
    elif which == 3:
        picture_guides = not picture_guides
    elif which == 4:
        compact_hud = not compact_hud
    elif which == 5:
        gentle_camera = not gentle_camera
    elif which == 6:
        soft_lighting = not soft_lighting
    else:
        return
    # Only text size and compact HUD qualify for the DEV 144 QA path.
    _apply_accessibility(qa_ui_only and which in [0,4])
    _refresh_picture_guides()
    _refresh_accessibility_buttons()
    _refresh_ui()
    _save_audio_settings()

# Wall-mounted selector on the existing front-left wall. No aisle furniture.
# Removable visual separators fit the 40 mm gap between merchandise cells.
# No new collision shapes, storage capacity or ledger entries.
func _create_retail_dividers(body: Node3D) -> void:
    var group := Node3D.new()
    group.name="RetailDividers"
    body.add_child(group)
    for tier in range(2):
        var rail := Node3D.new()
        rail.name="DividerTier%d" % tier
        group.add_child(rail)
        for x in [-0.285,0.285]:
            var divider: Node3D = _box(rail,Vector3(x,0.08,0.48),Vector3(0.024,0.16,0.70),Color("89765d"),"CellDivider")
            var mesh: MeshInstance3D = divider.get_child(0) as MeshInstance3D
            var slot: int=int(body.get_meta("item_index",-1))
            mesh.set_meta("divider_finish_slot",slot)
            mesh.material_override=_divider_finish_for_slot(slot)
            retail_divider_meshes.append(mesh)
    group.visible=false

# Hardware follows the effective wood finish except on painted tech fixtures.
func _divider_finish_for_slot(slot: int) -> Material:
    var preset: int=decoration_draft_wood if decoration_preview_active else retail_finish_index
    if slot>=0 and slot<retail_local_finishes.size():
        if retail_local_finishes[slot]>=0:
            preset=retail_local_finishes[slot]
    if slot>=0 and slot<SHELF_FIXTURE_PROFILES.size() and str(SHELF_FIXTURE_PROFILES[slot])=="tech_bench":
        preset=3
    var finishes: Array[StandardMaterial3D]=retail_divider_comfort_finishes if high_contrast else retail_divider_finishes
    if preset>=0 and preset<finishes.size():
        return finishes[preset]
    return retail_divider_plain if high_contrast else retail_divider_material

func _sync_retail_divider_finishes() -> void:
    for mesh in retail_divider_meshes:
        if is_instance_valid(mesh):
            var desired: Material=_divider_finish_for_slot(int(mesh.get_meta("divider_finish_slot",-1)))
            if mesh.material_override!=desired:
                mesh.material_override=desired

func _sync_retail_dividers(slot: int) -> void:
    if slot<0 or slot>=shelves.size():
        return
    var body: Node3D = shelves[slot]
    var group: Node3D = body.get_node_or_null("RetailDividers") as Node3D
    if group==null:
        return
    var profile: String = str(SHELF_FIXTURE_PROFILES[slot])
    for tier in range(2):
        var cell: Vector3 = _fixture_cell_layout(profile,tier*3,slot in retail_raised_slots)
        (group.get_node("DividerTier%d" % tier) as Node3D).position.y=cell.y
    group.visible=slot in retail_divided_slots

func _toggle_retail_dividers() -> bool:
    if not _can_change_retail_finish() or retail_finish_target<0 or retail_finish_target>=shelves.size():
        return false
    var previous: Array[int]=retail_divided_slots.duplicate()
    if retail_finish_target in retail_divided_slots:
        retail_divided_slots.erase(retail_finish_target)
    else:
        retail_divided_slots.append(retail_finish_target)
        retail_divided_slots.sort()
    _sync_retail_dividers(retail_finish_target)
    _sync_local_finish_signs()
    if not _save_game():
        retail_divided_slots.assign(previous)
        _sync_retail_dividers(retail_finish_target)
        _sync_local_finish_signs()
        return _decoration_save_failed()
    # Only after the successful save, return to fixed slots for installed
    # dividers or repack when removed. A rejected save leaves the old layout.
    _refresh_shelf(retail_finish_target)
    _message("Shelf %02d: dividers %s. No charge." % [retail_finish_target+1,"installed" if retail_finish_target in retail_divided_slots else "removed"])
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

func _create_retail_finish_board() -> void:
    retail_finish_board = _box(world,Vector3(-8.46,1.65,7.65),Vector3(1.65,0.64,0.12),Color("35463b"),"RetailFinishBoard",true) as StaticBody3D
    retail_finish_board.rotation.y=PI/2.0
    retail_finish_board.set_meta("kind","retail_finish")
    retail_finish_sign=Label3D.new()
    retail_finish_sign.position=Vector3(0,0.10,0.075)
    retail_finish_sign.font_size=32
    retail_finish_sign.pixel_size=0.0027
    retail_finish_sign.outline_size=2
    retail_finish_sign.modulate=Color("fff1ce")
    retail_finish_board.add_child(retail_finish_sign)
    for i in range(RETAIL_FINISH_COLORS.size()):
        var sample: Node3D = _box(retail_finish_board,Vector3(-0.50+float(i)*0.50,-0.20,0.075),Vector3(0.40,0.13,0.025),RETAIL_FINISH_COLORS[i],"WoodSample%d" % i)
        var mesh: MeshInstance3D = sample.get_child(0) as MeshInstance3D
        var material: StandardMaterial3D = mesh.material_override as StandardMaterial3D
        material.roughness=0.78
    retail_target_board = _box(world,Vector3(-8.46,1.65,6.30),Vector3(1.05,0.64,0.12),Color("35463b"),"RetailTargetBoard",true) as StaticBody3D
    retail_target_board.rotation.y=PI/2.0
    retail_local_board = _box(world,Vector3(-8.46,1.65,5.15),Vector3(1.05,0.64,0.12),Color("35463b"),"RetailLocalBoard",true) as StaticBody3D
    retail_local_board.rotation.y=PI/2.0
    retail_target_sign=_make_finish_control_label(retail_target_board)
    retail_local_sign=_make_finish_control_label(retail_local_board)
    retail_divider_board=_box(world,Vector3(-8.46,2.40,6.30),Vector3(1.05,0.64,0.12),Color("35463b"),"RetailDividerBoard",true) as StaticBody3D
    retail_divider_board.rotation.y=PI/2.0
    retail_divider_sign=_make_finish_control_label(retail_divider_board)
    showroom_layout_board=_box(world,Vector3(-8.46,2.40,5.15),Vector3(1.05,0.64,0.12),Color("35463b"),"ShowroomLayoutBoard",true) as StaticBody3D
    showroom_layout_board.rotation.y=PI/2.0
    showroom_layout_sign=_make_finish_control_label(showroom_layout_board)
    _sync_showroom_layout()
    _sync_retail_finish()

# Register only explicit sales-room architecture. One material per surface kind.
# DEV 133: batch only permanent visual floor strips by finish and spatial zone.
# Keep the original reference meshes and shared theme materials intact for QA,
# and preserve the solid base floor collision. No merchant item is batched.
func _create_floor_plank_batches() -> void:
    if not interior_floor_batches.is_empty():
        return
    for kind in ["floor_dark","floor_light"]:
        var sources: Array = interior_surfaces.get(kind, [])
        for zone in range(4):
            var members: Array[MeshInstance3D] = []
            for source in sources:
                var visual: MeshInstance3D = source as MeshInstance3D
                var local: Transform3D = world.global_transform.affine_inverse() * visual.global_transform
                var source_zone: int = clampi(floori((local.origin.z+8.501)/4.4),0,3)
                if source_zone==zone:
                    members.append(visual)
            if members.is_empty():
                continue
            var instances := MultiMesh.new()
            instances.transform_format = MultiMesh.TRANSFORM_3D
            instances.mesh = members[0].mesh
            instances.instance_count = members.size()
            # Keep the exact submitted CPU transforms for headless QA. The
            # dummy rendering server does not reliably expose instance readback.
            var submitted: Array[Transform3D] = []
            for i in range(members.size()):
                var pose: Transform3D = world.global_transform.affine_inverse()*members[i].global_transform
                submitted.append(pose)
                instances.set_instance_transform(i,pose)
            var batch := MultiMeshInstance3D.new()
            batch.name = "FloorBatch_%s_%d" % [kind,zone]
            batch.multimesh = instances
            batch.material_override = interior_finish_materials[kind]
            batch.cast_shadow = members[0].cast_shadow
            batch.set_meta("floor_finish_kind",kind)
            batch.set_meta("floor_submitted_transforms",submitted)
            world.add_child(batch)
            interior_floor_batches.append(batch)
    _set_floor_plank_batching(true)

# Developer comparison path: no saved state, settings or collisions are changed.
func _set_floor_plank_batching(enabled: bool) -> void:
    if interior_floor_batches.is_empty():
        return
    for batch in interior_floor_batches:
        batch.visible = enabled
    for kind in ["floor_dark","floor_light"]:
        for source in interior_surfaces.get(kind, []):
            (source as MeshInstance3D).visible = not enabled

func _register_interior_surface(holder: Node3D, kind: String) -> void:
    var mesh: MeshInstance3D=holder.get_child(holder.get_child_count()-1) as MeshInstance3D
    if mesh==null:
        return
    if not interior_finish_materials.has(kind):
        interior_finish_materials[kind]=mesh.material_override
        interior_surfaces[kind]=[]
    mesh.material_override=interior_finish_materials[kind]
    (interior_surfaces[kind] as Array).append(mesh)

func _create_interior_finish_controls() -> void:
    interior_wall_board=_box(world,Vector3(8.46,1.65,6.65),Vector3(1.05,0.64,0.12),Color("35463b"),"InteriorWallBoard",true) as StaticBody3D
    interior_wall_board.rotation.y=-PI/2.0
    interior_floor_board=_box(world,Vector3(8.46,1.65,7.85),Vector3(1.05,0.64,0.12),Color("35463b"),"InteriorFloorBoard",true) as StaticBody3D
    interior_floor_board.rotation.y=-PI/2.0
    interior_wall_sign=_make_finish_control_label(interior_wall_board)
    interior_floor_sign=_make_finish_control_label(interior_floor_board)
    interior_apply_board=_box(world,Vector3(8.46,2.40,6.65),Vector3(1.05,0.64,0.12),Color("35463b"),"InteriorApplyBoard",true) as StaticBody3D
    interior_apply_board.rotation.y=-PI/2.0
    interior_cancel_board=_box(world,Vector3(8.46,2.40,7.85),Vector3(1.05,0.64,0.12),Color("35463b"),"InteriorCancelBoard",true) as StaticBody3D
    interior_cancel_board.rotation.y=-PI/2.0
    interior_apply_sign=_make_finish_control_label(interior_apply_board)
    interior_cancel_sign=_make_finish_control_label(interior_cancel_board)
    interior_accessory_board=_box(world,Vector3(8.46,1.65,5.45),Vector3(1.05,0.64,0.12),Color("35463b"),"InteriorAccessoryBoard",true) as StaticBody3D
    interior_accessory_board.rotation.y=-PI/2.0
    interior_accessory_sign=_make_finish_control_label(interior_accessory_board)
    interior_style_board=_box(world,Vector3(8.46,2.40,5.45),Vector3(1.05,0.64,0.12),Color("35463b"),"InteriorStyleBoard",true) as StaticBody3D
    interior_style_board.rotation.y=-PI/2.0
    interior_style_sign=_make_finish_control_label(interior_style_board)
    # The six controls share one shallow matte wall backing. Keep the board
    # bodies and all collision/interaction coordinates unchanged.
    var backing: Node3D=_box(world,Vector3(8.51,2.025,6.65),Vector3(0.032,1.57,3.58),Color("c6c7b8"),"DecorationWallBacking")
    interior_decor_backplate=backing.get_child(0) as MeshInstance3D
    interior_decor_backplate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _sync_interior_finish()

func _sync_accessory_finish() -> void:
    var style: int=decoration_draft_accessory if decoration_preview_active else interior_accessory_index
    var mats: Array[Color]=[accessory_mat_original,Color("788f79"),Color("a77c65"),Color("718b99")]
    var trim: Array[Color]=[Color("d7c6a4"),Color("e4d7b6"),Color("e1c7a2"),Color("d9e1db")]
    var frames: Array[Color]=[Color("896548"),Color("87694c"),Color("654b3d"),Color("a58e70")]
    var papers: Array[Color]=[Color("f1e4c9"),Color("e4e7d3"),Color("ecd8be"),Color("dce6e3")]
    var inks: Array[Color]=[Color("405746"),Color("405746"),Color("694d3c"),Color("385565")]
    var messages: Array=[
        ["OLD THINGS\nNEW DAYS","THANK YOU\nFOR SHOPPING SMALL"],
        ["GROW SLOWLY","GIVE THINGS\nA NEW LIFE"],
        ["FOUND & LOVED","KEEP GOOD\nTHINGS CLOSE"],
        ["A LITTLE\nFRESH START","FIND YOUR\nQUIET CORNER"]
    ]
    if accessory_mat_material!=null:
        accessory_mat_material.albedo_color=mats[style]
    if accessory_stripe_material!=null:
        accessory_stripe_material.albedo_color=trim[style]
    for stripe in accessory_stripes:
        stripe.visible=style!=0
    for i in range(accessory_poster_labels.size()):
        accessory_poster_frames[i].albedo_color=frames[style]
        accessory_poster_papers[i].albedo_color=papers[style]
        accessory_poster_labels[i].modulate=inks[style]
        accessory_poster_labels[i].text=messages[style][i]
    # Existing wall accents retain their original colours in the original style.
    for i in range(accessory_accent_materials.size()):
        accessory_accent_materials[i].albedo_color=accessory_accent_originals[i] if style==0 else (mats[style] if i%2==0 else frames[style])
    if accessory_poster_rule_material!=null:
        accessory_poster_rule_material.albedo_color=papers[style].lerp(inks[style],0.65)
    if accessory_motif_material!=null:
        accessory_motif_material.albedo_color=trim[style]
    for group in accessory_motif_groups:
        if is_instance_valid(group):
            group.visible=int(group.get_meta("accessory_style",0))==style
    _sync_interior_lamp_palette()
    _sync_counter_botanical_finish(style)
    if interior_accessory_sign!=null:
        interior_accessory_sign.text="ACCESSORIES\n%s\nE / A · PREVIEW" % ACCESSORY_NAMES[style]

func _sync_interior_finish() -> void:
    var wall: int=decoration_draft_wall if decoration_preview_active else interior_wall_index
    var floor_style: int=decoration_draft_floor if decoration_preview_active else interior_floor_index
    var palette: Array=INTERIOR_FLOOR_COLORS[floor_style]
    var colors: Dictionary={"wall":INTERIOR_WALL_COLORS[wall],"inset":INTERIOR_INSET_COLORS[wall],"floor_base":palette[0],"floor_dark":palette[1],"floor_light":palette[2]}
    for kind in colors:
        if interior_finish_materials.has(kind):
            var material: StandardMaterial3D=interior_finish_materials[kind]
            material.albedo_color=colors[kind]
    if interior_wall_sign!=null:
        interior_wall_sign.text="WALL %s\n%s\nE / A · PREVIEW" % ["DRAFT" if decoration_preview_active else "FINISH",INTERIOR_WALL_NAMES[wall]]
    if interior_floor_sign!=null:
        interior_floor_sign.text="FLOOR %s\n%s\nE / A · PREVIEW" % ["DRAFT" if decoration_preview_active else "FINISH",INTERIOR_FLOOR_NAMES[floor_style]]
    if interior_style_sign!=null:
        var style: int=_decoration_style_index()
        var style_name: String=DECORATION_STYLE_NAMES[style] if style>=0 else "CUSTOM"
        interior_style_sign.text="STYLE SET\n%s\nE / A · PREVIEW" % style_name
    if interior_apply_sign!=null:
        interior_apply_sign.text="APPLY DECOR\n%d / 4 CHANGED\nE / A · SAVE" % _decoration_change_count() if decoration_preview_active else "APPLY DECOR\nNO DRAFT"
    if interior_cancel_sign!=null:
        interior_cancel_sign.text="CANCEL DECOR\nE / A · REVERT" if decoration_preview_active else "CANCEL DECOR\nNO DRAFT"
    _sync_accessory_finish()
    _sync_decoration_board_presentation()
    _refresh_decoration_preview_summary()

# Only the six theme controls use the enlarged, measured lettering.
# World-space width/height budgets include outline and line spacing.
func _sync_decoration_board_presentation() -> void:
    if interior_decor_backplate!=null:
        var wall: int=decoration_draft_wall if decoration_preview_active else interior_wall_index
        (interior_decor_backplate.material_override as StandardMaterial3D).albedo_color=INTERIOR_WALL_COLORS[wall].lerp(INTERIOR_INSET_COLORS[wall],0.36)
    for label: Label3D in [interior_wall_sign,interior_floor_sign,interior_apply_sign,interior_cancel_sign,interior_accessory_sign,interior_style_sign]:
        if label==null:
            continue
        label.font_size=34 if large_text else 30
        label.modulate=Color.WHITE if high_contrast else Color("fff1ce")
        var font: Font=label.font if label.font!=null else ThemeDB.fallback_font
        var lines: PackedStringArray=label.text.split("\n")
        var width: float=1.0
        for line in lines:
            width=maxf(width,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x+2.0*label.outline_size)
        var height: float=maxf(1.0,float(lines.size())*(font.get_height(label.font_size)+absf(label.line_spacing))+2.0*label.outline_size)
        label.pixel_size=minf(0.0026,minf(0.90/width,0.50/height))

func _start_decoration_preview() -> void:
    if decoration_preview_active:
        return
    decoration_draft_wall=interior_wall_index
    decoration_draft_floor=interior_floor_index
    decoration_draft_wood=retail_finish_index
    decoration_draft_accessory=interior_accessory_index
    decoration_preview_active=true

# Match the active palette by its four values, rather than storing a
# preset identity that could become stale after individual edits.
func _decoration_style_index() -> int:
    var current: Array=[interior_wall_index,interior_floor_index,retail_finish_index,interior_accessory_index]
    if decoration_preview_active:
        current=[decoration_draft_wall,decoration_draft_floor,decoration_draft_wood,decoration_draft_accessory]
    for i in range(DECORATION_STYLES.size()):
        if current==DECORATION_STYLES[i]:
            return i
    return -1

func _decoration_change_count() -> int:
    if not decoration_preview_active:
        return 0
    var count: int=0
    for changed in [decoration_draft_wall!=interior_wall_index,decoration_draft_floor!=interior_floor_index,decoration_draft_wood!=retail_finish_index,decoration_draft_accessory!=interior_accessory_index]:
        if changed:
            count+=1
    return count

func _preview_decoration_style() -> bool:
    if not _can_change_retail_finish():
        return false
    _start_decoration_preview()
    var current: int=_decoration_style_index()
    var next: int=1 if current<0 else (current+1)%DECORATION_STYLES.size()
    var palette: Array=DECORATION_STYLES[next]
    decoration_draft_wall=palette[0]
    decoration_draft_floor=palette[1]
    decoration_draft_wood=palette[2]
    decoration_draft_accessory=palette[3]
    _sync_retail_finish()
    _refresh_ui()
    return true

func _preview_decoration_finish(target: String) -> bool:
    if not _can_change_retail_finish() or target not in ["wall","floor","wood","accessory"]:
        return false
    _start_decoration_preview()
    match target:
        "wall": decoration_draft_wall=(decoration_draft_wall+1)%INTERIOR_WALL_NAMES.size()
        "floor": decoration_draft_floor=(decoration_draft_floor+1)%INTERIOR_FLOOR_NAMES.size()
        "wood": decoration_draft_wood=(decoration_draft_wood+1)%RETAIL_FINISH_NAMES.size()
        "accessory": decoration_draft_accessory=(decoration_draft_accessory+1)%ACCESSORY_NAMES.size()
    _sync_retail_finish()
    # Draft changes are cosmetic only; no save or persistent notice.
    _refresh_ui()
    return true

func _apply_decoration_preview() -> bool:
    if not decoration_preview_active or not _can_change_retail_finish():
        return false
    # Cycling back to the saved palette needs no disk write.
    if _decoration_change_count()==0:
        _discard_decoration_preview()
        _request_ui_cue("confirm")
        _refresh_ui()
        return true
    var old_wall: int=interior_wall_index
    var old_floor: int=interior_floor_index
    var old_wood: int=retail_finish_index
    var old_accessory: int=interior_accessory_index
    interior_accessory_index=decoration_draft_accessory
    interior_wall_index=decoration_draft_wall
    interior_floor_index=decoration_draft_floor
    retail_finish_index=decoration_draft_wood
    decoration_preview_active=false
    if not _save_game():
        interior_wall_index=old_wall
        interior_floor_index=old_floor
        retail_finish_index=old_wood
        interior_accessory_index=old_accessory
        decoration_preview_active=true
        _sync_retail_finish()
        _message("Decoration not saved. Draft retained; retry or cancel.")
        _request_ui_cue("error")
        _refresh_ui()
        return false
    _sync_retail_finish()
    _message("Decoration saved. No charge.")
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

func _discard_decoration_preview() -> void:
    if decoration_preview_active:
        decoration_preview_active=false
        _sync_retail_finish()

func _cancel_decoration_preview() -> bool:
    if not decoration_preview_active or not _can_change_retail_finish():
        return false
    _discard_decoration_preview()
    _refresh_ui()
    return true

func _cycle_interior_finish(wall: bool) -> bool:
    if not _can_change_retail_finish():
        return false
    var previous: int=interior_wall_index if wall else interior_floor_index
    if wall:
        interior_wall_index=(interior_wall_index+1)%INTERIOR_WALL_NAMES.size()
    else:
        interior_floor_index=(interior_floor_index+1)%INTERIOR_FLOOR_NAMES.size()
    _sync_interior_finish()
    if not _save_game():
        if wall:
            interior_wall_index=previous
        else:
            interior_floor_index=previous
        _sync_interior_finish()
        _message("Finish not saved. Previous colour restored.")
        _request_ui_cue("error")
        _refresh_ui()
        return false
    var name: String=INTERIOR_WALL_NAMES[interior_wall_index] if wall else INTERIOR_FLOOR_NAMES[interior_floor_index]
    _message("Interior finish: %s. No charge." % name)
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

func _make_finish_control_label(body: Node3D) -> Label3D:
    var label := Label3D.new()
    label.position=Vector3(0,0,0.075)
    label.font_size=24
    label.pixel_size=0.0026
    label.outline_size=2
    label.modulate=Color("fff1ce")
    body.add_child(label)
    return label

func _local_finish_name() -> String:
    if retail_finish_target<0 or retail_finish_target>=retail_local_finishes.size():
        return "FOLLOW SHOP"
    var preset: int = retail_local_finishes[retail_finish_target]
    return "FOLLOW SHOP" if preset<0 else RETAIL_FINISH_NAMES[preset]

# The theme draft is reversible; fixture transactions are saved independently.
func _decoration_control_hint(action: String) -> String:
    match action:
        "NEXT SHELF": return _selected_fixture_finish_hint()
        "SHELF FINISH": return "Shelf %02d: %s\nSaves now; separate from theme" % [retail_finish_target+1,_local_finish_name()]
        "DIVIDERS": return "Toggle dividers; saves now"
        "LAYOUT": return "Clear display area; saves now"
        "STYLE SET": return "Preview a coordinated theme"
        "WALL FINISH","FLOOR FINISH","ACCESSORIES": return "Preview colours; apply or cancel"
        "SHOP FINISH":
            return "Preview wood; apply or cancel" if decoration_preview_active else "Change shop wood; saves now"
        "APPLY DECOR": return "Save theme (%d / 4 changed)" % _decoration_change_count()
        "CANCEL DECOR": return "Revert theme only; keep fixtures"
    return "Change decoration for free"

func _selected_fixture_finish_hint() -> String:
    if retail_finish_target<0 or retail_finish_target>=SHELF_LABELS.size():
        return "Choose a shelf"
    var label: String=SHELF_LABELS[retail_finish_target]
    var finish: String=_local_finish_name()
    if finish=="FOLLOW SHOP":
        var effective: int=decoration_draft_wood if decoration_preview_active else retail_finish_index
        finish=RETAIL_FINISH_NAMES[effective]+" (shop)"
    return "%02d %s: %s" % [retail_finish_target+1,label,finish]

func _sync_local_finish_signs() -> void:
    if retail_target_sign!=null:
        retail_target_sign.text="SHELF %02d\nE / A · NEXT" % (retail_finish_target+1)
    if retail_local_sign!=null:
        retail_local_sign.text="SHELF %02d\n%s\nE / A · CHANGE" % [retail_finish_target+1,_local_finish_name()]

    if retail_divider_sign!=null:
        retail_divider_sign.text="SHELF %02d\nDIVIDERS %s\nE / A · TOGGLE" % [retail_finish_target+1,"ON" if retail_finish_target in retail_divided_slots else "OFF"]

func _next_retail_finish_target() -> bool:
    if not _can_change_retail_finish():
        return false
    retail_finish_target=(retail_finish_target+1)%SHELF_POINTS.size()
    _sync_local_finish_signs()
    _refresh_ui()
    return true

func _cycle_local_retail_finish() -> bool:
    if not _can_change_retail_finish() or retail_finish_target<0 or retail_finish_target>=retail_local_finishes.size():
        return false
    var current: int = retail_local_finishes[retail_finish_target]
    retail_local_finishes[retail_finish_target]=-1 if current>=2 else current+1
    _sync_retail_finish()
    if not _save_game():
        retail_local_finishes[retail_finish_target]=current
        _sync_retail_finish()
        return _decoration_save_failed()
    _message("Shelf %02d: %s. No charge." % [retail_finish_target+1,_local_finish_name()])
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

func _finish_control_action(collider: Object) -> String:
    if collider==null or not _can_change_retail_finish():
        return ""
    if collider==interior_apply_board:
        return "APPLY DECOR" if decoration_preview_active else ""
    if collider==interior_cancel_board:
        return "CANCEL DECOR" if decoration_preview_active else ""
    if collider==interior_style_board:
        return "STYLE SET"
    if collider==interior_accessory_board:
        return "ACCESSORIES"
    if collider==interior_wall_board:
        return "WALL FINISH"
    if collider==interior_floor_board:
        return "FLOOR FINISH"
    if collider==retail_finish_board:
        return "SHOP FINISH"
    if collider==retail_target_board:
        return "NEXT SHELF"
    if collider==retail_local_board:
        return "SHELF FINISH"
    if collider==retail_divider_board:
        return "DIVIDERS"
    if collider==showroom_layout_board:
        return "LAYOUT"
    return ""

func _sync_retail_finish() -> void:
    _sync_interior_finish()
    if shelf_wood_material==null or shelf_wood_plain==null:
        return
    var wood_style: int=decoration_draft_wood if decoration_preview_active else retail_finish_index
    var tint: Color = RETAIL_FINISH_COLORS[wood_style]
    shelf_wood_material.set_shader_parameter("wood_color",tint)
    shelf_wood_plain.albedo_color=tint
    if retail_finish_sign!=null:
        retail_finish_sign.text="SHELF %s\n%s\nE / A · %s" % ["DRAFT" if decoration_preview_active else "FINISH",RETAIL_FINISH_NAMES[wood_style],"PREVIEW" if decoration_preview_active else "CHANGE"]
    _sync_local_finish_signs()
    _sync_shelf_wood_material()
    for slot in range(shelves.size()):
        _sync_retail_dividers(slot)

# Immediate cosmetic changes commit only after the save writer accepts
# the new state. Callers restore their previous visuals before reporting.
func _decoration_save_failed() -> bool:
    _message("Decoration not saved. Previous appearance restored.")
    _request_ui_cue("error")
    _refresh_ui()
    return false

func _can_change_retail_finish() -> bool:
    return carrying<0 and not tutorial_active and control_practice_stage==0 and _world_guides_available()

func _cycle_retail_finish() -> bool:
    if not _can_change_retail_finish():
        return false
    if decoration_preview_active:
        return _preview_decoration_finish("wood")
    var previous: int=retail_finish_index
    retail_finish_index=(retail_finish_index+1)%RETAIL_FINISH_NAMES.size()
    _sync_retail_finish()
    if not _save_game():
        retail_finish_index=previous
        _sync_retail_finish()
        return _decoration_save_failed()
    _message("Shelf finish: %s. No charge." % RETAIL_FINISH_NAMES[retail_finish_index])
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

func _shelf_wood_finish_for_slot(slot: int) -> Material:
    if slot>=0 and slot<retail_local_finishes.size():
        var preset: int = retail_local_finishes[slot]
        if preset>=0 and preset<retail_local_materials.size():
            return retail_local_plain[preset] if high_contrast else retail_local_materials[preset]
    return shelf_wood_plain if high_contrast else shelf_wood_material

# DEV 135: batch only fixed, same-sized horizontal boards within each
# fixture. Adjustable open displays and rear headers remain independent.
# Per-fixture batches preserve local finish selection and culling bounds.
func _create_retail_fixed_board_batches() -> void:
    if not retail_fixed_board_batches.is_empty():
        return
    for slot in range(shelves.size()):
        if str(SHELF_FIXTURE_PROFILES[slot])=="open_display":
            continue
        var body: Node3D=shelves[slot]
        var members: Array[MeshInstance3D]=[]
        for board_name in ["ShelfBoardLower","ShelfBoardUpper","ShelfBoardTop"]:
            var holder: Node3D=body.get_node_or_null(board_name) as Node3D
            if holder!=null:
                var visual: MeshInstance3D=holder.get_child(0) as MeshInstance3D
                if visual!=null:
                    members.append(visual)
        if members.size()<2:
            continue
        var shared: Mesh=members[0].mesh
        var compatible: bool=true
        for visual in members:
            if visual.mesh!=shared or visual.cast_shadow!=members[0].cast_shadow:
                compatible=false
        if not compatible:
            continue
        var instances:=MultiMesh.new()
        instances.transform_format=MultiMesh.TRANSFORM_3D
        instances.mesh=shared
        instances.instance_count=members.size()
        var submitted: Array[Transform3D]=[]
        for i in range(members.size()):
            var pose: Transform3D=body.global_transform.affine_inverse()*members[i].global_transform
            submitted.append(pose)
            instances.set_instance_transform(i,pose)
        var batch:=MultiMeshInstance3D.new()
        batch.name="FixedBoardBatch"
        batch.multimesh=instances
        batch.material_override=_shelf_wood_finish_for_slot(slot)
        batch.cast_shadow=members[0].cast_shadow
        batch.set_meta("retail_finish_slot",slot)
        batch.set_meta("retail_board_sources",members)
        batch.set_meta("retail_board_transforms",submitted)
        body.add_child(batch)
        retail_fixed_board_batches.append(batch)
    _set_retail_fixed_board_batching(retail_fixed_board_batching)

# Developer comparison switch, independent of saved gameplay.
func _set_retail_fixed_board_batching(enabled: bool) -> void:
    retail_fixed_board_batching=enabled
    for batch in retail_fixed_board_batches:
        batch.visible=enabled
        for source in batch.get_meta("retail_board_sources",[]):
            (source as MeshInstance3D).visible=not enabled

func _sync_shelf_wood_material() -> void:
    if shelf_wood_material == null or shelf_wood_plain == null:
        return
    _sync_showroom_plinth_finish()
    for board in shelf_wood_meshes:
        if not is_instance_valid(board):
            continue
        var desired: Material = _shelf_wood_finish_for_slot(int(board.get_meta("retail_finish_slot",-1)))
        if board.material_override!=desired:
            board.material_override=desired
    for batch in retail_fixed_board_batches:
        var desired: Material=_shelf_wood_finish_for_slot(int(batch.get_meta("retail_finish_slot",-1)))
        if batch.material_override!=desired:
            batch.material_override=desired
    _sync_merchandising_riser_finishes()
    _sync_retail_divider_finishes()

func _sync_storefront_glass_material() -> void:
    if storefront_glass_material == null:
        return
    for i in range(storefront_window_meshes.size()):
        var pane: MeshInstance3D = storefront_window_meshes[i]
        var desired: Material = weather_window_materials[i] if high_contrast else storefront_glass_material
        if is_instance_valid(pane) and pane.material_override != desired:
            pane.material_override = desired

func _sync_storefront_metal_material() -> void:
    if storefront_metal_material == null or storefront_metal_plain == null:
        return
    var desired: Material = storefront_metal_plain if high_contrast else storefront_metal_material
    for metal_mesh in storefront_metal_meshes:
        if is_instance_valid(metal_mesh) and metal_mesh.material_override != desired:
            metal_mesh.material_override = desired

func _apply_visual_comfort(qa_skip_duplicate_palette: bool = false) -> void:
    if qa_mode and qa_accessibility_world_calls>=0:
        qa_accessibility_world_calls+=1
    if reduced_motion or high_contrast:
        _stop_restoration_feedback()
    _sync_shelf_wood_material()
    _sync_pallet_wood_material()
    _sync_backroom_surface_materials()
    _sync_reserve_paper_materials()
    _sync_retail_slot_finish()
    _sync_collectible_case_glass()
    _sync_storefront_glass_material()
    _sync_storefront_metal_material()
    _sync_vintage_cloth_materials()
    _sync_clothing_rack_finish()
    _sync_display_textiles()
    _sync_product_surface_finishes()
    _sync_kitchen_variant_finishes()
    _sync_tech_variant_finishes()
    _sync_furniture_variant_finishes()
    _sync_ceramic_variant_finishes()
    _sync_merchandise_lamp_finishes()
    _sync_luggage_finishes()
    _sync_radio_finishes()
    _sync_book_finishes()
    _sync_toy_finishes()
    # DEV 143 candidate: atmosphere below applies the same palette again.
    # No cross-frame cache, and the player path remains unchanged.
    _sync_shop_lamp_shades(not (qa_mode and qa_skip_duplicate_palette))
    # Static, non-pulsing lighting and player-controlled camera parameters.
    # These lower discomfort potential but do not certify seizure safety.
    if camera != null:
        camera.fov = 70.0 if gentle_camera else 74.0
    _apply_day_atmosphere()

# DEV 143: compare the actual atmosphere paths without enabling an
# unmeasured candidate for players. No persisted setting or gameplay toggle.
func _qa_set_atmosphere_profile_mode(mode: int) -> bool:
    if not qa_mode or mode<0 or mode>2:
        return false
    qa_atmosphere_profile_mode=mode
    return true

func _qa_atmosphere_resource_guard() -> bool:
    return qa_mode and qa_atmosphere_profile_mode==2

# Read the live shader value rather than caching it: a replaced material or
# a real state transition must still receive its desired value.
func _atmosphere_shader_matches(material: ShaderMaterial, parameter: StringName, desired: Variant) -> bool:
    var current: Variant=material.get_shader_parameter(parameter)
    if typeof(current)==TYPE_FLOAT and typeof(desired)==TYPE_FLOAT:
        return is_equal_approx(float(current),float(desired))
    return current==desired

func _apply_day_atmosphere() -> void:
    var guarded: bool=_qa_atmosphere_resource_guard()
    var reference_lights: bool=qa_mode and qa_atmosphere_profile_mode==0
    _sync_textile_contact_shadows()
    _sync_merchandise_contacts()
    _sync_showroom_contact_shadows()
    # Weather is a presentation of the already-persisted day event.
    # Keep the indoor ambient energy and comfort setting intact.
    var rainy: bool = playing and day_event_id == "rain"
    if sunlight_light != null:
        var sun_energy: float=(0.72 if soft_lighting else 0.95) * (0.88 if rainy else 1.0)
        var sun_color: Color=Color("e2e8ed") if rainy else Color("fff3dc")
        # Static highlight profiles separate surface response from diffuse energy.
        var sun_specular: float=0.25 if high_contrast else ((0.38 if rainy else 0.55) if soft_lighting else (0.55 if rainy else 0.78))
        if not guarded or not is_equal_approx(sunlight_light.light_energy,sun_energy):
            sunlight_light.light_energy=sun_energy
        if not guarded or sunlight_light.light_color!=sun_color:
            sunlight_light.light_color=sun_color
        if not guarded or not is_equal_approx(sunlight_light.light_specular,sun_specular):
            sunlight_light.light_specular=sun_specular
    # The comfort switch must affect the indoor lamps as well as sunlight.
    # Preserve their original relative brightness and keep rain changes outside.
    for lamp in shop_lamps:
        if is_instance_valid(lamp):
            # DEV 142: do not resubmit unchanged light properties on atmosphere refresh.
            var desired_energy: float = float(lamp.get_meta("normal_energy")) * (0.78 if soft_lighting else 1.0)
            if reference_lights or not is_equal_approx(lamp.light_energy,desired_energy):
                lamp.light_energy=desired_energy
            # Only the retail fittings use this material-highlight profile.
            # Backroom lights retain their original settings.
            if bool(lamp.get_meta("interior_style_lamp",false)):
                var desired_specular: float = 0.20 if high_contrast else (0.35 if soft_lighting else 0.60)
                if reference_lights or not is_equal_approx(lamp.light_specular,desired_specular):
                    lamp.light_specular=desired_specular
    _sync_interior_lamp_palette()
    if shop_environment != null:
        var ambient: float=0.74 if soft_lighting else 0.82
        var background: Color=Color("a3b5bb") if rainy else COZY_PALETTE[7]
        if not guarded or not is_equal_approx(shop_environment.ambient_light_energy,ambient):
            shop_environment.ambient_light_energy=ambient
        if not guarded or shop_environment.background_color!=background:
            shop_environment.background_color=background
    var window_tint := Color(0.47, 0.62, 0.69, 0.34) if rainy else Color(0.55, 0.79, 0.79, 0.24)
    for material in weather_window_materials:
        if not guarded or material.albedo_color!=window_tint:
            material.albedo_color=window_tint
    if storefront_glass_material != null and storefront_glass_material.get_shader_parameter("pane_tint") != window_tint:
        storefront_glass_material.set_shader_parameter("pane_tint", window_tint)
    _sync_glass_reflection_profiles(rainy)
    _sync_weather_sidewalk(rainy)
    for puddle in weather_puddles:
        if not guarded or puddle.visible!=rainy:
            puddle.visible=rainy

# Restrained stylized reflections; no scene capture or extra lights.
func _sync_glass_reflection_profiles(rainy: bool) -> void:
    var guarded: bool=_qa_atmosphere_resource_guard()
    var comfort: float = 0.60 if soft_lighting else 1.0
    if high_contrast:
        comfort=0.0
    if storefront_glass_material!=null:
        var strength: float=(0.035 if rainy else 0.06)*comfort
        var tint: Color=Color("d4e3e9") if rainy else Color("f5e8d1")
        if not guarded or not _atmosphere_shader_matches(storefront_glass_material,"reflection_strength",strength):
            storefront_glass_material.set_shader_parameter("reflection_strength",strength)
        if not guarded or not _atmosphere_shader_matches(storefront_glass_material,"reflection_tint",tint):
            storefront_glass_material.set_shader_parameter("reflection_tint",tint)
    if collectible_glass_material!=null:
        var strength: float=0.035*comfort
        var tint: Color=Color("f5e8d1")
        if not guarded or not _atmosphere_shader_matches(collectible_glass_material,"reflection_strength",strength):
            collectible_glass_material.set_shader_parameter("reflection_strength",strength)
        if not guarded or not _atmosphere_shader_matches(collectible_glass_material,"reflection_tint",tint):
            collectible_glass_material.set_shader_parameter("reflection_tint",tint)

func _sync_weather_sidewalk(rainy: bool) -> void:
    if weather_sidewalk_material == null or weather_sidewalk_shader == null or not is_instance_valid(weather_sidewalk_mesh):
        return
    var tint: Color = Color("a2aaa9") if rainy else Color("c6beb0")
    if not _qa_atmosphere_resource_guard() or weather_sidewalk_material.albedo_color!=tint:
        weather_sidewalk_material.albedo_color=tint
    if weather_sidewalk_shader.get_shader_parameter("surface_tint") != tint:
        weather_sidewalk_shader.set_shader_parameter("surface_tint", tint)
    if weather_sidewalk_shader.get_shader_parameter("rainy") != rainy:
        weather_sidewalk_shader.set_shader_parameter("rainy", rainy)
    var desired: Material = weather_sidewalk_material if high_contrast else weather_sidewalk_shader
    if weather_sidewalk_mesh.material_override != desired:
        weather_sidewalk_mesh.material_override = desired

func _apply_accessibility(qa_ui_only: bool = false) -> void:
    # Developer comparison only. Preserve all UI layout and motion handling.
    # No cached scene state and no change to ordinary player entry points.
    if not (qa_mode and qa_ui_only):
        _apply_visual_comfort()
    elif reduced_motion or high_contrast:
        _stop_restoration_feedback()
    _sync_ambient_particles(DisplayServer.window_is_focused())
    if ui_vfx != null:
        ui_vfx.call("set_comfort", reduced_motion or high_contrast)
    if reduced_motion or high_contrast:
        _cancel_stock_object_motion()
        _reset_first_sale_motion()
    if show_me_active and reduced_motion:
        _refresh_show_me()
    if ui_layer == null:
        return
    _layout_settings_zoom()
    _layout_desk_zoom()
    _apply_accessibility_node(ui_layer)
    if hud_crosshair != null:
        hud_crosshair.size = Vector2(28,28).max(hud_crosshair.get_combined_minimum_size())
        hud_crosshair.position = Vector2(640,360) - hud_crosshair.size * 0.5
    if report_ui != null and report_ui.visible:
        _layout_financial_report()
    _layout_decoration_preview_hud()
    _sync_decoration_board_presentation()
    if ledger_trend_chart != null:
        ledger_trend_chart.call("set_contrast", high_contrast)
    if ledger_stock_chart != null:
        ledger_stock_chart.call("set_contrast", high_contrast)
    if ledger_market_chart != null:
        ledger_market_chart.call("set_contrast", high_contrast)
        ledger_market_chart.call("layout_footer")
    if ledger_customer_chart != null:
        ledger_customer_chart.call("set_contrast", high_contrast)
        ledger_customer_chart.call("layout_content")
    _layout_ledger_memory()
    _layout_ledger_day()
    _layout_ledger_world()
    _layout_ledger_events()
    _layout_ledger_products()
    _layout_ledger_analytics_buttons()
    if ui_vfx != null:
        ui_vfx.call("refresh_milestone_contrast", high_contrast)
    _layout_cash_hud()
    _layout_world_hint()
    _layout_world_notice()
    _layout_desk_header()
    # Theme changes can expand measured label rectangles. Reflow the
    # cards immediately, including the explicit reserve mode.
    var advanced: bool = not desk_backroom_mode and (desk_advanced or (tutorial_active and tutorial_step == 3))
    for row in desk_rows:
        _layout_catalogue_card(row,advanced)
    _layout_desk_notice()
    if desk_zoom_active:
        _layout_desk_zoom_content()
    tutorial_layout_key.clear()
    _layout_tutorial_panel()
    # The transfer destinations remain distinct even when both surfaces are black.
    for slot in show_me_slots:
        var outline: StyleBoxFlat = (slot.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
        outline.set_border_width_all(2)
        outline.border_color = Color.WHITE if high_contrast else Color("d5bb93")
        slot.add_theme_stylebox_override("panel", outline)

# Use the native Slider control, not a visual replacement. Numeric labels,
# keyboard/gamepad input and narration retain their existing behavior.
func _volume_slider_track(color: Color, factor: float = 1.0) -> StyleBoxFlat:
    var track := StyleBoxFlat.new()
    track.bg_color = color
    track.set_corner_radius_all(3)
    track.content_margin_top = 4.0 * factor
    track.content_margin_bottom = 4.0 * factor
    track.content_margin_left = 0.0
    track.content_margin_right = 0.0
    return track

func _volume_slider_grip(rim: Color, highlighted: bool, doubled: bool = false) -> ImageTexture:
    # A shape change as well as a color change indicates hover / focus.
    # Dark core stays distinct from both bright track segments.
    var img := Image.create(18,18,false,Image.FORMAT_RGBA8)
    img.fill(Color.TRANSPARENT)
    img.fill_rect(Rect2i(2,1,14,16),rim)
    img.fill_rect(Rect2i(0,3,18,12),rim)
    img.fill_rect(Rect2i(3,4,12,10),Color("111111"))
    if highlighted:
        img.fill_rect(Rect2i(7,5,4,8),Color.WHITE)
    if doubled:
        img.resize(36,36,Image.INTERPOLATE_NEAREST)
    return ImageTexture.create_from_image(img)

func _apply_volume_slider_theme(slider: HSlider) -> void:
    # All unfilled/filled segments contrast with their settings panel.
    # Use position and numeric value as well as brightness to convey value.
    var empty_color := Color("b8b8b8") if high_contrast else Color("9baa9f")
    var fill_color := Color.WHITE if high_contrast else Color("f7e9c8")
    var rim := Color.WHITE if high_contrast else Color("f7e9c8")
    var doubled: bool = settings_zoom_200 and settings_ui != null and settings_ui.is_ancestor_of(slider)
    var track_factor: float = 2.0 if doubled else 1.0
    slider.add_theme_stylebox_override("slider",_volume_slider_track(empty_color,track_factor))
    slider.add_theme_stylebox_override("grabber_area",_volume_slider_track(fill_color,track_factor))
    slider.add_theme_stylebox_override("grabber_area_highlight",_volume_slider_track(fill_color,track_factor))
    slider.add_theme_icon_override("grabber",_volume_slider_grip(rim,false,doubled))
    slider.add_theme_icon_override("grabber_highlight",_volume_slider_grip(UI_FOCUS_CONTRAST_COLOR,true,doubled))
    slider.add_theme_icon_override("grabber_disabled",_volume_slider_grip(Color("b8b8b8"),false,doubled))
    _apply_slider_focus_outline(slider)

# Godot's highlighted thumb represents either hover or focus. Add a separate
# high-contrast outline for actual input focus, independent of either thumb
# state, without changing the slider's target size or consuming pointer input.
func _apply_slider_focus_outline(slider: HSlider) -> void:
    var outline: Panel = slider.get_node_or_null("InputFocusOutline") as Panel
    if outline == null:
        outline = Panel.new()
        outline.name = "InputFocusOutline"
        outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
        outline.focus_mode = Control.FOCUS_NONE
        slider.add_child(outline)
        outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        slider.focus_entered.connect(_sync_slider_focus_outline.bind(slider))
        slider.focus_exited.connect(_sync_slider_focus_outline.bind(slider))
    var style := StyleBoxFlat.new()
    style.bg_color = Color.TRANSPARENT
    style.set_border_width_all(UI_FOCUS_WIDTH)
    style.border_color = UI_FOCUS_CONTRAST_COLOR if high_contrast else UI_FOCUS_COLOR
    style.set_corner_radius_all(4)
    style.content_margin_left = 0.0
    style.content_margin_right = 0.0
    style.content_margin_top = 0.0
    style.content_margin_bottom = 0.0
    outline.add_theme_stylebox_override("panel",style)
    _sync_slider_focus_outline(slider)

func _sync_slider_focus_outline(slider: HSlider) -> void:
    var outline: Panel = slider.get_node_or_null("InputFocusOutline") as Panel
    if outline != null:
        outline.visible = slider.has_focus()

func _apply_accessibility_node(node: Node) -> void:
    if node is Label or node is Button or node is RichTextLabel:
        var ui_control: Control = node as Control
        var chosen_font: FontFile = _current_ui_font()
        if chosen_font != null:
            ui_control.add_theme_font_override("font", chosen_font)
        elif ui_control.has_theme_font_override("font"):
            ui_control.remove_theme_font_override("font")
    if node is Label and node.has_meta("ui_original_font_size"):
        var lab: Label = node as Label
        var base_size: int = int(node.get_meta("ui_original_font_size"))
        lab.add_theme_font_size_override("font_size", roundi(float(base_size) * _settings_scale_for(node)))
        var normal_color: Color = node.get_meta("ui_original_color")
        lab.add_theme_color_override("font_color", Color.WHITE if high_contrast else normal_color)
    elif node is Button and node.has_meta("ui_original_font_size"):
        var btn: Button = node as Button
        btn.scale = Vector2.ONE
        btn.add_theme_font_size_override("font_size", roundi(float(node.get_meta("ui_original_font_size")) * _settings_scale_for(node)))
        # Keep high-contrast surfaces dark with at least 7:1 text contrast.
        # Distinct dark tones communicate interaction without moving targets.
        # Restore the exact original palette when leaving contrast mode.
        if node.has_meta("ui_original_button_styles"):
            var originals: Dictionary = node.get_meta("ui_original_button_styles")
            for state in ["normal", "hover", "pressed", "disabled"]:
                if not originals.has(state):
                    continue
                var current_style: StyleBoxFlat = (originals[state] as StyleBoxFlat).duplicate() as StyleBoxFlat
                if high_contrast:
                    # Distinct states remain readable even without motion.
                    # Keep identical border widths and padding to avoid shifts.
                    match state:
                        "normal":
                            current_style.bg_color = Color("0d0d0d")
                            current_style.border_color = Color.WHITE
                        "hover":
                            current_style.bg_color = Color("292929")
                            current_style.border_color = Color.WHITE
                        "pressed":
                            current_style.bg_color = Color("414141")
                            current_style.border_color = UI_FOCUS_CONTRAST_COLOR
                        "disabled":
                            current_style.bg_color = Color("212121")
                            current_style.border_color = Color("b6b6b6")
                btn.add_theme_stylebox_override(state, current_style)
        if node.has_meta("ui_original_focus_style"):
            var focus_style: StyleBoxFlat = (node.get_meta("ui_original_focus_style") as StyleBoxFlat).duplicate() as StyleBoxFlat
            if high_contrast:
                focus_style.border_color = UI_FOCUS_CONTRAST_COLOR
            btn.add_theme_stylebox_override("focus", focus_style)
    elif node is HSlider and node.has_meta("read_aloud_label"):
        _apply_volume_slider_theme(node as HSlider)
    elif node == settings_zoom_scroll:
        _apply_settings_zoom_scroll_theme()
    elif node == desk_zoom_scroll or node == desk_zoom_notice_scroll:
        _apply_desk_zoom_scroll_theme(node as ScrollContainer)
    elif node is Panel and node.has_meta("ui_original_background"):
        var panel: Panel = node as Panel
        var flat: StyleBoxFlat = (panel.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
        flat.bg_color = Color(0.014,0.018,0.020,0.99) if high_contrast else node.get_meta("ui_original_background")
        panel.add_theme_stylebox_override("panel", flat)
    for child in node.get_children():
        _apply_accessibility_node(child)

func _change_volume(index: int, value: float) -> void:
    if index == 0:
        master_volume = value
    elif index == 1:
        music_volume = value
    elif index == 2:
        sfx_volume = value
    elif index == 3:
        recorded_voice_volume = value
    elif index == 4:
        ui_volume = value
    else:
        return
    var labels := ["MASTER", "MUSIC", "SOUNDS", "VOICES", "UI SOUNDS"]
    volume_labels[index].text = "%s  ·  %d%%" % [labels[index], roundi(value*100.0)]
    if settings_detail_owner == volume_sliders[index]:
        _show_settings_detail(volume_sliders[index])
    _apply_audio()
    _save_audio_settings()
    if index == 0 and _effective_narration_volume() == 0 and _system_english_voice_available():
        DisplayServer.tts_stop()
    elif spoken_ui and index < volume_sliders.size() and volume_sliders[index].has_focus():
        _speak_short(_accessible_range_description(volume_sliders[index]))

func _open_settings_menu() -> void:
    if paused:
        settings_source = "pause"
    elif playing:
        settings_source = "desk"
    else:
        settings_source = "title"
    _layout_settings_zoom()
    settings_ui.visible = true
    title_ui.visible = false
    desk_ui.visible = false
    pause_ui.visible = false
    for i in range(5):
        var volume: float = [master_volume, music_volume, sfx_volume, recorded_voice_volume, ui_volume][i]
        volume_sliders[i].set_value_no_signal(volume)
        var labels := ["MASTER", "MUSIC", "SOUNDS", "VOICES", "UI SOUNDS"]
        volume_labels[i].text = "%s  ·  %d%%" % [labels[i], roundi(volume*100.0)]
    _refresh_tutorial_ui()
    _refresh_voice_button()
    _refresh_narration_volume()
    _refresh_font_button()
    _refresh_hover_sound_button()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(settings_ui)

func _close_settings() -> void:
    settings_ui.visible = false
    if settings_source == "pause":
        pause_ui.visible = true
    elif settings_source == "desk" and playing:
        desk_ui.visible = true
        _refresh_ui()
    else:
        _show_title()
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if settings_source == "pause":
        _focus_menu_controls(pause_ui, "AUDIO + ACCESSIBILITY")
    elif settings_source == "desk" and playing:
        _focus_menu_controls(desk_ui)
    else:
        _focus_menu_controls(title_ui, "OPTIONS  ⚙")

func _create_new_game_confirm_ui(parent: Node) -> void:
    new_game_confirm_ui = _panel(parent, Vector2(355, 216), Vector2(570, 278), Color(0.055,0.09,0.09,0.99))
    _center_panel(new_game_confirm_ui)
    var title := _text(new_game_confirm_ui, Vector2(32, 27), Vector2(506, 55), 28, Color("fff1e4"))
    title.text = "START A NEW GAME?"
    var warning := _text(new_game_confirm_ui, Vector2(35, 95), Vector2(500, 102), 20, Color("f9e6bc"))
    warning.text = "Your existing local shop save will be replaced.\nThis cannot be undone from the main menu."
    _button(new_game_confirm_ui, "CANCEL", Vector2(33, 207), Vector2(236, 46), _cancel_new_game, "primary")
    _button(new_game_confirm_ui, "OVERWRITE & START", Vector2(284, 207), Vector2(256, 46), _confirm_new_game, "destructive")
    new_game_confirm_ui.visible = false

func _has_any_saved_file(path: String) -> bool:
    # The crash-safe staged file also counts as player progress. Never silently overwrite it.
    return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") or FileAccess.file_exists(path + SAVE_PENDING_SUFFIX)

func _request_new_game() -> void:
    if _has_any_saved_file(SAVE_PATH):
        new_game_confirm_ui.visible = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _focus_menu_controls(new_game_confirm_ui, "CANCEL")
    else:
        _new_game()

func _cancel_new_game() -> void:
    new_game_confirm_ui.visible = false
    _focus_menu_controls(title_ui, "NEW GAME")

func _confirm_new_game() -> void:
    new_game_confirm_ui.visible = false
    _new_game()

func _create_help_ui(parent: Node) -> void:
    help_ui = _panel(parent, Vector2(225, 82), Vector2(830, 555), Color(0.045,0.115,0.105,0.99))
    _center_panel(help_ui)
    var heading := _text(help_ui, Vector2(29, 19), Vector2(760, 57), UI_FONT_PAGE, Color("faf4e5"))
    keyboard_help_heading = heading
    heading.text = "HOW TO PLAY · CONTROLS  (%s)" % _display_binding("help","F1")
    var guide_scroll := ScrollContainer.new()
    guide_scroll.position = Vector2(26, 80)
    guide_scroll.size = Vector2(780, 326)
    guide_scroll.focus_mode = Control.FOCUS_ALL
    guide_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    help_guide_scroll = guide_scroll
    help_ui.add_child(guide_scroll)
    var guide := _text(guide_scroll, Vector2.ZERO, Vector2(748, 750), 19, Color("f6eee2"))
    guide.custom_minimum_size = Vector2(748, 900)
    help_guide_text = guide
    guide.text = "FIRST SALE\nOpen the desk. Buy an item. Put it on a shelf. Set a price. Let a customer pay.\n\nLEARN AT YOUR PACE\nSHOW ME: watch an example. PRACTISE CONTROLS: try walking and looking in your shop.\n\n" + _keyboard_controls_guide() + "\n\nCONTROLLER\nLeft stick: walk. Right stick: look. X: desk. A: use or select. Y: read. Start: pause. B: back.\nD-pad: move menu focus. Left/right: scroll this guide.\n\nMORE HELP\nSuppliers may run out of stock. Consignment can help when cash is low. Community Day is an optional story after Day 4."
    help_practice_button = _button(help_ui, "PRACTISE CONTROLS", Vector2(29, 415), Vector2(380, 44), _start_control_practice)
    help_practice_button.tooltip_text = "Practise walking and looking. Trading pauses. No money or tutorial progress changes."
    help_practice_button.visible = false
    _button(help_ui, "REPLAY 5-STEP TUTORIAL", Vector2(29, 473), Vector2(380, 50), _restart_tutorial)
    help_skip_tutorial_button = _button(help_ui, "SKIP TUTORIAL", Vector2(420, 473), Vector2(180, 50), _skip_tutorial_from_help)
    help_skip_tutorial_button.visible = false
    _button(help_ui, "BACK", Vector2(611, 473), Vector2(188, 50), _close_help)
    help_show_me_button = _button(help_ui, "SHOW ME", Vector2(420, 415), Vector2(379, 44), _open_show_me)
    help_show_me_button.tooltip_text = "Watch a step-by-step example of the first sale. No real purchase or save changes."
    for child in help_ui.get_children():
        if child is Control:
            help_normal_controls.append(child as Control)
    _create_show_me_ui()
    help_ui.visible = false

# A manually paced, illustrated demonstration inside the existing Help modal.
# The sample numbers are fictional; no live shop functions are called here.
func _create_show_me_ui() -> void:
    show_me_heading = _text(help_ui, Vector2(29, 15), Vector2(770, 43), 24, COZY_PALETTE[0])
    var sample := _text(help_ui, Vector2(29, 63), Vector2(770, 30), 17, COZY_PALETTE[13])
    sample.text = "EXAMPLE ONLY · YOUR SHOP DOES NOT CHANGE"
    var picture_card := _panel(help_ui, Vector2(29, 108), Vector2(300, 280), Color("50422f"))
    picture_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # Two clearly labelled destinations make the item transfer visible,
    # including when animation is disabled. Both use existing game art.
    for x in [12, 168]:
        var slot := _panel(picture_card, Vector2(x, 52), Vector2(120, 140), Color("393c30"))
        slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        show_me_slots.append(slot)
    show_me_from = _text(picture_card, Vector2(12, 14), Vector2(120, 34), 15, COZY_PALETTE[0])
    show_me_to = _text(picture_card, Vector2(168, 14), Vector2(120, 34), 15, COZY_PALETTE[0])
    show_me_from.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    show_me_to.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var transfer_arrow := _text(picture_card, Vector2(134, 102), Vector2(32, 40), 23, COZY_PALETTE[13])
    transfer_arrow.text = "→"
    transfer_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    show_me_picture = TextureRect.new()
    show_me_picture.position = SHOW_ME_LEFT
    show_me_picture.size = Vector2(110, 105)
    show_me_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    show_me_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    show_me_picture.texture = PRODUCT_PICTURE_TEXTURES[0]
    show_me_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    picture_card.add_child(show_me_picture)
    show_me_symbol = TextureRect.new()
    show_me_symbol.position = Vector2(20, 207)
    show_me_symbol.size = Vector2(62, 58)
    show_me_symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    show_me_symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    show_me_symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
    picture_card.add_child(show_me_symbol)
    show_me_product_label = _text(picture_card, Vector2(94, 214), Vector2(190, 48), 18, COZY_PALETTE[0])
    show_me_product_label.text = str(PRODUCTS[0]["name"])
    var state_card := _panel(help_ui, Vector2(347, 108), Vector2(452, 280), Color("50422f"))
    state_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    show_me_action = _text(state_card, Vector2(20, 14), Vector2(412, 51), 27, COZY_PALETTE[13])
    show_me_state = _text(state_card, Vector2(20, 82), Vector2(412, 84), 21, COZY_PALETTE[0])
    show_me_explanation = _text(state_card, Vector2(20, 178), Vector2(412, 92), 20, COZY_PALETTE[0])
    show_me_previous = _button(help_ui, "PREVIOUS", Vector2(29, 415), Vector2(180, 46), func(): _turn_show_me(-1))
    show_me_next = _button(help_ui, "SHOW RESULT", Vector2(225, 415), Vector2(275, 46), func(): _turn_show_me(1))
    var read_button := _button(help_ui, "HEAR", Vector2(517, 415), Vector2(122, 46), _read_show_me)
    show_me_replay_button = _button(help_ui, "REPLAY", Vector2(651, 415), Vector2(148, 46), _play_show_me_motion)
    show_me_replay_button.tooltip_text = "Replay this illustrated item transfer without changing the example or your shop."
    var back_button := _button(help_ui, "BACK TO HELP", Vector2(29, 473), Vector2(350, 50), _close_show_me)
    show_me_try_button = _button(help_ui, "LET ME TRY", Vector2(395, 473), Vector2(404, 50), _try_after_show_me)
    show_me_try_button.tooltip_text = "Return to your shop and highlight the next real tutorial action. No automatic purchase or sale."
    for control in [show_me_heading, sample, picture_card, state_card, show_me_previous, show_me_next, read_button, show_me_replay_button, back_button, show_me_try_button]:
        show_me_controls.append(control as Control)
        control.visible = false

func _open_show_me() -> void:
    if not help_ui.visible:
        return
    show_me_active = true
    show_me_frame = 0
    for control in help_normal_controls:
        control.visible = false
    for control in show_me_controls:
        control.visible = true
    show_me_try_button.visible = playing
    _refresh_show_me()
    _focus_menu_controls(help_ui, "SHOW RESULT")

func _close_show_me() -> void:
    _stop_show_me_motion()
    show_me_active = false
    for control in show_me_controls:
        control.visible = false
    for control in help_normal_controls:
        control.visible = true
    help_practice_button.visible = playing
    help_skip_tutorial_button.visible = playing and tutorial_active
    if help_ui.visible:
        _focus_menu_controls(help_ui, "SHOW ME")

# Return to the live lesson, never replay a fictional transaction.
func _try_after_show_me() -> void:
    if not playing or not show_me_active or not help_ui.visible:
        return
    _close_show_me()
    if help_source == "pause":
        paused = false
        help_source = "game"
    _close_help()
    if tutorial_active and _tutorial_next_desk_action() in ["buy", "stock", "price", "consignment"] and not desk_ui.visible:
        _toggle_desk()
    elif desk_ui.visible:
        _focus_tutorial_desk_action()
    if spoken_ui and tutorial_active:
        _speak_short(_tutorial_instruction(true))

func _turn_show_me(direction: int) -> void:
    if not show_me_active:
        return
    var previous_frame: int = show_me_frame
    show_me_frame = clampi(show_me_frame + direction, 0, 9)
    _refresh_show_me()
    if direction > 0 and show_me_frame != previous_frame:
        _play_show_me_motion()
    _focus_menu_controls(help_ui, "", true)
    if spoken_ui:
        _read_show_me()

func _stop_show_me_motion() -> void:
    if show_me_motion != null and show_me_motion.is_valid():
        show_me_motion.kill()
    show_me_motion = null

func _show_me_can_animate() -> bool:
    return show_me_active and help_ui.visible and not reduced_motion and show_me_frame in [3, 5, 9]

# A single, gentle transfer on explicit forward/replay input. No looping,
# no camera changes, no auto-advance, and no calls to live trading functions.
func _play_show_me_motion() -> void:
    if not _show_me_can_animate():
        return
    _stop_show_me_motion()
    show_me_picture.position = SHOW_ME_LEFT
    show_me_motion = create_tween()
    MotionProfile.append_instruction(show_me_motion, show_me_picture, SHOW_ME_RIGHT, SHOW_ME_MOVE_SECONDS)

func _refresh_show_me() -> void:
    if not show_me_active:
        return
    _stop_show_me_motion()
    var stage: int = floori(float(show_me_frame) / 2.0)
    var after: bool = show_me_frame % 2 == 1
    var open_key: String = _pad_label("desk") if tutorial_uses_controller else _display_binding("desk","TAB")
    var actions: Array[String] = [open_key, "BUY", "STOCK", "+", "CHECKOUT"]
    var results: Array[String] = ["SHOP DESK OPEN", "ITEM IN HAND", "ITEM ON SHELF", "PRICE SET", "SALE COMPLETE"]
    var before_states: Array[String] = ["Cash $80", "Cash $80 · Cost $7", "Cash $73 · Carrying 1", "Cash $73 · Stock 1\nSelling price $18", "Cash $73 · Stock 1\nSelling price $19"]
    var after_states: Array[String] = ["Cash $80\nChoose an item", "Cash $73 · Carrying 1", "Cash $73 · Stock 1", "Cash $73 · Stock 1\nSelling price $19", "Cash $92 · Stock 0\nCustomer paid $19"]
    var before_hints: Array[String] = ["Open the shop desk.", "Choose BUY. Pay the supplier $7.", "Choose STOCK. Put the item on its shelf.", "Choose + once. Raise the selling price by $1.", "Close the desk. Wait for a customer to pay."]
    var after_hints: Array[String] = ["The catalogue is ready.", "You have one item to place.", "The customer can now find your item.", "Cost and selling price are different. Changing a price costs nothing.", "The item has a new home. This example earned $12."]
    show_me_heading.text = "SHOW ME   %d / 5  ·  %s" % [stage + 1, "RESULT" if after else "ACTION"]
    show_me_action.text = results[stage] if after else actions[stage]
    show_me_state.text = after_states[stage] if after else before_states[stage]
    show_me_explanation.text = after_hints[stage] if after else before_hints[stage]
    show_me_symbol.texture = load("res://assets/ui_guides/guide_%d.png" % TUTORIAL_PICTURE_IDS[stage])
    var origins: Array[String] = ["SHOP", "SUPPLIER", "IN HAND", "$18", "SHELF"]
    var destinations: Array[String] = ["DESK", "IN HAND", "SHELF", "$19", "CUSTOMER"]
    show_me_from.text = origins[stage]
    show_me_to.text = destinations[stage]
    show_me_product_label.text = "Shop desk" if stage == 0 else str(PRODUCTS[0]["name"])
    show_me_picture.texture = show_me_symbol.texture if stage == 0 else PRODUCT_PICTURE_TEXTURES[0]
    show_me_picture.visible = true
    show_me_picture.position = SHOW_ME_RIGHT if after else SHOW_ME_LEFT
    show_me_replay_button.disabled = not _show_me_can_animate()
    show_me_replay_button.text = "STATIC" if reduced_motion else "REPLAY"
    show_me_previous.disabled = show_me_frame == 0
    show_me_next.disabled = show_me_frame == 9
    show_me_next.text = "NEXT STEP" if after else "SHOW RESULT"
    if show_me_frame == 9:
        show_me_next.text = "COMPLETE"

func _read_show_me() -> void:
    if show_me_active:
        _speak_short(show_me_heading.text + ". " + show_me_action.text + ". " + show_me_explanation.text + " Example: " + show_me_state.text)

func _create_tutorial_ui(parent: Node) -> void:
    # Picture guide is anchored at y=14..146; do not overlap it.
    tutorial_panel = _panel(parent, Vector2(886, 158), Vector2(375, 218), Color(0.12,0.09,0.065,0.96))
    tutorial_panel.anchor_left = 1.0
    tutorial_panel.anchor_right = 1.0
    tutorial_panel.offset_left = -394.0
    tutorial_panel.offset_right = -19.0
    tutorial_panel.offset_top = 158.0
    tutorial_panel.offset_bottom = 376.0
    tutorial_icon = TextureRect.new()
    tutorial_icon.position = Vector2(15, 15)
    tutorial_icon.size = Vector2(64, 64)
    tutorial_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tutorial_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    tutorial_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tutorial_panel.add_child(tutorial_icon)
    tutorial_heading = _text(tutorial_panel, Vector2(86, 13), Vector2(274, 37), 17, COZY_PALETTE[13])
    tutorial_keycap = _text(tutorial_panel, Vector2(86, 50), Vector2(274, 31), 23, COZY_PALETTE[0])
    tutorial_body = _text(tutorial_panel, Vector2(17, 88), Vector2(340, 77), 18, COZY_PALETTE[0])
    tutorial_hear_button = _button(tutorial_panel, "HEAR · F2", Vector2(17, 174), Vector2(154, 36), _speak_tutorial_step)
    tutorial_hear_button.add_theme_font_size_override("font_size", 14)
    tutorial_hear_button.set_meta("ui_original_font_size", 14)
    tutorial_hear_button.tooltip_text = "Read the current instruction using an installed system voice, if available."
    tutorial_skip_button = _button(tutorial_panel, "SKIP ✕", Vector2(242, 174), Vector2(113, 36), _skip_current_guide)
    _layout_tutorial_panel()
    tutorial_panel.visible = false

# Measure the actual themed controls, not only the nominal design rectangle.
# Godot may enlarge a Button to fit its font and stylebox margins.
func _layout_tutorial_panel() -> void:
    if tutorial_panel == null or tutorial_body == null or tutorial_hear_button == null or tutorial_skip_button == null:
        return
    # Text, theme and width determine this fixed-layout panel. Reuse its
    # previous layout while those inputs are unchanged; accessibility applies
    # invalidate the key even if the new font has the same nominal size.
    var next_key: Array = [tutorial_body.text, tutorial_hear_button.text, tutorial_skip_button.text, tutorial_body.get_theme_font_size("font_size"), tutorial_hear_button.get_theme_font_size("font_size"), tutorial_skip_button.get_theme_font_size("font_size"), tutorial_panel.size.x]
    if tutorial_layout_key == next_key:
        return
    tutorial_layout_passes += 1
    var body_height: float = maxf(77.0, tutorial_body.get_combined_minimum_size().y)
    tutorial_body.set_size(Vector2(340, body_height))
    var button_y: float = tutorial_body.position.y + tutorial_body.size.y + 9.0
    var button_height: float = maxf(36.0, maxf(tutorial_hear_button.get_combined_minimum_size().y, tutorial_skip_button.get_combined_minimum_size().y))
    for control in [tutorial_hear_button, tutorial_skip_button]:
        var button: Button = control as Button
        button.position.y = button_y
        button.set_size(Vector2(button.custom_minimum_size.x, button_height))
        button.pivot_offset = button.size * 0.5
    var bottom: float = button_y + maxf(tutorial_hear_button.size.y, tutorial_skip_button.size.y) + 12.0
    var required_height: float = maxf(218.0, ceilf(bottom))
    tutorial_panel.custom_minimum_size = Vector2(375, required_height)
    tutorial_panel.offset_bottom = tutorial_panel.offset_top + required_height
    tutorial_panel.set_size(Vector2(375, required_height))
    next_key[6] = tutorial_panel.size.x
    tutorial_layout_key = next_key

# One source for the visible step, desk prompt and optional spoken help.
# Keyboard and controller instructions follow actual input, not mere connection.
# Recovery hints are derived from the real shop, not a timer or a forced purchase.
# Do not advance tutorial progress for a suggested action.
func _tutorial_recovery_instruction() -> String:
    match _tutorial_recovery_action():
        "consignment": return "No items to buy. Choose CONSIGNMENT."
        "sell":
            if carrying >= 0:
                return "Shelf full. Sell some stock first."
            return "Close the desk. Sell stock first."
        "buy": return "Buy an item before stocking it." if tutorial_step == 2 else "Buy and stock an item first."
        "stock": return "Stock your carried item first."
    return ""

# The hint, focus and catalogue highlight share this decision. Never infer
# an action by searching translated/visible wording.
func _tutorial_recovery_action() -> String:
    if not tutorial_active or tutorial_step < 1 or tutorial_step > 4:
        return ""
    var has_stock: bool = false
    for quantity in stock:
        if quantity > 0:
            has_stock = true
            break
    if carrying >= 0 and (tutorial_step == 1 or tutorial_step == 2 or not has_stock):
        if _shelf_inventory_count(_product_shelf(carrying)) >= SHELF_CAPACITY:
            return "sell"
        return "" if tutorial_step == 2 else "stock"
    if (tutorial_step == 1 or tutorial_step == 2 or not has_stock) and carrying < 0:
        for index in range(PRODUCTS.size()):
            if _tutorial_can_buy(index):
                return "" if tutorial_step == 1 else "buy"
        return "sell" if has_stock else "consignment"
    return ""

func _tutorial_can_buy(index: int) -> bool:
    return _catalogue_buy_block(index).is_empty()

func _tutorial_instruction(for_speech: bool = false) -> String:
    if tutorial_step < 0 or tutorial_step >= TUTORIAL_ACTIONS.size():
        return ""
    var in_desk: bool = desk_ui != null and desk_ui.visible
    var desk_key: String = _pad_label("desk") if tutorial_uses_controller else _display_binding("desk","Tab")
    var interact_key: String = _pad_label("use") if tutorial_uses_controller else _display_binding("interact","E")
    var recovery: String = _tutorial_recovery_instruction()
    if not recovery.is_empty():
        if not in_desk:
            if _tutorial_recovery_action() == "sell":
                return "Wait for a customer to buy your stock." if carrying < 0 else recovery
            return ("Press %s to open the desk. " % desk_key + recovery) if for_speech else ("Open the desk.\n" + recovery)
        return recovery
    if in_desk:
        if tutorial_step == 1 and carrying >= 0:
            return "Stock the item you are carrying first."
        if for_speech:
            match tutorial_step:
                1: return "Choose Buy on a product. " + ("Use %s and %s to select and %s to confirm." % [_pad_label("up"),_pad_label("down"),_pad_label("use")] if tutorial_uses_controller else "Click it, or use Tab to select and Enter to confirm.")
                2: return "Choose Stock on the item you bought."
                3: return "Choose plus or minus on a product to change its selling price."
                4: return "Close the desk with %s or the Close button." % _pad_label("back") if tutorial_uses_controller else "Choose Close. Wait for a customer to pay."
        return str(TUTORIAL_DESK_INSTRUCTIONS[tutorial_step])
    if not for_speech:
        if tutorial_step == 0:
            return "Open the desk.\n%s > Help to practise." % _pad_label("pause") if tutorial_uses_controller else "Open the desk.\n%s: practise controls." % _display_binding("help","F1")
        return str(TUTORIAL_INSTRUCTIONS[tutorial_step])
    match tutorial_step:
        0: return "Press %s to open the shop desk." % desk_key
        1: return "Press %s to open the shop desk. Choose Buy on a product." % desk_key
        2: return "Press %s to place your item at its shelf. Or press %s to open the desk and choose Stock." % [interact_key, desk_key]
        3: return "Press %s to open the desk. Choose plus or minus to set a selling price." % desk_key
        4: return "Wait for a customer to pay. You can look around while the shop is open."
    return ""

func _tutorial_keycap_text() -> String:
    if tutorial_step < 0 or tutorial_step >= TUTORIAL_ACTIONS.size():
        return ""
    var recovery: String = _tutorial_recovery_instruction()
    if not recovery.is_empty():
        if _tutorial_recovery_action() == "sell":
            return "WATCH CHECKOUT"
        return _pad_label("desk") if tutorial_uses_controller else _display_binding("desk","TAB")
    if not tutorial_uses_controller:
        if tutorial_step in [0,1,3]:
            return _display_binding("desk","TAB")
        if tutorial_step == 2:
            return "%s / %s" % [_display_binding("interact","E"),_display_binding("desk","TAB")]
    if tutorial_uses_controller:
        if tutorial_step in [0,1,3]:
            return _pad_label("desk")
        if tutorial_step == 2:
            return "%s / %s" % [_pad_label("use"),_pad_label("desk")]
    return str(TUTORIAL_CONTROLLER_KEYCAPS[tutorial_step] if tutorial_uses_controller else TUTORIAL_KEYCAPS[tutorial_step])

func _track_tutorial_input(event: InputEvent) -> void:
    var controller: bool = tutorial_uses_controller
    if event is InputEventJoypadButton and event.pressed:
        controller = true
    elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.45:
        controller = true
    elif event is InputEventKey and event.pressed and not event.echo:
        controller = false
    elif event is InputEventMouseButton and event.pressed:
        controller = false
    # Ignore stick drift, releases and synthetic mouse motion.
    if tutorial_uses_controller != controller:
        tutorial_uses_controller = controller
        if customer_phase == "needs_help" and is_instance_valid(shopper_reaction):
            shopper_reaction.text = "%s ?" % _pad_label("use") if controller else "%s ?" % _display_binding("interact","E")
        _refresh_tutorial_ui()
        _refresh_show_me()
        if playing and control_practice_stage == 0 and _world_guides_available():
            _refresh_ui(false)

# Explicitly requested reading respects the shared narration settings.
# This is not a complete screen reader or narrated game mode.
func _speak_tutorial_step() -> void:
    if control_practice_stage == 0 and (not tutorial_active or tutorial_step < 0 or tutorial_step >= TUTORIAL_ACTIONS.size()):
        return
    if qa_mode or DisplayServer.get_name() == "headless":
        return
    if not _system_english_voice_available():
        _message("No English system voice found. Follow the picture and key shown.")
        return
    _speak_short(_practice_instruction(true) if control_practice_stage > 0 else _tutorial_instruction(true))

func _start_control_practice() -> void:
    if not playing or not help_ui.visible:
        return
    control_practice_stage = 1
    practice_origin = player.position
    practice_yaw = player.rotation.y
    practice_pitch = head.rotation.x
    paused = false
    help_source = "game"
    _close_help()
    _refresh_tutorial_ui()
    if spoken_ui:
        _speak_short(_practice_instruction(true))

func _practice_instruction(for_speech: bool = false) -> String:
    var exit_hint: String = " Press %s to leave practice." % _pad_label("desk") if tutorial_uses_controller else " Press %s to leave practice." % _display_binding("desk","Tab")
    if control_practice_stage == 1:
        if for_speech:
            return ("Move a little using the %s." % _pad_stick_name(true).to_lower() if tutorial_uses_controller else "Press %s, %s, %s or %s to move a little." % [_display_binding("forward","W / UP"),_display_binding("left","A / LEFT"),_display_binding("backward","S / DOWN"),_display_binding("right","D / RIGHT")]) + exit_hint
        return "Move a little. Take your time."
    if control_practice_stage == 2:
        if for_speech:
            return ("Move the %s to look around." % _pad_stick_name(false).to_lower() if tutorial_uses_controller else "Move the mouse, or press %s, %s, %s or %s to look around." % [_display_binding("look_up","I"),_display_binding("turn_left","J"),_display_binding("look_down","K"),_display_binding("turn_right","L")]) + exit_hint
        return "Look around. Any direction is fine."
    return ""

# Observe actual displacement and rotation; no timer or forced camera motion.
func _advance_control_practice() -> void:
    if control_practice_stage == 1:
        var moved: Vector3 = player.position - practice_origin
        moved.y = 0.0
        if moved.length() < 0.40:
            return
        control_practice_stage = 2
        practice_yaw = player.rotation.y
        practice_pitch = head.rotation.x
        _refresh_tutorial_ui()
        if spoken_ui:
            _speak_short(_practice_instruction(true))
    elif control_practice_stage == 2:
        var turned: float = absf(angle_difference(practice_yaw, player.rotation.y))
        var tilted: float = absf(head.rotation.x - practice_pitch)
        if maxf(turned, tilted) < 0.18:
            return
        control_practice_stage = 0
        _message("Practice complete! Your shop is ready.")
        _refresh_ui()
        if spoken_ui:
            _speak_short("Practice complete. Your shop is ready.")

func _skip_current_guide() -> void:
    if control_practice_stage > 0:
        control_practice_stage = 0
        _refresh_ui()
    else:
        _skip_tutorial()

func _start_tutorial() -> void:
    control_practice_stage = 0
    tutorial_active = true
    tutorial_step = 0
    _refresh_tutorial_ui()
    _save_game()

func _skip_tutorial() -> void:
    control_practice_stage = 0
    tutorial_active = false
    tutorial_step = TUTORIAL_ACTIONS.size()
    _save_game()
    _refresh_tutorial_ui()
    _message("Free play! %s for help." % _display_binding("help","F1"))

func _skip_tutorial_from_help() -> void:
    _skip_tutorial()
    _close_help()

# Advance data separately from feedback so paid actions can include the
# tutorial step in their single durable save without a nested write.
func _stage_tutorial_event(action: String) -> String:
    if not tutorial_active or tutorial_step < 0 or tutorial_step >= TUTORIAL_ACTIONS.size():
        return ""
    if action != TUTORIAL_ACTIONS[tutorial_step]:
        return ""
    tutorial_step += 1
    if tutorial_step >= TUTORIAL_ACTIONS.size():
        tutorial_active = false
        return "Nice! Your shop is open."
    return "Great! " + str(TUTORIAL_TITLES[tutorial_step])

func _tutorial_event(action: String) -> void:
    var notice: String = _stage_tutorial_event(action)
    if notice.is_empty():
        return
    _message(notice)
    _save_game()
    _refresh_tutorial_ui()

func _layout_desk_notice() -> void:
    if desk_notice_label == null:
        return
    if desk_zoom_active:
        desk_notice_label.custom_minimum_size = Vector2.ZERO
        desk_notice_label.size = Vector2(1094,0)
        return
    # Labels can retain their previous rectangle after a text/font change.
    # Re-apply geometry AFTER clipping, font and content have been configured.
    # The 9px gap after the 48px action row also leaves room for focus scaling.
    desk_notice_label.position = Vector2(24, 642)
    desk_notice_label.size = Vector2(890, 40)

# Godot Label minimum sizes depend on text and font, not just the assigned
# rectangle. Measure both unwrapped rows after text or accessibility changes.
# Reserve the six-pixel motion margin and keep the hint outside this panel.
func _layout_cash_hud() -> void:
    if hud_status == null or hud_credit == null or ui_vfx == null:
        return
    var top: Control = hud_status.get_parent() as Control
    var width: float = maxf(400.0, maxf(hud_status.get_combined_minimum_size().x, hud_credit.get_combined_minimum_size().x))
    var status_height: float = maxf(42.0, hud_status.get_combined_minimum_size().y)
    var credit_height: float = maxf(34.0, hud_credit.get_combined_minimum_size().y)
    hud_status.position = Vector2(14, 9)
    hud_status.size = Vector2(width, status_height)
    var credit_home: Vector2 = Vector2(14, 9 + status_height + 8)
    ui_vfx.call("layout_credit", credit_home, Vector2(width, credit_height))
    var panel_size: Vector2 = Vector2(width + 34, credit_home.y + credit_height + 11)
    top.custom_minimum_size = panel_size
    top.size = panel_size
    # The credit row ends 11px above the panel edge. Keep a four-pixel
    # light strip in this measured margin, even after a font change.
    ui_vfx.call("layout_goal_accent", Vector2(14, credit_home.y + credit_height + 4), Vector2(width, 4))
    ui_vfx.call("layout_shop_opening", Vector2(width + 20, 12))
    if hud_help_panel != null:
        hud_help_panel.position.y = top.position.y + top.size.y + 8

# Measure the text after wrapping/font changes. The four-line focused shelf
# panel grows vertically instead of shrinking readable text or clipping it.
func _layout_world_hint() -> void:
    if hud_hint == null or hud_help_panel == null:
        return
    hud_hint.size.x = 372.0
    var font: Font = hud_hint.get_theme_font("font")
    var line_height: float = font.get_height(hud_hint.get_theme_font_size("font_size")) + float(hud_hint.get_theme_constant("line_spacing"))
    var lines: int = maxi(hud_hint.get_line_count(),hud_hint.text.count("\n")+1)
    hud_hint.size.y = maxf(41.0,ceilf(line_height*float(lines)+4.0))
    hud_help_panel.size.y = hud_hint.size.y+16.0

# Measure wrapped text at its intended fixed width, without shrinking the font.
# The Label's wrapped minimum size and line count determine the initial frame.
func _wrapped_hud_height(label: Label, width: float, minimum: float) -> float:
    label.size.x = width
    var font: Font = label.get_theme_font("font")
    var font_size: int = label.get_theme_font_size("font_size")
    var lines: int = maxi(label.get_line_count(), label.text.count("\n")+1)
    var line_height: float = font.get_height(font_size) + float(label.get_theme_constant("line_spacing"))
    return maxf(minimum, maxf(label.get_combined_minimum_size().y, ceilf(line_height * float(lines) + 4.0)))

func _layout_world_notice() -> void:
    if hud_message == null or hud_bottom_panel == null:
        return
    hud_message.size.y = _wrapped_hud_height(hud_message, 636.0, 38.0)
    var height: float = hud_message.size.y + 12.0
    hud_bottom_panel.size.y = height
    hud_bottom_panel.position.y = 702.0 - height
    _layout_context_action()

func _layout_context_action() -> void:
    if context_action_panel == null or context_action_key == null or context_action_text == null:
        return
    context_action_key.size.y = _wrapped_hud_height(context_action_key, 305.0, 32.0)
    context_action_text.position.y = maxf(42.0, context_action_key.position.y + context_action_key.size.y + 3.0)
    context_action_text.size.y = _wrapped_hud_height(context_action_text, 300.0, 34.0)
    var height: float = maxf(82.0, context_action_text.position.y + context_action_text.size.y + 6.0)
    context_action_panel.size.y = height
    var bottom: float = 632.0
    if hud_bottom_panel != null:
        bottom = minf(bottom, hud_bottom_panel.position.y - 20.0)
    context_action_panel.position.y = bottom - height

func _sync_ambient_particles(window_focused: bool) -> void:
    if not is_instance_valid(ambient_motes) or desk_ui == null:
        return
    var allowed: bool = window_focused and _world_guides_available() and control_practice_stage == 0 and not tutorial_active and not reduced_motion and not high_contrast and not soft_lighting
    ambient_motes.call("sync_enabled", allowed)

func _sync_desk_hud() -> void:
    # The desk already presents the business status. Hide the entire world
    # HUD here (including its crosshair) instead of stacking duplicate figures
    # and partly obscured notices beneath the desk. Keep world state intact.
    if hud_ui == null or desk_ui == null:
        return
    if qa_mode:
        qa_desk_hud_syncs += 1
    var window_focused: bool = DisplayServer.window_is_focused()
    _sync_ambient_particles(window_focused)
    _sync_stock_object_motion(window_focused)
    if ui_vfx != null:
        var active_menu: Control = _active_alternate_menu()
        ui_vfx.call("sync_press", active_menu)
        if active_menu != ledger_ui:
            ui_vfx.call("cancel_ledger_bookmark")
    var desk_open: bool = playing and desk_ui.visible
    var world_blocked: bool = _world_ui_blocks_gameplay()
    # Settings and the daily report are self-contained reading surfaces.
    # Do not obscure them with old world notices or the crosshair. Other
    # trading dialogs keep their existing error/notice route.
    var reading_modal: bool = (settings_ui != null and settings_ui.visible) or (keyboard_ui != null and keyboard_ui.visible) or _controller_settings_active() or (report_ui != null and report_ui.visible) or (renovation_catalog_ui != null and renovation_catalog_ui.visible)
    var world_visible: bool = playing and not desk_open and not reading_modal
    if _world_guides_available():
        narration_context_menu = null
    # The ledger obscures the centre of the world; its status and notices
    # remain available, but there is no aiming interaction while it is open.
    if hud_crosshair != null:
        var aim_visible: bool = playing and not desk_open and not world_blocked
        if hud_crosshair.visible!=aim_visible:
            hud_crosshair.visible=aim_visible
    if hud_ui.visible != world_visible:
        hud_ui.visible = world_visible
    _sync_decoration_preview_hud()
    if ui_vfx != null and (bool(ui_vfx.get("active")) or bool(ui_vfx.get("milestone_active"))) and (not world_visible or world_blocked):
        ui_vfx.call("cancel")
        ui_vfx.call("cancel_milestone")
    if ui_vfx != null and (not world_visible or world_blocked):
        ui_vfx.call("cancel_shop_opening")
        for accent in [ui_vfx.get("keepsake_accent"), ui_vfx.get("goal_accent"), ui_vfx.get("gold_accent")]:
            if is_instance_valid(accent) and bool(accent.get("active")):
                accent.call("cancel")
    if ui_vfx != null:
        var dust: Control = ui_vfx.get("dust_accent") as Control
        if is_instance_valid(dust) and bool(dust.get("active")):
            var expected_surface: Control = desk_ui if desk_open else hud_bottom_panel
            if dust.get_parent() != expected_surface or world_blocked or not playing:
                ui_vfx.call("cancel_stock_dust")
    if ui_vfx != null:
        var notice_surface: Control = null
        if playing and message_time > 0.0 and not last_status_message.is_empty() and not world_blocked:
            notice_surface = desk_ui if desk_open else hud_bottom_panel
        ui_vfx.call("sync_notice_slide", notice_surface)
    if desk_notice_label == null:
        return
    if ui_vfx != null and (not desk_open or world_blocked):
        ui_vfx.call("cancel_confetti")
        var recommendation: Control = ui_vfx.get("recommendation_accent") as Control
        if is_instance_valid(recommendation) and bool(recommendation.get("active")):
            ui_vfx.call("cancel_recommendation")
    var notice_visible: bool = desk_open and (message_time > 0.0 or desk_zoom_active) and not last_status_message.is_empty()
    if desk_zoom_active and desk_zoom_notice_scroll != null:
        desk_zoom_notice_scroll.visible = notice_visible
    if desk_notice_label.visible != notice_visible:
        desk_notice_label.visible = notice_visible
    if notice_visible:
        var one_line: String = last_status_message.replace("\n", "  ·  ")
        if desk_notice_label.text != one_line:
            desk_notice_label.text = one_line
            desk_notice_label.tooltip_text = last_status_message + "\n\nFull history: LEDGER > NOTICES."
            _layout_desk_notice()
            if desk_zoom_active:
                desk_zoom_notice_scroll.set_deferred("scroll_vertical",0)

func _refresh_tutorial_ui() -> void:
    _sync_desk_hud()
    if tutorial_panel == null or tutorial_skip_button == null:
        return
    var show_tip: bool = _world_guides_available() and (tutorial_active or control_practice_stage > 0)
    tutorial_panel.visible = show_tip
    if tutorial_world_arrow != null:
        tutorial_world_arrow.visible = show_tip and control_practice_stage == 0 and tutorial_step == 0
        tutorial_world_arrow.text = "▼  " + _pad_label("desk") if tutorial_uses_controller else "▼  " + _display_binding("desk","TAB")
    # Onboarding uses one action at a time, not four competing HUD boxes.
    if pictogram_panel != null:
        pictogram_panel.visible = _world_guides_available() and picture_guides and carrying >= 0 and not tutorial_active and control_practice_stage == 0
    tutorial_skip_button.text = "EXIT" if control_practice_stage > 0 else "SKIP ✕"
    tutorial_hear_button.text = "HEAR · " + _pad_label("read") if tutorial_uses_controller else "HEAR · " + _display_binding("read","F2")
    if control_practice_stage > 0:
        tutorial_heading.text = "PRACTICE   %d / 2" % control_practice_stage
        tutorial_body.text = _practice_instruction() + ("\n%s: leave practice" % _pad_label("desk") if tutorial_uses_controller else "\n%s: leave practice" % _display_binding("desk","Tab"))
        _set_guide_texture(tutorial_icon, "res://assets/ui_accessibility/keys.svg" if control_practice_stage == 1 else "res://assets/ui_accessibility/motion.svg")
        if control_practice_stage == 1:
            tutorial_keycap.text = _pad_stick_name(true) if tutorial_uses_controller else "WASD / ARROWS"
        else:
            tutorial_keycap.text = _pad_stick_name(false) if tutorial_uses_controller else "MOUSE / IJKL"
        _layout_tutorial_panel()
        return
    if tutorial_active and tutorial_step < TUTORIAL_ACTIONS.size():
        var heading: String = "YOUR FIRST SALE   %d / %d" % [tutorial_step + 1,TUTORIAL_ACTIONS.size()]
        var text_line: String = _tutorial_instruction()
        tutorial_heading.text = heading
        tutorial_body.text = text_line
        _set_guide_texture(tutorial_icon, "res://assets/ui_guides/guide_%d.png" % TUTORIAL_PICTURE_IDS[tutorial_step])
        tutorial_keycap.text = _tutorial_keycap_text()
        var recovery: String = _tutorial_recovery_instruction()
        var desk_instruction: String = recovery if not recovery.is_empty() else ("Stock your carried item first." if tutorial_step == 1 and carrying >= 0 else str(TUTORIAL_DESK_INSTRUCTIONS[tutorial_step]))
        desk_tutorial_label.text = "%d/%d  %s" % [tutorial_step + 1,TUTORIAL_ACTIONS.size(),desk_instruction]
        tutorial_hear_button.text = "HEAR · " + _pad_label("read") if tutorial_uses_controller else "HEAR · " + _display_binding("read","F2")
        _layout_tutorial_panel()
    else:
        if _community_finale_unlocked():
            desk_tutorial_label.text = "★ COMMUNITY DAY READY"
        else:
            desk_tutorial_label.text = "★ DAY 4 · 8 SALES · DISPLAY LV1"

func _open_help() -> void:
    if help_ui.visible:
        return
    control_practice_stage = 0
    help_source = "pause" if paused else ("desk" if playing and desk_ui.visible else ("game" if playing else "title"))
    help_ui.visible = true
    _close_show_me()
    help_skip_tutorial_button.visible = playing and tutorial_active
    help_practice_button.visible = playing
    title_ui.visible = false
    desk_ui.visible = false
    pause_ui.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _refresh_tutorial_ui()
    _focus_menu_controls(help_ui)

func _close_help() -> void:
    if show_me_active:
        _close_show_me()
        return
    help_ui.visible = false
    if help_source == "pause":
        pause_ui.visible = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif help_source == "desk":
        desk_ui.visible = true
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif help_source == "game":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    else:
        _show_title()
    _refresh_ui()
    if help_source == "pause":
        _focus_menu_controls(pause_ui, "CONTROLS / TUTORIAL")
    elif help_source == "desk":
        _focus_menu_controls(desk_ui, "HELP")
    elif help_source == "title":
        _focus_menu_controls(title_ui, keyboard_title_help.text)

func _restart_tutorial() -> void:
    if not playing:
        _close_help()
        _request_new_game()
        return
    _start_tutorial()
    paused = false
    help_source = "game"
    _close_help()
    _message("Tutorial restarted. " + _tutorial_instruction(true))

func _create_splash_ui(parent: Node) -> void:
    splash_ui = _panel(parent, Vector2(286, 77), Vector2(710, 565), Color(0.035,0.095,0.078,0.99))
    _center_panel(splash_ui)
    # Restored for PRIVATE / INTERNAL QA after the project owner confirmed that
    # ChatGPT created this mark at their direction. This is provenance evidence,
    # NOT proof of trademark registration or freedom from similar marks.
    var studio_logo := TextureRect.new()
    studio_logo.position = Vector2(130, 46)
    studio_logo.size = Vector2(450, 340)
    studio_logo.texture = load("res://assets/branding/lcg_logo.png")
    studio_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    studio_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    studio_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    studio_logo.modulate.a = 0.0
    splash_ui.add_child(studio_logo)
    splash_logo = studio_logo
    var lab := _text(splash_ui, Vector2(95, 410), Vector2(520, 64), 19, Color("e7c993"))
    lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    keyboard_splash_hint = lab
    lab.text = "OLD THINGS, NEW DAYS · INTERNAL PLAYTEST ONLY\nPress %s to enable read aloud." % _display_binding("toggle_read","F6")
    _button(splash_ui, "SKIP", Vector2(285, 492), Vector2(140, 40), _skip_splash)

func _show_splash() -> void:
    _hide_controller_settings()
    playing = false
    title_ui.visible = false
    hud_ui.visible = false
    if first_sale_panel != null:
        first_sale_panel.visible = false
        first_sale_remaining = 0.0
    desk_ui.visible = false
    report_ui.visible = false
    ledger_ui.visible = false
    close_day_confirm_ui.visible = false
    pause_ui.visible = false
    credits_ui.visible = false
    settings_ui.visible = false
    help_ui.visible = false
    community_finale_ui.visible = false
    customer_bargain_ui.visible = false
    splash_ui.visible = true
    splash_remaining = BRAND_SPLASH_SECONDS
    if splash_logo != null:
        splash_logo.modulate.a = 0.0
        splash_logo.position = Vector2(130, 46)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if reduced_motion or spoken_ui:
        _skip_splash()
    elif audio_brand != null and not qa_mode and DisplayServer.get_name() != "headless" and master_volume > 0.001 and sfx_volume > 0.001:
        audio_brand.play()

func _skip_splash() -> void:
    # Idempotent: a skip button and an input event may arrive in the same frame.
    if splash_ui == null or not splash_ui.visible:
        return
    splash_remaining = 0.0
    if audio_brand != null:
        audio_brand.stop()
    splash_ui.visible = false
    _show_title()

func _show_title() -> void:
    _hide_renovation_catalog()
    _discard_decoration_preview()
    if ui_vfx != null:
        ui_vfx.call("reset_session_feedback")
    control_practice_stage = 0
    if show_me_active:
        _close_show_me()
    if privacy_safety != null:
        privacy_safety.call("hide_panel")
    if healthy_play != null:
        healthy_play.call("finish_session")
    playing = false
    _apply_day_atmosphere()
    paused = false
    if first_sale_panel != null:
        first_sale_panel.visible = false
        first_sale_remaining = 0.0
    if keyboard_ui != null:
        keyboard_ui.visible = false
    _hide_controller_settings()
    if memory_card != null:
        memory_card.visible = false
        memory_card_remaining = 0.0
    _clear_community_finale_stage()
    title_ui.visible = true
    _set_title_extras(false)
    title_continue.disabled = not _has_any_saved_file(SAVE_PATH)
    if title_status != null:
        title_status.text = ""
    hud_ui.visible = false
    desk_ui.visible = false
    report_ui.visible = false
    ledger_ui.visible = false
    close_day_confirm_ui.visible = false
    pause_ui.visible = false
    credits_ui.visible = false
    settings_ui.visible = false
    splash_ui.visible = false
    help_ui.visible = false
    community_finale_ui.visible = false
    resident_offer_ui.visible = false
    customer_bargain_ui.visible = false
    if secondhand_events != null and secondhand_events.call("is_open"):
        (secondhand_events.get("panel") as Panel).visible = false
    new_game_confirm_ui.visible = false
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _set_music_for_mode(false)
    if audio_shop_room != null:
        audio_shop_room.stop()
    if audio_outdoors != null:
        audio_outdoors.stop()
    if audio_customer_voice != null:
        audio_customer_voice.stop()
    _focus_menu_controls(title_ui, "NEW GAME")

# Seed only a newly reset business, never Continue or day rollover.
# Stock is an opening endowment; no supplier debit, artificial sale or extra cash.
func _seed_opening_stock() -> void:
    for sku in OPENING_STOCK:
        var amount: int = int(OPENING_STOCK[sku])
        stock[sku] = amount
        var styles: Array = []
        var conditions: Array = []
        for unit in range(amount):
            styles.append(posmod(sku+unit,_appearance_variant_count(sku)))
            conditions.append(_baseline_condition(sku)+3)
        textile_stock_variants[str(sku)] = styles
        condition_shelf[str(sku)] = conditions
        _acquired_arrival(acquired_shelf,sku,amount,amount,day)

func _new_game() -> void:
    new_game_confirm_ui.visible = false
    if not _reset_model():
        _request_ui_cue("error")
        title_status.text = "WAREHOUSE RESET FAILED — ORIGINAL SAVE KEPT"
        _focus_menu_controls(title_ui,"NEW GAME")
        return
    if not qa_mode or qa_stocked_opening:
        _seed_opening_stock()
    tutorial_active = true
    tutorial_step = 0
    _recreate_shelf_views()
    _enter_game()
    if not _save_game():
        _request_ui_cue("error")
        _message("SAVE FAILED. You can still play, but your progress is not stored. Check storage before leaving.")
        return
    _message("▼ %s  ·  OPEN SHOP" % _tutorial_keycap_text())
    _play_shop_opening_transition()

func _continue_game() -> void:
    # Customers aren't persisted; discard any active visitor from the menu.
    _dismiss_customer()
    customer_timer = 3.0
    if _load_game():
        _recreate_shelf_views()
        _enter_game()
        _message("SAVE RECOVERED  ✓" if recovered_save else "WELCOME BACK  ★  DAY %d" % day)
        _play_shop_opening_transition()
    else:
        # Continue must never turn a corrupt save into an implicit New Game.
        # Keep primary/backup/pending bytes for troubleshooting or future recovery.
        _request_ui_cue("error")
        if title_status != null:
            title_status.text = "SAVE UNREADABLE — ORIGINAL FILES KEPT"
        _focus_menu_controls(title_ui, "NEW GAME")

func _enter_game() -> void:
    _cancel_stock_object_motion()
    if is_instance_valid(ambient_motes):
        ambient_motes.call("reset_motion")
    if ui_vfx != null:
        ui_vfx.call("reset_session_feedback")
    control_practice_stage = 0
    if show_me_active:
        _close_show_me()
    report_save_pending = false
    report_next_day_pending = false
    memory_card_remaining = 0.0
    if memory_card != null:
        memory_card.visible = false
    first_sale_remaining = 0.0
    if first_sale_panel != null:
        first_sale_panel.visible = false
    if keyboard_ui != null:
        keyboard_ui.visible = false
    _hide_controller_settings()
    playing = true
    _apply_day_atmosphere()
    if healthy_play != null:
        healthy_play.call("begin_session")
    paused = false
    title_ui.visible = false
    splash_ui.visible = false
    credits_ui.visible = false
    settings_ui.visible = false
    community_finale_ui.visible = false
    resident_offer_ui.visible = false
    customer_bargain_ui.visible = false
    if secondhand_events != null and secondhand_events.call("is_open"):
        (secondhand_events.get("panel") as Panel).visible = false
    desk_ui.visible = false
    report_ui.visible = false
    ledger_ui.visible = false
    close_day_confirm_ui.visible = false
    pause_ui.visible = false
    hud_ui.visible = true
    player.position = Vector3(0, 0.12, 5.2)
    player.rotation = Vector3.ZERO
    head.rotation = Vector3.ZERO
    footstep_elapsed = 0.0
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    # Automated gameplay QA is silent to avoid retaining active OGG playbacks at exit.
    # Actual gameplay audio (qa_mode=false) is unchanged.
    _set_music_for_mode(true)
    _sync_shop_ambience(DisplayServer.window_is_focused())
    _refresh_ui()
    _refresh_tutorial_ui()

func _toggle_desk() -> void:
    if not playing or _world_ui_blocks_gameplay():
        return
    if control_practice_stage > 0:
        _skip_current_guide()
        return
    desk_ui.visible = not desk_ui.visible
    desk_backroom_mode = false
    desk_backroom_preview = false
    desk_backroom_confirm_quote.clear()
    _request_ui_cue("panel_open" if desk_ui.visible else "panel_close")
    if desk_ui.visible:
        if customer_phase == "needs_help":
            desk_show_all = false
        _tutorial_event("open_desk")
        # Reopening with a carried item should make STOCK immediately
        # discoverable, without changing the selected page while browsing.
        # Customer assistance and the existing guided lesson retain priority.
        if customer_phase != "needs_help" and not tutorial_active and carrying >= 0 and carrying < PRODUCTS.size():
            desk_page = floori(float(carrying) / float(CATALOG_PAGE_SIZE))
            if carrying % CATALOG_PAGE_SIZE >= 3:
                desk_show_all = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if desk_ui.visible else Input.MOUSE_MODE_CAPTURED
    _refresh_ui()
    _refresh_tutorial_ui()
    if desk_ui.visible:
        _focus_menu_controls(desk_ui)
        var guided: bool = _focus_tutorial_desk_action()
        if customer_phase == "needs_help" and desk_assist_button.is_visible_in_tree() and not desk_assist_button.disabled:
            desk_assist_button.grab_focus()
        elif carrying >= 0 and not guided:
            _focus_desk_product(carrying, "stock")
        if spoken_ui:
            _speak_short(_desk_accessible_context(), false)

func _show_credits() -> void:
    credits_ui.visible = true
    _show_about_game()
    title_ui.visible = false
    _focus_menu_controls(credits_ui, "ABOUT")

func _show_about_game() -> void:
    _set_credits_body("OLD THINGS, NEW DAYS\nLittle Cozy Games\n\nOriginal game concept and production direction: Little Cozy Games. Development assisted by AI; see asset credits and production notices for actual sources.\n\nCopyright 2026 Little Cozy Games, for its own rights in original contributions only. Third-party works retain their respective ownership and licence terms. No claim of trademark registration or official accessibility certification.\n\nOffline Windows game. Internal testing only until release approval.\nOfficial studio page: https://itch.io/profile/little-cozy-games")

func _show_player_support() -> void:
    _set_credits_body("PLAYER HELP AND ACCESSIBILITY\n\nDefault keyboard controls: TAB opens the shop desk. WASD or arrows move; IJKL turns the camera. F2 reads supported information, F4 stops speech and F5 repeats the latest notice with default bindings. Settings, Keys offers left-hand and right-hand keypad presets, an extra shortcut mode and a replacement mode. Reset restores defaults. Check the current keyboard controls in How to Play; replacement mode disables original gameplay keys for assigned actions. With an alternate movement key assigned, forward and backward move menu focus, and the alternate interact key activates the selected button. The alternate look-left key returns from supported menus (Q in the left-hand preset, Num 7 in the right-hand preset). Tab, Enter and arrow keys remain available for menu navigation; Escape cancels key capture. Standard mapped controllers: left stick walks, right stick looks, A interacts or selects, B returns from supported menus, X opens the desk, Y reads, Start pauses in the world. D-pad moves menu focus; left/right adjust sliders or scroll a focused document. Controller buttons and sticks can be customised in Options > Controller. The button editor retains default A, B and D-pad navigation. Physical controller compatibility is not yet verified. Offers and end-of-day reports require their explicit choices. Open the Business Ledger and choose Notices to review recent messages without a deadline. N ends the day by default.\n\nSettings offers larger text, contrast, reduced motion, separate audio levels and relaxed play without an automatic day deadline. Built-in English narration requires a compatible system voice. Full nonvisual play, external screen readers and assistive devices have not yet been verified.\n\nSave before leaving. Reinstalling does not guarantee recovery of deleted local saves. If Continue cannot read a save, the game retains the original files; do not start a new game over important progress. If the executable cannot launch, obtain a fresh complete download from the original purchase page. No internet connection is needed for normal gameplay.")

func _set_credits_body(content: String) -> void:
    if credits_legal_label == null:
        return
    credits_legal_label.text = content
    var text_lines: int = 0
    for part in content.split("\n"):
        text_lines += maxi(1, ceili(float(part.length()) / 70.0))
    var content_height: float = maxf(790.0, float(text_lines) * 29.0)
    credits_legal_label.custom_minimum_size = Vector2(771.0, content_height)
    credits_legal_label.size = Vector2(771.0, content_height)
    if credits_scroll != null:
        credits_scroll.scroll_vertical = 0

func _show_media_licenses() -> void:
    _set_credits_body(credits_default_text)

func _show_engine_component_licenses() -> void:
    # Source-of-truth: the exact Godot binary actually running the game.
    # Details may change between engine builds; never hardcode component licenses.
    _set_credits_body(ENGINE_NOTICES_SCRIPT.render())

func _close_credits() -> void:
    credits_ui.visible = false
    _show_title()

func _back_to_menu() -> void:
    if not _save_game():
        _message("Save failed. You are still in the shop. Check storage and retry.")
        return
    _show_title()

func _prepare_desktop_exit() -> bool:
    # Shared by the menu button, window-close X, and Alt+F4. Failure must
    # never be ignored: do not end the session when its save could not commit.
    if playing:
        if not _save_game():
            if pause_status_label != null:
                pause_status_label.text = "SAVE FAILED. The game is still open; check storage and retry."
            _message("SAVE FAILED. Shop remains open. Check disk permissions and retry.")
            return false
    else:
        _save_audio_settings()
    if healthy_play != null:
        healthy_play.call("finish_session")
    return true

func _quit_desktop() -> void:
    if exit_committed:
        return
    if not _prepare_desktop_exit():
        return
    # quit() may notify nodes again; this guard prevents repeated saves.
    exit_committed = true
    get_tree().quit()

func _featured_category(for_day: int = -1) -> int:
    var target_day: int = day if for_day < 0 else for_day
    return posmod(maxi(1, target_day) - 1, CATEGORY_NAMES.size())

func _is_featured_product(index: int) -> bool:
    return index >= 0 and index < PRODUCT_CATEGORIES.size() and int(PRODUCT_CATEGORIES[index]) == _featured_category()

func _demand_message() -> String:
    var today_name: String = str(CATEGORY_NAMES[_featured_category()])
    var next_name: String = str(CATEGORY_NAMES[_featured_category(day + 1)])
    return "TODAY: %s | NEXT: %s | %s" % [today_name, next_name, _day_event_description()]

# Actual category rotation is deterministic; random events are not promised.
# Coaching is based on observed outcomes, not random promises or penalties.
# Only the strongest recorded issue is shown, keeping the report brief.
func _day_coaching_tip(missing: int, expensive: int, unserved: int) -> String:
    if missing > 0 and missing >= expensive and missing >= unserved:
        return "Tip: restock requested goods."
    if expensive > 0 and expensive >= unserved:
        return "Tip: review shelf prices."
    if unserved > 0:
        return "Tip: allow time for checkout."
    return ""

func _tomorrow_preview(for_day: int) -> String:
    var next_category: String = str(CATEGORY_NAMES[_featured_category(for_day)])
    var hook: String = "Local resale offers begin." if for_day == 2 else ("Community Day may unlock as you grow." if for_day >= 4 and not community_finale_seen else "New faces, familiar neighbours.")
    return "TOMORROW  ·  DAY %d\n★ %s  ·  %s" % [for_day, next_category, hook]

func _daily_sales_target() -> int:
    # Prototype targets: day 1 = 2, day 2 = 3, day 3+ = 4.
    return mini(4, day + 1)

func _bulk_price(index: int) -> int:
    return ceili(float(_supplier_cost(index) * 3) * BULK_DISCOUNT)

func _buy_bulk(index: int) -> void:
    # Three-unit supplier delivery; discount unlocks at 3 completed sales.
    if index < 0 or index >= PRODUCTS.size():
        return
    if total_sales < 3 or total_sales < int(PRODUCTS[index]["unlock"]):
        _message("Supplier 3-packs unlock after 3 sales and the product tier is unlocked.")
        return
    if not _supplier_available(index) or supplier_remaining[index] < 3:
        _message("A three-item supplier bundle is unavailable today. Try a single find or check tomorrow.")
        return
    if _delivery_space(index) < 3:
        _message("Not enough free display space for three items. A place is reserved for carried goods.")
        return
    var cost: int = _bulk_price(index)
    if cash < cost:
        _request_ui_cue("error")
        _message("Not enough cash for the $%d supplier 3-pack." % cost)
        return
    var before: Dictionary = _procurement_snapshot(index)
    cash -= cost
    day_cost += cost
    total_wholesale += cost
    stock[index] += 3
    _record_textile_arrival(index,3)
    _condition_arrival(condition_shelf,index,stock[index],3)
    _acquired_arrival(acquired_shelf,index,stock[index],3,day)
    supplier_remaining[index] -= 3
    if not _save_game():
        _rollback_procurement(index,before)
        return
    _refresh_shelf(index)
    _request_ui_cue("confirm")
    _message("Supplier delivery: three %s items for $%d, 10%% discount." % [str(PRODUCTS[index]["name"]), cost])
    _refresh_ui()

func _save_button() -> void:
    if _save_game():
        _message("Shop saved locally.")
        _request_ui_cue("confirm")
    else:
        _message("SAVE FAILED. Your current session is still active; check disk space or permissions.")
        _request_ui_cue("error")

func _message(message_text: String) -> void:
    var fresh_notice: bool = not message_text.is_empty() and (message_text != last_status_message or message_time <= 0.0)
    if ui_vfx != null:
        ui_vfx.call("cancel_stock_dust")
        ui_vfx.call("cancel_confetti")
        if fresh_notice or message_text.is_empty():
            ui_vfx.call("cancel_notice_slide")
    last_status_message = message_text
    if notice_history.is_empty() or notice_history.back() != message_text:
        notice_history.append(message_text)
        if notice_history.size() > 50:
            notice_history.pop_front()
    if hud_message != null:
        hud_message.text = message_text
        _layout_world_notice()
    message_time = 60.0 if relaxed_mode or spoken_ui else 6.0
    _sync_desk_hud()
    if spoken_ui and fresh_notice:
        call_deferred("_announce_latest_notice",message_text,narration_generation)
    # Play once for a new readable notice, not on refresh, replay, or modal.
    if fresh_notice and ui_vfx != null and playing and desk_ui != null and not _world_ui_blocks_gameplay():
        if desk_ui.is_visible_in_tree():
            if not desk_zoom_active:
                ui_vfx.call("play_notice_slide", desk_ui, Vector2(918, 646))
        elif hud_bottom_panel != null and hud_bottom_panel.is_visible_in_tree():
            ui_vfx.call("play_notice_slide", hud_bottom_panel, Vector2(649, 9))

func _is_stranded() -> bool:
    # Player cannot buy any unlocked stock, has nothing displayed and carries nothing.
    if carrying >= 0:
        return false
    for qty in stock:
        if qty > 0:
            return false
    if _backroom_total() > 0:
        return false
    for i in range(PRODUCTS.size()):
        if total_sales >= int(PRODUCTS[i]["unlock"]) and _supplier_available(i) and _shelf_inventory_count(_product_shelf(i)) < SHELF_CAPACITY and cash >= _supplier_cost(i):
            return false
    return true

func _request_consignment() -> void:
    if not _is_stranded():
        _message("Consignment is only available when you cannot afford any stock and all shelves are empty.")
        return
    var index: int = CONSIGNMENT_PRODUCT_INDEX
    # A single book set is loaned by the supplier: the wholesale fee is due only on sale.
    # Prevent loss-making prices for supplier-funded inventory.
    var before: Dictionary=_inventory_transfer_snapshot(index)
    var old_price: int=prices[index]
    var old_consigned: int=consignment_stock[index]
    prices[index] = maxi(prices[index], int(PRODUCTS[index]["cost"]) + 1)
    stock[index] += 1
    consignment_stock[index] += 1
    _record_textile_arrival(index,1,0)
    _condition_arrival(condition_shelf,index,stock[index],1,_baseline_condition(index))
    _acquired_arrival(acquired_shelf,index,stock[index],1,day)
    if not _save_game():
        prices[index]=old_price
        consignment_stock[index]=old_consigned
        _rollback_inventory_transfer(index,before,"Consignment not saved. Please retry.")
        return
    _refresh_shelf(index)
    _play_click()
    _message("Supplier consignment: one Old Book Set. Pay its $%d cost only after it sells." % int(PRODUCTS[index]["cost"]))
    _refresh_ui()
    if desk_ui.visible and tutorial_active:
        _focus_menu_controls(desk_ui, "", true)
        _focus_tutorial_desk_action()

# One eligibility decision drives the action, visible label and spoken
# explanation. A disabled BUY must say why, not merely look unavailable.
func _catalogue_buy_block(index: int) -> String:
    if index < 0 or index >= PRODUCTS.size():
        return "invalid"
    if total_sales < int(PRODUCTS[index]["unlock"]):
        return "locked"
    if not _supplier_available(index):
        return "supply"
    if _shelf_inventory_count(_product_shelf(index)) >= SHELF_CAPACITY:
        return "full"
    if carrying != -1:
        return "carrying"
    if cash < _supplier_cost(index):
        return "cash"
    return ""

func _catalogue_buy_explanation(index: int, block: String) -> String:
    match block:
        "locked": return "Unlock after %d completed sales." % int(PRODUCTS[index]["unlock"])
        "supply": return "Supplier unavailable today. Try again tomorrow."
        "full": return "Shared shelf is full. Sell an item to make room."
        "carrying": return "Stock your carried item before buying another."
        "cash": return "Need %d more dollars to buy this item." % maxi(0, _supplier_cost(index) - cash)
        "invalid": return "Item unavailable."
    return "Buy one item."

func _catalogue_card_status(index: int, block: String) -> String:
    # The item in hand is the immediate action, regardless of supplier quota.
    if carrying == index:
        return "SHELF FULL" if _shelf_inventory_count(_product_shelf(index)) >= SHELF_CAPACITY else "PLACE ITEM"
    match block:
        "locked": return "RESTOCK LOCKED" if stock[index] > 0 else "LOCKED"
        "supply": return "SUPPLY OUT"
        "full": return "SHELF FULL"
        "carrying": return "STOCK FIRST"
        "cash": return "NEED $%d" % maxi(0, _supplier_cost(index) - cash)
    return "SUPPLY %d" % supplier_remaining[index]

# Backroom stock is paid inventory, not donation sorting boxes.
func _backroom_total() -> int:
    var total: int = 0
    for quantity in backroom_stock:
        total += quantity
    return total

func _backroom_buy_block(index: int) -> String:
    if index < 0 or index >= PRODUCTS.size():
        return "invalid"
    if tutorial_active or control_practice_stage > 0:
        return "tutorial"
    if total_sales < int(PRODUCTS[index]["unlock"]):
        return "locked"
    if not _supplier_available(index):
        return "supply"
    if not BackroomCapacity.can_accept(backroom_layout_level,_backroom_total()):
        return "storage_full"
    if carrying >= 0:
        return "carrying"
    if cash < _supplier_cost(index):
        return "cash"
    return ""

func _backroom_explanation(index: int, block: String) -> String:
    match block:
        "storage_full": return "Backroom is full. Refill a display to make space."
        "tutorial": return "Complete or skip the opening guide before using the backroom."
        "": return "Buy one item directly into paid reserve stock. It is not on sale until refilled."
    return _catalogue_buy_explanation(index,block)

func _buy_to_backroom(index: int) -> bool:
    var block: String = _backroom_buy_block(index)
    if block == "invalid":
        return false
    if not block.is_empty():
        _message(_backroom_explanation(index,block))
        return false
    var before: Dictionary = _procurement_snapshot(index)
    var cost: int = _supplier_cost(index)
    cash -= cost
    day_cost += cost
    total_wholesale += cost
    supplier_remaining[index] -= 1
    backroom_stock[index] += 1
    _record_textile_reserve_arrival(index)
    _condition_arrival(condition_reserve,index,backroom_stock[index],1)
    _acquired_arrival(acquired_reserve,index,backroom_stock[index],1,day)
    if not _save_game():
        _rollback_procurement(index,before)
        return false
    _refresh_backroom_room()
    _message("Received: %s. Backroom %d/%d." % [str(PRODUCTS[index]["name"]),_backroom_total(),_active_backroom_capacity()])
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

# Stage inventory transfers before refreshing models, playing success cues or
# reporting success. The save writer returns true once recovery can see a
# committed payload, even if housekeeping promotion is still pending.
func _inventory_transfer_snapshot(sku: int) -> Dictionary:
    return {
        "stock":stock[sku], "reserve":backroom_stock[sku],
        "carrying":carrying, "held_condition":held_condition,
        "held_acquired_day":held_acquired_day,
        "acquired_shelf":acquired_shelf.duplicate(true),
        "acquired_reserve":acquired_reserve.duplicate(true),
        "held_variant":held_textile_variant,
        "condition_shelf":condition_shelf.duplicate(true),
        "condition_reserve":condition_reserve.duplicate(true),
        "textile_shelf":textile_stock_variants.duplicate(true),
        "textile_reserve":textile_reserve_variants.duplicate(true),
        "variant_rng":textile_variant_rng.state,
        "tutorial_active":tutorial_active, "tutorial_step":tutorial_step
    }

func _rollback_inventory_transfer(sku: int, before: Dictionary, reason: String) -> void:
    stock[sku]=int(before["stock"])
    backroom_stock[sku]=int(before["reserve"])
    carrying=int(before["carrying"])
    held_condition=int(before["held_condition"])
    held_acquired_day=int(before["held_acquired_day"])
    acquired_shelf=before["acquired_shelf"]
    acquired_reserve=before["acquired_reserve"]
    held_textile_variant=int(before["held_variant"])
    condition_shelf=before["condition_shelf"]
    condition_reserve=before["condition_reserve"]
    textile_stock_variants=before["textile_shelf"]
    textile_reserve_variants=before["textile_reserve"]
    textile_variant_rng.state=int(before["variant_rng"])
    tutorial_active=bool(before["tutorial_active"])
    tutorial_step=int(before["tutorial_step"])
    # Models have not been touched, so the held and displayed instances
    # remain intact. Only refresh the existing status and control text.
    _message(reason)
    _request_ui_cue("error")
    _refresh_receiving_status()
    _refresh_ui()

func _store_carried_backroom(index: int) -> bool:
    if index < 0 or index >= PRODUCTS.size():
        return false
    if tutorial_active or control_practice_stage > 0 or carrying != index:
        _message("Only a purchased item in hand can be stored after the opening guide.")
        return false
    if not BackroomCapacity.can_accept(backroom_layout_level,_backroom_total()):
        _message("Backroom is full. Place the item on its sales display instead.")
        return false
    var before: Dictionary = _inventory_transfer_snapshot(index)
    backroom_stock[index] += 1
    _record_textile_reserve_arrival(index,held_textile_variant)
    _condition_arrival(condition_reserve,index,backroom_stock[index],1,_held_condition_record())
    _acquired_arrival(acquired_reserve,index,backroom_stock[index],1,held_acquired_day)
    held_acquired_day=-1
    held_condition=-1
    held_textile_variant=-1
    carrying = -1
    if not _save_game():
        _rollback_inventory_transfer(index,before,"Storage not saved. Please retry.")
        return false
    _refresh_backroom_room()
    _set_carried_model(-1)
    _message("Stored: %s. No extra charge." % str(PRODUCTS[index]["name"]))
    _request_ui_cue("confirm")
    _refresh_ui()
    return true

func _refill_from_backroom(index: int) -> bool:
    if index < 0 or index >= PRODUCTS.size():
        return false
    if tutorial_active or control_practice_stage > 0 or carrying >= 0:
        _message("Finish the opening guide and place or store the item in hand first.")
        return false
    if backroom_stock[index] <= 0:
        _message("No reserve stock for this item.")
        return false
    if _delivery_space(index) <= 0:
        _message("Shared display is full. Sell an item before refilling.")
        return false
    var before: Dictionary = _inventory_transfer_snapshot(index)
    backroom_stock[index] -= 1
    var variant: int=_take_textile_reserve_variant(index)
    var record: int=_condition_remove(condition_reserve,index,backroom_stock[index],0)
    var acquired: int=_acquired_remove(acquired_reserve,index,backroom_stock[index],0)
    stock[index] += 1
    _record_textile_arrival(index,1,variant)
    _condition_arrival(condition_shelf,index,stock[index],1,record)
    _acquired_arrival(acquired_shelf,index,stock[index],1,acquired)
    if not _save_game():
        _rollback_inventory_transfer(index,before,"Refill not saved. Please retry.")
        return false
    _refresh_backroom_room()
    _refresh_shelf(index)
    _message("Refilled: %s. One paid reserve item is now on sale." % str(PRODUCTS[index]["name"]))
    _play_stock_sound()
    _refresh_ui()
    return true

func _toggle_backroom_desk() -> void:
    if not playing or not desk_ui.visible or _world_ui_blocks_gameplay() or tutorial_active or control_practice_stage > 0:
        return
    desk_backroom_mode = not desk_backroom_mode
    desk_backroom_preview = false
    desk_backroom_confirm_quote.clear()
    _request_ui_cue("panel_open" if desk_backroom_mode else "panel_close")
    _refresh_ui()
    _focus_menu_controls(desk_ui,"",true)

func _desk_buy_action(index: int) -> void:
    if desk_backroom_mode:
        _buy_to_backroom(index)
    else:
        _buy_product(index)

func _desk_stock_action(index: int) -> void:
    if not desk_backroom_mode:
        _stock_from_desk(index)
    elif carrying == index:
        _store_carried_backroom(index)
    else:
        _refill_from_backroom(index)

func _procurement_snapshot(index: int) -> Dictionary:
    var before: Dictionary = _inventory_transfer_snapshot(index)
    before["cash"]=cash
    before["day_cost"]=day_cost
    before["total_wholesale"]=total_wholesale
    before["supplier_remaining"]=supplier_remaining[index]
    return before

func _rollback_procurement(index: int, before: Dictionary) -> void:
    cash=int(before["cash"])
    day_cost=int(before["day_cost"])
    total_wholesale=int(before["total_wholesale"])
    supplier_remaining[index]=int(before["supplier_remaining"])
    _rollback_inventory_transfer(index,before,"Purchase not saved. Please retry.")

func _buy_product(index: int) -> void:
    var block: String = _catalogue_buy_block(index)
    if block == "invalid":
        return
    if not block.is_empty():
        _request_ui_cue("error" if block == "cash" else "notification")
        _message(_catalogue_buy_explanation(index, block))
        return
    var before: Dictionary = _procurement_snapshot(index)
    var cost: int = _supplier_cost(index)
    cash -= cost
    day_cost += cost
    total_wholesale += cost
    supplier_remaining[index] -= 1
    carrying = index
    held_textile_variant=_new_textile_purchase(index)
    held_condition=_new_condition(index)
    held_acquired_day=day
    var tutorial_notice: String = _stage_tutorial_event("buy")
    if not _save_game():
        _rollback_procurement(index,before)
        return
    if not tutorial_notice.is_empty():
        _message(tutorial_notice)
        _refresh_tutorial_ui()
    _set_carried_model(index)
    _request_ui_cue("confirm")
    _message("✓ %s  ·  FOLLOW ▼  ·  E / STOCK" % str(PRODUCTS[index]["name"]))
    _refresh_ui()
    if desk_ui.visible:
        _focus_menu_controls(desk_ui, "", true)
        _focus_desk_product(index, "stock")

func _set_carried_model(index: int) -> void:
    _stop_restoration_feedback()
    for item in held_item.get_children():
        held_item.remove_child(item)
        item.queue_free()
    held_item.visible = index >= 0
    if index >= 0:
        var held_scale: float = clampf(float(PRODUCTS[index]["scale"]) * 0.48, 0.44, 1.15)
        var style: int=maxi(0,held_textile_variant) if index==carrying else 0
        _make_merchandise_appearance(held_item,index,Vector3.ZERO,held_scale,style)
        _refresh_held_condition_metadata()
    _refresh_receiving_status()

# Keep focus near the product after a control becomes hidden or disabled.
# Select only a product which can actually perform the suggested action.
# Prefer visible merchandise; reveal another page only on entering/resuming a lesson.
func _tutorial_product_can_act(index: int, action: String = "") -> bool:
    if index < 0 or index >= PRODUCTS.size():
        return false
    var selected: String = action if not action.is_empty() else _tutorial_next_desk_action()
    match selected:
        "stock": return index == carrying and _shelf_inventory_count(_product_shelf(index)) < SHELF_CAPACITY
        "buy": return _tutorial_can_buy(index)
        "price": return stock[index] > 0
    return false

func _tutorial_next_desk_action() -> String:
    if not tutorial_active:
        return ""
    var recovery: String = _tutorial_recovery_action()
    if not recovery.is_empty():
        return recovery
    match tutorial_step:
        1: return "buy"
        2: return "stock"
        3: return "price"
        4: return "sell"
    return ""

func _tutorial_desk_target() -> int:
    var action: String = _tutorial_next_desk_action()
    if action not in ["buy", "stock", "price"]:
        return -1
    for row_index in range(CATALOG_PAGE_SIZE if desk_show_all else 3):
        var index: int = _catalog_index(row_index)
        if _tutorial_product_can_act(index, action):
            return index
    for index in range(PRODUCTS.size()):
        if _tutorial_product_can_act(index, action):
            return index
    return -1

func _focus_tutorial_desk_action() -> bool:
    if not tutorial_active or not desk_ui.visible or customer_phase == "needs_help":
        return false
    var action: String = _tutorial_next_desk_action()
    if action == "consignment" and desk_consignment_button != null and not desk_consignment_button.disabled:
        desk_consignment_button.grab_focus()
        return true
    if action == "sell":
        desk_close_button.grab_focus()
        return true
    var index: int = _tutorial_desk_target()
    if index < 0:
        return false
    var page: int = floori(float(index) / float(CATALOG_PAGE_SIZE))
    if desk_page != page or (not desk_show_all and index % CATALOG_PAGE_SIZE >= 3):
        desk_page = page
        if index % CATALOG_PAGE_SIZE >= 3:
            desk_show_all = true
        _refresh_ui()
        _focus_menu_controls(desk_ui, "", true)
    if action == "price":
        action = "plus" if prices[index] < 999 else "minus"
    return _focus_desk_product(index, action)

func _focus_desk_product(index: int, preferred_action: String) -> bool:
    if desk_ui == null or not desk_ui.is_visible_in_tree():
        return false
    for row_index in range(CATALOG_PAGE_SIZE):
        if _catalog_index(row_index) != index:
            continue
        var row: Dictionary = desk_rows[row_index]
        for action in [preferred_action, "stock", "buy", "minus", "plus", "bulk"]:
            var control: Button = row.get(action) as Button
            if control != null and control.is_visible_in_tree() and not control.disabled:
                control.grab_focus()
                return true
        break
    return false

func _stock_from_desk(index: int) -> void:
    if carrying != index:
        _request_ui_cue("notification")
        _message("You must BUY this specific item before stocking it.")
        return
    if _shelf_inventory_count(_product_shelf(index)) >= SHELF_CAPACITY:
        _request_ui_cue("notification")
        _message("The shared display is full. Sell stock before placing this item.")
        return
    var before: Dictionary = _inventory_transfer_snapshot(index)
    stock[index] += 1
    _record_textile_arrival(index,1,held_textile_variant)
    _condition_arrival(condition_shelf,index,stock[index],1,_held_condition_record())
    _acquired_arrival(acquired_shelf,index,stock[index],1,held_acquired_day)
    held_acquired_day=-1
    held_condition=-1
    held_textile_variant=-1
    carrying = -1
    var tutorial_notice: String = _stage_tutorial_event("stock")
    if not _save_game():
        _rollback_inventory_transfer(index,before,"Display placement not saved. Please retry.")
        return
    if not tutorial_notice.is_empty():
        _message(tutorial_notice)
        _refresh_tutorial_ui()
    _set_carried_model(-1)
    var newly_stocked: Node3D = _refresh_shelf(index)
    _message("✓ ON SHELF  ·  %s" % str(PRODUCTS[index]["name"]))
    _refresh_ui()
    # Dispatch the sound beside its visual response, after synchronous save
    # and catalogue refresh work. No artificial waits or changed save policy.
    _play_stock_sound()
    if ui_vfx != null and playing and not _world_ui_blocks_gameplay():
        if desk_ui.visible:
            if not desk_zoom_active:
                ui_vfx.call("play_stock_dust", desk_ui, Vector2(8, 642))
        elif _world_guides_available():
            ui_vfx.call("play_stock_dust", hud_bottom_panel, Vector2(1, 5))
    if desk_ui.visible:
        _focus_menu_controls(desk_ui, "", true)
        if not _focus_tutorial_desk_action():
            _focus_desk_product(index, "buy")
    if spoken_ui:
        _speak_short("%s placed on shelf. %d in stock." % [str(PRODUCTS[index]["name"]), stock[index]])
    _play_stock_object_motion(newly_stocked)

func _change_price(index: int, delta: int) -> void:
    if control_practice_stage > 0:
        return
    if index < 0 or index >= PRODUCTS.size():
        return
    var proposed_price: int = clampi(prices[index] + delta, 1, 999)
    if consignment_stock[index] > 0 and proposed_price <= int(PRODUCTS[index]["cost"]):
        _message("Consignment must be priced above its supplier settlement cost.")
        return
    if proposed_price == prices[index]:
        _request_ui_cue("notification")
        _message("Price is already at its limit.")
        return
    var previous_price: int = prices[index]
    var previous_step: int = tutorial_step
    var previous_active: bool = tutorial_active
    prices[index] = proposed_price
    var tutorial_notice: String = _stage_tutorial_event("price")
    if not _save_game():
        prices[index]=previous_price
        tutorial_step=previous_step
        tutorial_active=previous_active
        _message("Price change not saved. Please retry.")
        _request_ui_cue("error")
        _refresh_ui()
        return
    if not tutorial_notice.is_empty():
        _message(tutorial_notice)
        _refresh_tutorial_ui()
    _refresh_shelf_price_tag(_product_shelf(index))
    _play_click()
    _refresh_ui()
    if tutorial_active and tutorial_step == 4 and desk_ui.visible:
        _focus_menu_controls(desk_ui, desk_close_button.text)
    if spoken_ui:
        _speak_short("%s selling price %d dollars." % [str(PRODUCTS[index]["name"]), prices[index]])

# A two-step confirmation reuses the existing footer button and focus path.
# A quote needs only the reserve and economy data, not a complete save export.
func _backroom_upgrade_quote() -> Dictionary:
    var snapshot: Dictionary = {"cash":cash,"day_cost":day_cost,"total_sales":total_sales,"backroom_upgrade_level":backroom_persisted_level,"backroom_stock":backroom_stock}
    return BackroomCapacity.quote_next_upgrade(snapshot,PRODUCTS.size())

func _can_confirm_backroom_quote(quote: Dictionary) -> bool:
    return _backroom_upgrade_permission() and playing and desk_ui.visible and desk_backroom_mode and desk_backroom_preview and not _world_ui_blocks_gameplay() and not tutorial_active and control_practice_stage==0 and carrying<0 and _backroom_expansion_space_clear() and backroom_layout_level==backroom_persisted_level and bool(quote.get("available",false))

func _desk_upgrade_action() -> void:
    if not desk_backroom_mode or not desk_backroom_preview:
        _buy_display_upgrade()
        return
    var quote: Dictionary = _backroom_upgrade_quote()
    if not _can_confirm_backroom_quote(quote):
        desk_backroom_confirm_quote.clear()
        _refresh_ui()
        return
    if desk_backroom_confirm_quote.is_empty() or desk_backroom_confirm_quote!=quote:
        desk_backroom_confirm_quote=quote.duplicate(true)
        _refresh_ui()
        if spoken_ui:
            _speak_short(desk_price_legend.text,false)
        return
    var success: bool = _commit_confirmed_backroom_upgrade()
    _message(("Warehouse expanded (internal test)." if not _backroom_uses_player_rules() else "Warehouse expanded. New reserve slots are ready.") if success else "Warehouse expansion failed. Check funds and storage.")
    _refresh_ui()
    _focus_menu_controls(desk_ui,"",true)

func _commit_confirmed_backroom_upgrade() -> bool:
    # Never accept a target or fee from the UI. Recompute the quote and
    # consume the confirmation once, before entering the shared transaction.
    var quote: Dictionary = _backroom_upgrade_quote()
    var confirmed: bool = not desk_backroom_confirm_quote.is_empty() and desk_backroom_confirm_quote==quote
    desk_backroom_confirm_quote.clear()
    if not confirmed or not _can_confirm_backroom_quote(quote):
        return false
    return _commit_backroom_upgrade(int(quote["target"]),int(quote["fee"]))

func _buy_display_upgrade() -> void:
    if display_level >= DISPLAY_LEVEL_PRICES.size():
        _request_ui_cue("notification")
        _message("Display upgrades are already at the prototype maximum.")
        return
    var cost: int = DISPLAY_LEVEL_PRICES[display_level]
    if cash < cost:
        _request_ui_cue("error")
        _message("Upgrade costs $%d. Not enough cash." % cost)
        return
    var previous_cash: int = cash
    var previous_cost: int = day_cost
    var previous_level: int = display_level
    cash -= cost
    day_cost += cost
    display_level += 1
    if not _save_game():
        cash=previous_cash
        day_cost=previous_cost
        display_level=previous_level
        _message("Display upgrade not saved. Please retry.")
        _request_ui_cue("error")
        _refresh_ui()
        return
    _update_display_decor()
    _request_ui_cue("achievement")
    var improvement: String = str(["Curated finds display", "Neighbourhood favourites display", "Old things, new homes display"][display_level - 1])
    _message("Display level %d: %s. New wall art installed; customer budgets increased." % [display_level, improvement])
    if spoken_ui:
        _speak_short(last_status_message)
    _refresh_ui()
    if ui_vfx != null and desk_ui.visible and not _world_ui_blocks_gameplay():
        if not desk_zoom_active:
            ui_vfx.call("play_accent", "sweep")

func _recreate_shelf_views() -> void:
    _sync_showroom_layout()
    _sync_retail_finish()
    _set_reserve_cabinet_open(false)
    _refresh_backroom_room()
    for i in range(SHELF_POINTS.size()):
        _refresh_shelf(i)
    _update_display_decor()
    _refresh_community_notes()
    _set_carried_model(carrying)

# Explicit actions refresh the catalogue; frame ticks only refresh live HUD.
# The shop simulation already pauses while the desk is open.
# Label minimum sizes are affected by the current font and may retain a
# previous larger rect. Explicitly reset them after content/theme changes.
func _backroom_header_text() -> String:
    if desk_backroom_preview:
        var capacities: Array[String] = []
        for level in range(BackroomCapacity.MAX_LEVEL+1):
            capacities.append(str(BackroomCapacity.capacity_for_level(level)))
        var quote: Dictionary = _backroom_upgrade_quote()
        if not desk_backroom_confirm_quote.is_empty() and desk_backroom_confirm_quote!=quote:
            desk_backroom_confirm_quote.clear()
        if not desk_backroom_confirm_quote.is_empty():
            return "CONFIRM %d SLOTS | $%d\nCASH AFTER $%d" % [int(quote["capacity"]),int(quote["fee"]),int(quote["cash_after"])]
        var summary: String = "TIERS: %s" % " / ".join(capacities)
        if quote.has("target"):
            var suffix: String = "" if _backroom_uses_player_rules() and BACKROOM_PLAYER_PURCHASES_ENABLED else " (TEST)"
            return summary+"\nNEXT $%d | %d SALES%s" % [int(quote["fee"]),int(quote["required_sales"]),suffix]
        return summary+"\n"+("MAXIMUM TIER" if quote.get("reason")=="maximum_level" else "QUOTE UNAVAILABLE")
    var capacity: int = _active_backroom_capacity()
    var used: int = _backroom_total()
    return "LV%d | RESERVE %d/%d | %d FREE" % [backroom_layout_level+1,used,capacity,capacity-used]

func _layout_desk_header() -> void:
    if desk_stats == null or desk_price_legend == null or desk_zoom_active:
        return
    # Separate financial status and the price key horizontally so font
    # metrics cannot push the price key into the tutorial/navigation row.
    desk_stats.position = Vector2(24, 60)
    desk_stats.size = Vector2(490, 48)
    desk_price_legend.position = Vector2(530, 60)
    desk_price_legend.size = Vector2(390, 48)
    if desk_backroom_button != null:
        desk_backroom_button.position = Vector2(95,17)
        desk_backroom_button.size = Vector2(100,39)

func _catalogue_category_texture(category: int) -> Texture2D:
    if not catalogue_category_texture_cache.has(category):
        catalogue_category_texture_cache[category]=load("res://assets/comfort_icons/category_%d.png" % category) as Texture2D
    return catalogue_category_texture_cache[category] as Texture2D

# Preserve each card's own style (including accessibility restoration).
# Do not duplicate or reattach an identical StyleBox on every transaction.
func _sync_catalogue_card_style(card: Panel, tint: Color, border_width: int, border: Color) -> void:
    var background: Color=Color(0.014,0.018,0.020,0.99) if high_contrast else tint
    var style: StyleBoxFlat=card.get_theme_stylebox("panel") as StyleBoxFlat
    card.set_meta("ui_original_background",tint)
    if style.bg_color==background and style.border_color==border and style.border_width_left==border_width and style.border_width_top==border_width and style.border_width_right==border_width and style.border_width_bottom==border_width:
        return
    var next: StyleBoxFlat=style.duplicate() as StyleBoxFlat
    next.bg_color=background
    next.set_border_width_all(border_width)
    next.border_color=border
    card.add_theme_stylebox_override("panel",next)
    if qa_mode:
        qa_catalogue_style_changes+=1

func _layout_catalogue_card(row: Dictionary, show_advanced: bool) -> void:
    if desk_zoom_active:
        return
    if qa_mode:
        qa_catalogue_layout_calls+=1
    var origin: Vector2 = (row["card"] as Panel).position
    var heading: Label = row["name"]
    var price_line: Label = row["price"]
    var info: Label = row["label"]
    var supplier: Label = row["supplier"]
    var picture: TextureRect = row["picture"]
    # Two financial labels share one baseline rather than stacking three
    # font-dependent lines above the action row. Use measured actual heights.
    heading.position = origin + Vector2(8, 2)
    heading.size = Vector2(248, maxf(25.0, heading.get_minimum_size().y))
    var body_top: float = 2.0 + heading.size.y
    var money_height: float = maxf(30.0, maxf(price_line.get_minimum_size().y, info.get_minimum_size().y))
    var money_top: float = 100.0 - money_height
    price_line.position = origin + Vector2(8, money_top)
    price_line.size = Vector2(104, money_height)
    info.position = origin + Vector2(115, money_top)
    info.size = Vector2(163, money_height)
    supplier.size = Vector2(184, maxf(16.0, supplier.get_minimum_size().y))
    supplier.position = origin + Vector2(92, maxf(body_top, money_top - supplier.size.y - 1.0))
    picture.position = origin + Vector2(8, body_top)
    picture.size = Vector2(76, maxf(0.0, money_top - body_top - 1.0))
    for action in ["buy", "stock", "minus", "plus", "bulk"]:
        var action_button: Button = row[action]
        var desired: Vector2 = action_button.get_meta("catalogue_action_size")
        var offset: Vector2 = action_button.get_meta("catalogue_action_offset")
        # In the normal mode, use two generous, fixed slots. BUY does not
        # move or shrink when STOCK appears after a purchase, so a repeated
        # click cannot suddenly land on a different action.
        if not show_advanced:
            if action == "buy":
                desired = Vector2(135, 40)
                offset = Vector2(6, 102)
            elif action == "stock":
                desired = Vector2(135, 40)
                offset = Vector2(145, 102)
        # set_size re-evaluates the current combined minimum instead of
        # retaining the old generic button size after a font change.
        action_button.position = origin + offset
        action_button.custom_minimum_size = desired
        action_button.size = desired
        action_button.pivot_offset = action_button.size * 0.5
        action_button.scale = Vector2.ONE

func _refresh_catalogue_recommendation() -> void:
    if ui_vfx == null:
        return
    # Do not compete with tutorials, customer assistance, or stocking.
    if desk_backroom_mode or desk_zoom_active:
        ui_vfx.call("cancel_recommendation")
        return
    if not playing or not desk_ui.visible or _world_ui_blocks_gameplay() or tutorial_active or control_practice_stage > 0 or customer_phase == "needs_help" or carrying >= 0:
        ui_vfx.call("cancel_recommendation")
        return
    for row_index in range(desk_rows.size()):
        var index: int = _catalog_index(row_index)
        var card: Control = desk_rows[row_index]["card"] as Control
        var buy: Button = desk_rows[row_index]["buy"] as Button
        if card.is_visible_in_tree() and buy.is_visible_in_tree() and not buy.disabled and _is_featured_product(index):
            ui_vfx.call("sync_recommendation", card, index, desk_page, day)
            return
    ui_vfx.call("cancel_recommendation")

# A focused information panel, not another permanent HUD. Compact mode and
# picture opt-out must not remove the current actionable shelf information.
func _world_hud_hint_visible(hit: int, at_counter: bool, at_reserve: bool, at_finish: bool, near_sorting: bool, near_notes: bool) -> bool:
    if not _world_guides_available():
        return false
    if (near_sorting or near_notes) and not picture_guides:
        return true
    if tutorial_active:
        return false
    if hit >= 0:
        return true
    if not picture_guides and (at_counter or at_reserve or at_finish or carrying >= 0 or customer_phase == "needs_help"):
        return true
    return not compact_hud and (carrying >= 0 or customer_phase == "needs_help")

# Separate shared fixture occupancy from the selected repricing SKU. An
# empty fixture is not a zero-dollar sale; an out-of-stock SKU has an asking
# price but no next physical unit. No colour or perspective reading needed.
func _visual_shelf_hint(sku: int) -> String:
    if sku < 0 or sku >= PRODUCTS.size():
        return ""
    var slot: int = _product_shelf(sku)
    var total: int = _shelf_inventory_count(slot)
    var state: String = "EMPTY" if total == 0 else ("FULL" if total >= SHELF_CAPACITY else "occupied")
    var price_text: String = "Next $%d" % _next_unit_price(sku) if stock[sku] > 0 else "Asking $%d" % prices[sku]
    var price_action: String = "%s: Price at desk" % _pad_label("desk") if tutorial_uses_controller else "%s / %s: Change price" % [_display_binding("price_up","+"),_display_binding("price_down","−")]
    if _can_adjust_empty_fixture(slot):
        price_action = (_pad_label("use") if tutorial_uses_controller else _display_binding("interact","E")) + ": Adjust empty shelf"
    return "Shelf %d: %d/%d %s\n%s\n%d in stock · %s\n%s" % [slot+1,total,SHELF_CAPACITY,state,str(PRODUCTS[sku]["name"]),stock[sku],price_text,price_action]

func _refresh_ui(refresh_catalogue: bool = true) -> void:
    if hud_status == null:
        return
    _sync_decoration_preview_hud()
    # The desk freezes the shop simulation. Explicit transactions, settings,
    # catalogue actions and input-mode changes already refresh their UI.
    # A frame-only refresh must not recalculate hidden world raycasts,
    # tutorial layouts or catalogue data while that modal is open.
    if not refresh_catalogue and desk_ui != null and desk_ui.visible:
        _sync_desk_hud()
        if qa_mode:
            qa_desk_idle_skips += 1
        return
    if qa_mode:
        qa_world_hud_refreshes += 1
    # Only three readable figures by default. Long statistics belong in LEDGER.
    var next_status: String = "DAY %d   ·   CASH $%d   ·   SALES %d" % [day, cash, day_sales]
    if hud_status.text != next_status:
        hud_status.text = next_status
        _layout_cash_hud()
    # Keep one contextual instruction only when the player needs it.
    var near_sorting: bool = _can_use_sorting_display()
    var near_notes: bool = _can_read_community_notes()
    var previous_hint: String = hud_hint.text
    if hud_bottom_panel != null:
        hud_bottom_panel.visible = message_time > 0.0
    _refresh_picture_guides()
    # Read the same camera collision once for both presentation paths.
    # Never cache this across frames or use it to authorize interaction.
    var collider: Object = _query_view_collider()
    var hit: int = _shelf_from_view_collider(collider)
    var at_counter: bool = _counter_from_view_collider(collider)
    var at_reserve: bool = _backroom_from_collider(collider) and not tutorial_active
    var reserve_action: String = _reserve_action_label(collider) if at_reserve else "BACKROOM"
    var finish_action: String = _finish_control_action(collider)
    var at_finish: bool = not finish_action.is_empty()
    hud_help_panel.visible = _world_hud_hint_visible(hit, at_counter, at_reserve, at_finish, near_sorting, near_notes)
    _refresh_context_action_hint(hit, at_counter, at_reserve, reserve_action, at_finish, finish_action)
    var use_key: String = _pad_label("use") if tutorial_uses_controller else _display_binding("interact","E")
    var desk_key: String = _pad_label("desk") if tutorial_uses_controller else _display_binding("desk","TAB")
    if at_finish:
        hud_hint.text = "[%s] %s" % [use_key,finish_action]
    elif at_reserve:
        hud_hint.text = "[%s] %s  ·  %d/%d" % [use_key,reserve_action,_backroom_total(),_active_backroom_capacity()]
    elif _near_matching_shelf() and not at_counter:
        hud_hint.text = "[%s] PLACE  %s  ▼" % [use_key, str(PRODUCTS[carrying]["name"])]
    elif customer_phase == "needs_help" and _player_can_assist_customer():
        hud_hint.text = "[%s] Offer requested item · %s for choices" % [use_key, desk_key] if _requested_item_available() and not at_counter else "[%s] Help shopper · restock or price" % use_key
    elif near_sorting:
        hud_hint.text = "[%s] SORT COMMUNITY DONATIONS" % use_key
    elif near_notes:
        hud_hint.text = "[%s] READ NEIGHBOUR NOTES" % use_key
    elif at_counter:
        hud_hint.text = "[%s] SHOP DESK  ·  %s also opens" % [use_key, desk_key]
    elif carrying >= 0 and _near_matching_shelf():
        hud_hint.text = "[%s] PLACE  %s  ▼" % [use_key, str(PRODUCTS[carrying]["name"])]
    elif carrying >= 0 and not tutorial_active:
        hud_hint.text = "Carry: %s\nTarget shelf %d: %s\n%s: Stock at desk" % [str(PRODUCTS[carrying]["name"]), _product_shelf(carrying)+1, SHELF_LABELS[_product_shelf(carrying)], desk_key]
    elif hit >= 0:
        hud_hint.text = _visual_shelf_hint(hit)
    else:
        hud_hint.text = "%s  SHOP      %s  USE      %s  PAUSE" % [_pad_label("desk"),_pad_label("use"),_pad_label("pause")] if tutorial_uses_controller else "%s  SHOP      %s  USE      %s  HELP" % [desk_key,use_key,_display_binding("help","F1")]
    if previous_hint != hud_hint.text:
        _layout_world_hint()
    if community_finale_access != null:
        community_finale_access.disabled = not _community_finale_unlocked()
        community_finale_access.text = "REPLAY FINALE" if community_finale_seen else "COMMUNITY DAY"
    if not refresh_catalogue:
        _refresh_tutorial_ui()
        return
    if desk_stats != null:
        desk_stats.text = "DAY %d | CASH $%d | SALES %d/%d | VISITS %d | LV%d" % [day,cash,day_sales,_daily_sales_target(),day_visitors,display_level]
        _layout_desk_header()
    if desk_backroom_button != null:
        desk_backroom_button.text = "SALES" if desk_backroom_mode else "BACKROOM"
        desk_backroom_button.disabled = tutorial_active or control_practice_stage > 0
        desk_backroom_button.tooltip_text = "Return to the ordinary sales catalogue." if desk_backroom_mode else "Backroom %d/%d. Manage paid reserve stock. Customers only purchase items on sales displays." % [_backroom_total(),_active_backroom_capacity()]
        desk_price_legend.text = _backroom_header_text() if desk_backroom_mode else ("COST = SUPPLIER  ·  ASK = BASE PRICE  ·  NEXT = ACTUAL ASK" if desk_zoom_active else "CARD PRICES: COST > ASKING PRICE")
        desk_price_legend.tooltip_text = ("Choose TIERS to view expansion requirements. Reserve stock remains separate from sales displays." if _backroom_upgrade_permission() else "Warehouse tiers are a preview only. Reserve stock remains separate from sales displays.") if desk_backroom_mode else "Card prices: supplier cost > asking price."
    if desk_advanced_button != null:
        desk_advanced_button.text = ("CAPACITY" if desk_backroom_preview else "TIERS") if desk_backroom_mode else ("LESS" if desk_advanced else "MORE")
        desk_advanced_button.tooltip_text = "Switch between current reserve capacity and warehouse upgrade quotes. No purchase is made." if desk_backroom_mode else "Show selling-price controls and 3-item supplier bundles only when needed."
        desk_advanced_button.disabled = desk_backroom_mode and (tutorial_active or control_practice_stage > 0)
    if desk_page_label != null:
        var page_count: int = ceili(float(PRODUCTS.size()) / float(CATALOG_PAGE_SIZE))
        desk_page_label.text = "PAGE %d / %d" % [desk_page + 1, page_count]
        desk_page_label.tooltip_text = "Page Up / Page Down also turns catalogue pages."
        desk_prev_button.disabled = desk_page <= 0
        desk_next_button.disabled = desk_page >= page_count - 1
    if desk_find_request != null:
        var has_request: bool = customer_phase == "needs_help" and customer_target >= 0 and customer_target < PRODUCTS.size()
        desk_find_request.visible = has_request
        if not desk_zoom_active:
            desk_tutorial_label.size.x = 395.0 if has_request else 565.0
        var on_request_page: bool = has_request and desk_page == floori(float(customer_target) / float(CATALOG_PAGE_SIZE))
        desk_find_request.text = "BACK TO HELP" if desk_show_all and on_request_page else "FIND ITEM"
        desk_find_request.tooltip_text = "Return to the illustrated shopper choices." if desk_show_all and on_request_page else "Show the requested product in the catalogue."
    var tutorial_target: int = _tutorial_desk_target()
    for row_index in range(CATALOG_PAGE_SIZE):
        var i: int = _catalog_index(row_index)
        var row: Dictionary = desk_rows[row_index]
        var available: bool = total_sales >= int(PRODUCTS[i]["unlock"])
        var in_supplier_stock: bool = _supplier_available(i)
        # ASCII markers avoid OS-dependent fallback glyph metrics in dense cards.
        # The existing coloured/thick border still distinguishes special finds.
        var hot_tag: String = " *" if _is_featured_product(i) else ""
        var condition: String = str(PRODUCTS[i].get("condition", "Good"))
        var shared_count: int = _shelf_inventory_count(_product_shelf(i))
        var product_title: String = str(PRODUCTS[i]["name"])
        (row["price"] as Label).text = ("COST $%d · ASK $%d" % [_supplier_cost(i), prices[i]] + ("\nNEXT $%d" % _next_unit_price(i) if stock[i]>0 else "")) if desk_zoom_active else "$%d > $%d" % [_supplier_cost(i),prices[i]]
        if not desk_backroom_mode:
            (row["label"] as Label).text = ("%d ON SALE · SHELF %d/6" if desk_zoom_active else "%d IN · SHELF %d/6") % [stock[i], shared_count]
        var buy_block: String = _catalogue_buy_block(i)
        var buy_explanation: String = _catalogue_buy_explanation(i, buy_block)
        if not desk_backroom_mode:
            (row["supplier"] as Label).text = _catalogue_card_status(i, buy_block)
        var spoken_item: String = "%s. Supplier price %d dollars. Next unit selling price %d dollars. %d units in stock. Shared shelf %d of %d. %s." % [str(PRODUCTS[i]["name"]), _supplier_cost(i), _next_unit_price(i), stock[i], shared_count, SHELF_CAPACITY, condition]
        var supplier_status: String = "Supplier: %d available." % supplier_remaining[i] if available and in_supplier_stock else ("Supplier: unavailable today." if available else "Unlock after %d completed sales." % int(PRODUCTS[i]["unlock"]))
        (row["buy"] as Button).tooltip_text = spoken_item + " " + supplier_status + " " + buy_explanation
        var stock_explanation: String = "Shared shelf is full. Sell an item to make room." if shared_count >= SHELF_CAPACITY else "Place carried item on shelf."
        (row["stock"] as Button).tooltip_text = spoken_item + " " + stock_explanation
        (row["supplier"] as Label).tooltip_text = supplier_status + " " + (stock_explanation if carrying == i else buy_explanation)
        (row["price"] as Label).tooltip_text = "Buy cost: %d dollars. Shelf asking price: %d dollars (base). Next unit: %d dollars. Condition adjusts individual prices; a sale is not guaranteed." % [_supplier_cost(i), prices[i],_next_unit_price(i)]
        (row["minus"] as Button).tooltip_text = spoken_item + " Decrease selling price by one dollar."
        (row["plus"] as Button).tooltip_text = spoken_item + " Increase selling price by one dollar."
        # Soft category tint, contrast-preserving ink and highlighted finds.
        var tint: Color = COZY_PALETTE[CARD_COLORS[int(PRODUCT_CATEGORIES[i])]]
        var card_panel: Panel = row["card"] as Panel
        var guided_item: bool = i == tutorial_target and tutorial_target >= 0
        var requested_item: bool = customer_phase == "needs_help" and i == customer_target
        var border_width: int=4 if guided_item or requested_item else (2 if _is_featured_product(i) else 1)
        var border: Color=Color.WHITE if high_contrast else (COZY_PALETTE[13] if guided_item or requested_item else (COZY_PALETTE[3] if _is_featured_product(i) else COZY_PALETTE[5]))
        _sync_catalogue_card_style(card_panel,tint,border_width,border)
        (row["name"] as Label).text = "* " + product_title if requested_item or guided_item else product_title + hot_tag
        var label_color: Color=Color.WHITE if high_contrast else COZY_PALETTE[8]
        for field in ["name", "price", "label", "supplier"]:
            var card_label: Label=row[field] as Label
            if card_label.get_theme_color("font_color")!=label_color:
                card_label.add_theme_color_override("font_color",label_color)
        var show_advanced: bool = not desk_backroom_mode and (desk_advanced or (tutorial_active and tutorial_step == 3))
        # Layout only after final sales/reserve texts and action states below.
        var picture: TextureRect=row["picture"] as TextureRect
        var icon: TextureRect=row["icon"] as TextureRect
        if picture.texture!=PRODUCT_PICTURE_TEXTURES[i]:
            picture.texture=PRODUCT_PICTURE_TEXTURES[i]
        var category_texture: Texture2D=_catalogue_category_texture(int(PRODUCT_CATEGORIES[i]))
        if icon.texture!=category_texture:
            icon.texture=category_texture
        (row["buy"] as Button).disabled = not buy_block.is_empty()
        (row["stock"] as Button).disabled = carrying != i or shared_count >= SHELF_CAPACITY
        # DEV 141: resolve final visibility once, after page/mode eligibility.
        # Hidden focus-mode cards must not briefly become visible on refresh.
        (row["minus"] as Button).disabled = not (available or stock[i] > 0)
        (row["plus"] as Button).disabled = not (available or stock[i] > 0)
        var can_bulk: bool = available and in_supplier_stock and supplier_remaining[i] >= 3 and total_sales >= 3 and _delivery_space(i) >= 3 and cash >= _bulk_price(i)
        (row["bulk"] as Button).disabled = not can_bulk
        (row["bulk"] as Button).tooltip_text = "%s. Buy three items for %d dollars, placed directly on the shared display. %d free places after reserving carried goods." % [spoken_item, _bulk_price(i), _delivery_space(i)]
        (row["label"] as Label).tooltip_text = spoken_item + " " + supplier_status + " " + buy_explanation
        (row["name"] as Label).tooltip_text = spoken_item + (" Requested by the current shopper." if requested_item else (" Today's featured find." if _is_featured_product(i) else ""))
        var show_this_card: bool = desk_show_all or row_index < 3
        for field in ["card", "name", "price", "label", "supplier", "picture", "icon", "buy"]:
            (row[field] as Control).visible = show_this_card
        if not desk_backroom_mode:
            (row["stock"] as Button).visible = show_this_card and carrying == i
        for field in ["minus", "plus", "bulk"]:
            (row[field] as Button).visible = show_this_card and show_advanced
        # Explicit mode switch only: repeated BUY on the sales floor
        # never turns into a different action when a parcel is held.
        var buy_button: Button = row["buy"]
        var move_button: Button = row["stock"]
        if not desk_backroom_mode:
            buy_button.text = "BUY"
            move_button.text = "STOCK"
        if desk_backroom_mode:
            var reserve_block: String = _backroom_buy_block(i)
            buy_button.text = "BUY IN"
            buy_button.disabled = not reserve_block.is_empty()
            buy_button.tooltip_text = _backroom_explanation(i,reserve_block)
            (row["label"] as Label).text = ("%d RESERVE · %d ON SALE" if desk_zoom_active else "%d RES · %d ON SALE") % [backroom_stock[i],stock[i]]
            (row["label"] as Label).tooltip_text = "%d paid reserve units; %d on sale; shared display %d/%d." % [backroom_stock[i],stock[i],shared_count,SHELF_CAPACITY]
            var short_status: String = str({"invalid":"UNAVAILABLE","tutorial":"GUIDE FIRST","locked":"LOCKED","supply":"NO SUPPLY","storage_full":"ROOM FULL","carrying":"ITEM IN HAND","cash":"LOW CASH"}.get(reserve_block,"UNAVAILABLE"))
            (row["supplier"] as Label).text = "STORE HELD ITEM" if carrying == i else ("SUPPLY %d" % supplier_remaining[i] if reserve_block.is_empty() else short_status)
            (row["supplier"] as Label).tooltip_text = _backroom_explanation(i,reserve_block)
            move_button.text = "STORE" if carrying == i else "REFILL"
            move_button.visible = show_this_card and (carrying == i or backroom_stock[i] > 0)
            move_button.disabled = (_backroom_total() >= _active_backroom_capacity()) if carrying == i else (carrying >= 0 or backroom_stock[i] <= 0 or _delivery_space(i) <= 0)
            move_button.tooltip_text = "Move the paid item in hand to the backroom, without another charge." if carrying == i else ("Move one paid reserve item to its sales display at no additional cost." if _delivery_space(i)>0 else "Sales display is full.")
        # Measure the final mode-specific text rather than the previous label.
        _layout_catalogue_card(row,show_advanced)
    _refresh_catalogue_recommendation()
    if desk_show_all_button != null:
        desk_show_all_button.text = "FOCUS" if desk_show_all else "ALL 9"
        desk_show_all_button.tooltip_text = "Show three items and the illustrated feature." if desk_show_all else "Show all nine items on this page."
    if desk_feature_panel != null:
        desk_feature_panel.visible = not desk_show_all
        var featured_index: int = _catalog_index(0)
        for row_index in range(3):
            var check_index: int = _catalog_index(row_index)
            if _is_featured_product(check_index):
                featured_index = check_index
                break
        desk_feature_picture.texture = PRODUCT_PICTURE_TEXTURES[featured_index]
        desk_feature_caption.text = ("★ TODAY'S FIND\n%s\n\nBUY  →  PLACE  →  SELL" if tutorial_active else "★ TODAY'S FIND\n%s\n\nA new home awaits.") % str(PRODUCTS[featured_index]["name"])
        if not tutorial_active and customer_target >= 0 and customer_phase in ["enter", "face_shelf", "browse", "needs_help", "pickup"] and last_customer_appearance >= 0:
            desk_feature_picture.texture = PRODUCT_PICTURE_TEXTURES[customer_target]
            desk_feature_caption.text = "%s · LOOKING FOR\n%s · Budget $%d\n%s" % [str(SHOPPER_NAMES[last_customer_appearance]), str(PRODUCTS[customer_target]["name"]), customer_budget, _shopper_story(last_customer_appearance)]
    if desk_assist_button != null:
        var pending_help: bool = customer_phase == "needs_help" and customer_target >= 0
        desk_assist_button.visible = pending_help and not desk_show_all
        desk_assist_button.disabled = not pending_help
        var choices: Array[int] = []
        if pending_help:
            choices = _customer_help_choices()
        desk_next_alternative.visible = pending_help and not desk_show_all and choices.size() > 1
        if not pending_help:
            desk_alternative_index = -1
        if pending_help and not desk_show_all:
            if not desk_alternative_index in choices:
                desk_alternative_index = customer_target if _requested_item_available() else _find_customer_alternative()
            var substitute: int = desk_alternative_index
            desk_feature_picture.texture = PRODUCT_PICTURE_TEXTURES[substitute if substitute >= 0 else customer_target]
            var original_ready: bool = substitute >= 0 and substitute == customer_target
            var choice_text: String = _customer_help_recovery_hint()
            if substitute >= 0:
                choice_text = ("Available now: %s · $%d" if original_ready else "Suggest: %s · $%d") % [str(PRODUCTS[substitute]["name"]), _next_unit_price(substitute)]
            desk_feature_caption.text = "%s needs help\nBudget $%d\n%s" % [str(PRODUCTS[customer_target]["name"]), customer_budget, choice_text]
            desk_assist_button.text = "USE REQUESTED ITEM" if original_ready else ("HELP SHOPPER" if substitute >= 0 else "LET SHOPPER GO")
            desk_assist_button.tooltip_text = "Offer %s for $%d. Budget $%d. The shopper pays only at checkout." % [str(PRODUCTS[substitute]["name"]), _next_unit_price(substitute), customer_budget] if substitute >= 0 else "End the request without a sale. Use Find Item first if you want to try restoring the original request."
            desk_feature_caption.tooltip_text = _customer_request_summary() + " " + _customer_help_recovery_hint()
    _refresh_tutorial_ui()
    if secondhand_events != null:
        secondhand_events.call("refresh_entry")
    if desk_upgrade_button != null:
        if desk_backroom_mode and desk_backroom_preview:
            var quote: Dictionary = _backroom_upgrade_quote()
            var ready: bool = _can_confirm_backroom_quote(quote)
            desk_upgrade_button.disabled = not ready
            if ready:
                var buy_label: String = "UPGRADE $%d" if _backroom_uses_player_rules() else "TEST BUY $%d"
                desk_upgrade_button.text = ("CONFIRM $%d" if not desk_backroom_confirm_quote.is_empty() else buy_label) % int(quote["fee"])
                desk_upgrade_button.tooltip_text = "Confirm the quoted expansion, or choose CAPACITY to cancel."
            else:
                desk_upgrade_button.text = "PREVIEW ONLY" if not _backroom_upgrade_permission() else "NOT READY"
                if not _backroom_upgrade_permission():
                    desk_upgrade_button.tooltip_text = "Provisional warehouse fees. Player purchases remain locked."
                elif not _backroom_expansion_space_clear():
                    desk_upgrade_button.tooltip_text = "Return to the main shop before changing the warehouse layout."
                elif carrying>=0:
                    desk_upgrade_button.tooltip_text = "Put down the item before expanding the warehouse."
                else:
                    match str(quote.get("reason","")):
                        "sales_locked":
                            desk_upgrade_button.tooltip_text = "Complete %d more sales to unlock this expansion." % int(quote.get("sales_remaining",0))
                        "insufficient_cash":
                            desk_upgrade_button.tooltip_text = "Need $%d more cash for this expansion." % maxi(0,int(quote.get("fee",0))-cash)
                        "maximum_level":
                            desk_upgrade_button.tooltip_text = "All warehouse racks installed. No further upgrade charge."
                        _:
                            desk_upgrade_button.tooltip_text = "Warehouse upgrade unavailable. Finish the current activity first."
        elif display_level < DISPLAY_LEVEL_PRICES.size():
            var cost: int = DISPLAY_LEVEL_PRICES[display_level]
            desk_upgrade_button.text = "LV%d  $%d" % [display_level + 1, cost]
            var art_name: String = ["Book collection", "Neighbourhood homes", "Growing plant"][display_level]
            desk_upgrade_button.tooltip_text = "Upgrade display to level %d for %d dollars. Adds %s wall art and a counter badge. Future shopper budgets gain 4 dollars before individual budget modifiers." % [display_level + 1, cost, art_name]
            if cash < cost:
                desk_upgrade_button.tooltip_text += " Need %d more dollars." % (cost - cash)
            desk_upgrade_button.disabled = cash < cost
        else:
            desk_upgrade_button.text = "DISPLAY MAX"
            desk_upgrade_button.tooltip_text = "All three display upgrades installed. No further upgrade charge."
            desk_upgrade_button.disabled = true
    if desk_zoom_active:
        _layout_desk_zoom_content()

func _query_view_collider() -> Object:
    if ray == null:
        return null
    if qa_mode:
        qa_view_ray_queries += 1
    ray.force_raycast_update()
    return ray.get_collider() if ray.is_colliding() else null

func _shelf_from_view_collider(collider: Object) -> int:
    if collider is StaticBody3D and (collider as StaticBody3D).has_meta("showroom_sku"):
        return int((collider as StaticBody3D).get_meta("showroom_sku"))
    if collider is StaticBody3D and (collider as StaticBody3D).has_meta("item_index"):
        var display_slot: int = int((collider as StaticBody3D).get_meta("item_index"))
        return _world_shelf_product(display_slot)
    return -1

func _looked_shelf() -> int:
    return _shelf_from_view_collider(_query_view_collider())

# Shared shelves can contain three different SKUs. The contextual request
# must identify the exact SKU rather than accidentally repricing its neighbour.
func _world_shelf_product(slot: int) -> int:
    if carrying >= 0 and _product_shelf(carrying) == slot:
        return carrying
    var requested: int = _world_request_item()
    if requested >= 0 and _product_shelf(requested) == slot:
        return requested
    return _shelf_focus(slot)

func _counter_from_view_collider(obj: Object) -> bool:
    return obj is StaticBody3D and (obj as StaticBody3D).get_meta("kind", "") == "desk"

func _looking_at_counter() -> bool:
    return _counter_from_view_collider(_query_view_collider())

func _interact_shelf() -> void:
    if control_practice_stage > 0:
        return
    var reserve_hit: Object = _query_view_collider()
    var finish_action: String = _finish_control_action(reserve_hit)
    if not finish_action.is_empty():
        match finish_action:
            "STYLE SET": _preview_decoration_style()
            "ACCESSORIES": _preview_decoration_finish("accessory")
            "WALL FINISH": _preview_decoration_finish("wall")
            "FLOOR FINISH": _preview_decoration_finish("floor")
            "APPLY DECOR": _apply_decoration_preview()
            "CANCEL DECOR": _cancel_decoration_preview()
            "SHOP FINISH": _cycle_retail_finish()
            "NEXT SHELF": _next_retail_finish_target()
            "SHELF FINISH": _cycle_local_retail_finish()
            "DIVIDERS": _toggle_retail_dividers()
            "LAYOUT": _cycle_showroom_layout()
        return
    if _backroom_from_collider(reserve_hit) and not tutorial_active:
        _use_backroom_fixture(reserve_hit)
        return
    # Stocking takes priority over a nearby shopper, unless the owner
    # deliberately points at the checkout counter.
    if _near_matching_shelf() and not _looking_at_counter():
        _stock_from_desk(carrying)
        return
    if customer_phase == "needs_help" and _player_can_assist_customer():
        # The requested item is an unambiguous in-world interaction.
        # Keep all alternatives available through TAB; never choose one
        # automatically merely because the player pressed interact.
        if _requested_item_available() and not _looking_at_counter():
            _assist_customer()
            _refresh_ui()
            return
        _toggle_desk()
        if desk_assist_button != null and desk_assist_button.visible:
            desk_assist_button.grab_focus()
        return
    if _can_use_sorting_display():
        secondhand_events.call("open", true)
        return
    if _can_read_community_notes():
        _read_next_community_note()
        return
    if _looking_at_counter():
        _toggle_desk()
        return
    var idx: int = _looked_shelf()
    # Counter always wins; otherwise the correct nearby shelf can accept the
    # carried item without demanding precise mouse aiming at a small collider.
    if carrying >= 0 and _near_matching_shelf():
        _stock_from_desk(carrying)
        return
    if idx < 0:
        _message("Move closer to your marked shelf, or point at the checkout desk and press %s. %s opens the desk." % [_display_binding("interact","E"),_display_binding("desk","TAB")])
    elif carrying == idx:
        _stock_from_desk(idx)
    elif carrying >= 0:
        _message("Wrong shelf. Carrying %s. Follow the shelf arrow, or use STOCK in the desk." % str(PRODUCTS[carrying]["name"]))
    elif reserve_hit is StaticBody3D and reserve_hit.has_meta("item_index") and _toggle_empty_fixture(int(reserve_hit.get_meta("item_index"))):
        return
    else:
        _message("%s: %d in stock, priced $%d. Use +/- or the store desk to change price." % [str(PRODUCTS[idx]["name"]),stock[idx],_next_unit_price(idx)])

# Optional alternate movement keys become menu focus controls while a GUI
# owns focus. The physical defaults and ordinary GUI navigation remain intact.
# Back is a context-dependent use of the optional turn-left shortcut.
# Only reversible menu transitions are handled here. Do not implicitly buy,
# decline a customer's offer, overwrite a save, or advance a business day.
func _alternate_menu_back() -> bool:
    if (privacy_safety != null and bool(privacy_safety.call("is_open"))) or (healthy_play != null and bool(healthy_play.call("is_open"))) or (secondhand_events != null and bool(secondhand_events.call("is_open"))):
        return false
    if renovation_catalog_ui != null and renovation_catalog_ui.visible:
        _close_renovation_catalog()
    elif controller_pick_ui != null and controller_pick_ui.visible:
        _close_controller_picker()
    elif controller_sticks_ui != null and controller_sticks_ui.visible:
        _close_controller_sticks()
    elif controller_ui != null and controller_ui.visible:
        _close_controller_ui()
    elif keyboard_ui.visible:
        if not keyboard_pending.is_empty():
            return false
        _close_keyboard_ui()
    elif close_day_confirm_ui.visible:
        _cancel_finish_day()
    elif new_game_confirm_ui.visible:
        _cancel_new_game()
    elif help_ui.visible:
        _close_help()
    elif credits_ui.visible:
        _close_credits()
    elif settings_ui.visible:
        _close_settings()
    elif resident_offer_ui.visible:
        _close_resident_offer()
    elif customer_bargain_ui.visible or report_ui.visible or community_finale_ui.visible:
        return false
    elif ledger_ui.visible:
        _close_ledger()
    elif paused and pause_ui.visible:
        _resume_pause()
    elif desk_ui.visible and not _world_ui_blocks_gameplay():
        _toggle_desk()
    else:
        return false
    return true

# Resolve the active built-in menu before accepting optional shortcuts.
# Independent safety/story panels retain their own normal GUI input.
func _active_alternate_menu() -> Control:
    if (privacy_safety != null and bool(privacy_safety.call("is_open"))) or (healthy_play != null and bool(healthy_play.call("is_open"))) or (secondhand_events != null and bool(secondhand_events.call("is_open"))):
        return null
    for panel in [controller_pick_ui,controller_sticks_ui,controller_ui,renovation_catalog_ui, keyboard_ui, close_day_confirm_ui, new_game_confirm_ui, customer_bargain_ui, resident_offer_ui, community_finale_ui, help_ui, credits_ui, settings_ui, report_ui, ledger_ui, pause_ui, desk_ui, title_ui]:
        if panel != null and panel.is_visible_in_tree():
            return panel as Control
    return null

func _handle_alternate_menu_input(event: InputEvent) -> bool:
    if not event is InputEventKey or not event.pressed or event.echo:
        return false
    if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
        return false
    if keyboard_ui != null and keyboard_ui.visible and not keyboard_pending.is_empty():
        return false
    if splash_ui != null and splash_ui.visible:
        return false
    var active: Control = _active_controller_menu()
    if active == null:
        return false
    var key: int = event.keycode
    var relevant: bool = _keyboard_action_matches("back",key) or _alternate_pressed("turn_left",key) or _alternate_pressed("forward",key) or _alternate_pressed("backward",key) or _alternate_pressed("left",key) or _alternate_pressed("right",key) or _alternate_pressed("interact",key)
    if not relevant:
        return false
    var focused: Control = get_viewport().gui_get_focus_owner()
    if focused == null or not focused.is_visible_in_tree() or not active.is_ancestor_of(focused):
        _focus_menu_controls(active)
        return true
    if focused == null or not active.is_ancestor_of(focused):
        return false
    if focused is LineEdit or focused is TextEdit:
        return false
    if _alternate_pressed("turn_left", key) or _keyboard_action_matches("back",key):
        if (privacy_safety != null and bool(privacy_safety.call("is_open"))) or (healthy_play != null and bool(healthy_play.call("is_open"))) or (secondhand_events != null and bool(secondhand_events.call("is_open"))):
            _controller_menu_back()
            return true
        if _alternate_menu_back():
            return true
    if _alternate_pressed("forward", key) or _alternate_pressed("backward", key):
        var target: Control = focused.find_prev_valid_focus() if _alternate_pressed("forward", key) else focused.find_next_valid_focus()
        if target != null and active.is_ancestor_of(target) and target.is_visible_in_tree() and not (target is BaseButton and target.disabled):
            target.grab_focus()
        return true
    if focused is ScrollContainer:
        if _alternate_pressed("left", key):
            focused.scroll_vertical = maxi(0, focused.scroll_vertical - 80)
            return true
        if _alternate_pressed("right", key):
            focused.scroll_vertical += 80
            return true
    if focused is Slider:
        if _alternate_pressed("left", key):
            focused.value -= focused.step
            return true
        if _alternate_pressed("right", key):
            focused.value += focused.step
            return true
    if _alternate_pressed("interact", key) and focused is Button and not focused.disabled:
        # Use the same signal path as an ordinary menu activation.
        focused.pressed.emit()
        return true
    return false

# Standard mapped joypads use the same transaction and menu functions as
# keyboard controls. Unmapped physical hardware still needs device testing.
func _joypad_deadzone(raw: Vector2) -> Vector2:
    var magnitude: float = raw.length()
    if magnitude <= 0.25:
        return Vector2.ZERO
    return raw.normalized() * clampf((magnitude - 0.25) / 0.75, 0.0, 1.0)

# The independent panels also need the same explicit controller focus guard.
# Keep keyboard alternate-shortcut behavior unchanged.
func _active_controller_menu() -> Control:
    if privacy_safety != null and bool(privacy_safety.call("is_open")):
        var confirm: Control = privacy_safety.get("confirm_panel") as Control
        if confirm != null and confirm.is_visible_in_tree():
            return confirm
        return privacy_safety.get("panel") as Control
    if healthy_play != null and bool(healthy_play.call("is_open")):
        return healthy_play.get("panel") as Control
    if secondhand_events != null and bool(secondhand_events.call("is_open")):
        return secondhand_events.get("panel") as Control
    return _active_alternate_menu()

func _controller_menu_back() -> void:
    if privacy_safety != null and bool(privacy_safety.call("is_open")):
        privacy_safety.call("close_or_cancel")
    elif healthy_play != null and bool(healthy_play.call("is_open")):
        healthy_play.call("close_panel")
    elif secondhand_events != null and bool(secondhand_events.call("is_open")):
        secondhand_events.call("_close")
    else:
        _alternate_menu_back()

func _handle_joypad_button(event: InputEvent) -> bool:
    if not event is InputEventJoypadButton or not event.pressed:
        return false
    var code: int = event.button_index
    if not PAD_PROFILE.supported_button(code):
        return false
    _restore_ui_detail_focus()
    # Consume supported events even when a physical key is unassigned. Godot
    # default GUI bindings must not activate the retired Select or Back key.
    if keyboard_ui != null and keyboard_ui.visible and not keyboard_pending.is_empty():
        return true
    var recovery: bool = _controller_settings_active()
    var action: String = _pad_action(code,recovery)
    if not recovery and action == "toggle_read":
        _toggle_spoken_ui()
        if spoken_ui and splash_ui != null and splash_ui.visible:
            _skip_splash()
        return true
    if splash_ui != null and splash_ui.visible:
        if action in ["use","pause","back"]:
            _skip_splash()
        return true
    if not recovery and action == "stop_read":
        if _system_english_voice_available():
            DisplayServer.tts_stop()
        return true
    if not recovery and action == "notice" and playing:
        if not last_status_message.is_empty():
            if hud_message != null:
                hud_message.text = last_status_message
                _layout_world_notice()
            message_time = 60.0 if relaxed_mode or spoken_ui else 6.0
            if spoken_ui:
                _speak_short(last_status_message)
        return true
    var active: Control = _active_controller_menu()
    if active != null:
        if action == "back":
            _controller_menu_back()
            return true
        if not recovery and active == desk_ui and playing and not _world_ui_blocks_gameplay():
            match action:
                "page_prev":
                    _change_catalog_page(-1)
                    return true
                "page_next":
                    _change_catalog_page(1)
                    return true
                "read_catalogue":
                    _speak_short(_desk_catalogue_readout())
                    return true
                "desk":
                    _toggle_desk()
                    return true
                "end_day":
                    _request_finish_day()
                    return true
        if not recovery and action == "help" and active in [title_ui,desk_ui,pause_ui]:
            _open_help()
            return true
        if action not in ["use","read","up","down","left","right"]:
            return true
        var focused: Control = get_viewport().gui_get_focus_owner()
        if focused == null or not focused.is_visible_in_tree() or not active.is_ancestor_of(focused):
            _focus_menu_controls(active)
            return true
        if action == "read":
            _read_focused_control()
            return true
        if action == "use":
            if focused is Button and not focused.disabled:
                focused.pressed.emit()
            return true
        if focused is Slider:
            if action == "left":
                focused.value -= focused.step
                return true
            if action == "right":
                focused.value += focused.step
                return true
        if focused is ScrollContainer:
            if action == "left":
                focused.scroll_vertical = maxi(0, focused.scroll_vertical - 80)
                return true
            if action == "right":
                focused.scroll_vertical += 80
                return true
        var backwards: bool = action in ["up","left"]
        var target: Control = focused.find_prev_valid_focus() if backwards else focused.find_next_valid_focus()
        if target != null and active.is_ancestor_of(target) and target.is_visible_in_tree() and not (target is BaseButton and target.disabled):
            target.grab_focus()
        return true
    if not playing or _world_ui_blocks_gameplay() or desk_ui.visible:
        return true
    match action:
        "use":
            _interact_shelf()
        "desk":
            _toggle_desk()
        "read":
            _read_focused_control()
        "pause":
            _open_pause()
        "end_day":
            _request_finish_day()
        "help":
            _open_help()
        "memory":
            if last_keepsake_index >= 0:
                if memory_card != null and memory_card.visible:
                    memory_card.visible = false
                    memory_card_remaining = 0.0
                else:
                    _show_memory_card(last_keepsake_index,last_keepsake_featured)
                    if spoken_ui:
                        _speak_short(memory_card_caption.text)
    return true

func _pad_action_down(device: int, action: String) -> bool:
    var code: int = int(controller_profile["bindings"].get(action,-1))
    return code >= 0 and Input.is_joy_button_pressed(device,code)

func _input(event: InputEvent) -> void:
    _track_ui_detail_input(event)
    if _capture_keyboard_binding(event):
        get_viewport().set_input_as_handled()
        return
    if _handle_accessible_global_hotkey(event) or _handle_read_aloud_hotkey(event):
        get_viewport().set_input_as_handled()
        return
    _track_tutorial_input(event)
    if _handle_desk_page_shortcut(event) or _handle_joypad_button(event) or _handle_alternate_menu_input(event):
        get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
    if _capture_keyboard_binding(event):
        get_viewport().set_input_as_handled()
        return
    if _handle_accessible_global_hotkey(event) or _handle_read_aloud_hotkey(event):
        return
    if _controller_settings_active():
        if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or _keyboard_action_matches("back",event.keycode)):
            _controller_menu_back()
            get_viewport().set_input_as_handled()
        return
    if keyboard_ui != null and keyboard_ui.visible:
        if event is InputEventKey and event.pressed and not event.echo:
            if event.keycode == KEY_ESCAPE or _keyboard_action_matches("back",event.keycode):
                _close_keyboard_ui()
            get_viewport().set_input_as_handled()
        return
    # One press skips the studio ident. It never forces the player to sit through
    # an animation, and no second ident is shown on New Game or Continue.
    if splash_ui != null and splash_ui.visible:
        var skip_now: bool = false
        if event is InputEventKey and event.pressed and not event.echo:
            skip_now = event.keycode == KEY_ESCAPE or _keyboard_action_matches("back",event.keycode) or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE
        elif event is InputEventMouseButton and event.pressed:
            skip_now = event.button_index == MOUSE_BUTTON_LEFT
        elif event is InputEventScreenTouch and event.pressed:
            skip_now = true
        if skip_now:
            _skip_splash()
            get_viewport().set_input_as_handled()
        return
    if event is InputEventKey and (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed):
        return
    if close_day_confirm_ui != null and close_day_confirm_ui.visible:
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            _cancel_finish_day()
            get_viewport().set_input_as_handled()
        return
    if privacy_safety != null and bool(privacy_safety.call("is_open")):
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            privacy_safety.call("close_or_cancel")
            get_viewport().set_input_as_handled()
        return
    if healthy_play != null and bool(healthy_play.call("is_open")):
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            healthy_play.call("close_panel")
            get_viewport().set_input_as_handled()
        return
    if customer_bargain_ui != null and customer_bargain_ui.visible:
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            _decline_customer_bargain()
            get_viewport().set_input_as_handled()
        return
    if secondhand_events != null and bool(secondhand_events.call("is_open")):
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            secondhand_events.call("_close")
            get_viewport().set_input_as_handled()
        return
    if resident_offer_ui != null and resident_offer_ui.visible:
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            _close_resident_offer()
            get_viewport().set_input_as_handled()
        return
    if community_finale_ui != null and community_finale_ui.visible:
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            _close_community_finale()
            get_viewport().set_input_as_handled()
        return
    if help_ui != null and help_ui.visible:
        if event is InputEventKey and event.pressed and not event.echo and (_keyboard_action_matches("back",event.keycode) or _keyboard_action_matches("help",event.keycode)):
            _close_help()
            get_viewport().set_input_as_handled()
        return
    if new_game_confirm_ui != null and new_game_confirm_ui.visible:
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            _cancel_new_game()
            get_viewport().set_input_as_handled()
        return
    if renovation_catalog_ui != null and renovation_catalog_ui.visible:
        if event is InputEventKey and event.pressed and not event.echo and _keyboard_action_matches("back",event.keycode):
            _close_renovation_catalog()
        get_viewport().set_input_as_handled()
        return
    if not playing or settings_ui.visible:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if _keyboard_action_matches("help",event.keycode):
            _open_help()
            get_viewport().set_input_as_handled()
        elif _keyboard_action_matches("memory",event.keycode) and last_keepsake_index >= 0:
            if memory_card != null and memory_card.visible:
                memory_card.visible = false
                memory_card_remaining = 0.0
            else:
                _show_memory_card(last_keepsake_index, last_keepsake_featured)
                if spoken_ui:
                    _speak_short(memory_card_caption.text)
            get_viewport().set_input_as_handled()
        elif _keyboard_action_matches("desk",event.keycode):
            _toggle_desk()
            get_viewport().set_input_as_handled()
        elif _keyboard_action_matches("back",event.keycode):
            if ledger_ui.visible:
                _close_ledger()
            elif pause_ui.visible:
                _resume_pause()
            elif desk_ui.visible:
                _toggle_desk()
            elif report_ui.visible:
                _close_report()
            else:
                _open_pause()
        elif not desk_ui.visible and not report_ui.visible and not pause_ui.visible and not ledger_ui.visible:
            if _keyboard_action_matches("interact",event.keycode):
                _interact_shelf()
            elif _keyboard_action_matches("end_day",event.keycode):
                _request_finish_day()
            elif _keyboard_action_matches("price_up",event.keycode):
                _change_price(_looked_shelf(), 1)
            elif _keyboard_action_matches("price_down",event.keycode):
                _change_price(_looked_shelf(), -1)
    elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not desk_ui.visible and not report_ui.visible and not paused and not ledger_ui.visible:
        var sensitivity: float = LOOK_SENSITIVITY * (0.78 if gentle_camera else 1.0) * float(LOOK_SPEED_MULTIPLIERS[mouse_speed_mode])
        player.rotate_y(-event.relative.x * sensitivity)
        head.rotation.x = clampf(head.rotation.x - event.relative.y * sensitivity, -1.12, 1.12)
    elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not desk_ui.visible and not report_ui.visible and not paused and not ledger_ui.visible:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# A modal must stop the business clock as well as walking and NPC animation.
# In particular F1 Help was previously blocking movement but NOT day progression.
func _world_ui_blocks_gameplay() -> bool:
    return (
        report_ui.visible
        or settings_ui.visible
        or keyboard_ui.visible
        or _controller_settings_active()
        or paused
        or ledger_ui.visible
        or (renovation_catalog_ui != null and renovation_catalog_ui.visible)
        or help_ui.visible
        or community_finale_ui.visible
        or resident_offer_ui.visible
        or customer_bargain_ui.visible
        or close_day_confirm_ui.visible
        or (secondhand_events != null and bool(secondhand_events.call("is_open")))
        or (healthy_play != null and bool(healthy_play.call("is_open")))
        or (privacy_safety != null and bool(privacy_safety.call("is_open")))
    )

func _physics_process(delta: float) -> void:
    if not playing or desk_ui.visible or _world_ui_blocks_gameplay() or not DisplayServer.window_is_focused():
        return
    # Digital camera controls provide an alternative to mouse aiming.
    var turn: float = float(int(_keyboard_action_down("turn_left"))) - float(int(_keyboard_action_down("turn_right")))
    var tilt: float = float(int(_keyboard_action_down("look_up"))) - float(int(_keyboard_action_down("look_down")))
    var stick_move := Vector2.ZERO
    var joypads: Array[int] = Input.get_connected_joypads()
    if not joypads.is_empty():
        var device: int = joypads[0]
        var transformed: Dictionary = PAD_PROFILE.transform(Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y)),Vector2(Input.get_joy_axis(device,JOY_AXIS_RIGHT_X),Input.get_joy_axis(device,JOY_AXIS_RIGHT_Y)),controller_profile)
        stick_move = transformed["move"]
        var digital_move := Vector2(float(int(_pad_action_down(device,"right"))-int(_pad_action_down(device,"left"))),float(int(_pad_action_down(device,"down"))-int(_pad_action_down(device,"up"))))
        if not digital_move.is_zero_approx():
            stick_move = digital_move.normalized()
        var stick_look: Vector2 = transformed["look"]
        var digital_turn: float = float(int(_pad_action_down(device,"look_left"))-int(_pad_action_down(device,"look_right")))
        var digital_tilt: float = float(int(_pad_action_down(device,"look_up"))-int(_pad_action_down(device,"look_down")))
        turn = clampf(turn + digital_turn - stick_look.x, -1.35, 1.35)
        tilt = clampf(tilt + digital_tilt - stick_look.y, -1.35, 1.35)
    player.rotate_y(turn * delta * 1.25)
    head.rotation.x = clampf(head.rotation.x + tilt * delta * 1.0, -1.12, 1.12)
    var motion := Vector3.ZERO
    if _keyboard_action_down("forward"):
        motion.z -= 1
    if _keyboard_action_down("backward"):
        motion.z += 1
    if _keyboard_action_down("left"):
        motion.x -= 1
    if _keyboard_action_down("right"):
        motion.x += 1
    if motion.length_squared() > 0.0:
        motion = motion.normalized()
    else:
        motion = Vector3(stick_move.x, 0.0, stick_move.y)
    motion = motion.rotated(Vector3.UP, player.rotation.y)
    player.velocity.x = motion.x * MOVEMENT_SPEED
    player.velocity.z = motion.z * MOVEMENT_SPEED
    player.velocity.y -= 9.8 * delta
    var previous_position: Vector3 = player.global_position
    player.move_and_slide()
    var displacement: Vector3 = player.global_position - previous_position
    _update_footsteps(delta, player.is_on_floor() and _has_walked(displacement, delta))
    if player.position.y < -2.0:
        player.position = Vector3(0,0.12,5.2)
        player.velocity = Vector3.ZERO
        if control_practice_stage == 1:
            practice_origin = player.position
    _advance_control_practice()

func _advance_splash(delta: float) -> void:
    # Deterministic function so the actual alpha envelope can be checked in
    # Godot QA without depending on a headless process having window focus.
    if splash_ui == null or not splash_ui.visible:
        return
    splash_remaining = maxf(0.0, splash_remaining - maxf(delta, 0.0))
    if splash_logo != null:
        var elapsed: float = BRAND_SPLASH_SECONDS - splash_remaining
        var fade_in: float = clampf(elapsed / BRAND_FADE_IN_SECONDS, 0.0, 1.0)
        var fade_out: float = clampf(splash_remaining / BRAND_FADE_OUT_SECONDS, 0.0, 1.0)
        splash_logo.modulate.a = minf(fade_in, fade_out)
        # Always static and non-flashing; no rotation or particle strobe.
    # Float additions (0.25 + 0.75 + 0.64 + 0.16) can leave a sub-millisecond remainder.
    # Closing at an epsilon preserves the 1.8s timing promise in the actual game.
    if splash_remaining <= 0.0001:
        _skip_splash()

# Pure clock progression makes the optional relaxed mode testable even in
# headless Godot runs without a focused Windows display.
func _advance_day_clock(delta: float) -> bool:
    if control_practice_stage > 0 or relaxed_mode or (spoken_ui and customer_phase == "needs_help"):
        return false
    day_clock += maxf(delta, 0.0)
    return day_clock >= DAY_SECONDS

func _process(delta: float) -> void:
    _advance_restoration_feedback(delta)
    _sync_desk_hud()
    _sync_shop_ambience(DisplayServer.window_is_focused())
    if splash_ui != null and splash_ui.visible and DisplayServer.window_is_focused():
        _advance_splash(delta)
    # The world simulation pauses behind menus; keep the skeletal animation
    # on the same clock so shoppers do not walk in place while the day is frozen.
    if customer_animation_player != null and is_instance_valid(customer_animation_player):
        var freeze_customer: bool = control_practice_stage > 0 or not DisplayServer.window_is_focused() or not playing or desk_ui.visible or _world_ui_blocks_gameplay()
        customer_animation_player.speed_scale = 0.0 if freeze_customer else 1.0
    if not playing or not DisplayServer.window_is_focused() or _world_ui_blocks_gameplay():
        _hide_world_guides()
        return
    if control_practice_stage > 0:
        _hide_world_guides(true)
        _refresh_tutorial_ui()
        return
    if desk_ui.visible:
        # The first sync above already updated all desk presentation state.
        # No timers or world simulation run here. Direct UI refresh callers
        # still run the full synchronization path independently.
        if qa_mode:
            qa_desk_idle_skips += 1
        return
    if memory_card_remaining > 0.0 and not relaxed_mode and not spoken_ui and not desk_ui.visible:
        memory_card_remaining = maxf(0.0, memory_card_remaining - delta)
        if memory_card_remaining <= 0.0 and memory_card != null:
            memory_card.visible = false
    if first_sale_remaining > 0.0 and not desk_ui.visible:
        first_sale_remaining = maxf(0.0, first_sale_remaining - delta)
        if first_sale_remaining <= 0.0 and first_sale_panel != null:
            first_sale_panel.visible = false
    if message_time > 0.0 and not desk_ui.visible:
        message_time -= delta
        if message_time <= 0.0:
            hud_message.text = ""
            _layout_world_notice()
    if not desk_ui.visible:
        # First-time shoppers learn at their own pace. Keep customer movement
        # running for the first sale, but never close the shop automatically
        # before the illustrated five-action tutorial is complete or skipped.
        if not tutorial_active and _advance_day_clock(delta):
            _finish_day()
            return
        _advance_customer_flow(delta)
    _refresh_ui(false)

# Shared by real gameplay and deterministic economy QA.
# The arrival clock runs during shopping, but a departure always leaves
# a short breathing space. Never enqueue a second simultaneous visitor.
func _advance_customer_flow(delta: float) -> void:
    if control_practice_stage > 0:
        return
    customer_timer = maxf(0.0, customer_timer - maxf(0.0, delta))
    if customer_phase == "idle":
        if customer_timer <= 0.0:
            _spawn_customer()
    else:
        _update_customer(delta)

func _dismiss_customer() -> void:
    # One active visitor at a time. Dismiss at closing and between saved sessions.
    if customer != null and is_instance_valid(customer):
        _clear_checkout_basket()
        # Detach now: a new visitor or a reopened shop can be created in the
        # same frame, before the deferred deletion queue is flushed.
        var visitor_parent: Node = customer.get_parent()
        if visitor_parent != null:
            visitor_parent.remove_child(customer)
        customer.queue_free()
    customer = null
    shopper_reaction = null
    customer_visual = null
    customer_animation_player = null
    customer_animation_state = ""
    shopper_speech = null
    customer_agreed_price = -1
    customer_bargain_offer = -1
    if customer_bargain_ui != null:
        customer_bargain_ui.visible = false
    customer_phase = "idle"
    customer_target = -1
    customer_helped_this_visit = false
    desk_alternative_index = -1
    customer_route.clear()
    customer_waypoint = 0
    customer_walk_phase = 0.0

func _find_customer_alternative() -> int:
    # A physical, affordable and category-relevant substitute; never invent merchandise.
    if customer_target < 0 or customer_target >= PRODUCTS.size():
        return -1
    var group_id: int = int(PRODUCT_CATEGORIES[customer_target])
    var best_index: int = -1
    var cheapest_price: int = 100000
    for i in range(PRODUCTS.size()):
        if i == customer_target or int(PRODUCT_CATEGORIES[i]) != group_id:
            continue
        if stock[i] > 0 and _next_unit_price(i) <= customer_budget and _next_unit_price(i) < cheapest_price:
            cheapest_price = _next_unit_price(i)
            best_index = i
    return best_index

func _player_can_assist_customer() -> bool:
    return player != null and customer != null and is_instance_valid(customer) and player.global_position.distance_to(customer.global_position) <= 3.2

func _customer_alternatives() -> Array[int]:
    var choices: Array[int] = []
    if customer_target < 0 or customer_target >= PRODUCTS.size():
        return choices
    for i in range(PRODUCTS.size()):
        if i != customer_target and PRODUCT_CATEGORIES[i] == PRODUCT_CATEGORIES[customer_target] and stock[i] > 0 and _next_unit_price(i) <= customer_budget:
            choices.append(i)
    return choices

func _requested_item_available() -> bool:
    return customer_target >= 0 and customer_target < PRODUCTS.size() and stock[customer_target] > 0 and _next_unit_price(customer_target) <= customer_budget

# The original item is a valid help choice again after restocking or repricing.
# Keep substitute discovery separate: it is also used when deciding to ask for help.
func _can_recover_customer_request() -> bool:
    if customer_target < 0 or customer_target >= PRODUCTS.size() or _requested_item_available():
        return false
    var i: int = customer_target
    if stock[i] > 0:
        var minimum: int = int(PRODUCTS[i]["cost"]) + 1 if consignment_stock[i] > 0 else 1+_condition_price_adjustment(i,int(_condition_sequence(condition_shelf,i,stock[i])[stock[i]-1]))
        return customer_budget >= maxi(1,minimum)
    if _shelf_inventory_count(_product_shelf(i)) >= SHELF_CAPACITY:
        return false
    if carrying == i:
        return customer_budget >= 1
    return carrying == -1 and total_sales >= int(PRODUCTS[i]["unlock"]) and _supplier_available(i) and cash >= _supplier_cost(i) and customer_budget >= 1

# Give a concrete recovery action without buying, repricing or choosing
# an alternative on behalf of the player.
func _customer_help_recovery_hint() -> String:
    if customer_target < 0 or customer_target >= PRODUCTS.size():
        return "No current request."
    if _requested_item_available():
        return "Requested item is ready."
    if not _can_recover_customer_request():
        return "No suitable item now."
    if stock[customer_target] > 0:
        return "FIND ITEM: lower price"
    if carrying == customer_target:
        return "FIND ITEM: place item"
    return "FIND ITEM: buy and stock"

func _customer_help_choices() -> Array[int]:
    var choices: Array[int] = _customer_alternatives()
    if _requested_item_available():
        choices.push_front(customer_target)
    return choices

func _cycle_desk_alternative() -> void:
    var choices: Array[int] = _customer_help_choices()
    if choices.size() > 1:
        desk_alternative_index = choices[(choices.find(desk_alternative_index) + 1) % choices.size()]
        _refresh_ui()
        if spoken_ui:
            _speak_short(desk_feature_caption.text)

func _assist_from_desk() -> void:
    if not playing or not desk_ui.visible or _world_ui_blocks_gameplay():
        return
    _assist_customer(true, desk_alternative_index)
    if customer_phase != "needs_help":
        desk_alternative_index = -1
    _refresh_ui()
    if desk_ui.visible:
        _focus_menu_controls(desk_ui)

func _assist_customer(from_desk: bool = false, selected: int = -1) -> void:
    if customer_phase != "needs_help" or customer == null or not is_instance_valid(customer):
        return
    if not from_desk and not _player_can_assist_customer():
        return
    # Never silently substitute a different product after the player chooses.
    if from_desk and selected >= 0 and selected not in _customer_help_choices():
        _message("That item is no longer available at this price. Choose again.")
        return
    var alternative: int = selected if from_desk and selected >= 0 else (customer_target if _requested_item_available() else _find_customer_alternative())
    if alternative == customer_target and _requested_item_available():
        # Restored original still follows pickup and checkout, not instant sale.
        _resolve_customer_help_with_original()
        _message("The requested item is available now. The shopper will take it to checkout.")
        if spoken_ui:
            _speak_short(last_status_message)
        return
    if alternative < 0:
        _message("No matching item. The visitor can leave without a purchase.")
        customer_phase = "decline"
        customer_wait = 0.50
        _play_customer_animation("emote-no")
        _complete_sale(false)
        return
    var previous_shelf: int = _product_shelf(customer_target)
    customer_target = alternative
    day_assisted_shoppers += 1
    total_assisted_shoppers += 1
    customer_helped_this_visit = true
    customer_phase = "enter"
    customer_wait = 0.0
    if shopper_reaction != null:
        shopper_reaction.text = "+"
        shopper_reaction.modulate = Color("c2ebc5")
    _route_customer_to_shelf(previous_shelf)
    if customer_route.is_empty():
        customer_phase = "face_shelf"
        _play_customer_animation("idle")
    else:
        _play_customer_animation("walk")
    if shopper_speech != null:
        shopper_speech.text = "Let me see that one!"
    _message("You suggested %s. The visitor will look before deciding." % str(PRODUCTS[alternative]["name"]))
    _save_game()

# Face the actual sale candidate rather than the middle of its fixture.
# The checkout convention selects the last displayed unit of a SKU. Keep
# routes and purchasing decisions independent of this cosmetic look target.
func _customer_merchandise_focus(sku: int) -> Vector3:
    if sku<0 or sku>=PRODUCTS.size():
        return customer.position if is_instance_valid(customer) else Vector3.ZERO
    var slot: int=_product_shelf(sku)
    if slot>=shelves.size() or not is_instance_valid(shelves[slot]):
        return customer.position if is_instance_valid(customer) else Vector3.ZERO
    var fallback: Vector3=shelves[slot].global_position
    if stock[sku]<=0 or slot>=product_visuals.size():
        return fallback
    var holder: Node3D=product_visuals[slot]
    if not is_instance_valid(holder):
        return fallback
    # Read the latest layout each time, never retain a model across a sale
    # or restock. Use the stable cell position rather than a moving mesh.
    var selected: Node3D=null
    var count: int=0
    for visual in holder.get_children():
        if visual is Node3D and not visual.is_queued_for_deletion() and int(visual.get_meta("stock_sku",-1))==sku:
            selected=visual
            count+=1
    if selected==null or count!=stock[sku]:
        return fallback
    var offset: int=int(selected.get_meta("fixture_slot",-1))
    if offset<0 or offset>=SHELF_CAPACITY:
        return fallback
    var cell: Vector3=_fixture_cell_layout(str(SHELF_FIXTURE_PROFILES[slot]),offset,slot in retail_raised_slots)
    return holder.to_global(Vector3(float(selected.get_meta("fixture_display_x",cell.x)),cell.y+0.15,0.48))

func _customer_shelf_arrival(slot: int) -> Vector3:
    var arrival: Vector3 = shelves[slot].to_global(Vector3(0.0, -0.95, 1.68))
    arrival.y = 0.0
    return arrival

# Remove duplicate and forward-collinear waypoints only. Keep every
# bend and reversal, including the showroom detour; never cut a corner.
func _compact_shop_route(start: Vector3, points: Array[Vector3]) -> Array[Vector3]:
    var chain: Array[Vector3] = [start]
    for point in points:
        if chain.back().distance_squared_to(point)<=0.00000001:
            continue
        while chain.size()>=2:
            var a: Vector3 = chain[chain.size()-2]
            var b: Vector3 = chain.back()
            var first: Vector3 = b-a
            var next: Vector3 = point-b
            if first.dot(next)<=0.0 or first.normalized().cross(next.normalized()).length_squared()>0.0000000001:
                break
            chain.pop_back()
        chain.append(point)
    chain.pop_front()
    return chain

func _compact_customer_route() -> void:
    if is_instance_valid(customer):
        customer_route = _compact_shop_route(customer.position,customer_route)

func _route_customer_to_shelf(previous_shelf: int = -1) -> void:
    customer_route.clear()
    customer_waypoint = 0
    var target_shelf: int = _product_shelf(customer_target)
    var arrival: Vector3 = _customer_shelf_arrival(target_shelf)
    # Returning from a shelf is not the same as entering the shop.
    # For another item on the same display, keep the existing position.
    if previous_shelf == target_shelf and customer != null and customer.position.distance_to(arrival) <= 0.20:
        return
    if previous_shelf >= 0 and previous_shelf < shelves.size():
        # Leave the original shelf by its safe aisle before crossing the room.
        if previous_shelf == 5:
            customer_route.append(Vector3(-4.9, 0.0, 2.0))
            customer_route.append(Vector3(0.0, 0.0, 2.0))
        else:
            customer_route.append(Vector3(0.0, 0.0, _customer_shelf_arrival(previous_shelf).z))
    else:
        customer_route.append(Vector3(0.0, 0.0, 5.2))
    # The front-left display is behind a low coffee table. Approach from
    # the outer aisle instead of walking visually through that furniture.
    if target_shelf == 5:
        customer_route.append(Vector3(0.0, 0.0, 2.0))
        customer_route.append(Vector3(-4.9, 0.0, 2.0))
    else:
        customer_route.append(Vector3(0.0, 0.0, arrival.z))
    customer_route.append(arrival)
    _compact_customer_route()

func _route_customer_to_checkout() -> void:
    customer_route.clear()
    customer_waypoint = 0
    # Transactions only settle after the visitor reaches the register.
    if customer_target >= 0 and _product_shelf(customer_target) == 5:
        customer_route.append(Vector3(-4.9, 0.0, 2.0))
        customer_route.append(Vector3(0.0, 0.0, 2.0))
    else:
        customer_route.append(Vector3(0.0, 0.0, customer.position.z))
    customer_route.append(Vector3(0.0, 0.0, customer_checkout.z))
    customer_route.append(customer_checkout)
    _compact_customer_route()
    customer_phase = "checkout"
    _show_checkout_basket()
    # Lock the selection once the real checkout journey begins, including
    # an empty selection if the product disappeared during pickup.
    customer.set_meta("checkout_selection_started",true)
    if shopper_speech != null:
        shopper_speech.text = "Found it! Thank you." if customer.has_node("CheckoutBasket") else "Let me check at the counter."
    _play_customer_animation("walk")
    _message("Shopper is heading to the checkout counter.")

func _route_customer_to_exit() -> void:
    _advance_paid_parcel(PARCEL_HANDOFF_SECONDS)
    _clear_checkout_basket()
    customer_route.clear()
    customer_waypoint = 0
    if customer_target >= 0 and _product_shelf(customer_target) == 5 and customer_phase == "decline":
        customer_route.append(Vector3(-4.9, 0.0, 2.0))
        customer_route.append(Vector3(0.0, 0.0, 2.0))
    else:
        customer_route.append(Vector3(0.0, 0.0, customer.position.z))
    customer_route.append(customer_entry)
    _compact_customer_route()
    customer_phase = "exit"
    # Retain the actual purchase or refusal caption as the shopper leaves.
    # Do not overwrite it in the same frame with a generic farewell.
    _play_customer_animation("walk")

# Face a physical interaction target before starting a stationary gesture.
# The character's forward direction is -Z, matching the walking yaw.
func _face_customer_toward(target: Vector3, delta: float) -> bool:
    if customer == null or not is_instance_valid(customer):
        return false
    var direction: Vector3 = target - customer.position
    direction.y = 0.0
    if direction.length_squared() < 0.0001:
        return true
    var desired_yaw: float = atan2(-direction.x, -direction.z)
    customer.rotation.y = rotate_toward(customer.rotation.y, desired_yaw, CUSTOMER_TURN_SPEED * maxf(0.0, delta))
    return absf(angle_difference(customer.rotation.y, desired_yaw)) <= 0.01

func _walk_customer(delta: float) -> bool:
    if customer == null or not is_instance_valid(customer):
        return false
    if customer_waypoint >= customer_route.size():
        return true
    if delta <= 0.0:
        return false
    var destination: Vector3 = customer_route[customer_waypoint]
    var offset: Vector3 = destination - customer.position
    offset.y = 0.0
    var distance: float = offset.length()
    if distance <= 0.0001:
        customer.position = destination
        customer_waypoint += 1
        return customer_waypoint >= customer_route.size()
    # Turn at a bounded angular speed. At a sharp corner, face the next
    # aisle before walking instead of sliding sideways or backwards.
    var desired_yaw: float = atan2(-offset.x, -offset.z)
    customer.rotation.y = rotate_toward(customer.rotation.y, desired_yaw, CUSTOMER_TURN_SPEED * delta)
    if absf(angle_difference(customer.rotation.y, desired_yaw)) > 0.65:
        _play_customer_animation("idle")
        return false
    # Even the last few centimetres obey the same travel budget.
    var travel: float = minf(delta * CUSTOMER_WALK_SPEED, distance)
    customer.position += offset / distance * travel
    _play_customer_animation("walk")
    customer_walk_phase += travel / CUSTOMER_WALK_SPEED * 11.0
    if customer_visual != null and is_instance_valid(customer_visual):
        customer_visual.position.y = 0.0 if reduced_motion or customer_animation_player != null else 0.025 * absf(sin(customer_walk_phase))
    if travel >= distance:
        customer.position = destination
        customer_waypoint += 1
        return customer_waypoint >= customer_route.size()
    return false

func _persona_budget(base_budget: int, appearance_id: int) -> int:
    if appearance_id < 0 or appearance_id >= SHOPPER_BUDGET_FACTORS.size():
        return maxi(1, base_budget)
    return maxi(1, roundi(float(base_budget) * float(SHOPPER_BUDGET_FACTORS[appearance_id])))

func _shopper_story(appearance_id: int) -> String:
    var stories: Array = [
        ["A music corner for rainy evenings.", "Rainy evenings are my quiet time.", "I might invite a neighbour over for music."],
        ["A reading nook for my family.", "We are making time for bedtime stories.", "Our next plan is a family reading afternoon."],
        ["Making my little kitchen feel like home.", "I have been trying family recipes.", "I would love to host a small breakfast."],
        ["Getting ready for a weekend trip.", "I have been planning the route.", "Next time I will bring a travel story."],
        ["Finding a gift for an old friend.", "We have known each other for years.", "I hope we can spend an afternoon together."],
        ["Furnishing my first apartment.", "I am getting to know the neighbourhood.", "I hope to invite friends into my new home."]
    ]
    var buyer: int = clampi(appearance_id, 0, stories.size() - 1)
    var stage: int = mini(customer_purchase_counts[buyer], 2)
    return str(stories[buyer][stage])

func _shopper_greeting(appearance_id: int, returning: bool, product_name: String) -> String:
    var person: String = str(SHOPPER_NAMES[clampi(appearance_id, 0, SHOPPER_NAMES.size() - 1)])
    var previous: int = customer_last_purchase[appearance_id] if appearance_id >= 0 and appearance_id < customer_last_purchase.size() else -1
    if returning and previous >= 0 and previous < PRODUCTS.size():
        if customer_last_purchase_helped[appearance_id]:
            return "%s: Thanks for your help last time! %s?" % [person, product_name]
        var count: int = customer_purchase_counts[appearance_id]
        if count >= 3:
            return "%s: Good to see you! %s?" % [person, product_name]
        return "%s: My %s has a new home. Next: %s?" % [person, str(PRODUCTS[previous]["name"]), product_name]
    return "%s: %s %s?" % [person, "Back again!" if returning else "Hi!", product_name]

func _spawn_customer() -> void:
    if customer != null and is_instance_valid(customer):
        return
    customer_helped_this_visit = false
    customer_timer = _customer_arrival_time()
    customer_departure_gap = customer_timer * CUSTOMER_GAP_FRACTION
    customer_agreed_price = -1
    customer_bargain_offer = -1
    var available: Array[int] = []
    var stocked: Array[int] = []
    for i in range(PRODUCTS.size()):
        # Supplier unlock controls procurement, not the sale of stock already owned.
        if stock[i] > 0 or total_sales >= int(PRODUCTS[i]["unlock"]):
            available.append(i)
            if stock[i] > 0:
                stocked.append(i)
    if available.is_empty():
        return
    # Most visitors seek goods in stock, but some ask for unavailable categories.
    var candidates: Array[int] = available
    if stocked.size() > 0 and rng.randf() < 0.75:
        candidates = stocked
    # More visitors target the clearly signposted daily category, provided
    # that category is present in the candidate pool. Unstocked requests remain possible.
    var featured: Array[int] = []
    for item_index in candidates:
        if _is_featured_product(item_index):
            featured.append(item_index)
    if not featured.is_empty() and rng.randf() < HOT_CATEGORY_INTEREST:
        customer_target = featured[rng.randi_range(0, featured.size() - 1)]
    else:
        customer_target = candidates[rng.randi_range(0, candidates.size() - 1)]
    var reference_price: float = float(PRODUCTS[customer_target]["target"])
    var demand_budget: float = HOT_CATEGORY_BUDGET_BONUS if _is_featured_product(customer_target) else 1.0
    customer_budget = maxi(1, roundi(reference_price * demand_budget * rng.randf_range(0.80, 1.35)) + display_level * 4)
    day_visitors += 1
    total_visitors += 1
    customer_phase = "enter"
    customer = Node3D.new()
    customer.name = "VisitingShopper"
    customer.position = customer_entry
    world.add_child(customer)
    # Existing Kenney characters plus three new CC0 variants; all bundled locally.
    var appearance_pool := ["character-male-a", "character-female-a", "character-female-c",
        "character-female-b", "character-female-d", "character-male-b"]
    # A small cast is acceptable in an early prototype, but the same model
    # should never be selected twice in a row when five alternatives exist.
    var appearance_id: int = rng.randi_range(0, appearance_pool.size() - 1 if last_customer_appearance < 0 else appearance_pool.size() - 2)
    if appearance_id >= last_customer_appearance and last_customer_appearance >= 0:
        appearance_id += 1
    last_customer_appearance = appearance_id
    var returning_visitor: bool = customer_visit_counts[appearance_id] > 0 or customer_last_purchase[appearance_id] >= 0
    customer_visit_counts[appearance_id] += 1
    # Give each returning appearance a consistent category preference. This is
    # a light memory system, not a forced dialogue or an extra UI spreadsheet.
    if not returning_visitor:
        customer_favourite_categories[appearance_id] = int(PRODUCT_CATEGORIES[customer_target])
    elif rng.randf() < 0.70:
        var favourites: Array[int] = []
        for candidate in candidates:
            if int(PRODUCT_CATEGORIES[candidate]) == customer_favourite_categories[appearance_id]:
                favourites.append(candidate)
        if not favourites.is_empty():
            customer_target = favourites[rng.randi_range(0, favourites.size() - 1)]
            var preferred_price: float = float(PRODUCTS[customer_target]["target"])
            var preferred_multiplier: float = HOT_CATEGORY_BUDGET_BONUS if _is_featured_product(customer_target) else 1.0
            customer_budget = maxi(1, roundi(preferred_price * preferred_multiplier * rng.randf_range(0.80, 1.35)) + display_level * 4)
    # A returning buyer sometimes looks for a different piece for the same home project.
    var previous_item: int = customer_last_purchase[appearance_id]
    if previous_item >= 0 and rng.randf() < 0.60:
        var companion_items: Array[int] = []
        for candidate in available:
            if candidate != previous_item and PRODUCT_CATEGORIES[candidate] == PRODUCT_CATEGORIES[previous_item]:
                companion_items.append(candidate)
        if not companion_items.is_empty():
            customer_target = companion_items[rng.randi_range(0, companion_items.size() - 1)]
            var companion_price: float = float(PRODUCTS[customer_target]["target"])
            customer_budget = maxi(1, roundi(companion_price * rng.randf_range(0.95, 1.35)) + display_level * 4)
    customer_budget = _persona_budget(customer_budget, appearance_id)
    var character_name: String = appearance_pool[appearance_id]
    if character_name in ["character-female-b", "character-female-d", "character-male-b"]:
        customer_visual = _third_party_character(customer, "res://assets/selected_v015/characters/%s.glb" % character_name, 2.15)
    else:
        customer_visual = _model(customer, character_name, Vector3.ZERO, 2.15)
    customer_animation_player = _find_customer_animation_player(customer_visual)
    customer_animation_state = ""
    # Symbols are recognizable without reading a line of English. Never flash them.
    shopper_reaction = Label3D.new()
    shopper_reaction.name = "CustomerReactionSymbol"
    shopper_reaction.position = Vector3(0.0, 2.45, 0.0)
    shopper_reaction.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    shopper_reaction.font_size = 64
    shopper_reaction.pixel_size = 0.005
    shopper_reaction.modulate = Color("f6e4b0")
    shopper_reaction.text = "★" if returning_visitor else "?"
    customer.add_child(shopper_reaction)
    # Short readable customer speech, no synthetic voices or intrusive dialogue modals.
    # Grounded in the actual chosen product; optional voice acting can be added
    # only after the audience, localisation and speaker settings are agreed.
    shopper_speech = Label3D.new()
    shopper_speech.name = "ShopperSpeech"
    shopper_speech.text = _shopper_greeting(appearance_id, returning_visitor, str(PRODUCTS[customer_target]["name"]))
    shopper_speech.position = Vector3(0.0, 2.98, 0.0)
    shopper_speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    shopper_speech.font_size = 40
    shopper_speech.pixel_size = 0.004
    shopper_speech.modulate = COZY_PALETTE[0]
    shopper_speech.outline_modulate = COZY_PALETTE[8]
    shopper_speech.outline_size = 9
    shopper_speech.no_depth_test = false
    customer.add_child(shopper_speech)
    _play_customer_animation("walk")
    _play_entry_bell()
    _route_customer_to_shelf()
    var arrival_notice: String = _customer_request_summary()
    _message(arrival_notice)
    var arrival_spoken: String = arrival_notice if spoken_ui else shopper_speech.text
    if spoken_ui and returning_visitor and customer_last_purchase_helped[appearance_id]:
        arrival_spoken = "Thanks for your help last time. " + arrival_spoken
    _recorded_shopper_line("hello", arrival_spoken)

func _customer_request_summary() -> String:
    if customer_target < 0 or customer_target >= PRODUCTS.size():
        return "No current customer request."
    var shopper_name: String = str(SHOPPER_NAMES[last_customer_appearance]) if last_customer_appearance >= 0 and last_customer_appearance < SHOPPER_NAMES.size() else "A shopper"
    var summary: String = "%s is looking for %s. Budget %d dollars. %d in stock, selling price %d dollars." % [shopper_name, str(PRODUCTS[customer_target]["name"]), customer_budget, stock[customer_target], _customer_asking_price()]
    if customer_agreed_price >= 0:
        summary += " Checkout price %d dollars." % _customer_checkout_price()
    return summary

# Keep checkout quotes and the actual settlement on the same pricing rule.
func _basket_sale_ordinal(sku: int, basket: Node3D) -> int:
    if sku<0 or sku>=stock.size() or stock[sku]<=0:
        return -1
    if basket==null:
        # A real checkout without a selected unit cannot acquire a newly
        # stocked item by accident. Direct accounting fixtures still use
        # the legacy last-unit convention when no journey was started.
        if is_instance_valid(customer) and bool(customer.get_meta("checkout_selection_started",false)):
            return -1
        return stock[sku]-1
    if int(basket.get_meta("preview_product",-1))!=sku:
        return -1
    var selected: int=int(basket.get_meta("preview_ordinal",-1))
    var appearance: int=int(basket.get_meta("preview_appearance",-1))
    var record: int=int(basket.get_meta("preview_condition",-1))
    # Real selections require valid appearance and condition metadata.
    # Never interpret missing metadata as a wildcard in a locked checkout.
    if is_instance_valid(customer) and bool(customer.get_meta("checkout_selection_started",false)):
        if selected<0 or not _valid_condition_record(record):
            return -1
        if sku in APPEARANCE_VARIANT_SKUS:
            if appearance<0 or appearance>=_appearance_variant_count(sku):
                return -1
        elif appearance!=-1:
            return -1
    var records: Array=_condition_sequence(condition_shelf,sku,stock[sku])
    # A shifted ordinal may be recovered only if both appearance and condition match.
    var candidates: Array[int]=[]
    if selected>=0 and selected<stock[sku]:
        candidates.append(selected)
    for i in range(stock[sku]-1,-1,-1):
        if i!=selected:
            candidates.append(i)
    for ordinal in candidates:
        if appearance>=0 and _textile_variant_for_unit(sku,ordinal)!=appearance:
            continue
        if record>=0 and int(records[ordinal])!=record:
            continue
        return ordinal
    return -1

func _customer_asking_price() -> int:
    if customer_target<0 or customer_target>=prices.size():
        return 0
    var basket: Node3D=customer.get_node_or_null("CheckoutBasket") as Node3D if is_instance_valid(customer) else null
    var ordinal: int=_basket_sale_ordinal(customer_target,basket)
    # An unpaid preview identifies the unit, not a guaranteed sale price.
    # Recheck current asking price at payment; an accepted bargain is capped
    # separately by _customer_checkout_price().
    return _unit_asking_price(customer_target,ordinal)

func _customer_checkout_price() -> int:
    var asking: int=_customer_asking_price()
    return asking if customer_agreed_price<0 else mini(asking,customer_agreed_price)

func _customer_help_has_deadline() -> bool:
    return not relaxed_mode and not spoken_ui

func _advance_customer_help_wait(delta: float) -> bool:
    if not _customer_help_has_deadline():
        return false
    customer_wait = maxf(0.0, customer_wait - maxf(0.0, delta))
    return customer_wait <= 0.0

func _start_customer_help() -> void:
    customer_phase = "needs_help"
    customer_wait = 20.0
    if shopper_reaction != null:
        shopper_reaction.text = "%s ?" % _pad_label("use") if tutorial_uses_controller else "%s ?" % _display_binding("interact","E")
    if shopper_speech != null:
        shopper_speech.text = "Could you help me?"
    _play_customer_animation("idle")
    var help_notice: String = _customer_request_summary() + (" Shopper needs help. Press %s to restock, adjust price or suggest an item." % _pad_label("desk") if tutorial_uses_controller else " Shopper needs help. Press %s to restock, adjust price or suggest an item." % _display_binding("desk","TAB"))
    _message(help_notice)
    if spoken_ui:
        _speak_short(help_notice, false)

func _resolve_customer_help_with_original() -> void:
    customer_helped_this_visit = true
    _begin_customer_pickup()
    if shopper_reaction != null:
        shopper_reaction.text = "+"
        shopper_reaction.modulate = Color("c2ebc5")
    if shopper_speech != null:
        shopper_speech.text = "Found it! Thank you."

# All purchase entry paths (ordinary browse, help and bargaining) share
# the same stationary gesture gate. No stock transfer happens here.
func _begin_customer_pickup() -> void:
    customer_phase = "pickup"
    customer_wait = 0.60
    var aligned: bool = _face_customer_toward(_customer_merchandise_focus(customer_target),0.0)
    _play_customer_animation("pick-up" if aligned and stock[customer_target]>0 else "idle")

func _advance_customer_shelf_gesture(delta: float, gesture: String, idle_tail: float = 0.0) -> bool:
    # Follow the current shelf plan without moving the visitor. Do not
    # consume the gesture budget while turning toward a rearranged cell.
    # Missing items still use the existing refusal/payment decision paths.
    if not _face_customer_toward(_customer_merchandise_focus(customer_target),delta):
        _play_customer_animation("idle")
        return false
    customer_wait -= maxf(0.0,delta)
    if stock[customer_target]>0 and customer_wait>idle_tail:
        _play_customer_animation(gesture)
    else:
        _play_customer_animation("idle")
    return customer_wait<=0.0

func _update_customer(delta: float) -> void:
    if customer == null or not is_instance_valid(customer):
        _dismiss_customer()
        return
    match customer_phase:
        "enter":
            if _walk_customer(delta):
                customer_phase = "face_shelf"
                _play_customer_animation("idle")
        "face_shelf":
            var shelf_target: Vector3 = _customer_merchandise_focus(customer_target)
            if _face_customer_toward(shelf_target, delta):
                customer_phase = "browse"
                customer_wait = 1.15
                _play_customer_animation("interact-right" if stock[customer_target]>0 else "idle")
        "browse":
            if _advance_customer_shelf_gesture(delta,"interact-right",0.20):
                # Unavailable or overpriced products are rejected at the shelf.
                if stock[customer_target] <= 0 or _next_unit_price(customer_target) > customer_budget:
                    if _find_customer_alternative() >= 0 and rng.randf() < 0.28:
                        _start_customer_help()
                    elif _can_offer_bargain() and rng.randf() < 0.45:
                        _open_customer_bargain()
                    elif day >= 2 and not tutorial_active and _find_customer_alternative() < 0 and _can_recover_customer_request() and rng.randf() < 0.28:
                        # A restockable request can be helped even without substitutes.
                        _start_customer_help()
                    else:
                        _complete_sale(false)
                        customer_phase = "decline"
                        customer_wait = 0.50
                        _play_customer_animation("emote-no")
                else:
                    _begin_customer_pickup()
        "negotiating":
            pass # The world stops until the player accepts or declines the offer.
        "needs_help":
            if _advance_customer_help_wait(delta):
                # A newly stocked or discounted requested item still goes via checkout.
                if _requested_item_available():
                    _resolve_customer_help_with_original()
                else:
                    _complete_sale(false) # A refusal only, never a phantom transaction.
                    customer_phase = "decline"
                    customer_wait = 0.50
                    _play_customer_animation("emote-no")
        "pickup":
            if _advance_customer_shelf_gesture(delta,"pick-up"):
                _route_customer_to_checkout()
        "decline":
            customer_wait -= delta
            if customer_wait <= 0.0:
                _route_customer_to_exit()
        "checkout":
            if _walk_customer(delta):
                customer_phase = "face_checkout"
                _play_customer_animation("idle")
        "face_checkout":
            # Actual counter position, not the previous direction of travel.
            if _face_customer_toward(Vector3(4.0, 0.0, 5.3), delta):
                _begin_checkout_placement()
        "place_basket":
            _advance_checkout_placement(delta)
        "pay":
            _refresh_checkout_caption()
            customer_wait -= delta
            if customer_wait <= 0.18 and customer_wait > 0.0:
                _play_customer_animation("idle")
            if customer_wait <= 0.0:
                # Recheck stock and price in case the player changed them mid-visit.
                var sales_before: int = total_sales
                if not _complete_sale():
                    # One delayed retry only. A persistent disk failure must
                    # not trap a shopper at the counter or create a sale.
                    if not bool(customer.get_meta("checkout_save_retried",false)):
                        customer.set_meta("checkout_save_retried",true)
                        customer_wait = 2.0
                        return
                    customer.set_meta("checkout_resolved",true)
                    customer.set_meta("visit_outcome","save_failed")
                    customer.set_meta("visit_outcome_text","No sale: payment could not be saved.")
                    _clear_checkout_basket()
                    if shopper_speech!=null:
                        shopper_speech.text="Maybe later. Payment could not be saved."
                    _message("Checkout cancelled. No payment taken.")
                customer_phase = "paid_reaction"
                customer_wait = 0.72
                _play_customer_animation("emote-yes" if total_sales > sales_before else "emote-no")
        "paid_reaction":
            _advance_paid_parcel(delta)
            customer_wait -= delta
            if customer_wait <= 0.0:
                _route_customer_to_exit()
        "exit":
            if _walk_customer(delta):
                # Keep any longer remaining interval; do not add a full
                # second arrival delay after a slow shopping trip.
                customer_timer = maxf(customer_timer, customer_departure_gap)
                _dismiss_customer()
        _:
            _dismiss_customer()

# A small visual preview of the selected merchandise, not an inventory
# transfer. Only actual payment may deduct stock and create a paid parcel.
func _show_checkout_basket() -> void:
    if customer == null or not is_instance_valid(customer) or customer_target < 0 or customer_target >= PRODUCTS.size():
        return
    # Do not rebuild a real unpaid selection from the latest shelf stock.
    # Keeping the original preview also preserves its appearance/condition.
    if bool(customer.get_meta("checkout_selection_started",false)):
        return
    _clear_checkout_basket()
    if stock[customer_target] <= 0:
        return
    var basket := Node3D.new()
    basket.name = "CheckoutBasket"
    basket.position = Vector3(0.37, 0.92, -0.32)
    basket.set_meta("preview_product", customer_target)
    customer.add_child(basket)
    _box(basket, Vector3(0, -0.07, 0), Vector3(0.37, 0.07, 0.28), Color("a27c53"), "BasketBase")
    for side in [-1, 1]:
        _box(basket, Vector3(float(side) * 0.17, 0.005, 0), Vector3(0.028, 0.13, 0.28), Color("b89467"), "BasketSide")
        _box(basket, Vector3(0, 0.005, float(side) * 0.125), Vector3(0.34, 0.13, 0.028), Color("b89467"), "BasketEnd")
    var fitted_scale: float = float(PRODUCTS[customer_target]["scale"]) * float(DISPLAY_FIT_FACTORS.get(customer_target, 1.0))
    # The last displayed unit is the existing sale-removal convention.
    # Store the choice on the unpaid basket; this never mutates stock.
    var ordinal: int=stock[customer_target]-1
    var appearance: int=_textile_variant_for_unit(customer_target,ordinal) if customer_target in APPEARANCE_VARIANT_SKUS else -1
    basket.set_meta("preview_appearance",appearance)
    basket.set_meta("preview_ordinal",ordinal)
    basket.set_meta("preview_condition",int(_condition_sequence(condition_shelf,customer_target,stock[customer_target])[ordinal]))
    basket.set_meta("preview_asking_price",_unit_asking_price(customer_target,ordinal))
    var preview: Node3D=_make_merchandise_appearance(basket,customer_target,Vector3(0,-0.035,0),fitted_scale,maxi(0,appearance),ordinal)
    preview.name = "SelectedItemPreview"
    _apply_item_condition_visual(preview,int(_condition_sequence(condition_shelf,customer_target,stock[customer_target])[ordinal]))
    # Fit the imported geometry, not just the catalogue scale. Tall lamps,
    # furniture and off-centre model origins otherwise escape the basket.
    var bounds: AABB = _preview_mesh_bounds(preview, Transform3D.IDENTITY)
    if bounds.size.length_squared() > 0.000001:
        var factor: float = minf(0.40, minf(0.29 / maxf(bounds.size.x, 0.001), minf(0.20 / maxf(bounds.size.z, 0.001), 0.30 / maxf(bounds.size.y, 0.001))))
        preview.scale = Vector3.ONE * factor
        var center: Vector3 = bounds.get_center()
        preview.position = Vector3(-center.x * factor, -0.034 - bounds.position.y * factor, -center.z * factor)
    else:
        preview.scale = Vector3.ONE * 0.40

# Merge each actual mesh AABB in the preview's local coordinate system.
# Include nested import transforms; the root preview transform is applied
# separately after measuring. This also handles procedural folded clothes.
func _preview_mesh_bounds(node: Node, local_transform: Transform3D) -> AABB:
    var result := AABB()
    var found: bool = false
    if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
        result = local_transform * (node as MeshInstance3D).get_aabb()
        found = true
    for child in node.get_children():
        var child_transform: Transform3D = local_transform
        if child is Node3D:
            child_transform = local_transform * (child as Node3D).transform
        var child_bounds: AABB = _preview_mesh_bounds(child, child_transform)
        if child_bounds.size.length_squared() <= 0.000001:
            continue
        result = result.merge(child_bounds) if found else child_bounds
        found = true
    return result

# Transfer the visual basket to the counter only when the visitor has
# reached and faced it. Its lifetime still belongs to the active visitor.
# The counter top is y=1.445; basket base extends 0.105 below its origin.
# Advance on the same simulation clock as customer walking; no independent
# tween can continue behind a menu or after the shop closes.
func _begin_checkout_placement() -> void:
    var basket: Node3D = customer.get_node_or_null("CheckoutBasket") as Node3D
    if reduced_motion or basket == null:
        _begin_checkout_payment()
        return
    var original: Transform3D = basket.global_transform
    basket.top_level = true
    basket.global_transform = original
    basket.set_meta("placement_start", original)
    customer_phase = "place_basket"
    customer_wait = CHECKOUT_PLACEMENT_SECONDS
    _play_customer_animation("interact-left")

func _advance_checkout_placement(delta: float) -> void:
    var basket: Node3D = customer.get_node_or_null("CheckoutBasket") as Node3D
    if reduced_motion or basket == null or not basket.has_meta("placement_start"):
        _begin_checkout_payment()
        return
    customer_wait = maxf(0.0, customer_wait - maxf(0.0, delta))
    var progress: float = 1.0 - customer_wait / CHECKOUT_PLACEMENT_SECONDS
    var start: Transform3D = basket.get_meta("placement_start")
    # First lift clear of the counter edge, then slide at tabletop height.
    var lifted := Vector3(start.origin.x, CHECKOUT_BASKET_POSITION.y + 0.04, start.origin.z)
    var position_3d: Vector3
    if progress < 0.45:
        position_3d = start.origin.lerp(lifted, smoothstep(0.0, 0.45, progress))
    else:
        position_3d = lifted.lerp(CHECKOUT_BASKET_POSITION, smoothstep(0.45, 1.0, progress))
    var pose: Transform3D = start.interpolate_with(Transform3D(Basis.IDENTITY, CHECKOUT_BASKET_POSITION), smoothstep(0.0, 1.0, progress))
    pose.origin = position_3d
    basket.global_transform = pose
    if customer_wait <= 0.0:
        _begin_checkout_payment()

func _begin_checkout_payment() -> void:
    customer_phase = "pay"
    customer_wait = 0.65
    _place_checkout_basket_on_counter()
    _refresh_checkout_caption()
    _play_customer_animation("interact-left")

func _place_checkout_basket_on_counter() -> void:
    if customer == null or not is_instance_valid(customer) or customer_phase != "pay":
        return
    var basket: Node3D = customer.get_node_or_null("CheckoutBasket") as Node3D
    if basket == null:
        return
    basket.top_level = true
    basket.global_transform = Transform3D(Basis.IDENTITY, CHECKOUT_BASKET_POSITION)
    if basket.has_meta("placement_start"):
        basket.remove_meta("placement_start")
    basket.set_meta("on_counter", true)

# Read-only checkout assessment shared by the caption and settlement.
# A price displayed at the counter is never a promise of a completed sale.
func _checkout_assessment() -> Dictionary:
    var result: Dictionary={"status":"invalid","ordinal":-1,"price":0,"condition":-1}
    var sku: int=customer_target
    if sku<0 or sku>=PRODUCTS.size():
        return result
    if stock[sku]<=0:
        result["status"]="out_of_stock"
        return result
    var basket: Node3D=customer.get_node_or_null("CheckoutBasket") as Node3D if is_instance_valid(customer) else null
    var ordinal: int=_basket_sale_ordinal(sku,basket)
    if ordinal<0:
        result["status"]="selection_missing"
        return result
    var asking: int=_unit_asking_price(sku,ordinal)
    var price: int=asking if customer_agreed_price<0 else mini(asking,customer_agreed_price)
    result["ordinal"]=ordinal
    result["price"]=price
    result["condition"]=int(_condition_sequence(condition_shelf,sku,stock[sku])[ordinal])
    if consignment_stock[sku]>0 and price<=int(PRODUCTS[sku]["cost"]):
        result["status"]="supplier_minimum"
    elif price>customer_budget:
        result["status"]="over_budget"
    else:
        result["status"]="ready"
    return result

func _refresh_checkout_caption() -> void:
    if shopper_speech == null or customer_target < 0 or customer_target >= PRODUCTS.size():
        return
    var assessment: Dictionary=_checkout_assessment()
    match str(assessment["status"]):
        "ready":
            shopper_speech.text = "Ready to pay: $%d." % int(assessment["price"])
        "over_budget","supplier_minimum":
            shopper_speech.text = "Checking price."
        _:
            shopper_speech.text = "Checking item."

func _clear_checkout_basket() -> void:
    if customer == null or not is_instance_valid(customer):
        return
    var basket: Node = customer.get_node_or_null("CheckoutBasket")
    if basket != null:
        customer.remove_child(basket)
        basket.queue_free()

func _show_purchased_parcel(from_counter: bool = false, sold_appearance: int = -1, sold_condition: int = -1, sold_price: int = 0) -> void:
    if customer == null or not is_instance_valid(customer) or customer.has_node("PurchasedParcel"):
        return
    # A symbolic paper-wrapped purchase, not a replacement for the actual stock model.
    # Attached to the shopper, so it leaves with them and never blocks an aisle.
    var parcel: Node3D = _box(customer, PARCEL_CARRY_POSITION, Vector3(0.34, 0.29, 0.25), Color("c6a47c"), "PurchasedParcel")
    parcel.set_meta("sold_product",customer_target)
    parcel.set_meta("sold_appearance",sold_appearance)
    parcel.set_meta("sold_condition",sold_condition)
    parcel.set_meta("sold_price",sold_price)
    _box(parcel, Vector3(0, 0.148, 0), Vector3(0.055, 0.008, 0.25), Color("698571"), "PaperRibbonTop")
    _box(parcel, Vector3(0, 0, -0.128), Vector3(0.055, 0.29, 0.008), Color("698571"), "PaperRibbonFront")
    _box(parcel, Vector3(0, 0.148, 0), Vector3(0.34, 0.009, 0.045), Color("698571"), "PaperRibbonCross")
    if from_counter and not reduced_motion:
        # A paid parcel starts on the counter, not floating at the customer's side.
        parcel.top_level = true
        parcel.global_transform = Transform3D(Basis.IDENTITY, Vector3(CHECKOUT_BASKET_POSITION.x, 1.590, CHECKOUT_BASKET_POSITION.z))
        parcel.set_meta("handoff_start", parcel.global_transform)
        parcel.set_meta("handoff_elapsed", 0.0)

func _advance_paid_parcel(delta: float) -> void:
    if customer == null or not is_instance_valid(customer):
        return
    var parcel: Node3D = customer.get_node_or_null("PurchasedParcel") as Node3D
    if parcel == null or not parcel.has_meta("handoff_start"):
        return
    var elapsed: float = minf(PARCEL_HANDOFF_SECONDS, float(parcel.get_meta("handoff_elapsed", 0.0)) + maxf(0.0, delta))
    if reduced_motion or elapsed >= PARCEL_HANDOFF_SECONDS:
        parcel.top_level = false
        parcel.transform = Transform3D(Basis.IDENTITY, PARCEL_CARRY_POSITION)
        parcel.remove_meta("handoff_start")
        parcel.remove_meta("handoff_elapsed")
        return
    parcel.set_meta("handoff_elapsed", elapsed)
    var progress: float = elapsed / PARCEL_HANDOFF_SECONDS
    var start: Transform3D = parcel.get_meta("handoff_start")
    var destination: Transform3D = customer.global_transform * Transform3D(Basis.IDENTITY, PARCEL_CARRY_POSITION)
    var lift_y: float = maxf(start.origin.y, destination.origin.y) + 0.10
    var raised_start := Vector3(start.origin.x, lift_y, start.origin.z)
    var raised_end := Vector3(destination.origin.x, lift_y, destination.origin.z)
    var pose: Transform3D = start.interpolate_with(destination, smoothstep(0.0, 1.0, progress))
    if progress < 0.22:
        pose.origin = start.origin.lerp(raised_start, smoothstep(0.0, 0.22, progress))
    elif progress < 0.72:
        pose.origin = raised_start.lerp(raised_end, smoothstep(0.22, 0.72, progress))
    else:
        pose.origin = raised_end.lerp(destination.origin, smoothstep(0.72, 1.0, progress))
    parcel.global_transform = pose

# Outcome is attached to the visitor, not a new persistent business ledger.
# Retain the familiar recorded "Maybe later." prefix while adding the
# actual reason as text (or the full sentence with opt-in read-aloud).
# Only settled sales and recorded refusals count; browsing and alternate
# suggestions do not represent lost sales. Bound each optional save entry.
func _record_product_demand(sku: int, outcome: String) -> void:
    if sku<0 or sku>=PRODUCTS.size() or outcome not in ["sold","missing","expensive"]:
        return
    var key: String=str(sku)
    var counts: Dictionary=day_product_demand.get(key,{})
    counts[outcome]=mini(999999,int(counts.get(outcome,0))+1)
    day_product_demand[key]=counts

func _decode_product_demand(raw: Variant) -> Dictionary:
    var clean: Dictionary={}
    if not raw is Dictionary:
        return clean
    for sku in range(PRODUCTS.size()):
        var key: String=str(sku)
        var entry: Variant=raw.get(key,{})
        if not entry is Dictionary:
            continue
        var counts: Dictionary={}
        for outcome in ["sold","missing","expensive"]:
            var value: Variant=entry.get(outcome,0)
            if _valid_save_number(value) and float(value)==floorf(float(value)) and float(value)>0.0 and float(value)<=999999.0:
                counts[outcome]=int(value)
        if not counts.is_empty():
            clean[key]=counts
    return clean

# Deterministic top observed issue, with catalogue order as tie-breaker.
# No prediction, inventory age, or unmet demand is invented from old saves.
func _product_issue_tip(raw: Variant, outcome: String) -> String:
    if outcome not in ["missing","expensive"]:
        return ""
    var observed: Dictionary=_decode_product_demand(raw)
    var top_sku: int=-1
    var count: int=0
    for sku in range(PRODUCTS.size()):
        var entry: Dictionary=observed.get(str(sku),{})
        var n: int=int(entry.get(outcome,0))
        if n>count:
            count=n
            top_sku=sku
    if top_sku<0:
        return ""
    var name_text: String=str(PRODUCTS[top_sku]["name"])
    if outcome=="expensive":
        return "Tip: review %s price (%d over budget)." % [name_text,count]
    return "Tip: check %s stock (%d missing)." % [name_text,count]

func _customer_refusal_feedback(status: String, product_name: String, actual_price: int) -> void:
    var reason: String
    var notice: String
    var outcome: String
    match status:
        "out_of_stock":
            reason="It's out of stock."
            notice="No sale: %s is out of stock." % product_name
            outcome="No sale: requested item out of stock."
            day_feedback["missing"]=int(day_feedback.get("missing",0))+1
            day_no_stock+=1
            _record_product_demand(customer_target,"missing")
        "selection_missing":
            reason="That item is no longer available."
            notice="No sale: selected item appearance or condition is no longer available."
            outcome="No sale: selected item changed or unavailable."
        "supplier_minimum":
            reason="The price cannot be settled."
            notice="No sale: checkout price is below supplier settlement minimum."
            outcome="No sale: below supplier settlement minimum."
        "over_budget":
            reason="It's over my budget."
            notice="No sale: %s priced at $%d, shopper budget $%d." % [product_name,actual_price,customer_budget]
            outcome="No sale: price exceeded shopper budget."
            day_feedback["expensive"]=int(day_feedback.get("expensive",0))+1
            day_over_budget+=1
            _record_product_demand(customer_target,"expensive")
        "declined":
            reason="I'll leave it for now."
            notice="No sale: the offer for %s was declined." % product_name
            outcome="No sale: offer declined."
        _:
            return
    if is_instance_valid(customer):
        customer.set_meta("visit_outcome",status)
        customer.set_meta("visit_outcome_text",outcome)
    var caption: String="Maybe later. "+reason
    if shopper_reaction!=null:
        shopper_reaction.text="!"
        shopper_reaction.modulate=Color("f6d3a6")
    if shopper_speech!=null:
        shopper_speech.text=caption
    _recorded_shopper_line("later",caption)
    _message(notice)

# Keep the unpaid basket and all presentation nodes intact until the
# durable save commits. Roll back only the data touched by a paid sale.
func _checkout_transaction_snapshot(sku: int) -> Dictionary:
    var before: Dictionary = _inventory_transfer_snapshot(sku)
    before["consignment_units"]=consignment_stock[sku]
    before["cash"]=cash
    before["total_sales"]=total_sales
    before["total_revenue"]=total_revenue
    before["total_wholesale"]=total_wholesale
    before["day_revenue"]=day_revenue
    before["day_cost"]=day_cost
    before["day_sales"]=day_sales
    before["day_consignment_paid"]=day_consignment_paid
    before["total_consignment_paid"]=total_consignment_paid
    before["day_hot_sales"]=day_hot_sales
    before["day_helped_sales"]=day_helped_sales
    before["total_helped_sales"]=total_helped_sales
    before["last_keepsake_index"]=last_keepsake_index
    before["customer_helped_this_visit"]=customer_helped_this_visit
    before["last_keepsake_featured"]=last_keepsake_featured
    before["sold_milestone"]=sold_milestone
    before["customer_last_purchase"]=customer_last_purchase.duplicate()
    before["customer_last_purchase_helped"]=customer_last_purchase_helped.duplicate()
    before["customer_purchase_counts"]=customer_purchase_counts.duplicate()
    before["discovered_keepsakes"]=discovered_keepsakes.duplicate()
    before["day_feedback"]=day_feedback.duplicate(true)
    before["day_product_demand"]=day_product_demand.duplicate(true)
    return before

func _rollback_checkout_transaction(sku: int, before: Dictionary) -> void:
    consignment_stock[sku]=int(before["consignment_units"])
    cash=int(before["cash"])
    total_sales=int(before["total_sales"])
    total_revenue=int(before["total_revenue"])
    total_wholesale=int(before["total_wholesale"])
    day_revenue=int(before["day_revenue"])
    day_cost=int(before["day_cost"])
    day_sales=int(before["day_sales"])
    day_consignment_paid=int(before["day_consignment_paid"])
    total_consignment_paid=int(before["total_consignment_paid"])
    day_hot_sales=int(before["day_hot_sales"])
    day_helped_sales=int(before["day_helped_sales"])
    total_helped_sales=int(before["total_helped_sales"])
    last_keepsake_index=int(before["last_keepsake_index"])
    customer_helped_this_visit=bool(before["customer_helped_this_visit"])
    last_keepsake_featured=bool(before["last_keepsake_featured"])
    sold_milestone=bool(before["sold_milestone"])
    customer_last_purchase.assign(before["customer_last_purchase"])
    customer_last_purchase_helped.assign(before["customer_last_purchase_helped"])
    customer_purchase_counts.assign(before["customer_purchase_counts"])
    discovered_keepsakes.assign(before["discovered_keepsakes"])
    day_feedback=before["day_feedback"]
    day_product_demand=before["day_product_demand"]
    _rollback_inventory_transfer(sku,before,"Checkout not saved. No payment taken.")
    if shopper_speech!=null:
        shopper_speech.text="Payment not saved. Please wait."

# True means the visit's checkout has been resolved (including refusals).
# False means the save failed before its commit point; retry is safe.
func _complete_sale(allow_purchase: bool = true) -> bool:
    var checkout_basket: Node3D = customer.get_node_or_null("CheckoutBasket") as Node3D if is_instance_valid(customer) else null
    var handoff_from_counter: bool = customer_phase == "pay" and checkout_basket != null and bool(checkout_basket.get_meta("on_counter", false))
    var locked: bool = is_instance_valid(customer) and bool(customer.get_meta("checkout_selection_started",false))
    if locked and bool(customer.get_meta("checkout_resolved",false)):
        return true
    var assessment: Dictionary=_checkout_assessment()
    var status: String=str(assessment["status"])
    var sold_ordinal: int=int(assessment["ordinal"])
    var actual_price: int=int(assessment["price"])
    var sold_condition: int=int(assessment["condition"])
    if status=="invalid" or status!="ready" or not allow_purchase:
        if locked:
            customer.set_meta("checkout_resolved",true)
        _clear_checkout_basket()
        if status!="invalid":
            _customer_refusal_feedback(status if status!="ready" else "declined",str(PRODUCTS[customer_target]["name"]),actual_price)
        return true
    var product_name: String = str(PRODUCTS[customer_target]["name"])
    var before: Dictionary = _checkout_transaction_snapshot(customer_target)
    var sold_appearance: int=-1
    if customer_target in APPEARANCE_VARIANT_SKUS:
        sold_appearance=_textile_variant_for_unit(customer_target,sold_ordinal)
    stock[customer_target] -= 1
    _record_textile_sale(customer_target,sold_ordinal)
    _condition_remove(condition_shelf,customer_target,stock[customer_target],sold_ordinal)
    _acquired_remove(acquired_shelf,customer_target,stock[customer_target],sold_ordinal)
    var supplier_settlement: int = 0
    if consignment_stock[customer_target] > 0:
        consignment_stock[customer_target] -= 1
        supplier_settlement = int(PRODUCTS[customer_target]["cost"])
        day_cost += supplier_settlement
        total_wholesale += supplier_settlement
        day_consignment_paid += supplier_settlement
        total_consignment_paid += supplier_settlement
    cash += actual_price - supplier_settlement
    total_sales += 1
    var assisted_checkout: bool = customer_helped_this_visit
    customer_helped_this_visit = false
    if assisted_checkout:
        day_helped_sales += 1
        total_helped_sales += 1
    if last_customer_appearance >= 0 and last_customer_appearance < customer_last_purchase.size():
        customer_last_purchase[last_customer_appearance] = customer_target
        customer_last_purchase_helped[last_customer_appearance] = assisted_checkout
        customer_purchase_counts[last_customer_appearance] = mini(999999, customer_purchase_counts[last_customer_appearance] + 1)
    var first_featured_sale: bool = _is_featured_product(customer_target) and day_hot_sales == 0
    var new_keepsake: bool = not customer_target in discovered_keepsakes
    if new_keepsake:
        discovered_keepsakes.append(customer_target)
    var collection_milestone: bool = new_keepsake and discovered_keepsakes.size() in [9, 18, PRODUCTS.size()]
    var show_memory: bool = new_keepsake or total_sales == 1 or total_sales % 5 == 0 or first_featured_sale
    if show_memory and memory_card!=null and customer_target>=0 and customer_target<PRODUCT_PICTURE_TEXTURES.size():
        last_keepsake_index=customer_target
        last_keepsake_featured=first_featured_sale
    day_sales += 1
    _record_product_demand(customer_target,"sold")
    day_feedback["pleased"] = int(day_feedback.get("pleased", 0)) + 1
    var tutorial_notice: String = _stage_tutorial_event("sale")
    if _is_featured_product(customer_target):
        day_hot_sales += 1
    day_revenue += actual_price
    total_revenue += actual_price
    var five_sale_milestone: bool = total_sales == 5 and not sold_milestone
    if five_sale_milestone:
        sold_milestone=true
    # One durable commit, including consignment, customer memory and tutorial.
    # No basket removal, paid parcel, success sound or achievement before it.
    if not _save_game():
        _rollback_checkout_transaction(customer_target,before)
        return false
    if locked:
        customer.set_meta("checkout_resolved",true)
    _clear_checkout_basket()
    if is_instance_valid(customer):
        customer.set_meta("visit_outcome","sold")
        customer.set_meta("visit_outcome_text","Purchased %s for $%d." % [product_name,actual_price])
    if shopper_reaction != null:
        shopper_reaction.text = "+$%d" % (actual_price - supplier_settlement)
        shopper_reaction.modulate = Color("c2ebc5")
    if assisted_checkout:
        _refresh_community_notes()
    if total_sales == 1:
        _show_first_sale_feedback()
    if show_memory:
        _show_memory_card(customer_target, first_featured_sale)
    var farewell: String = "Thank you! A lovely find."
    if last_customer_appearance >= 0 and last_customer_appearance < customer_purchase_counts.size():
        var buyer: int = last_customer_appearance
        if customer_purchase_counts[buyer] == 2:
            farewell = "%s: %s" % [str(SHOPPER_NAMES[buyer]), _shopper_story(buyer)]
        elif customer_purchase_counts[buyer] == 3:
            farewell = "%s: This has become my favourite little shop." % str(SHOPPER_NAMES[buyer])
    if shopper_speech != null:
        shopper_speech.text = farewell
    _recorded_shopper_line("thanks", farewell)
    if not tutorial_notice.is_empty():
        _message(tutorial_notice)
        _refresh_tutorial_ui()
    _refresh_shelf(customer_target)
    _show_purchased_parcel(handoff_from_counter,sold_appearance,sold_condition,actual_price)
    var new_neighbour_note: bool = assisted_checkout and total_helped_sales in COMMUNITY_NOTE_THRESHOLDS
    var reached_daily_goal: bool = _daily_sales_target() > 0 and day_sales == _daily_sales_target()
    var progress_cue: String = _sale_progress_cue(total_sales, day_sales, _daily_sales_target(), new_neighbour_note, collection_milestone)
    var sale_notice: String = "%s  ·  %s  ·  +$%d" % ["HELPED & SOLD" if assisted_checkout else "★ SOLD", product_name, actual_price - supplier_settlement]
    if last_customer_appearance >= 0 and last_customer_appearance < customer_purchase_counts.size() and customer_purchase_counts[last_customer_appearance] == 3:
        sale_notice += "\nRegular customer: %s · 3 finds!" % str(SHOPPER_NAMES[last_customer_appearance])
    if five_sale_milestone:
        sale_notice += "\nMilestone: 5 sales! Check the supplier catalogue."
    if new_neighbour_note:
        sale_notice += "\nNew neighbour note on the shop wall!"
    if reached_daily_goal:
        sale_notice = "✓ DAILY GOAL  ·  " + sale_notice
    _message(sale_notice)
    if spoken_ui:
        _speak_short(sale_notice, false)
    _refresh_ui()
    _play_sale(progress_cue)
    if ui_vfx != null and _world_guides_available():
        ui_vfx.call("play_cash_credit", actual_price - supplier_settlement, relaxed_mode or spoken_ui)
        _layout_cash_hud()
        if total_sales == 1:
            ui_vfx.call("play_milestone", high_contrast)
            ui_vfx.call("play_accent", "gold")
        if new_keepsake:
            ui_vfx.call("play_accent", "halo", first_featured_sale, collection_milestone)
        if reached_daily_goal:
            ui_vfx.call("play_accent", "burst")
    return true

# DEV148: reserve measured vertical space for financial reports. The
# four-line summary expands under large text and alternate fonts. Keep the
# next-day/save-retry notice, button and reveal accent in disjoint regions.
# Legacy report geometry remains unchanged.
func _layout_financial_report() -> void:
    if report_ui == null or report_text == null or report_tomorrow == null or report_continue == null:
        return
    var panel_height: float = 460.0
    report_text.position = Vector2(35, 142)
    if renovation_ownership_present:
        report_text.size = Vector2(585, 168)
        report_text.size.y = maxf(168.0, report_text.get_combined_minimum_size().y)
        report_tomorrow.position = Vector2(35, report_text.position.y + report_text.size.y + 12.0)
        report_tomorrow.size = Vector2(582, 70)
        report_tomorrow.size.y = maxf(70.0, report_tomorrow.get_combined_minimum_size().y)
        report_continue.position = Vector2(181, report_tomorrow.position.y + report_tomorrow.size.y + 12.0)
        panel_height = maxf(460.0, report_continue.position.y + report_continue.size.y + 46.0)
    else:
        report_text.size = Vector2(585, 126)
        report_tomorrow.position = Vector2(35, 277)
        report_tomorrow.size = Vector2(582, 70)
        report_continue.position = Vector2(181, 362)
    var dimensions: Vector2 = Vector2(650, panel_height)
    report_ui.custom_minimum_size = dimensions
    report_ui.size = dimensions
    _center_panel(report_ui)
    if ui_vfx != null:
        var reveal: Control = ui_vfx.call("accent_for", "report_reveal") as Control
        if reveal != null:
            reveal.position = Vector2(35, panel_height - 23.0)

func _finish_day() -> void:
    if control_practice_stage > 0:
        return
    if not playing or report_ui.visible or customer_bargain_ui.visible:
        return
    if customer_phase != "idle":
        # Visitors already exiting after a sale/refusal are NOT unserved.
        if customer_phase not in ["exit", "paid_reaction", "decline"]:
            day_unserved_at_close += 1
        _dismiss_customer()
    var goal_bonus: int = 0
    if day_sales >= _daily_sales_target() and not day_goal_awarded:
        goal_bonus = 8 + mini(day, 10) * 2
        cash += goal_bonus
        total_goal_rewards += goal_bonus
        day_goal_awarded = true
    var day_cash_change: int = day_revenue - day_cost + goal_bonus
    var record: Dictionary = {"day":day,"visitors":day_visitors,"sales":day_sales,"revenue":day_revenue,"outlays":day_cost,"bonus":goal_bonus,"cash_change":day_cash_change,"consignment_paid":day_consignment_paid,"trend":str(CATEGORY_NAMES[_featured_category()]),"hot_sales":day_hot_sales,"shop_event":day_event_id,"feedback":day_feedback.duplicate(true),"bargains":day_bargain_offers,"bargains_accepted":day_bargain_accepted,"bargains_rejected":day_bargain_rejected,"unserved_at_close":day_unserved_at_close,"assisted":day_assisted_shoppers,"helped_sales":day_helped_sales}
    record["product_demand"]=day_product_demand.duplicate(true)
    daily_history.append(record)
    if daily_history.size() > LEDGER_MAX_DAYS:
        daily_history.pop_front()
    # Record the completed day before reopening trading. Retrying must never
    # append another ledger record or grant the same goal reward again.
    report_next_day_pending = false
    report_save_pending = not _save_game()
    report_continue.text = "CONTINUE SHOPPING"
    var conversion: float = 0.0
    if day_visitors > 0:
        conversion = 100.0 * float(day_sales) / float(day_visitors)
    report_title.text = "DAY %d  ·  CLOSED" % day
    # Keep the selected large-text scale when a new report is populated.
    report_text.add_theme_font_size_override("font_size", roundi(float(report_text.get_meta("ui_original_font_size", 23)) * (UI_LARGE_TEXT_FACTOR if large_text else 1.0)))
    if renovation_ownership_present:
        var projection: Dictionary = RenovationAccounting.project_day(_build_save_payload(), record)
        var goal_text: String = "✓ DAILY GOAL" if day_sales >= _daily_sales_target() else "THANK YOU FOR OPENING"
        if bool(projection.get("ok", false)):
            report_text.text = "★ %d SOLD · %d VISITS\n+$%d INCOME · $%+d OPERATING\nDECOR $-%d · TOTAL $%+d\n%s" % [day_sales, day_visitors, day_revenue, day_cash_change, int(projection["decoration_outflow"]), int(projection["total_cash_change"]), goal_text]
        else:
            report_text.text = "★ %d SOLD · %d VISITS\n+$%d INCOME · $%+d OPERATING\nDECOR / TOTAL UNAVAILABLE\n%s" % [day_sales, day_visitors, day_revenue, day_cash_change, goal_text]
    else:
        report_text.text = "★ %d SOLD     %d VISITS\n\n+$%d INCOME     $%+d NET\n%s" % [day_sales, day_visitors, day_revenue, day_cash_change, ("✓ DAILY GOAL" if day_sales >= _daily_sales_target() else "THANK YOU FOR OPENING")]
    if report_tomorrow != null:
        var preview: String = _tomorrow_preview(day + 1)
        var tip: String = _day_coaching_tip(day_no_stock, day_over_budget, day_unserved_at_close)
        # Replace the generic hook rather than adding a third line.
        if not tip.is_empty():
            preview = "TOMORROW  ·  DAY %d\n★ %s  ·  %s" % [day + 1, str(CATEGORY_NAMES[_featured_category(day + 1)]), tip]
        report_tomorrow.text = preview
    # Detailed conversion, trend, feedback and offers remain in the Ledger.
    _layout_financial_report()
    report_ui.visible = true
    desk_ui.visible = false
    _refresh_tutorial_ui()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _focus_menu_controls(report_ui)
    if report_save_pending:
        _show_report_save_failure()
    else:
        _request_ui_cue("achievement" if goal_bonus > 0 else "confirm")
        if ui_vfx != null:
            ui_vfx.call("play_accent", "report_reveal")

func _show_report_save_failure() -> void:
    if ui_vfx != null:
        ui_vfx.call("cancel_report_reveal")
    _request_ui_cue("error")
    report_continue.text = "RETRY SAVE"
    report_tomorrow.text = "SAVE FAILED — CHECK STORAGE\nYour shop is paused. Retry before continuing."
    _layout_financial_report()
    _focus_menu_controls(report_ui, "RETRY SAVE")
    if spoken_ui:
        _speak_short(report_tomorrow.text)

func _advance_day() -> void:
    day += 1
    for slot in range(price_tags.size()):
        _refresh_featured_price_rail(slot)
    day_clock = 0.0
    customer_timer = CUSTOMER_OPENING_WAIT
    customer_departure_gap = 0.0
    day_revenue = 0
    day_sales = 0
    day_cost = 0
    day_visitors = 0
    day_no_stock = 0
    day_over_budget = 0
    day_unserved_at_close = 0
    day_goal_awarded = false
    day_consignment_paid = 0
    day_hot_sales = 0
    day_feedback = {"pleased":0,"missing":0,"expensive":0}
    day_product_demand.clear()
    day_bargain_offers = 0
    day_bargain_accepted = 0
    day_bargain_rejected = 0
    day_assisted_shoppers = 0
    day_helped_sales = 0
    _roll_day_event()
    _apply_day_atmosphere()
    _set_music_for_mode(true)
    supplier_remaining.clear()
    for i in range(PRODUCTS.size()):
        supplier_remaining.append(_daily_supplier_quota(i))
    _roll_resident_offer()
    if secondhand_events != null:
        secondhand_events.call("new_day", day, total_sales)

func _close_report() -> void:
    if not report_ui.visible:
        return
    # First make the closed-day record durable. If opening the next day
    # fails, keep the report visible and retry that same day's state.
    if report_save_pending:
        if not _save_game():
            _show_report_save_failure()
            return
        report_save_pending = false
    if not report_next_day_pending:
        _advance_day()
        report_next_day_pending = true
    if not _save_game():
        _show_report_save_failure()
        return
    report_next_day_pending = false
    report_continue.text = "CONTINUE SHOPPING"
    report_ui.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _message("DAY %d  ·  ★ %s" % [day, str(CATEGORY_NAMES[_featured_category()])])
    _refresh_ui()
    _play_shop_opening_transition()

func _play_shop_opening_transition() -> void:
    if not playing or not hud_ui.is_visible_in_tree() or desk_ui.visible or _world_ui_blocks_gameplay():
        return
    _request_ui_cue("transition")
    if ui_vfx == null:
        return
    # Opening has a dedicated cue; preserve the full readable notice but
    # avoid a second decorative animation for that same outcome.
    ui_vfx.call("cancel_notice_slide")
    ui_vfx.call("play_accent", "shop_opening")

func _save_game() -> bool:
    if qa_mode:
        if qa_force_save_failure:
            return false
        if qa_isolated_save_path.is_empty():
            return true
        # Only permit a dedicated QA filename, never a player path or traversal.
        var qa_name: String = qa_isolated_save_path.trim_prefix("user://")
        if not qa_isolated_save_path.begins_with("user://lcg_p05_qa_") or qa_name.contains("/") or qa_name.contains("\\") or qa_name.contains(".."):
            return false
        return _write_save_safely(qa_isolated_save_path,_build_save_payload())
    return _write_save_safely(SAVE_PATH, _build_save_payload())

func _build_save_payload() -> Dictionary:
    var payload: Dictionary = {
        "version":21,
        "cash":cash,"total_sales":total_sales,"total_revenue":total_revenue,"total_wholesale":total_wholesale,
        "day":day,"day_clock":day_clock,"day_revenue":day_revenue,"day_cost":day_cost,"day_sales":day_sales,
        "display_level":display_level,"carrying":carrying,"stock":stock.duplicate(),"prices":prices.duplicate(),
        "backroom_stock":backroom_stock.duplicate(),
        "backroom_upgrade_level":backroom_persisted_level,
        "textile_stock_variants":textile_stock_variants.duplicate(true),
        "textile_reserve_variants":textile_reserve_variants.duplicate(true),
        "held_textile_variant":held_textile_variant if carrying in APPEARANCE_VARIANT_SKUS else -1,
        "condition_shelf":condition_shelf.duplicate(true),
        "condition_reserve":condition_reserve.duplicate(true),
        "held_condition":held_condition if carrying>=0 else -1,
        "acquired_shelf":acquired_shelf.duplicate(true),
        "acquired_reserve":acquired_reserve.duplicate(true),
        "held_acquired_day":held_acquired_day if carrying>=0 else -1,
        "retail_raised_slots":retail_raised_slots.duplicate(),
        "retail_finish_index":retail_finish_index,
        "interior_wall_index":interior_wall_index,
        "interior_floor_index":interior_floor_index,
        "interior_accessory_index":interior_accessory_index,
        "retail_local_finishes":retail_local_finishes.duplicate(),
        "retail_divided_slots":retail_divided_slots.duplicate(),
        "showroom_layout_index":showroom_layout_index,
        "supplier_remaining":supplier_remaining.duplicate(),
        "resident_offer_index":resident_offer_index,"resident_offer_cost":resident_offer_cost,"resident_offer_decided":resident_offer_decided,
        "resident_purchases_total":resident_purchases_total,"resident_purchase_spending":resident_purchase_spending,
        "day_event_id":day_event_id,"last_day_event_id":last_day_event_id,"last_day_event_day":last_day_event_day,
        "event_days_total":event_days_total,"day_feedback":day_feedback.duplicate(true),"last_customer_appearance":last_customer_appearance,
        "day_product_demand":day_product_demand.duplicate(true),
        "customer_last_purchase":customer_last_purchase.duplicate(),
        "customer_purchase_counts":customer_purchase_counts.duplicate(),
        "customer_last_purchase_helped":customer_last_purchase_helped.duplicate(),
        "customer_visit_counts":customer_visit_counts.duplicate(),
        "customer_favourite_categories":customer_favourite_categories.duplicate(),
        "day_bargain_offers":day_bargain_offers,"day_bargain_accepted":day_bargain_accepted,"day_bargain_rejected":day_bargain_rejected,
        "day_assisted_shoppers":day_assisted_shoppers,"total_assisted_shoppers":total_assisted_shoppers,
        "day_helped_sales":day_helped_sales,"total_helped_sales":total_helped_sales,
        "day_visitors":day_visitors,"total_visitors":total_visitors,"day_no_stock":day_no_stock,
        "day_over_budget":day_over_budget,"day_unserved_at_close":day_unserved_at_close,"total_goal_rewards":total_goal_rewards,"day_goal_awarded":day_goal_awarded,
        "milestone":sold_milestone,"community_finale_seen":community_finale_seen,"music_volume":music_volume,"sfx_volume":sfx_volume,"master_volume":master_volume,
        "consignment_stock":consignment_stock.duplicate(),"day_consignment_paid":day_consignment_paid,"day_hot_sales":day_hot_sales,
        "tutorial_active":tutorial_active,"tutorial_step":tutorial_step,
        "last_keepsake_index":last_keepsake_index,"last_keepsake_featured":last_keepsake_featured,
        "discovered_keepsakes":discovered_keepsakes.duplicate(),
        "notice_history":notice_history.duplicate(),
        "total_consignment_paid":total_consignment_paid,"daily_history":daily_history.duplicate(true),
        "secondhand_events":secondhand_events.call("export_state") if secondhand_events != null else {}
    }
    # Preserve a present section, including explicitly empty ownership. Older
    # games without ownership keep their original serialization shape.
    if renovation_ownership_present:
        payload[RenovationOwnership.LIVE_KEY] = renovation_ownership_state.duplicate(true)
    return payload

func _write_save_safely(path: String, data: Dictionary) -> bool:
    # A draft is not a recovery candidate. Only publishing the verified draft
    # into .pending commits a save. A false result must never publish new data.
    if qa_mode and path == SAVE_PATH:
        return false
    # DEV149 placement fixtures may only be published to the dedicated QA path.
    # Reject before even creating a draft; no ordinary save can adopt them.
    if data.has(RenovationPlacement.KEY) or RenovationPlacement.is_fixture_file(path):
        if not qa_mode or path != RenovationPlacement.QA_PATH or not data.has(RenovationPlacement.KEY) or not bool(RenovationPlacement.decode(data).get("ok", false)):
            return false
    var draft_path: String = path + SAVE_DRAFT_SUFFIX
    var pending_path: String = path + SAVE_PENDING_SUFFIX
    # A recognized but unreadable ownership snapshot must not be silently
    # replaced by a legacy save or removed as an ordinary invalid pending file.
    if _has_blocking_ownership_file(pending_path) or _has_blocking_ownership_file(path):
        push_warning("Shop save: incompatible ownership file retained")
        return false
    # Even when the newest primary/pending is readable, rotation must
    # never destroy a recognizable incompatible ownership backup.
    if _has_blocking_ownership_file(path + ".bak"):
        push_warning("Shop save: incompatible ownership backup retained")
        return false
    var draft: FileAccess = FileAccess.open(draft_path,FileAccess.WRITE)
    if draft == null:
        push_warning("Shop save: could not open unpublished draft")
        return false
    draft.store_string(JSON.stringify(data))
    draft.flush()
    var draft_error: Error = draft.get_error()
    draft.close()
    if draft_error != OK or _read_save_data(draft_path).is_empty():
        push_warning("Shop save: draft is incomplete or invalid")
        return false
    if qa_mode and qa_save_fault_stage=="before_publish":
        return false
    # Never truncate a previous committed pending save to prepare a newer
    # one. It must first be promoted, or the new transaction is refused.
    if FileAccess.file_exists(pending_path):
        if not _read_save_data(pending_path).is_empty():
            if not _promote_pending_save(path):
                return false
        elif DirAccess.remove_absolute(ProjectSettings.globalize_path(pending_path))!=OK:
            return false
    if FileAccess.file_exists(pending_path):
        return false
    if DirAccess.rename_absolute(ProjectSettings.globalize_path(draft_path),ProjectSettings.globalize_path(pending_path))!=OK:
        push_warning("Shop save: draft was not published")
        return false
    # COMMIT POINT: recovery already prefers this verified pending file.
    # A failed housekeeping rename must not trigger a live cash rollback.
    if not _promote_pending_save(path):
        push_warning("Shop save: committed pending state retained for recovery")
    return true

func _promote_pending_save(path: String) -> bool:
    if qa_mode and (path == SAVE_PATH or qa_save_fault_stage=="promote"):
        return false
    if RenovationPlacement.is_fixture_file(path) and (not qa_mode or path != RenovationPlacement.QA_PATH):
        return false
    var pending_path: String = path + SAVE_PENDING_SUFFIX
    # Promotion may be called independently of the writer. Recheck all
    # recognized ownership files before replacing either primary or backup.
    if _has_blocking_ownership_file(path) or _has_blocking_ownership_file(pending_path) or _has_blocking_ownership_file(path + ".bak"):
        push_warning("Shop save: incompatible ownership file retained during promotion")
        return false
    if _read_save_data(pending_path).is_empty():
        return false
    # Preserve a complete older primary before replacing it.
    if not _read_save_data(path).is_empty():
        var previous: String = FileAccess.get_file_as_string(path)
        var backup: FileAccess = FileAccess.open(path + ".bak", FileAccess.WRITE)
        if backup == null:
            push_warning("Shop save: could not write backup")
            return false
        backup.store_string(previous)
        backup.flush()
        var backup_error: Error = backup.get_error()
        backup.close()
        if backup_error != OK or _read_save_data(path + ".bak").is_empty():
            push_warning("Shop save: backup verification failed; original kept")
            return false
    var source_abs: String = ProjectSettings.globalize_path(pending_path)
    var target_abs: String = ProjectSettings.globalize_path(path)
    if DirAccess.rename_absolute(source_abs,target_abs)==OK:
        return true
    # Windows may require removing the destination before rename. Keep the
    # verified backup and the published pending data throughout this step.
    if FileAccess.file_exists(path):
        if _read_save_data(path + ".bak").is_empty():
            push_warning("Shop save: refusing unsafe replace without backup")
            return false
        if DirAccess.remove_absolute(target_abs)!=OK:
            return false
    return DirAccess.rename_absolute(source_abs,target_abs)==OK

func _read_save_json(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    # JSON.parse_string logs engine ERROR for deliberately corrupt saves.
    # Instance parsing returns ERR_PARSE_ERROR without turning safe recovery into a false engine failure.
    var parser: JSON = JSON.new()
    if parser.parse(FileAccess.get_file_as_string(path)) != OK:
        return {}
    var parsed: Variant = parser.data
    if not (parsed is Dictionary):
        return {}
    return parsed as Dictionary

# This narrowly scoped barrier distinguishes recognized incompatible
# ownership records from ordinary legacy corruption (existing recovery).
# Do not migrate a QA-only namespace into the live save path.
func _has_blocking_ownership_file(path: String) -> bool:
    var raw: Dictionary = _read_save_json(path)
    if raw.has(RenovationPlacement.KEY) or (RenovationPlacement.is_fixture_file(path) and not raw.is_empty()):
        return not qa_mode or not RenovationPlacement.is_fixture_file(path) or not raw.has(RenovationPlacement.KEY) or not _valid_save_core(raw)
    if raw.has(RenovationOwnership.QA_KEY):
        if path.begins_with(SAVE_PATH) or not qa_mode:
            return true
    if raw.has(RenovationOwnership.LIVE_KEY) or raw.has(RenovationOwnership.QA_KEY):
        return not _valid_save_core(raw)
    return false

func _read_save_data(path: String) -> Dictionary:
    var data: Dictionary = _read_save_json(path)
    if data.is_empty() or not _valid_save_core(data):
        return {}
    if data.has(RenovationPlacement.KEY) or RenovationPlacement.is_fixture_file(path):
        if not qa_mode or not RenovationPlacement.is_fixture_file(path) or not data.has(RenovationPlacement.KEY):
            return {}
    if data.has(RenovationOwnership.QA_KEY) and (not qa_mode or path.begins_with(SAVE_PATH)):
        return {}
    return data

# JSON syntax alone is insufficient: reject broken core values before selecting
# a recovery candidate or mutating live progress. Legacy nine-item arrays
# and existing range-clamping behaviour remain supported.
func _valid_save_number(value: Variant) -> bool:
    if not (value is int or value is float):
        return false
    return is_finite(float(value)) and absf(float(value)) <= 9007199254740991.0

func _valid_save_core(data: Dictionary) -> bool:
    if data.has(RenovationPlacement.KEY) and (not qa_mode or not bool(RenovationPlacement.decode(data).get("ok", false))):
        return false
    if data.has(RenovationOwnership.QA_KEY):
        if not qa_mode or not bool(RenovationOwnership.decode_payload(data).get("ok", false)):
            return false
    elif not bool(RenovationOwnership.decode_live_payload(data).get("ok", false)):
        return false
    if not (data.get("stock") is Array) or not (data.get("prices") is Array):
        return false
    var stored_count: int = (data["stock"] as Array).size()
    if stored_count != (data["prices"] as Array).size() or not (stored_count == SHELF_POINTS.size() or stored_count == PRODUCTS.size()):
        return false
    for key in ["stock", "prices"]:
        for value in data[key]:
            if not _valid_save_number(value):
                return false
    # Valid expanded saves can load independently of purchase permission.
    # An expanded tier requires the full current SKU schema.
    var reserve: Dictionary = BackroomCapacity.decode_reserve(data,PRODUCTS.size())
    if not bool(reserve.get("ok",false)):
        return false
    if int(reserve["level"])>BACKROOM_ACTIVE_LEVEL and stored_count!=PRODUCTS.size():
        return false
    for key in ["cash", "total_sales", "total_revenue", "total_wholesale", "day", "day_clock", "day_sales", "day_revenue", "day_cost", "carrying", "display_level"]:
        if data.has(key) and not _valid_save_number(data[key]):
            return false
    return true

func _select_valid_save_data(path: String) -> Dictionary:
    # Order matters: a validated .pending is the most recent crash-survivable
    # version. All paths must pass _read_save_data validation before use.
    if _has_blocking_ownership_file(path + SAVE_PENDING_SUFFIX):
        return {}
    var staged: Dictionary = _read_save_data(path + SAVE_PENDING_SUFFIX)
    if not staged.is_empty():
        recovered_save = true
        return staged
    if _has_blocking_ownership_file(path):
        return {}
    var primary: Dictionary = _read_save_data(path)
    if not primary.is_empty():
        return primary
    var backup: Dictionary = _read_save_data(path + ".bak")
    if not backup.is_empty():
        recovered_save = true
    return backup

func _resume_after_saved_day() -> bool:
    # A prior session may have saved the day's ledger before the player
    # dismissed the end-of-day report. Move to the next day exactly once.
    if daily_history.is_empty():
        return false
    var last_record: Dictionary = daily_history[daily_history.size() - 1]
    if int(last_record.get("day", -1)) != day:
        return false
    _advance_day()
    return true

func _load_game() -> bool:
    recovered_save = false
    return _apply_save_payload(_select_valid_save_data(SAVE_PATH))

func _apply_save_payload(data: Dictionary) -> bool:
    # DEV149 fixtures are only decoded by the isolated test harness.
    # Never silently discard placement records when restoring the live shop.
    if data.has(RenovationPlacement.KEY) or not _valid_save_core(data):
        return false
    var ownership: Dictionary = RenovationOwnership.decode_live_payload(data)
    if not bool(ownership.get("ok", false)):
        return false
    var decoded_reserve: Dictionary = BackroomCapacity.decode_reserve(data,PRODUCTS.size())
    var incoming_level: int = int(decoded_reserve["level"])
    var layout_changed: bool = incoming_level!=backroom_layout_level
    if layout_changed:
        # Build the validated incoming layout before replacing any business data.
        if not _set_backroom_layout_level(incoming_level,true):
            return false
    _discard_renovation_qa_quote()
    qa_renovation_budget_policy = {}
    backroom_persisted_level=incoming_level
    renovation_ownership_state = ownership["state"]
    renovation_ownership_present = not bool(ownership["legacy"])
    var stored_count: int = (data["stock"] as Array).size()
    notice_history.clear()
    notice_history_mode = false
    notice_history_index = 0
    last_status_message = ""
    var saved_notices: Variant = data.get("notice_history", [])
    if saved_notices is Array:
        for i in range(maxi(0, saved_notices.size() - 50), saved_notices.size()):
            if saved_notices[i] is String and not str(saved_notices[i]).is_empty():
                notice_history.append(str(saved_notices[i]).left(2000))
    if not notice_history.is_empty():
        last_status_message = notice_history.back()
    cash = maxi(0, int(data.get("cash",80)))
    total_sales = maxi(0,int(data.get("total_sales",0)))
    total_revenue = maxi(0,int(data.get("total_revenue",0)))
    total_wholesale = maxi(0,int(data.get("total_wholesale",0)))
    day = maxi(1,int(data.get("day",1)))
    day_clock = clampf(float(data.get("day_clock",0.0)),0.0,DAY_SECONDS - 1.0)
    day_revenue = maxi(0,int(data.get("day_revenue",0)))
    day_cost = maxi(0,int(data.get("day_cost",0)))
    day_sales = maxi(0,int(data.get("day_sales",0)))
    day_visitors = maxi(0,int(data.get("day_visitors",0)))
    total_visitors = maxi(0,int(data.get("total_visitors",0)))
    day_no_stock = maxi(0,int(data.get("day_no_stock",0)))
    day_over_budget = maxi(0,int(data.get("day_over_budget",0)))
    day_unserved_at_close = maxi(0,int(data.get("day_unserved_at_close",0)))
    total_goal_rewards = maxi(0,int(data.get("total_goal_rewards",0)))
    day_goal_awarded = bool(data.get("day_goal_awarded",false))
    display_level = clampi(int(data.get("display_level",0)),0,DISPLAY_LEVEL_PRICES.size())
    retail_raised_slots.clear()
    decoration_preview_active=false
    interior_wall_index=0
    interior_floor_index=0
    interior_accessory_index=0
    var saved_accessory: Variant=data.get("interior_accessory_index",0)
    if _valid_save_number(saved_accessory) and float(saved_accessory)==floorf(float(saved_accessory)) and float(saved_accessory)>=0.0 and float(saved_accessory)<float(ACCESSORY_NAMES.size()):
        interior_accessory_index=int(saved_accessory)
    var saved_wall: Variant=data.get("interior_wall_index",0)
    var saved_floor: Variant=data.get("interior_floor_index",0)
    if _valid_save_number(saved_wall) and float(saved_wall)==floorf(float(saved_wall)) and float(saved_wall)>=0.0 and float(saved_wall)<float(INTERIOR_WALL_NAMES.size()):
        interior_wall_index=int(saved_wall)
    if _valid_save_number(saved_floor) and float(saved_floor)==floorf(float(saved_floor)) and float(saved_floor)>=0.0 and float(saved_floor)<float(INTERIOR_FLOOR_NAMES.size()):
        interior_floor_index=int(saved_floor)
    var saved_finish: Variant = data.get("retail_finish_index",0)
    retail_finish_index=0
    if _valid_save_number(saved_finish) and float(saved_finish)==floorf(float(saved_finish)) and float(saved_finish)>=0.0 and float(saved_finish)<float(RETAIL_FINISH_NAMES.size()):
        retail_finish_index=int(saved_finish)
    retail_local_finishes.resize(SHELF_POINTS.size())
    retail_local_finishes.fill(-1)
    retail_finish_target=0
    var saved_local: Variant = data.get("retail_local_finishes",[])
    # Accept the nine-fixture schema and an eight-entry legacy payload.
    # Missing final entries follow the shop finish rather than losing all overrides.
    if saved_local is Array and saved_local.size() in [8,SHELF_POINTS.size()]:
        for i in range(saved_local.size()):
            var entry: Variant = saved_local[i]
            if _valid_save_number(entry) and float(entry)==floorf(float(entry)) and float(entry)>=-1.0 and float(entry)<=2.0:
                retail_local_finishes[i]=int(entry)
    retail_divided_slots.clear()
    var saved_dividers: Variant = data.get("retail_divided_slots",[])
    if saved_dividers is Array:
        for entry in saved_dividers:
            if _valid_save_number(entry) and float(entry)==floorf(float(entry)) and float(entry)>=0.0 and float(entry)<float(SHELF_POINTS.size()) and int(entry) not in retail_divided_slots:
                retail_divided_slots.append(int(entry))
        retail_divided_slots.sort()
    showroom_layout_index=0
    var saved_showroom: Variant = data.get("showroom_layout_index",0)
    if _valid_save_number(saved_showroom) and float(saved_showroom)==floorf(float(saved_showroom)) and float(saved_showroom)>=0.0 and float(saved_showroom)<float(SHOWROOM_LAYOUT_NAMES.size()):
        showroom_layout_index=int(saved_showroom)
    var saved_layout: Variant = data.get("retail_raised_slots",[])
    if saved_layout is Array:
        for value in saved_layout:
            if _valid_save_number(value) and float(value)==floorf(float(value)) and int(value) in [2,5,6,8] and int(value) not in retail_raised_slots:
                retail_raised_slots.append(int(value))
        retail_raised_slots.sort()
    carrying = clampi(int(data.get("carrying",-1)),-1,PRODUCTS.size()-1)
    sold_milestone = bool(data.get("milestone",false))
    community_finale_seen = bool(data.get("community_finale_seen",false))
    # Legacy saves are already ongoing games, so their tutorial is optional.
    tutorial_active = bool(data.get("tutorial_active",false))
    tutorial_step = clampi(int(data.get("tutorial_step",TUTORIAL_ACTIONS.size())),0,TUTORIAL_ACTIONS.size())
    if tutorial_step >= TUTORIAL_ACTIONS.size():
        tutorial_active = false
    last_keepsake_index = clampi(int(data.get("last_keepsake_index", -1)), -1, PRODUCTS.size() - 1)
    last_keepsake_featured = bool(data.get("last_keepsake_featured", false))
    discovered_keepsakes.clear()
    var saved_keepsakes: Variant = data.get("discovered_keepsakes", [])
    if saved_keepsakes is Array:
        for entry in saved_keepsakes:
            var item: int = int(entry)
            if item >= 0 and item < PRODUCTS.size() and not item in discovered_keepsakes:
                discovered_keepsakes.append(item)
    if last_keepsake_index >= 0 and not last_keepsake_index in discovered_keepsakes:
        discovered_keepsakes.append(last_keepsake_index)
    day_consignment_paid = maxi(0,int(data.get("day_consignment_paid",0)))
    day_hot_sales = maxi(0,int(data.get("day_hot_sales",0)))
    resident_purchases_total = maxi(0,int(data.get("resident_purchases_total",0)))
    resident_purchase_spending = maxi(0,int(data.get("resident_purchase_spending",0)))
    day_event_id = str(data.get("day_event_id", "none"))
    if day_event_id != "none" and day_event_id not in DAY_EVENT_IDS:
        day_event_id = "none"
    last_day_event_id = str(data.get("last_day_event_id", "none"))
    if last_day_event_id != "none" and last_day_event_id not in DAY_EVENT_IDS:
        last_day_event_id = "none"
    last_day_event_day = mini(day, int(data.get("last_day_event_day", -100)))
    event_days_total = maxi(0,int(data.get("event_days_total", 0)))
    last_customer_appearance = clampi(int(data.get("last_customer_appearance", -1)),-1,5)
    customer_visit_counts = [0, 0, 0, 0, 0, 0]
    customer_last_purchase = [-1, -1, -1, -1, -1, -1]
    customer_purchase_counts = [0, 0, 0, 0, 0, 0]
    customer_last_purchase_helped = [false, false, false, false, false, false]
    var previous_purchases: Variant = data.get("customer_last_purchase", [])
    if previous_purchases is Array:
        for avatar in range(mini(customer_last_purchase.size(), (previous_purchases as Array).size())):
            customer_last_purchase[avatar] = clampi(int((previous_purchases as Array)[avatar]), -1, PRODUCTS.size() - 1)
            customer_purchase_counts[avatar] = 1 if customer_last_purchase[avatar] >= 0 else 0
    var purchase_counts: Variant = data.get("customer_purchase_counts", [])
    if purchase_counts is Array:
        for avatar in range(mini(customer_purchase_counts.size(), (purchase_counts as Array).size())):
            customer_purchase_counts[avatar] = clampi(int((purchase_counts as Array)[avatar]), customer_purchase_counts[avatar], 999999)
    var helped_purchases: Variant = data.get("customer_last_purchase_helped", [])
    if helped_purchases is Array:
        for avatar in range(mini(customer_last_purchase_helped.size(), helped_purchases.size())):
            # Missing or malformed legacy values must not invent memories.
            customer_last_purchase_helped[avatar] = customer_last_purchase[avatar] >= 0 and helped_purchases[avatar] is bool and helped_purchases[avatar] == true
    var loaded_visits: Variant = data.get("customer_visit_counts", [])
    if loaded_visits is Array:
        for avatar in range(mini(customer_visit_counts.size(), (loaded_visits as Array).size())):
            customer_visit_counts[avatar] = clampi(int((loaded_visits as Array)[avatar]), 0, 1000000)
    customer_favourite_categories = [-1, -1, -1, -1, -1, -1]
    var favourite_categories: Variant = data.get("customer_favourite_categories", [])
    if favourite_categories is Array:
        for avatar in range(mini(customer_favourite_categories.size(), (favourite_categories as Array).size())):
            customer_favourite_categories[avatar] = clampi(int((favourite_categories as Array)[avatar]), -1, CATEGORY_NAMES.size() - 1)
    day_bargain_offers = clampi(int(data.get("day_bargain_offers",0)),0,1)
    day_bargain_accepted = clampi(int(data.get("day_bargain_accepted",0)),0,day_bargain_offers)
    day_bargain_rejected = clampi(int(data.get("day_bargain_rejected",0)),0,day_bargain_offers)
    day_assisted_shoppers = maxi(0,int(data.get("day_assisted_shoppers",0)))
    total_assisted_shoppers = maxi(0,int(data.get("total_assisted_shoppers",0)))
    day_helped_sales = clampi(int(data.get("day_helped_sales",0)),0,day_sales)
    total_helped_sales = clampi(int(data.get("total_helped_sales",0)),0,total_sales)
    customer_helped_this_visit = false
    community_note_cursor = 0
    _refresh_community_notes()
    day_feedback = {"pleased":0,"missing":0,"expensive":0}
    day_product_demand.clear()
    day_product_demand=_decode_product_demand(data.get("day_product_demand",{}))
    var saved_feedback: Variant = data.get("day_feedback", {})
    if saved_feedback is Dictionary:
        for label in day_feedback.keys():
            day_feedback[label] = maxi(0,int((saved_feedback as Dictionary).get(label,0)))
    total_consignment_paid = maxi(0,int(data.get("total_consignment_paid",0)))
    daily_history.clear()
    var history_value: Variant = data.get("daily_history",[])
    if history_value is Array:
        for entry in history_value:
            if entry is Dictionary and daily_history.size() < LEDGER_MAX_DAYS:
                var restored_record: Dictionary=entry.duplicate(true)
                if restored_record.has("product_demand"):
                    restored_record["product_demand"]=_decode_product_demand(restored_record["product_demand"])
                daily_history.append(restored_record)
    stock.clear()
    consignment_stock.clear()
    backroom_stock.clear()
    desk_backroom_mode = false
    desk_backroom_preview = false
    desk_backroom_confirm_quote.clear()
    prices.clear()
    var saved_backroom: Array = decoded_reserve["stock"]
    for i in range(PRODUCTS.size()):
        backroom_stock.append(int(saved_backroom[i]))
        var old_quantity: int = int((data["stock"] as Array)[i]) if i < stored_count else 0
        stock.append(clampi(old_quantity, 0, SHELF_CAPACITY))
        var consigned: int = 0
        var saved_consignment: Variant = data.get("consignment_stock", [])
        if saved_consignment is Array and i < (saved_consignment as Array).size():
            consigned = clampi(int((saved_consignment as Array)[i]), 0, stock[i])
        consignment_stock.append(consigned)
        var existing_price: int = int((data["prices"] as Array)[i]) if i < stored_count else int(PRODUCTS[i]["base"])
        var loaded_price: int = clampi(existing_price,1,999)
        if consigned > 0:
            loaded_price = maxi(loaded_price, int(PRODUCTS[i]["cost"]) + 1)
        prices.append(loaded_price)
    # Restore daily quotas for v0.15.4 saves; older saves get the baseline
    # allocation once, then preserve consumption on subsequent saves.
    supplier_remaining.clear()
    var saved_supplier: Variant = data.get("supplier_remaining", [])
    for i in range(PRODUCTS.size()):
        var daily_quota: int = _daily_supplier_quota(i)
        var remaining: int = daily_quota
        if saved_supplier is Array and i < (saved_supplier as Array).size():
            remaining = clampi(int((saved_supplier as Array)[i]), 0, daily_quota)
        supplier_remaining.append(remaining)
    # v0.15.5 keeps one resident offer per day; missing keys from v0.15.4
    # receive an ordinary deterministic offer, while new saves retain the
    # accepted/declined decision and asking price.
    if data.has("resident_offer_index") and data.has("resident_offer_decided") and data.has("resident_offer_cost"):
        resident_offer_index = clampi(int(data.get("resident_offer_index", -1)), -1, PRODUCTS.size() - 1)
        resident_offer_cost = maxi(0, int(data.get("resident_offer_cost", 0)))
        resident_offer_decided = bool(data.get("resident_offer_decided", false))
        if day < 2 or (resident_offer_index >= 0 and resident_offer_cost <= 0):
            _roll_resident_offer()
    else:
        _roll_resident_offer()
    # A malformed imported save may contain 6 units in each of three
    # products sharing one shelf. Trim to the shared physical capacity.
    for slot in range(SHELF_POINTS.size()):
        var room: int = SHELF_CAPACITY
        for i in range(PRODUCTS.size()):
            if _product_shelf(i) != slot:
                continue
            stock[i] = mini(stock[i], room)
            consignment_stock[i] = mini(consignment_stock[i], stock[i])
            room -= stock[i]
    _restore_textile_variants(data.get("textile_stock_variants",{}))
    _restore_textile_transfer_variants(data.get("textile_reserve_variants",{}),data.get("held_textile_variant",-1))
    condition_shelf=_restore_condition_ledger(data.get("condition_shelf",{}),stock)
    condition_reserve=_restore_condition_ledger(data.get("condition_reserve",{}),backroom_stock)
    acquired_shelf=_restore_acquired_ledger(data.get("acquired_shelf",{}),stock)
    acquired_reserve=_restore_acquired_ledger(data.get("acquired_reserve",{}),backroom_stock)
    var saved_acquired: Variant=data.get("held_acquired_day",-1)
    held_acquired_day=int(saved_acquired) if carrying>=0 and _valid_acquired_day(saved_acquired) else -1
    held_condition=-1
    var saved_condition: Variant=data.get("held_condition",-1)
    if carrying>=0 and _valid_condition_record(saved_condition):
        held_condition=int(saved_condition)
    # Prefer separate audio preferences; v0.9 saves can still restore legacy values.
    if not FileAccess.file_exists(SETTINGS_PATH):
        music_volume = clampf(float(data.get("music_volume",0.5)),0.0,1.0)
        sfx_volume = clampf(float(data.get("sfx_volume",0.7)),0.0,1.0)
        master_volume = clampf(float(data.get("master_volume",0.75)),0.0,1.0)
    _apply_audio()
    if secondhand_events != null:
        secondhand_events.call("import_state", data.get("secondhand_events", {}), day, total_sales)
    # v0.12 and v0.13 can store a closed-day report immediately before
    # the user clicks CONTINUE. Resume safely into the following day instead
    # of closing the same date twice and awarding another report entry.
    if layout_changed or incoming_level>BACKROOM_ACTIVE_LEVEL or (qa_mode and qa_enable_backroom_upgrades):
        _refresh_backroom_room()
    if _resume_after_saved_day():
        _save_game()
    return true

func _save_audio_settings() -> void:
    if qa_mode:
        return
    var prefs: Dictionary = {"master":master_volume,"music":music_volume,"sfx":sfx_volume,"ui":ui_volume,"hover_sounds":hover_sounds,"voice":recorded_voice_volume,"font_mode":font_mode,"spoken_ui":spoken_ui,"narration_rate_index":narration_rate_index,"narration_pitch_index":narration_pitch_index,"narration_volume":narration_volume,"alternate_keys":alternate_keys,"replace_original_keys":replace_original_keys,"controller_profile":controller_profile,"large_text":large_text,"settings_zoom_200":settings_zoom_200,"desk_zoom_200":desk_zoom_200,"high_contrast":high_contrast,"reduced_motion":reduced_motion,"picture_guides":picture_guides,"compact_hud":compact_hud,"gentle_camera":gentle_camera,"soft_lighting":soft_lighting,"mouse_speed_mode":mouse_speed_mode,"relaxed_mode":relaxed_mode}
    var file: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
    if file != null:
        file.store_string(JSON.stringify(prefs))
        file.close()

func _hover_preference(prefs: Dictionary) -> bool:
    return prefs.get("hover_sounds", false) == true

func _load_audio_settings() -> void:
    if not FileAccess.file_exists(SETTINGS_PATH):
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
    if not (parsed is Dictionary):
        return
    var prefs: Dictionary = parsed
    master_volume = clampf(float(prefs.get("master",0.75)),0.0,1.0)
    music_volume = clampf(float(prefs.get("music",0.50)),0.0,1.0)
    recorded_voice_volume = clampf(float(prefs.get("voice",0.58)),0.0,1.0)
    font_mode = clampi(int(prefs.get("font_mode",1)),0,1)
    spoken_ui = bool(prefs.get("spoken_ui", false))
    narration_rate_index = clampi(int(prefs.get("narration_rate_index", 1)), 0, NARRATION_RATES.size() - 1)
    narration_pitch_index = clampi(int(prefs.get("narration_pitch_index", 1)), 0, NARRATION_PITCHES.size() - 1)
    narration_volume = clampf(float(prefs.get("narration_volume",1.0)),0.0,1.0)
    _restore_keyboard_preferences(prefs)
    controller_profile = PAD_PROFILE.restore(prefs.get("controller_profile",{}))
    sfx_volume = clampf(float(prefs.get("sfx",0.70)),0.0,1.0)
    # Existing saves retain their previous effects loudness/mute preference.
    ui_volume = clampf(float(prefs.get("ui",sfx_volume)),0.0,1.0)
    hover_sounds = _hover_preference(prefs)
    large_text = bool(prefs.get("large_text", false))
    settings_zoom_200 = bool(prefs.get("settings_zoom_200", false))
    desk_zoom_200 = bool(prefs.get("desk_zoom_200", false))
    high_contrast = bool(prefs.get("high_contrast", false))
    reduced_motion = bool(prefs.get("reduced_motion", false))
    picture_guides = bool(prefs.get("picture_guides", true))
    compact_hud = bool(prefs.get("compact_hud", false))
    relaxed_mode = bool(prefs.get("relaxed_mode", false))
    gentle_camera = bool(prefs.get("gentle_camera", true))
    soft_lighting = bool(prefs.get("soft_lighting", true))
    mouse_speed_mode = clampi(int(prefs.get("mouse_speed_mode", 1)), 0, LOOK_SPEED_MULTIPLIERS.size() - 1)
