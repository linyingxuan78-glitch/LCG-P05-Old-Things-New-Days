extends RefCounted
## Shared authored VFX palette and semantic categories.
## No nodes, timers, random state, input or economy dependencies.
const GOLD: Color = Color("e7c993")
const DUST: Color = Color("d5c1a1")
const PAPER: Color = Color("ddc9a4")
const SAGE: Color = Color("a9c6a5")
const ROSE: Color = Color("e2b7a7")
const CREAM: Color = Color("e8dfca")
const COMFORT: Color = Color.WHITE
const AMBIENT: Color = Color(0.91, 0.81, 0.64, 0.34)
const MILESTONE_GLOW: Color = Color(0.91, 0.70, 0.34, 0.42)
const BORDER_HIGHLIGHT: Color = Color(1.0, 0.92, 0.72, 1.0)

# Categories describe existing effects, not new gameplay triggers.
const FAMILIES: Dictionary = {
    "sweep": "achievement", "burst": "achievement", "gold": "achievement",
    "halo": "keepsake", "paper": "keepsake", "album_fade": "keepsake",
    "dust": "shop_activity", "shop_opening": "shop_activity",
    "confetti": "community",
    "border": "guidance", "press": "guidance", "notice_slide": "guidance",
    "report_reveal": "records", "ledger_bookmark": "records"
}

# Geometry-dependent effects retain their dedicated entry points.
const DIRECT_KINDS: Array[String] = ["sweep", "halo", "burst", "gold", "paper", "confetti", "album_fade", "report_reveal", "ledger_bookmark", "shop_opening"]

static func is_semantic(kind: String) -> bool:
    return FAMILIES.has(kind) and kind not in ["press", "border"]

static func family(kind: String) -> String:
    return str(FAMILIES.get(kind, ""))

static func accent_color(kind: String, comfort: bool) -> Color:
    if comfort:
        return COMFORT
    match kind:
        "dust":
            return DUST
        "paper":
            return PAPER
        _:
            return GOLD

static func community_color(index: int, comfort: bool) -> Color:
    if comfort:
        return COMFORT
    match posmod(index, 4):
        0:
            return GOLD
        1:
            return SAGE
        2:
            return ROSE
        _:
            return CREAM
