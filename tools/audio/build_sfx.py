"""Builds the game's sound library from downloaded CC0 / CC-BY packs.

Usage:  python tools/audio/build_sfx.py <source_dir>
        python tools/audio/build_sfx.py --meridian  (remix the existing WAVs only)
        python tools/audio/build_sfx.py --wildlife <preview_dir>  (requires ffmpeg)

<source_dir> holds the packs listed in SOURCES (download page in each entry),
extracted under the relative paths in BASE. Kenney packs unzip into
kenney/<slug>/; OpenGameArt files go in oga/<page-slug>/, with zips extracted to
<zip-name>_x/; the firearm library's "Prepared SFX Library.zip" (linked from its
OpenGameArt page) unzips into firearm/x/. The script writes:
  assets/audio/<category>/<cue>_<n>.(wav|ogg|mp3)   the clips
  data/sfx.json                                      cue -> files / gain / loop
  assets/audio/CREDITS.md                            one row per clip

WAV sources are trimmed, sliced, downmixed to mono, resampled to <= 48 kHz,
peak-normalised and faded. OGG/MP3 sources are copied unchanged.

All audio is recorded material by the credited authors; nothing is synthesised.
Allowed licenses: CC0 and CC-BY (attribution in CREDITS.md).
"""
import json
import os
import shutil
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_AUDIO = os.path.join(ROOT, "assets", "audio")
OUT_MANIFEST = os.path.join(ROOT, "data", "sfx.json")

OGA = "https://opengameart.org/content/"
KEN = "https://kenney.nl/assets/"
SOURCES = {
	"k_impact": ("Impact Sounds", "Kenney", "CC0", KEN + "impact-sounds"),
	"k_iface": ("Interface Sounds", "Kenney", "CC0", KEN + "interface-sounds"),
	"k_ui": ("UI Audio", "Kenney", "CC0", KEN + "ui-audio"),
	"k_rpg": ("RPG Audio", "Kenney", "CC0", KEN + "rpg-audio"),
	"k_scifi": ("Sci-Fi Sounds", "Kenney", "CC0", KEN + "sci-fi-sounds"),
	"k_digital": ("Digital Audio", "Kenney", "CC0", KEN + "digital-audio"),
	"firearm": ("The Free Firearm Sound Library (Prepared)", "Still North Media / freefirearmsfx team", "CC0", OGA + "the-free-firearm-sound-library"),
	"gun_reload": ("Gun reload sounds", "SpringySpringo", "CC0", OGA + "gun-reload-sounds"),
	"gun_reload_fx": ("Gun Reload Sound Effects", "bmaczero", "CC0", OGA + "gun-reload-sound-effects"),
	"handgun_reload": ("Handgun Reload Sound Effect", "zer0_sol", "CC0", OGA + "handgun-reload-sound-effect"),
	"shotgun_reload": ("Shotgun Reload Sound effects", "zer0_sol", "CC0", OGA + "shotgun-reload-sound-effects"),
	"creature1": ("80 CC0 creature SFX", "rubberduck", "CC0", OGA + "80-cc0-creature-sfx"),
	"creature2": ("80 CC0 creature SFX #2", "rubberduck", "CC0", OGA + "80-cc0-creture-sfx-2"),
	"zombies": ("Zombies Sound Pack", "artisticdude", "CC0", OGA + "zombies-sound-pack"),
	"zombie_noises": ("Zombie noises and moans", "ianzazz", "CC0", OGA + "zombie-noises-and-moans"),
	"zombiepack": ("ZombiePackSFX", "colodical", "CC-BY 3.0", OGA + "zombiepacksfx"),
	"horror": ("Horror Sound Effects Library", "Little Robot Sound Factory", "CC-BY 3.0", OGA + "horror-sound-effects-library"),
	"combat150": ("150 Combat Sound Effects", "untamedpixels", "CC0", OGA + "150-combat-sound-effects"),
	"swishes": ("Swishes Sound Pack", "artisticdude", "CC0", OGA + "swishes-sound-pack"),
	"heartbeat": ("Heartbeat sounds", "bart", "CC0", OGA + "heartbeat-sounds"),
	"grunts": ("grunts of male death and pain", "thebardofblasphemy", "CC0", OGA + "grunts-male-death-and-pain"),
	"npc_voice": ("Aggressive NPC sounds \"Hey\", \"I will kill you\"", "mujtaba-io", "CC0", OGA + "aggressive-npc-sounds-hey-i-will-kill-you"),
	"zipper": ("Zipper", "AntumDeluge", "CC0", OGA + "zipper"),
	"static": ("Frequency Static Sound Effects", "bretbernhoft", "CC0", OGA + "frequency-static-sound-effects"),
	"beep": ("Beep Tone Sound SFX", "qubodup", "CC0", OGA + "beep-tone-sound-sfx"),
	"wind_loop": ("Wind Whoosh Loop", "SketchMan3", "CC0", OGA + "wind-whoosh-loop"),
	"buzz": ("Electric Buzz", "themightyglider", "CC0", OGA + "electric-buzz"),
	"dungeon": ("Loopable Dungeon Ambience", "jaggedstone", "CC0", OGA + "loopable-dungeon-ambience"),
	"water": ("40 CC0 water / splash / slime SFX", "rubberduck", "CC0", OGA + "40-cc0-water-splash-slime-sfx"),
}

# Relative roots of each pack inside <source_dir>.
BASE = {
	"k_impact": "kenney/impact-sounds/Audio", "k_iface": "kenney/interface-sounds/Audio",
	"k_ui": "kenney/ui-audio/Audio", "k_rpg": "kenney/rpg-audio/Audio",
	"k_scifi": "kenney/sci-fi-sounds/Audio", "k_digital": "kenney/digital-audio/Audio",
	"firearm": "firearm/x/Prepared SFX Library",
	"gun_reload": "oga/gun-reload-sounds", "gun_reload_fx": "oga/gun-reload-sound-effects",
	"handgun_reload": "oga/handgun-reload-sound-effect",
	"shotgun_reload": "oga/shotgun-reload-sound-effects/shotgunsounds_x/ShotgunSounds",
	"creature1": "oga/80-cc0-creature-sfx/80-CC0-creature-SFX_0_x",
	"creature2": "oga/80-cc0-creture-sfx-2/80-CC0-creature-sfx-2_x",
	"zombies": "oga/zombies-sound-pack/zombies_x/zombies",
	"zombie_noises": "oga/zombie-noises-and-moans", "zombiepack": "oga/zombiepacksfx",
	"horror": "oga/horror-sound-effects-library/Horror Sound Library_x/Horror Sound Library/Wav",
	"combat150": "oga/150-combat-sound-effects/150gameeffectsounds_x/01_combat_melee",
	"swishes": "oga/swishes-sound-pack/swishes_x/swishes",
	"heartbeat": "oga/heartbeat-sounds", "grunts": "oga/grunts-male-death-and-pain",
	"npc_voice": "oga/aggressive-npc-sounds-hey-i-will-kill-you",
	"zipper": "oga/zipper", "static": "oga/frequency-static-sound-effects",
	"beep": "oga/beep-tone-sound-sfx", "wind_loop": "oga/wind-whoosh-loop",
	"buzz": "oga/electric-buzz", "dungeon": "oga/loopable-dungeon-ambience",
	"water": "oga/40-cc0-water-splash-slime-sfx/water-splash-slime-sfx_x",
}

def many(pack, pattern, items, **op):
	return [(pack, pattern % i, op) for i in items]

def shots(path, n, length):
	return [("firearm", path, {"shot": k, "len": length}) for k in range(n)]

# cue: (category, gain_db, loop, [ (pack, file, ops) ... ])
# ops for WAV: seg=[a,b] seconds, shot=k (k-th gunshot, len seconds), split=k
# (k-th non-silent segment, capped at max seconds), peak=dBFS target (default -1),
# extend=seconds (loops a steady recorded tone to that length).
RECIPES = {
	# ---- weapons
	"shot_pistol": ("weapons", 0.0, False, shots("1911/A_42P.wav", 2, 1.3) + shots("Walther PPQ/X_39P.wav", 3, 1.3)),
	"shot_smg": ("weapons", -1.0, False, shots("Carl Gustav M45/G_31P.wav", 3, 0.8) + shots("PPSh/P_30P.wav", 3, 0.8)),
	"shot_rifle": ("weapons", 0.0, False, shots("Tikka/W_29P.wav", 2, 2.0) + shots("Savage 10 .300 Blackout/T_27P.wav", 2, 2.0) + shots("Mosin Nagant/M_21P.wav", 2, 2.0)),
	"shot_carbine": ("weapons", 0.0, False, shots("AR-15/D_32P.wav", 2, 1.4) + shots("SKS/U_14P.wav", 3, 1.4)),
	"shot_ak": ("weapons", 0.0, False, shots("AK-47/C_28P.wav", 4, 1.3)),
	"shot_lmg": ("weapons", 0.0, False, shots("Arisaka/E_25P.wav", 2, 1.1) + shots("1917/B_24P.wav", 2, 1.1)),
	"shot_shotgun": ("weapons", 0.0, False, shots("Nova/O_21P.wav", 2, 2.0) + shots("Mossberg/N_30P.wav", 2, 2.0) + shots("CD/H_21P.wav", 2, 2.0)),
	"dry_fire": ("weapons", -4.0, False, [("k_rpg", "metalClick.ogg", {}), ("k_ui", "switch2.ogg", {}), ("k_ui", "switch3.ogg", {})]),
	"mag_out": ("weapons", 0.0, False, [("handgun_reload", "reload.wav", {"seg": [0.0, 0.5]}), ("gun_reload", "assaultriflereload1_0.wav", {"seg": [0.15, 0.95]})]),
	"mag_in": ("weapons", 0.0, False, [("handgun_reload", "reload.wav", {"seg": [0.5, 0.98]}), ("gun_reload", "assaultriflereload1_0.wav", {"seg": [0.95, 1.56]}), ("gun_reload_fx", "clipload1.wav", {})]),
	"bolt": ("weapons", 0.0, False, [("handgun_reload", "reload.wav", {"seg": [0.98, 1.59]}), ("gun_reload", "gunreload1.wav", {"seg": [1.15, 1.58]})]),
	"pump": ("weapons", 0.0, False, [("gun_reload", "shotguncock_0.wav", {}), ("shotgun_reload", "Rack.mp3", {})]),
	"shell_in": ("weapons", -2.0, False, [("gun_reload_fx", "singlebullet1.wav", {}), ("gun_reload_fx", "clipload2.wav", {})]),
	"weapon_raise": ("weapons", -6.0, False, [("k_rpg", "cloth2.ogg", {}), ("k_rpg", "cloth4.ogg", {}), ("k_rpg", "beltHandle1.ogg", {}), ("k_rpg", "beltHandle2.ogg", {})]),
	# ---- movement
	"step_concrete": ("steps", -4.0, False, many("k_impact", "footstep_concrete_%03d.ogg", range(5))),
	"step_grass": ("steps", -4.0, False, many("k_impact", "footstep_grass_%03d.ogg", range(5))),
	"step_wood": ("steps", -4.0, False, many("k_impact", "footstep_wood_%03d.ogg", range(5))),
	"step_metal": ("steps", -10.0, False, many("k_impact", "impactPlate_light_%03d.ogg", range(5))),
	"land": ("steps", -3.0, False, many("k_impact", "impactSoft_heavy_%03d.ogg", range(5))),
	# ---- water
	"step_water": ("steps", -9.0, False, many("water", "splash_%02d.ogg", [6, 9, 10, 15])),
	"swim_stroke": ("water", -6.0, False, many("water", "splash_%02d.ogg", [3, 5, 12, 14])),
	"splash": ("water", 0.0, False, many("water", "splash_%02d.ogg", [1, 7, 11])),
	"drown_bubbles": ("water", -2.0, False, many("water", "bubble_%02d.ogg", [1, 2, 3])),
	"underwater_loop": ("water", -4.0, True, [("water", "loop_bubbles_02.ogg", {})]),
	# ---- impacts
	"impact_concrete": ("impacts", -2.0, False, many("k_impact", "impactGeneric_light_%03d.ogg", range(5)) + many("combat150", "SmallImpact_%02d_s01.wav", range(1, 4))),
	"impact_metal": ("impacts", -4.0, False, many("k_impact", "impactMetal_light_%03d.ogg", range(5)) + many("k_impact", "impactMetal_medium_%03d.ogg", range(3))),
	"impact_wood": ("impacts", -2.0, False, many("k_impact", "impactWood_light_%03d.ogg", range(5)) + many("k_impact", "impactWood_medium_%03d.ogg", range(3))),
	"impact_flesh": ("impacts", -2.0, False, [("combat150", f, {}) for f in [
			"impact_punch_medium_000_48kHz_16bit_0.36s_bd322da3_s02.wav",
			"impact_punch_medium_001_48kHz_16bit_0.35s_bfeb7339_s02.wav",
			"impact_punch_medium_002_48kHz_16bit_0.42s_212c5895_s02.wav",
			"impact_punch_medium_003_48kHz_16bit_0.36s_a434f34d_s02.wav",
			"impact_punch_medium_004_48kHz_16bit_0.44s_0fa50bbe_s02.wav"]] + many("k_impact", "impactPunch_medium_%03d.ogg", range(3))),
	"impact_armor": ("impacts", -4.0, False, many("k_impact", "impactPlate_medium_%03d.ogg", range(5))),
	"ricochet": ("impacts", -6.0, False, many("k_impact", "impactTin_medium_%03d.ogg", range(5))),
	"hitmarker": ("ui", -2.0, False, many("k_iface", "tick_%03d.ogg", [2, 4])),
	"hitmarker_head": ("ui", -4.0, False, many("k_iface", "glass_%03d.ogg", range(1, 4))),
	"bullet_crack": ("impacts", -4.0, False, many("swishes", "swish-%d.wav", [12, 13])),
	"bullet_whiz": ("impacts", -6.0, False, many("swishes", "swish-%d.wav", [7, 9])),
	# ---- infected
	"stalker_click": ("infected", 0.0, False, many("creature1", "bug_%02d.ogg", range(1, 5)) + many("creature2", "bug_%02d.ogg", range(5, 8))),
	"stalker_hiss": ("infected", 0.0, False, many("creature1", "spit_%02d.ogg", range(1, 4)) + [("creature2", "breath_02.ogg", {})]),
	"stalker_lunge": ("infected", 0.0, False, many("creature2", "attack_%02d.ogg", [2, 3, 4]) + [("zombiepack", "zombieattacksfx_0.mp3", {})]),
	"runner_shriek": ("infected", 0.0, False, [("zombie_noises", "fastzombie1.ogg", {}), ("creature1", "scream_01.ogg", {}), ("creature1", "scream_02.ogg", {}), ("creature1", "howl.ogg", {})]),
	"runner_breath": ("infected", -3.0, False, [("creature1", "breath.ogg", {}), ("creature2", "breath_02.ogg", {}), ("zombie_noises", "zombienoise3.ogg", {})]),
	"runner_pain": ("infected", 0.0, False, many("creature1", "hurt_%02d.ogg", range(1, 6))),
	"brute_roar": ("infected", 0.0, False, many("creature1", "roar_%02d.ogg", [2]) + many("creature2", "roar_%02d.ogg", [4, 5, 6]) + many("creature2", "monster_%02d.ogg", [19, 20])),
	"brute_grunt": ("infected", 0.0, False, many("creature1", "grunt_%02d.ogg", range(1, 6)) + many("creature1", "troll_%02d.ogg", range(1, 4))),
	"brute_step": ("infected", 0.0, False, [("creature2", "stomp_01.ogg", {})] + many("k_impact", "impactPunch_heavy_%03d.ogg", range(4))),
	"brute_slam": ("infected", 0.0, False, [("combat150", f, {}) for f in [
		"impact_punch_heavy_000_48kHz_16bit_0.65s_8fb58ba7_s02.wav",
		"impact_punch_heavy_001_48kHz_16bit_0.54s_fb104b0a_s02.wav",
		"impact_punch_heavy_002_48kHz_16bit_0.46s_565485a1_s02.wav"]] + [("k_scifi", "lowFrequency_explosion_001.ogg", {})]),
	"infected_death": ("infected", 0.0, False, many("creature2", "die_%02d.ogg", range(1, 5)) + many("zombies", "zombie-%d.wav", [16, 17])),
	"scav_rush_bark": ("scavengers", -2.0, False, [("npc_voice", "hey_aggressive_mujtaba.wav", {"peak": -3.0})]),
	"swipe": ("infected", -2.0, False, many("swishes", "swish-%d.wav", range(1, 7))),
	# ---- world
	"door_open": ("world", -2.0, False, [("k_rpg", "doorOpen_1.ogg", {}), ("k_rpg", "doorOpen_2.ogg", {}), ("k_rpg", "creak1.ogg", {}), ("k_rpg", "creak2.ogg", {})]),
	"door_bash": ("world", 0.0, False, many("k_impact", "impactWood_heavy_%03d.ogg", range(5))),
	"rummage": ("world", -2.0, False, [("k_rpg", f, {}) for f in ["cloth1.ogg", "cloth3.ogg", "clothBelt.ogg", "clothBelt2.ogg", "bookFlip1.ogg", "handleSmallLeather.ogg"]]),
	"zip": ("world", -2.0, False, [("zipper", "zipper-1.wav", {})]),
	"pickup": ("world", -4.0, False, [("k_rpg", f, {}) for f in ["handleSmallLeather.ogg", "handleSmallLeather2.ogg", "dropLeather.ogg", "beltHandle2.ogg"]]),
	"radio_static": ("world", -10.0, False, [("static", "static4.wav", {"seg": [10.0, 10.8]}), ("static", "static6.wav", {"seg": [20.0, 20.8]}), ("static", "static2.wav", {"seg": [30.0, 30.8]})]),
	"power_on": ("world", 0.0, False, [("k_scifi", "lowFrequency_explosion_000.ogg", {})]),
	"relay_click": ("world", 0.0, False, [("k_rpg", "metalLatch.ogg", {}), ("k_rpg", "metalClick.ogg", {})]),
	"extract_beep": ("ui", -4.0, False, [("k_iface", "bong_001.ogg", {})]),
	"extract_done": ("ui", -2.0, False, [("k_digital", "threeTone1.ogg", {}), ("k_digital", "threeTone2.ogg", {})]),
	# ---- player body
	"bandage": ("player", -2.0, False, [("k_rpg", f, {}) for f in ["clothBelt.ogg", "clothBelt2.ogg", "cloth1.ogg"]]),
	"inject": ("player", -2.0, False, many("k_iface", "pluck_%03d.ogg", [1, 2])),
	"hurt": ("player", 0.0, False, [("grunts", "death pain grunts.wav", {"split": k, "peak": -3.0}) for k in range(6)]),
	"heartbeat": ("player", 0.0, False, [("heartbeat", "heartbeat_slow_0.wav", {"seg": [0.0, 0.85]})]),
	"cough": ("player", -2.0, False, many("creature1", "cough_%02d.ogg", range(1, 4))),
	"breath_heavy": ("player", 0.0, False, [("horror", "Breath Scared/Breath_Scared_%02d.wav" % i, {"peak": -4.0}) for i in [8, 10, 13, 15]]),
	"tinnitus": ("player", -6.0, False, [("beep", "beep.wav", {"seg": [0.015, 0.06], "extend": 3.0, "peak": -6.0})]),
	"sense_pulse": ("player", 0.0, False, [("k_digital", "lowDown.ogg", {})]),
	"helix_surge": ("player", 0.0, False, [("heartbeat", "heartbeat_fast_reverb.wav", {})]),
	# ---- ui
	"ui_click": ("ui", 0.0, False, many("k_iface", "click_%03d.ogg", range(1, 6))),
	"ui_hover": ("ui", -4.0, False, many("k_ui", "rollover%d.ogg", range(2, 6))),
	"ui_error": ("ui", 0.0, False, many("k_iface", "error_%03d.ogg", range(1, 5))),
	"ui_buy": ("ui", 0.0, False, many("k_iface", "confirmation_%03d.ogg", [1, 2]) + [("k_rpg", "handleCoins2.ogg", {})]),
	"ui_place": ("ui", 0.0, False, many("k_iface", "drop_%03d.ogg", range(1, 5))),
	# ---- ambience loops
	"wind_loop": ("ambience", 0.0, True, [("wind_loop", "wind woosh loop.ogg", {})]),
	"hum_loop": ("ambience", -4.0, True, [("k_scifi", "spaceEngineLow_000.ogg", {})]),
	"buzz_loop": ("ambience", -8.0, True, [("buzz", "buzz.ogg", {})]),
	"drone_loop": ("ambience", 0.0, True, [("dungeon", "dungeon_ambient_1.ogg", {})]),
}

# ------------------------------------------------------------------ WAV I/O

def read_wav(path):
	b = open(path, "rb").read()
	if b[:4] != b"RIFF" or b[8:12] != b"WAVE":
		raise ValueError("not a RIFF/WAVE file: " + path)
	i, fmt, data = 12, None, None
	while i + 8 <= len(b):
		cid = b[i:i + 4]
		sz = struct.unpack("<I", b[i + 4:i + 8])[0]
		body = b[i + 8:i + 8 + sz]
		if cid == b"fmt ":
			fmt = struct.unpack("<HHIIHH", body[:16])
			if fmt[0] == 0xFFFE and len(body) >= 26:
				fmt = (struct.unpack("<H", body[24:26])[0],) + fmt[1:]
		elif cid == b"data":
			data = body
		i += 8 + sz + (sz & 1)
	tag, ch, rate, _, _, bits = fmt
	if bits == 16:
		a = np.frombuffer(data[:len(data) // 2 * 2], "<i2").astype(np.float64) / 32768.0
	elif bits == 24:
		n = len(data) // 3
		u = np.frombuffer(data[:n * 3], np.uint8).reshape(-1, 3).astype(np.int32)
		v = u[:, 0] | (u[:, 1] << 8) | (u[:, 2] << 16)
		v = np.where(v >= 1 << 23, v - (1 << 24), v)
		a = v.astype(np.float64) / float(1 << 23)
	elif bits == 32 and tag == 3:
		a = np.frombuffer(data[:len(data) // 4 * 4], "<f4").astype(np.float64)
	elif bits == 32:
		a = np.frombuffer(data[:len(data) // 4 * 4], "<i4").astype(np.float64) / 2.0 ** 31
	elif bits == 8:
		a = (np.frombuffer(data, np.uint8).astype(np.float64) - 128.0) / 128.0
	else:
		raise ValueError("unsupported WAV: %d-bit tag %d" % (bits, tag))
	a = a[:len(a) // ch * ch].reshape(-1, ch)
	return a.mean(axis=1), rate

def write_wav(path, mono, rate):
	pcm = (np.clip(mono, -1.0, 1.0) * 32767.0).astype("<i2").tobytes()
	hdr = b"RIFF" + struct.pack("<I", 36 + len(pcm)) + b"WAVE"
	hdr += b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, rate, rate * 2, 2, 16)
	hdr += b"data" + struct.pack("<I", len(pcm))
	open(path, "wb").write(hdr + pcm)

# ------------------------------------------------------------------ processing

def lowpass_decimate(x, factor):
	# Windowed-sinc FIR at 0.45 of the new Nyquist, then keep every factor-th sample.
	taps = 127
	n = np.arange(taps) - (taps - 1) / 2
	cutoff = 0.45 / factor
	h = np.sinc(2 * cutoff * n) * np.blackman(taps)
	h /= h.sum()
	return np.convolve(x, h, mode="same")[::factor]

def find_shots(x, rate, thr=0.3, gap=1.0):
	env = np.abs(x)
	idx = np.where(env > thr * env.max())[0]
	out = []
	for k in idx:
		if not out or k - out[-1] > gap * rate:
			out.append(int(k))
	return out

def find_segments(x, rate, rel_db=-32.0, min_gap=0.18, min_len=0.25):
	win = int(rate * 0.01)
	n = len(x) // win
	rms = np.sqrt((x[:n * win].reshape(n, win) ** 2).mean(axis=1) + 1e-12)
	loud = 20 * np.log10(rms / rms.max()) > rel_db
	segs, start, quiet = [], None, 0
	for i, on in enumerate(loud):
		if on:
			if start is None:
				start = i
			quiet = 0
		elif start is not None:
			quiet += 1
			if quiet * 0.01 >= min_gap:
				end = i - quiet + 1
				if (end - start) * 0.01 >= min_len:
					segs.append(((start - 2) * win, (end + 4) * win))
				start, quiet = None, 0
	return [(max(a, 0), min(b, len(x))) for a, b in segs]

def fade(x, rate, fin=0.002, fout=0.01):
	a = min(int(fin * rate), len(x) // 2)
	b = min(int(fout * rate), len(x) // 2)
	if a > 0:
		x[:a] *= np.linspace(0.0, 1.0, a)
	if b > 0:
		x[-b:] *= np.linspace(1.0, 0.0, b) ** 2
	return x

def extend_tone(x, rate, seconds):
	# Repeats a steady recorded tone, cut at matching rising zero crossings.
	zc = np.where((x[:-1] < 0) & (x[1:] >= 0))[0]
	cycle = x[zc[0]:zc[-1]]
	reps = int(np.ceil(seconds * rate / len(cycle)))
	out = np.tile(cycle, reps)[:int(seconds * rate)]
	env = np.minimum(1.0, np.arange(len(out)) / (0.05 * rate))
	tail = int(2.2 * rate)
	env[-tail:] *= np.linspace(1.0, 0.0, tail) ** 1.5
	return out * env

def process_wav(src, ops):
	x, rate = read_wav(src)
	if rate > 48000:
		f = rate // 48000
		x = lowpass_decimate(x, f)
		rate //= f
	fout = 0.01
	if "shot" in ops:
		on = find_shots(x, rate)
		start = max(on[ops["shot"]] - int(0.004 * rate), 0)
		x = x[start:start + int(ops["len"] * rate)].copy()
		fout = ops["len"] * 0.55
	elif "split" in ops:
		a, b = find_segments(x, rate)[ops["split"]]
		x = x[a:min(b, a + int(ops.get("max", 0.9) * rate))].copy()
		fout = 0.12
	elif "seg" in ops:
		a, b = ops["seg"]
		x = x[int(a * rate):int(b * rate)].copy()
		fout = 0.03
	if "extend" in ops:
		x = extend_tone(x, rate, ops["extend"])
	else:
		x = fade(x, rate, 0.002, fout)
	peak = np.abs(x).max()
	if peak > 0:
		x *= 10 ** (ops.get("peak", -1.0) / 20.0) / peak
	return x, rate

# ------------------------------------------------------------------ build

def build_meridian():
	"""Premix the Meridian as one voice per shot, from the bank's CC0 recordings."""
	folder = Path(OUT_AUDIO, "weapons")
	rate = 48000
	t = np.arange(round(0.86 * rate)) / rate

	def layer(stem, speed=1.0, offset=0.0):
		x, sr = read_wav(str(folder / (stem + ".wav")))
		return np.interp(t * speed + offset, np.arange(len(x)) / sr, x, left=0, right=0)

	# Keep the pistol's quick attack above a short, lower carbine report.
	# Trim a quiet pair of latch clicks from the existing magazine recording.
	f = np.fft.rfftfreq(len(t), 1 / rate)
	crossover = 1 / (1 + (f / 490) ** 4)
	files, rows = [], []
	for i, (p, c, speed) in enumerate([(3, 1, .86), (4, 2, .89), (5, 1, .88), (4, 1, .85), (3, 2, .87)], 1):
		pistol, carbine = f"shot_pistol_{p}", f"shot_carbine_{c}"
		snap = np.fft.rfft(layer(pistol)) * (1 - crossover)
		body = np.fft.rfft(layer(carbine, speed)) * crossover
		mix = np.fft.irfft(snap + 1.35 * body)
		click = layer("mag_in_1", 1.08, .11)
		mix += .078 * click * np.interp(t, [.029, .038, .080, .103], [0, 1, 1, 0])
		mix = fade(mix, rate, .002, .35)
		mix *= 10 ** (-1.5 / 20) / np.abs(mix).max()
		name = f"shot_meridian_{i}.wav"
		write_wav(folder / name, mix, rate)
		files.append("res://assets/audio/weapons/" + name)
		rows.append(f"| weapons/{name} | {SOURCES['firearm'][0]} + {SOURCES['handgun_reload'][0]} | "
					f"Remix of {pistol}.wav, {carbine}.wav and mag_in_1.wav | CC0 |")

	manifest = Path(OUT_MANIFEST)
	bank = json.loads(manifest.read_text(encoding="utf8"))
	bank["shot_meridian"] = dict(files=files, gain_db=-1.5, loop=False)
	manifest.write_text(json.dumps(bank, indent=2) + "\n", encoding="utf8", newline="\n")
	credits = Path(OUT_AUDIO, "CREDITS.md")
	lines = [s for s in credits.read_text(encoding="utf8").splitlines() if not s.startswith("| weapons/shot_meridian_")]
	start = lines.index("|---|---|---|---|", lines.index("## Clip sources")) + 1
	lines[start:start] = rows
	credits.write_text("\n".join(lines) + "\n", encoding="utf8", newline="\n")
	print("Meridian audio:", len(files), "remixes")

def main():
	import whiteout
	import wildlife
	if sys.argv[1:] == ["--meridian"]:
		build_meridian()
		return
	if len(sys.argv) == 3 and sys.argv[1] == "--whiteout":
		whiteout.build(sys.argv[2], OUT_AUDIO, OUT_MANIFEST)
		return
	if len(sys.argv) == 3 and sys.argv[1] == "--wildlife":
		wildlife.build(sys.argv[2], OUT_AUDIO, OUT_MANIFEST)
		return
	if len(sys.argv) != 2:
		print(__doc__)
		sys.exit(1)
	src_root = sys.argv[1]
	extra_credits, extra_cues = whiteout.read_existing(OUT_AUDIO, OUT_MANIFEST) if os.path.isfile(OUT_MANIFEST) and os.path.isfile(os.path.join(OUT_AUDIO, "CREDITS.md")) else ("", {})
	if os.path.isdir(os.path.join(OUT_AUDIO, "wildlife")):
		wild_credits, wild_cues = wildlife.read_existing(OUT_AUDIO, OUT_MANIFEST)
		extra_credits = wild_credits + extra_credits
		extra_cues.update(wild_cues)
	if os.path.isdir(OUT_AUDIO):
		for d in os.listdir(OUT_AUDIO):
			if d in ("whiteout", "wildlife"):
				continue
			p = os.path.join(OUT_AUDIO, d)
			if os.path.isdir(p):
				shutil.rmtree(p)
	manifest, credits = {}, []
	for cue, (cat, gain, loop, items) in RECIPES.items():
		os.makedirs(os.path.join(OUT_AUDIO, cat), exist_ok=True)
		files = []
		for n, (pack, rel, ops) in enumerate(items, 1):
			src = os.path.join(src_root, BASE[pack], rel)
			ext = os.path.splitext(rel)[1].lower()
			name = "%s_%d%s" % (cue, n, ext)
			dst = os.path.join(OUT_AUDIO, cat, name)
			if ext == ".wav":
				x, rate = process_wav(src, ops)
				write_wav(dst, x, rate)
			else:
				shutil.copyfile(src, dst)
			res = "res://assets/audio/%s/%s" % (cat, name)
			files.append(res)
			credits.append((cat + "/" + name, pack, rel))
		manifest[cue] = {"files": files, "gain_db": gain, "loop": loop}
	manifest.update(extra_cues)
	with open(OUT_MANIFEST, "w", newline="\n") as f:
		json.dump(manifest, f, indent="\t")
		f.write("\n")
	write_credits(credits)
	if extra_credits:
		with open(os.path.join(OUT_AUDIO, "CREDITS.md"), "a", newline="\n", encoding="utf-8") as f:
			f.write(extra_credits)
	print("built %d cues, %d clips" % (len(manifest), len(credits)))
	build_meridian()

def write_credits(rows):
	used = sorted({p for _, p, _ in rows}, key=lambda p: (SOURCES[p][2] != "CC0", SOURCES[p][1].lower(), SOURCES[p][0]))
	lines = [
		"# Audio credits",
		"",
		"Every sound in Last Haul is a recording by the people below, used under CC0 or",
		"CC-BY. Clips were trimmed, downmixed and level-matched by",
		"`tools/audio/build_sfx.py`; nothing is synthesised.",
		"",
		"## Attribution required (CC-BY)",
		"",
	]
	for p in used:
		t, a, lic, url = SOURCES[p]
		if lic != "CC0":
			lines.append("- **%s** by %s, %s: %s" % (t, a, lic, url))
	lines += ["", "## Public domain (CC0)", ""]
	for p in used:
		t, a, lic, url = SOURCES[p]
		if lic == "CC0":
			lines.append("- **%s** by %s: %s" % (t, a, url))
	lines += ["", "## Clip sources", "", "| Clip | Source pack | Original file | License |", "|---|---|---|---|"]
	for clip, p, rel in rows:
		lines.append("| %s | %s | %s | %s |" % (clip, SOURCES[p][0], rel.replace("|", "/"), SOURCES[p][2]))
	with open(os.path.join(OUT_AUDIO, "CREDITS.md"), "w", newline="\n", encoding="utf-8") as f:
		f.write("\n".join(lines) + "\n")

if __name__ == "__main__":
	main()
