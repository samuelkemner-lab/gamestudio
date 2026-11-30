class_name VoiceSynth
extends RefCounted
## Placeholder voices (Animal Crossing-style babble), generated in code.
## Formant-shaped harmonics per vowel, so it sounds "vocal" without real recordings.

const RATE := 22050
const VOWELS := {
	"a": [800.0, 1200.0],
	"e": [500.0, 1900.0],
	"i": [320.0, 2300.0],
	"o": [500.0, 900.0],
	"u": [350.0, 800.0],
}


static func syllable(base_hz: float, vowel: String, length := 0.11, glide := 0.0) -> AudioStreamWAV:
	return to_wav(syllable_samples(base_hz, vowel, length, glide))


## One syllable as raw samples (peak 0.8), for offline mixing (vocal takes).
static func syllable_samples(base_hz: float, vowel: String, length := 0.11, glide := 0.0) -> PackedFloat32Array:
	var f: Array = VOWELS[vowel]
	var n := int(RATE * length)
	var phase := 0.0
	var peak := 0.0001
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / RATE
		var hz := base_hz * (1.0 + glide * t / length) * (1.0 + 0.02 * sin(t * 38.0))
		phase += hz / RATE
		var s := 0.0
		for k in range(1, 14):
			var fk := hz * k
			var w := exp(-pow((fk - f[0]) / 180.0, 2.0)) + 0.6 * exp(-pow((fk - f[1]) / 260.0, 2.0)) + 0.03
			s += sin(TAU * phase * k) * w
		var env := minf(t / 0.012, 1.0) * clampf((length - t) / 0.04, 0.0, 1.0)
		buf[i] = s * env
		peak = maxf(peak, absf(buf[i]))
	for i in n:
		buf[i] = buf[i] / peak * 0.8
	return buf


## A sung syllable that slides from `hz0` to `hz1` over the first `ramp` of its length (0 = starts on hz1: a hard snap).
## `vib` scales the natural wobble (PitchFix removes it, which is part of the robot sound).
static func syllable_pitched(vowel: String, hz0: float, hz1: float, ramp: float, length := 0.11, vib := 1.0) -> PackedFloat32Array:
	var f: Array = VOWELS[vowel]
	var n := int(RATE * length)
	var phase := 0.0
	var peak := 0.0001
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / RATE
		var k := 1.0 if ramp <= 0.0 else smoothstep(0.0, 1.0, clampf(t / (ramp * length), 0.0, 1.0))
		var hz := lerpf(hz0, hz1, k) * (1.0 + 0.02 * vib * sin(t * 38.0))
		phase += hz / RATE
		var s := 0.0
		for h in range(1, 14):
			var fk := hz * h
			var w := exp(-pow((fk - f[0]) / 180.0, 2.0)) + 0.6 * exp(-pow((fk - f[1]) / 260.0, 2.0)) + 0.03
			s += sin(TAU * phase * h) * w
		var env := minf(t / 0.012, 1.0) * clampf((length - t) / 0.04, 0.0, 1.0)
		buf[i] = s * env
		peak = maxf(peak, absf(buf[i]))
	for i in n:
		buf[i] = buf[i] / peak * 0.8
	return buf


## Float samples (-1..1) → a 16-bit mono stream.
static func to_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w


## A small bank of syllables for one voice.
static func bank(base_hz: float, length := 0.11) -> Array:
	var out := []
	var vowels := VOWELS.keys()
	for v in vowels:
		out.append(syllable(base_hz, v, length))
		out.append(syllable(base_hz * 1.12, v, length, -0.1))
	return out


## Low thump (neighbour banging on the wall / door knock).
static func thump() -> AudioStreamWAV:
	return to_wav(thump_samples())


static func thump_samples() -> PackedFloat32Array:
	var n := int(RATE * 0.25)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in n:
		var t := float(i) / RATE
		phase += (60.0 + 40.0 * exp(-t * 30.0)) / RATE
		buf[i] = clampf(sin(TAU * phase) * exp(-t * 16.0) + rng.randf_range(-1, 1) * exp(-t * 60.0) * 0.3, -1.0, 1.0) * 0.92
	return buf


## Metronome click: a short blip, higher on the one.
static func click(accent: bool) -> AudioStreamWAV:
	var n := int(RATE * 0.03)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var hz := 1760.0 if accent else 1175.0
	for i in n:
		var t := float(i) / RATE
		buf[i] = sin(TAU * hz * t) * exp(-t * 160.0) * 0.7
	return to_wav(buf)
