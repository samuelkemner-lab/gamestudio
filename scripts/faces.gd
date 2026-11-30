class_name Faces
extends RefCounted
## Drawn faces (docs/STAKES_MASTERPROMPT.md K1): eyes, brows and mouth as a Decal on the head bone, one texture per
## style and mood (assets/faces/<style>/<mood>.png, made by tools/make_faces.py). The modelled block eyes of the
## Quaternius heads are hidden (they get the skin material), so every person in the game has the same kind of face.

const MOODS := ["neutral", "happy", "hyped", "focus", "annoyed", "angry", "sad", "shock"]
const BLINKS := ["neutral", "annoyed", "angry", "sad"]  # the other moods have their eyes half shut or wide open
const STYLES := ["m", "f", "oma", "tear"]
const LAYER := 1 << 10  # render layer 11: only head meshes are on it, so the mic and the props never get a face
const PATH := "res://assets/faces/%s/%s.png"
## Head-mesh surfaces that are the modelled eyes and brows.
const HIDE := {
	"casual_male": ["Eyebrows", "Eye"], "worker_male": ["Eyebrows", "Eye"], "hoodie_male": ["Eyebrows", "Eye"],
	"punk_male": ["Eyebrows", "Eye"], "business_male": ["Eyebrows", "Eye"],
	"punk_female": ["Brown"], "suit_female": ["Brown"], "casual_female": ["Brown"], "worker_female": ["Brown"],
}
const FEMALE := ["punk_female", "suit_female", "casual_female", "worker_female"]
## Decal in head-bone space (+Y up the neck, +Z out of the face): [centre, size (x = width, y = depth, z = height)].
const FIT := {
	"default": [Vector3(0, 0.072, 0.1), Vector3(0.2, 0.12, 0.2)],
}

static var _cache := {}


static func has_face(model: String) -> bool:
	return HIDE.has(model)


## The rapper's own face style, else one that fits the body.
static func style_for(d: Dictionary) -> String:
	var f: Dictionary = d.get("face", {})
	if f.has("style"):
		return str(f.style)
	return "f" if str(d.get("model", "")) in FEMALE else "m"


static func base_for(d: Dictionary) -> String:
	var f: Dictionary = d.get("face", {})
	return str(f.get("base", "neutral"))


static func can_blink(mood: String) -> bool:
	return mood in BLINKS


## "talk" = mouth open (the lip flap while they talk or rap), "blink" = eyes shut.
static func texture(style: String, mood: String, variant := "") -> Texture2D:
	var key := mood + ("_" + variant if variant != "" else "")
	if variant == "blink" and not can_blink(mood):
		key = mood
	var id := style + "/" + key
	if not _cache.has(id):
		_cache[id] = load(PATH % [style, key])
	return _cache[id]


static func fit(model: String) -> Array:
	return FIT.get(model, FIT["default"])
