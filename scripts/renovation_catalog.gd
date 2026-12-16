extends RefCounted
## DEV148: immutable-by-copy, read-only design catalogue.
## Decoration IDs are not merchandise SKUs or ownership records.
const ITEMS = [
    {"id":"DeskLamp","title":"Vintage desk lamp","category":"lighting","surface":"Tabletop","asset":"res://assets/expanded_v0153/lampSquareTable.glb","member":"Models/GLTF format/lampSquareTable.glb","sha256":"70ec9211af336b1ef3b4da32590b8737b4facf219348c22e6533a1e898cdb13d","palette":["b88b50","52473b"]},
    {"id":"DeskBooks","title":"Book collection","category":"tabletop","surface":"Tabletop","asset":"res://assets/models/books.glb","member":"Models/GLTF format/books.glb","sha256":"b8dc56e5d29f6fc1f4727fccb1b9642627fee9942c48060a00034e98df02701c","palette":[]},
    {"id":"EntryPlantStand","title":"Walnut side table","category":"furniture","surface":"Floor","asset":"res://assets/expanded_v0153/sideTable.glb","member":"Models/GLTF format/sideTable.glb","sha256":"8227810584f7d37582e4e9ec821c56f1dc54b99c88a8dc74242ea3b7402bc472","palette":["76563f","a18059"]},
    {"id":"EntryPlant","title":"Indoor potted plant","category":"greenery","surface":"Tabletop","asset":"res://assets/expanded_v0153/plantSmall2.glb","member":"Models/GLTF format/plantSmall2.glb","sha256":"d7c8ff42c66dd4f9238a73570549813d1ca6c5f6f661d7af9cb764c4fce314b9","palette":["9e6650","50775d"]},
    {"id":"ReadingFloorLamp","title":"Round floor lamp","category":"lighting","surface":"Floor","asset":"res://assets/expanded_v0153/lampRoundFloor.glb","member":"Models/GLTF format/lampRoundFloor.glb","sha256":"50fe1b5b588edf15bfa9cc880f71a02a4fda6036350b24733d0ef4de5cc5e908","palette":[]},
    {"id":"ReadingChair","title":"Rounded chair","category":"furniture","surface":"Floor","asset":"res://assets/expanded_v0153/chairRounded.glb","member":"Models/GLTF format/chairRounded.glb","sha256":"53f4933ec547179c499f04dbda1231cf44b83ec82c7f4ab981cdf680aee5c973","palette":[]},
    {"id":"KeepsakeBearDecor","title":"Teddy bear ornament","category":"tabletop","surface":"Tabletop","asset":"res://assets/expanded_v0153/bear.glb","member":"Models/GLTF format/bear.glb","sha256":"fd87c08f81dcd652b1f7f61afae9d1f040fa1322ac4ddda6f543ed423b954aed","palette":[]},
    {"id":"BotanicalTablePlant","title":"Leafy tabletop plant","category":"greenery","surface":"Tabletop","asset":"res://assets/models/plantSmall3.glb","member":"Models/GLTF format/plantSmall3.glb","sha256":"1aa38b1b22bd19fa4f9f3abd8c4cbf50da2d6fa721cf1f9aa4d80bb89b1bef94","palette":[]}
]
const PAGE_SIZE: int = 4
const CATEGORIES = ["all","lighting","furniture","tabletop","greenery"]

static func entries(category: String = "all") -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if not category in CATEGORIES:
        return result
    for item in ITEMS:
        if category != "all" and item["category"] != category:
            continue
        var entry: Dictionary = item.duplicate(true)
        entry["author"] = "Kenney"
        entry["license"] = "CC0 1.0"
        entry["source"] = "https://kenney.nl/assets/furniture-kit"
        entry["source_verification"] = "EXACT_ZIP_MEMBER_SHA256_MATCH"
        entry["purchasable"] = false
        result.append(entry)
    return result

static func lookup(id: String) -> Dictionary:
    for entry in entries():
        if entry["id"] == id:
            return entry
    return {}
