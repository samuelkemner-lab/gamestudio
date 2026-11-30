class_name MoodRig
extends SkeletonModifier3D
## Personality on top of the animation (docs/STAKES_MASTERPROMPT.md K3): a rapper's own idle (nodding, scrolling a
## phone, knitting, bouncing, swaying, revving, jumping) and a posture that follows the mood (sad = head down and
## slumped, angry = chin forward, hyped = chin up). Runs after the AnimationPlayer every frame, so it adds to the
## idle and walk clips instead of replacing them. Idles only play while the rapper stands still and isn't rapping.

const STYLES := ["nod", "phone", "knit", "bounce", "sway", "rev", "jump"]
## Posture per mood: [head pitch (+ = down), head roll, chest pitch (+ = slump), shoulders (+ = up)] in degrees.
const POSTURE := {
	"neutral": [0.0, 0.0, 0.0, 0.0], "happy": [-2.0, 5.0, -2.0, 0.0], "hyped": [-7.0, 0.0, -5.0, 2.0],
	"focus": [6.0, 0.0, 3.0, 0.0], "annoyed": [3.0, -6.0, 2.0, -1.0], "angry": [7.0, 0.0, -6.0, 4.0],
	"sad": [12.0, 3.0, 8.0, -5.0], "shock": [-6.0, 0.0, -4.0, 5.0],
}

## Rotations are given around MODEL axes at rest (X = their left, Y = up, Z = forward) and turned into each bone's
## own axis once (_local), so left and right arms bend the same way although their bone frames are mirrored.
const PITCH := Vector3.RIGHT  # + = top forward (look down, slump)
const ROLL := Vector3.BACK  # + = tilt the head to their right
const YAW := Vector3.UP
const RAISE := Vector3.LEFT  # + = arm/forearm swings forward and up

var npc: NPC
var style := ""
var _ids := {}
var _axes := {}
var _post := [0.0, 0.0, 0.0, 0.0]  # eased towards the mood's posture
var _last_t := 0.0
var body_y := 0.0  # bounce / jump: NPC moves the model by this
var body_yaw := 0.0
var _jump_t := -1.0


func setup(n: NPC, s: String) -> void:
	npc = n
	style = s
	var sk := get_skeleton()
	# the armature turns the skeleton (Blender: Z up, −Y forward) into the model: skeleton x, y, z → model x, z, −y
	var conv := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	for b in ["Neck", "Head", "Chest", "Shoulder.L", "Shoulder.R", "UpperArm.L", "UpperArm.R", "LowerArm.L", "LowerArm.R",
			"Wrist.L", "Wrist.R", "Abdomen"]:
		var i := sk.find_bone(b)
		_ids[b] = i
		if i >= 0:
			var bm: Basis = conv * sk.get_bone_global_rest(i).basis.orthonormalized()
			_axes[b] = bm.transposed()  # model axis → this bone's local axis


func _local(bone: String, model_axis: Vector3) -> Vector3:
	var inv: Basis = _axes.get(bone, Basis.IDENTITY)
	return (inv * model_axis).normalized()


## Standing around (not walking, not rapping, not dancing): the idle style plays.
func idling() -> bool:
	return npc != null and not npc.is_walking() and not npc._bob and npc._dance <= 0.0


## Turn a bone a bit more, around a model axis (or, with along = true, around the bone itself: a wrist twist).
func _rot(sk: Skeleton3D, bone: String, model_axis: Vector3, deg: float, along := false) -> void:
	var i: int = _ids.get(bone, -1)
	if i < 0 or absf(deg) < 0.01:
		return
	var a := Vector3.UP if along else _local(bone, model_axis)
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(a, deg_to_rad(deg)))


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or npc == null:
		return
	var t := npc._t
	var dt := clampf(t - _last_t, 0.0, 0.1)
	_last_t = t
	# posture: ease towards the mood
	var target: Array = POSTURE.get(npc.mood, POSTURE.neutral)
	for k in 4:
		_post[k] = lerpf(float(_post[k]), float(target[k]), minf(dt * 3.0, 1.0))
	_rot(sk, "Head", PITCH, _post[0])
	_rot(sk, "Head", ROLL, _post[1])
	_rot(sk, "Chest", PITCH, _post[2])
	_rot(sk, "Shoulder.L", Vector3.BACK, _post[3])
	_rot(sk, "Shoulder.R", Vector3.FORWARD, _post[3])
	body_y = 0.0
	body_yaw = 0.0
	if not idling():
		_jump_t = -1.0
		return
	match style:
		"nod":
			# slow, heavy nods on the one: real hip hop
			var beat := fposmod(t * 1.5, 1.0)
			_rot(sk, "Head", PITCH, 10.0 * pow(maxf(sin(beat * TAU), 0.0), 2.0))
			_rot(sk, "Chest", PITCH, 2.5 * maxf(sin(beat * TAU), 0.0))
		"phone":
			# head down into the phone, left forearm up, a sigh every few seconds
			_rot(sk, "Head", PITCH, 9.0)
			_rot(sk, "Neck", PITCH, 5.0)
			_rot(sk, "UpperArm.L", YAW, -40.0)  # turn the upper arm in: the bent forearm comes across the chest
			_rot(sk, "UpperArm.L", RAISE, 8.0)
			_rot(sk, "LowerArm.L", RAISE, 100.0)
			_rot(sk, "Wrist.L", YAW, 5.0 * sin(t * 1.3), true)
			var sigh := pow(maxf(sin(t * 0.8), 0.0), 6.0)
			_rot(sk, "Shoulder.L", Vector3.BACK, 8.0 * sigh)
			_rot(sk, "Shoulder.R", Vector3.FORWARD, 8.0 * sigh)
		"knit":
			# both hands in front of the belly, needles going, head a little to the side
			_rot(sk, "UpperArm.L", YAW, -38.0)
			_rot(sk, "UpperArm.R", YAW, 38.0)
			_rot(sk, "UpperArm.L", RAISE, 10.0)
			_rot(sk, "UpperArm.R", RAISE, 10.0)
			_rot(sk, "LowerArm.L", RAISE, 70.0 + 6.0 * sin(t * 5.0))
			_rot(sk, "LowerArm.R", RAISE, 70.0 + 6.0 * sin(t * 5.0 + 1.6))
			_rot(sk, "Head", ROLL, 7.0)
			_rot(sk, "Head", PITCH, 9.0)
		"bounce":
			# light on the feet, chin up, shoulders rolling
			body_y = absf(sin(t * 4.2)) * 0.035
			_rot(sk, "Head", PITCH, -6.0 + 3.0 * sin(t * 8.4))
			_rot(sk, "Chest", YAW, 5.0 * sin(t * 2.1))
		"sway":
			# hips swaying to an afroswing groove, head along
			body_yaw = 0.12 * sin(t * 2.2)
			_rot(sk, "Abdomen", ROLL, 5.0 * sin(t * 2.2))
			_rot(sk, "Chest", ROLL, -6.0 * sin(t * 2.2))
			_rot(sk, "Head", ROLL, 4.0 * sin(t * 2.2 + 0.6))
		"rev":
			# revving an invisible throttle with the left hand, every few seconds
			var rev := pow(maxf(sin(t * 1.1), 0.0), 3.0)
			_rot(sk, "UpperArm.L", YAW, -25.0 * minf(rev * 3.0, 1.0))
			_rot(sk, "LowerArm.L", RAISE, 75.0 * minf(rev * 3.0, 1.0))
			_rot(sk, "Wrist.L", YAW, 40.0 * rev * (0.5 + 0.5 * sin(t * 18.0)), true)
			body_y = 0.015 * absf(sin(t * 3.3))
		"jump":
			# little jumps and a headbang between them
			if _jump_t < 0.0 and fposmod(t, 3.7) < dt:
				_jump_t = 0.0
			if _jump_t >= 0.0:
				_jump_t += dt
				var p := _jump_t / 0.45
				body_y = 0.16 * 4.0 * p * (1.0 - p) if p < 1.0 else 0.0
				if p >= 1.0:
					_jump_t = -1.0
			_rot(sk, "Head", PITCH, 14.0 * pow(maxf(sin(t * 6.0), 0.0), 3.0))
