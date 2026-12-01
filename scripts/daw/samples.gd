class_name Samples
extends RefCounted
## LOOPR Sounds (docs/LOOPR_SOUNDS_MASTERPROMPT.md): the sample library. Built-in sounds are generated in code
## (no licences to clear); packs unlock categories. Your own recordings and imports live in `user://samples/`.
## The project keeps metadata per sample id ({key, name, src, dur, cleared}); a Sounds region points at that id.

const RATE := VoiceSynth.RATE
const DIR := "user://samples"

## key → {name, cat, pack ("" = free), fn}. `meme` marks sounds that cost points on a vocal bar (Freedom).
const BUILTIN := {
	"riser": {"name": "Riser", "cat": "Basics", "pack": "", "tags": ""},
	"impact": {"name": "Impact", "cat": "Basics", "pack": "", "tags": ""},
	"vinyl": {"name": "Vinyl crackle", "cat": "Basics", "pack": "", "tags": ""},
	"tape_stop": {"name": "Tape stop", "cat": "Basics", "pack": "", "tags": ""},
	"rev_cymbal": {"name": "Reverse cymbal", "cat": "Basics", "pack": "", "tags": ""},
	"airhorn": {"name": "Airhorn", "cat": "Meme", "pack": "sound_meme", "tags": "meme"},
	"sad_trombone": {"name": "Sad trombone", "cat": "Meme", "pack": "sound_meme", "tags": "meme"},
	"vine_boom": {"name": "Boom", "cat": "Meme", "pack": "sound_meme", "tags": "meme"},
	"dialup": {"name": "Dial-up", "cat": "Meme", "pack": "sound_meme", "tags": "meme"},
	"meow": {"name": "Cat", "cat": "Meme", "pack": "sound_meme", "tags": "meme"},
	"car_horn": {"name": "Car horn", "cat": "Meme", "pack": "sound_meme", "tags": "meme"},
	"siren": {"name": "Siren", "cat": "Street", "pack": "sound_street", "tags": "chaos"},
	"tram_bell": {"name": "Tram bell", "cat": "Street", "pack": "sound_street", "tags": ""},
	"rain": {"name": "Rain", "cat": "Street", "pack": "sound_street", "tags": ""},
	"crowd": {"name": "Crowd", "cat": "Street", "pack": "sound_street", "tags": ""},
	"doorbell": {"name": "Doorbell", "cat": "Street", "pack": "sound_street", "tags": ""},
}
const CATS := ["Basics", "Meme", "Street"]
const COMPRESSED := ["ogg", "mp3"]  # imports we play as they are
const IMPORT_EXT := ["wav", "ogg", "mp3"]
const MAX_IMPORT_BYTES := 25_000_000
const MAX_IMPORT_SECONDS := 120.0

static var _cache := {}  # key or "u<id>" → {buf, stream, peaks, dur}


static func keys() -> Array:
	return BUILTIN.keys()


static func unlocked(key: String, owned: Array) -> bool:
	var pack: String = BUILTIN.get(key, {}).get("pack", "")
	return pack == "" or pack in owned


static func is_meme(meta: Dictionary) -> bool:
	return str(meta.get("src", "")) == "builtin" and "meme" in str(BUILTIN.get(str(meta.get("key", "")), {}).get("tags", ""))


## Audio of a builtin key: {buf, stream, peaks, dur}.
static func builtin(key: String) -> Dictionary:
	if _cache.has(key):
		return _cache[key]
	var buf := _gen(key)
	var out := {"buf": buf, "stream": _wav(buf), "peaks": Takes.peaks(buf), "dur": float(buf.size()) / RATE}
	_cache[key] = out
	return out


## Audio of a project sample (meta = project.samples[id]); user samples come from user://samples.
static func audio(id: int, meta: Dictionary) -> Dictionary:
	if str(meta.get("src", "")) == "builtin":
		return builtin(str(meta.key))
	var ck := "u%d" % id
	if _cache.has(ck):
		return _cache[ck]
	var ext := str(meta.get("ext", "wav"))
	if ext in COMPRESSED:
		var cs := load_compressed("%s/%d.%s" % [DIR, id, ext])
		if cs == null:
			return {}
		var co := {"buf": PackedFloat32Array(), "stream": cs, "peaks": PackedFloat32Array(), "dur": cs.get_length()}
		_cache[ck] = co
		return co
	var buf := load_wav("%s/%d.wav" % [DIR, id])
	if buf.is_empty():
		return {}
	var out := {"buf": buf, "stream": _wav(buf), "peaks": Takes.peaks(buf), "dur": float(buf.size()) / RATE}
	_cache[ck] = out
	return out


## Peak level at a time (seconds), for the meters.
static func level_at(a: Dictionary, seconds: float) -> float:
	var pk: PackedFloat32Array = a.peaks
	var i := int(seconds * RATE / Takes.PEAK_HOP)
	return pk[i] if i >= 0 and i < pk.size() else 0.0


static func store(id: int, buf: PackedFloat32Array) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open("%s/%d.wav" % [DIR, id], FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(wav_bytes(buf))
	f.close()
	_cache.erase("u%d" % id)


## Keep an OGG/MP3 file as it is (no waveform): copied to user://samples/<id>.<ext>.
static func store_bytes(id: int, ext: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open("%s/%d.%s" % [DIR, id, ext], FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.close()
	_cache.erase("u%d" % id)
	return true


## An OGG or MP3 file as a stream (null = not understood).
static func load_compressed(path: String) -> AudioStream:
	if not FileAccess.file_exists(path):
		return null
	match path.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			var s := AudioStreamMP3.new()
			s.data = FileAccess.get_file_as_bytes(path)
			return s if s.get_length() > 0.0 else null
	return null


## What AudioEffectRecord captured (16-bit, mono or stereo, any rate) as mono floats at RATE.
static func from_recording(w: AudioStreamWAV) -> PackedFloat32Array:
	if w == null or w.format != AudioStreamWAV.FORMAT_16_BITS or w.data.size() < 4:
		return PackedFloat32Array()
	var ch := 2 if w.stereo else 1
	var frames := w.data.size() / (2 * ch)
	var mono := PackedFloat32Array()
	mono.resize(frames)
	for i in frames:
		var acc := 0.0
		for c in ch:
			acc += float(w.data.decode_s16((i * ch + c) * 2)) / 32768.0
		mono[i] = acc / ch
	return _resample(mono, w.mix_rate)


## Drop the first `seconds` (the latency between playing the beat and hearing yourself back).
static func trim_start(buf: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	var n := mini(int(seconds * RATE), buf.size())
	return buf.slice(n) if n > 0 else buf


static func peak(buf: PackedFloat32Array) -> float:
	var m := 0.0
	for v in buf:
		m = maxf(m, absf(v))
	return m


static func _wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	return VoiceSynth.to_wav(buf)


## 16-bit mono WAV file bytes at RATE.
static func wav_bytes(buf: PackedFloat32Array) -> PackedByteArray:
	var n := buf.size() * 2
	var b := PackedByteArray()
	b.append_array("RIFF".to_ascii_buffer())
	b.resize(8)
	b.encode_u32(4, 36 + n)
	b.append_array("WAVEfmt ".to_ascii_buffer())
	var h := PackedByteArray()
	h.resize(20)
	h.encode_u32(0, 16)
	h.encode_u16(4, 1)
	h.encode_u16(6, 1)
	h.encode_u32(8, RATE)
	h.encode_u32(12, RATE * 2)
	h.encode_u16(16, 2)
	h.encode_u16(18, 16)
	b.append_array(h)
	b.append_array("data".to_ascii_buffer())
	var sz := PackedByteArray()
	sz.resize(4)
	sz.encode_u32(0, n)
	b.append_array(sz)
	var d := PackedByteArray()
	d.resize(n)
	for i in buf.size():
		d.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	b.append_array(d)
	return b


## Read a PCM WAV (8/16/24/32-bit int, any rate, mono or stereo) as mono floats at RATE. Empty = not understood.
static func parse_wav(bytes: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if bytes.size() < 44 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return out
	var pos := 12
	var ch := 1
	var rate := RATE
	var bits := 16
	var fmt_ok := false
	while pos + 8 <= bytes.size():
		var id := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var sz := int(bytes.decode_u32(pos + 4))
		var body := pos + 8
		if id == "fmt ":
			fmt_ok = int(bytes.decode_u16(body)) == 1
			ch = maxi(int(bytes.decode_u16(body + 2)), 1)
			rate = int(bytes.decode_u32(body + 4))
			bits = int(bytes.decode_u16(body + 14))
		elif id == "data" and fmt_ok and bits in [8, 16, 24, 32] and rate > 0:
			var step := bits / 8
			var frames := mini(sz, bytes.size() - body) / (step * ch)
			var mono := PackedFloat32Array()
			mono.resize(frames)
			for i in frames:
				var acc := 0.0
				for c in ch:
					var o := body + (i * ch + c) * step
					match bits:
						8: acc += (float(bytes[o]) - 128.0) / 128.0
						16: acc += float(bytes.decode_s16(o)) / 32768.0
						24:
							var v := int(bytes[o]) | (int(bytes[o + 1]) << 8) | (int(bytes[o + 2]) << 16)
							if v >= 0x800000:
								v -= 0x1000000
							acc += float(v) / 8388608.0
						32: acc += float(bytes.decode_s32(o)) / 2147483648.0
				mono[i] = acc / ch
			return _resample(mono, rate)
		pos = body + sz + (sz & 1)
	return out


static func _resample(src: PackedFloat32Array, rate: int) -> PackedFloat32Array:
	if rate == RATE or src.is_empty():
		return src
	var n := int(float(src.size()) * RATE / rate)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var f := float(i) * rate / RATE
		var a := int(f)
		var b := mini(a + 1, src.size() - 1)
		out[i] = lerpf(src[a], src[b], f - a)
	return out


static func load_wav(path: String) -> PackedFloat32Array:
	if not FileAccess.file_exists(path):
		return PackedFloat32Array()
	return parse_wav(FileAccess.get_file_as_bytes(path))


# ---------- the built-in sounds ----------

static func _gen(key: String) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	match key:
		"riser": return _riser(rng)
		"impact": return _boom(0.9, 110.0, 38.0, 0.3, rng)
		"vine_boom": return _boom(1.1, 70.0, 32.0, 0.5, rng)
		"vinyl": return _vinyl(rng)
		"tape_stop": return _tape_stop()
		"rev_cymbal": return _rev_cymbal(rng)
		"airhorn": return _airhorn()
		"sad_trombone": return _trombone()
		"dialup": return _dialup(rng)
		"meow": return _meow()
		"car_horn": return _car_horn()
		"siren": return _siren()
		"tram_bell": return _bell()
		"rain": return _rain(rng)
		"crowd": return _crowd(rng)
		"doorbell": return _doorbell()
	return PackedFloat32Array()


static func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	return b


static func _tone(b: PackedFloat32Array, from: float, dur: float, hz: float, gain: float, saw := 0.0, decay := 3.0) -> void:
	var n := int(dur * RATE)
	var ph := 0.0
	for i in n:
		if from * RATE + i >= b.size():
			break
		var t := float(i) / RATE
		ph += hz / RATE
		var s := sin(TAU * ph) * (1.0 - saw) + (fposmod(ph, 1.0) * 2.0 - 1.0) * saw
		var env := minf(t * 80.0, 1.0) * exp(-t * decay)
		b[int(from * RATE) + i] += s * env * gain


static func _riser(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _buf(1.8)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / b.size()
		ph += lerpf(200.0, 1800.0, t * t) / RATE
		b[i] = (sin(TAU * ph) * 0.35 + rng.randf_range(-1.0, 1.0) * 0.25 * t) * t * 0.9
	return b


static func _boom(sec: float, hz0: float, hz1: float, noise: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _buf(sec)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += lerpf(hz0, hz1, minf(t * 4.0, 1.0)) / RATE
		b[i] = (sin(TAU * ph) * exp(-t * 3.2) + rng.randf_range(-1.0, 1.0) * noise * exp(-t * 28.0)) * 0.7
	return b


static func _vinyl(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _buf(2.0)
	var lp := 0.0
	for i in b.size():
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.15)
		b[i] = lp * 0.05
		if rng.randf() < 0.0012:
			b[i] += rng.randf_range(0.2, 0.6) * (1.0 if rng.randf() < 0.5 else -1.0)
	return b


static func _tape_stop() -> PackedFloat32Array:
	var b := _buf(1.2)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / b.size()
		var f := 330.0 * pow(1.0 - t, 2.0) + 20.0
		ph += f / RATE
		b[i] = (sin(TAU * ph) * 0.5 + (fposmod(ph, 1.0) * 2.0 - 1.0) * 0.2) * (1.0 - t)
	return b


static func _rev_cymbal(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _buf(1.5)
	var hp := 0.0
	for i in b.size():
		var t := float(i) / b.size()
		var n := rng.randf_range(-1.0, 1.0)
		b[i] = (n - hp) * 0.5 * pow(t, 3.0)
		hp = lerpf(hp, n, 0.3)
	return b


static func _airhorn() -> PackedFloat32Array:
	var b := _buf(1.1)
	for k in [0.0, 0.34, 0.68]:
		var len := 0.3 if k < 0.6 else 0.42
		for hz in [466.0, 587.0, 698.0]:
			var n := int(len * RATE)
			var ph := 0.0
			for i in n:
				var t := float(i) / RATE
				ph += hz * (1.0 + 0.012 * sin(t * 40.0)) / RATE
				var env := minf(t * 60.0, 1.0) * minf((len - t) * 40.0, 1.0)
				var idx := int(k * RATE) + i
				if idx < b.size():
					b[idx] += (fposmod(ph, 1.0) * 2.0 - 1.0) * env * 0.22
	return b


static func _trombone() -> PackedFloat32Array:
	var b := _buf(2.2)
	var notes := [233.0, 220.0, 207.0, 196.0]
	for i in 4:
		var len := 0.4 if i < 3 else 0.9
		var n := int(len * RATE)
		var ph := 0.0
		var lp := 0.0
		for j in n:
			var t := float(j) / RATE
			var hz: float = notes[i] * (1.0 - (0.06 * t / len if i == 3 else 0.0)) * (1.0 + 0.02 * sin(t * 30.0) * (t / len))
			ph += hz / RATE
			lp = lerpf(lp, fposmod(ph, 1.0) * 2.0 - 1.0, 0.22)
			var env := minf(t * 40.0, 1.0) * minf((len - t) * 12.0, 1.0)
			var idx := int(i * 0.42 * RATE) + j
			if idx < b.size():
				b[idx] += lp * env * 0.7
	return b


static func _dialup(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _buf(2.2)
	var ph := 0.0
	var seg := 0.0
	var hz := 1200.0
	for i in b.size():
		var t := float(i) / RATE
		if t >= seg:
			seg = t + rng.randf_range(0.04, 0.16)
			hz = [1100.0, 1300.0, 2100.0, 2250.0, 1650.0][rng.randi() % 5]
		ph += hz / RATE
		var hiss := rng.randf_range(-1.0, 1.0) * 0.12 * (1.0 if t > 1.2 else 0.3)
		b[i] = (sin(TAU * ph) * 0.35 + hiss) * minf(float(b.size() - i) / 2000.0, 1.0)
	return b


static func _meow() -> PackedFloat32Array:
	var b := _buf(0.7)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var u := t / 0.7
		var hz := 550.0 + 450.0 * sin(PI * minf(u * 1.3, 1.0)) - 120.0 * u
		ph += hz / RATE
		var env := sin(PI * u) * 0.8
		b[i] = (sin(TAU * ph) * 0.5 + sin(TAU * ph * 2.0) * 0.3 + sin(TAU * ph * 3.0) * 0.18) * env * 0.8
	return b


static func _car_horn() -> PackedFloat32Array:
	var b := _buf(0.9)
	for hz in [392.0, 494.0]:
		var ph := 0.0
		for i in int(0.8 * RATE):
			var t := float(i) / RATE
			ph += hz / RATE
			var sq := 1.0 if fposmod(ph, 1.0) < 0.5 else -1.0
			b[i] += sq * 0.22 * minf(t * 80.0, 1.0) * minf((0.8 - t) * 40.0, 1.0)
	return b


static func _siren() -> PackedFloat32Array:
	var b := _buf(2.4)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += (850.0 + 220.0 * sin(TAU * t / 0.8)) / RATE
		b[i] = (sin(TAU * ph) * 0.45 + sin(TAU * ph * 2.0) * 0.12) * minf(t * 20.0, 1.0) * minf((2.4 - t) * 8.0, 1.0)
	return b


static func _bell() -> PackedFloat32Array:
	var b := _buf(1.6)
	for k in [0.0, 0.5]:
		for h in [[1760.0, 0.4], [2349.0, 0.25], [3520.0, 0.12]]:
			_tone(b, k, 1.0, h[0], h[1], 0.0, 5.0)
	return b


static func _rain(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _buf(2.2)
	var lp := 0.0
	var lp2 := 0.0
	for i in b.size():
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.5)
		lp2 = lerpf(lp2, lp, 0.7)
		b[i] = (lp - lp2) * 0.9 * minf(float(b.size() - i) / 3000.0, 1.0) * minf(float(i) / 3000.0, 1.0)
	return b


static func _crowd(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _buf(2.2)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.09)
		var am := 0.6 + 0.4 * sin(TAU * 3.1 * t) * sin(TAU * 1.3 * t + 1.0)
		b[i] = lp * am * 0.9 * minf(float(b.size() - i) / 3000.0, 1.0) * minf(float(i) / 3000.0, 1.0)
	return b


static func _doorbell() -> PackedFloat32Array:
	var b := _buf(1.4)
	_tone(b, 0.0, 0.7, 659.0, 0.5, 0.0, 4.0)
	_tone(b, 0.45, 0.9, 523.0, 0.5, 0.0, 4.0)
	return b
