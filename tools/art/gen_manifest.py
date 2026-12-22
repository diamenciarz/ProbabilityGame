"""Writes docs/art/asset-manifest.md from the files on disk.

Run: python3 tools/art/gen_manifest.py
     python3 tools/art/gen_manifest.py --check
Lists every slice placeholder file with its type, size, pivot and the game event that uses it.
--check exits 1 when the file on disk would change, and does not write it.
"""
from __future__ import annotations

import re
import sys
import wave
from pathlib import Path

from svgkit import ROOT

HEROES = ["stoker", "kitchen_witch", "affineur", "bellringer", "lamplighter", "lockkeeper", "notary_of_the_deep",
          "scrap_shepherd", "the_half_drowned", "underwriter"]
ENEMIES = ["spawnling", "drowned_citizen", "lamprey", "choir_singer", "bell_jar_abbess", "dredger", "brinebloat", "toll_taker"]
BOSS_PHASES = ["old_gloam", "old_gloam_phase2", "old_gloam_phase3"]
SUMMONS = ["lamp", "tin_lamb", "rusted_lock_gate", "cheese_wheel"]
ANIM_EVENT = {
    "idle": "Default loop (4 fps)",
    "move": "Unit moves a hex or slides (8 fps loop)",
    "attack": "Hero plays an Arts or Calls card / enemy intent resolves (10 fps, once)",
    "hit": "Unit takes damage (10 fps, once; frame 0 is the white flash)",
    "down": "Hero downed / enemy dies (6 fps, once; hold the last frame)",
}
TEL_EVENT = {
    "aimed": "Aimed intent declared (Aimed orange, hatch fill; tether to the monster)",
    "marked": "Marked intent declared (Marked violet, rune sigil)",
    "summon": "Summon intent declared (Signal teal, dotted)",
    "ally_danger": "Hero aims a card whose area covers an ally (Hostile red double outline)",
}
SHAPE_ORIGIN = {}
TILE_EVENT = {
    "tile_floor_cobble": "Street hex",
    "tile_water_canal": "Canal hex",
    "tile_wall": "Wall or obstacle hex (blocks movement)",
    "tile_hazard_bile": "Hazard hex (bile ooze)",
    "highlight_hover": "Pointer or focus over a hex",
    "highlight_selected": "Selected hex or target",
    "highlight_reachable": "Hexes reachable by Step or the aimed card",
    "overlay_butter_trail": "Kitchen Witch butter trail laid on a hex",
    "overlay_butter_trail_melting": "Butter trail in its last Bell (melting); fade it out after",
}
VFX_EVENT = {
    "hit_spark": "Any hit lands (play at the target's centre)",
    "heal_pop": "Unit is healed",
    "status_puff": "Status applied; set modulate to the element colour",
    "death_puff": "Enemy dies (after the down animation starts)",
    "card_play_flash": "Hero plays a card (at the hero)",
    "damage_number": "Damage dealt; set Label.text, swap label_settings for element or boosted hits",
    "step_dust": "Step: hero leaves or lands on a hex",
    "dash_trail": "Dash movement; emit while moving, stop and free after lifetime",
    "teleport_blink_out": "Teleport: at the start hex",
    "teleport_blink_in": "Teleport: at the end hex",
    "swap_flash": "Swap: instance one at each of the two hexes",
    "butter_glide": "Ally glides along the butter trail; emit while gliding",
    "enemy_skid": "Enemy skids on butter; emit while sliding",
    "skid_collision": "Skidding enemy hits a unit, wall or edge",
}
SFX_EVENT = {
    "card_play": "Hero plays a card", "dice_roll": "Dice group rolled (older HUD)", "dice_tumble": "Dice tumble on the table, for a die without its own material sound (0.5 s)", "dice_land": "Rolled faces land in the Tray",
    "slot_draw_pop": "Hand slot unlocks and draws", "hit_light": "Hit of 1 to 4 damage", "hit_heavy": "Hit of 5 or more damage",
    "enemy_telegraph_warn": "Last 1 s before an intent resolves", "enemy_strike": "Enemy intent resolves",
    "hero_hurt": "Hero takes damage", "enemy_death": "Enemy dies", "bell_toll": "Every Bell (5 s)",
    "win_sting": "Fight won", "lose_sting": "Fight lost",
    "die_loaded_tick": "Witness or another Load Die card loads a die: pocket-watch tick with the gold flash and ring"
}
# Recorded Bell and dice variants (art guide section 37).
SFX_EVENT.update({f"bell_toll_{i:02d}": f"Every Bell in a fight: recorded church bell {i} of 4, picked at random, never twice in a row (Bell bus)" for i in range(1, 5)})
SFX_EVENT.update({f"dice_roll_{i:02d}": f"Dice group rolled: recorded roll {i} of 5, picked at random, never twice in a row" for i in range(1, 6)})


MOVE_EVENT = {
    "butter_glide": "Kitchen Witch, Butter Glide: butter splat where the trail is laid (the glide uses `vfx/butter_glide.tscn`)",
    "wick_jump": "Lamplighter, Wick Jump: flame vanish at the start hex",
    "wick_jump_flash": "Wick Jump: flame flash on each hex of the crossed line",
    "wick_jump_arrive": "Wick Jump: landing beside the lamp",
    "lock_swim": "Lockkeeper, Lock Swim: dive splash (canal); on the street use `vfx/step_dust.tscn`",
    "lock_swim_arrive": "Lock Swim: surface splash at the end hex",
    "substitution": "Notary, Substitution: ink swap, one at each of the two hexes",
    "carry_on_the_peal": "Bellringer, Carry on the Peal: chime ring at the feet (off the beat, 1 hex)",
    "carry_on_the_peal_beat": "Carry on the Peal on the beat (up to 3 hexes): gold ring and a wake",
    "steam_dash": "Stoker, Steam Dash: valve burst at the start hex",
    "steam_dash_trail": "Steam Dash: steam trail while dashing",
    "steam_dash_hit": "Steam Dash: scald on each unit passed through",
    "ride_the_wheel": "Affineur, Ride the Wheel: crumbs kicked up at the start",
    "ride_the_wheel_trail": "Ride the Wheel: crumb streak while riding",
    "ride_the_wheel_hit": "Ride the Wheel: the wheel strikes something",
    "shepherds_crook": "Scrap Shepherd, Shepherd's Crook: tin swap, one at each of the two hexes",
    "hedged_leap": "Underwriter, Hedged Leap: coin glint at take-off",
    "hedged_leap_arrive": "Hedged Leap: landing (on the target hex, or the neighbour the coin chose)",
    "drag_under": "Half-Drowned, Drag Under: sink into an ink swirl",
    "drag_under_arrive": "Drag Under: surface by the canal or the Proving unit",
}
MOVE_OVERLAY = {
    "move_path_hex": "Line Moves (Steam Dash, Butter Glide, Lock Swim, Ride the Wheel): each hex of the path; chevrons face east, rotate to the direction",
    "move_path_end": "Line Moves: the end hex",
    "move_hit_hex": "Hexes the Move will damage (Steam Dash, Wick Jump flash, Ride the Wheel); add `ally_danger_hex_outline.svg` on allies",
    "move_jump_target": "Jump Moves (Wick Jump, Hedged Leap, Drag Under): the chosen destination",
    "move_leap_scatter": "Hedged Leap: each neighbour the coin toss can slip her to",
    "move_lamp_anchor": "Wick Jump: lamps that can be jumped to",
    "move_swap_end": "Swap Moves (Substitution, Shepherd's Crook): both hexes",
    "move_swap_link": "Swap Moves: tileable link texture for a Line2D between the two hexes (texture_mode tile)",
    "move_reach_hex": "Step-like reach (Bellringer off the beat, Lock Swim on the street)",
    "move_reach_hex_beat": "Bellringer reach on the beat (1 s after a Bell)",
}
ICON_EVENT = {
    "guard_riposte": "Riposte guard over the monster (`RIPOSTE_RAISED` until the next Bell)",
    "guard_barnacle": "Barnacle guard over the monster; draw the shell value as a Label in the dark window",
    "guard_reflect": "While aiming at a guarded monster: beside the red reflected damage",
}
GUARD_EVENT = {
    "riposte_aura": "Ground aura under a monster in Riposte (hex centre)",
    "barnacle_aura": "Ground aura under a monster with a Barnacle shell (hex centre)",
    "riposte_raise": "`RIPOSTE_RAISED`: blades cross over the monster (origin at the feet)",
    "riposte_parry": "`PARRIED`: counter-flash; sparks fly towards -x, rotate to face the hitter",
    "barnacle_absorb": "`SHELL_ABSORBED`: chips and a reflected sting towards -x",
    "barnacle_break": "`SHELL_BROKEN`: the whole shell bursts",
}
HUD_EVENT = {
    "drawback_badge": "Corner badge on any card with a drawback",
    "drawback_self_hex": "While aiming: hexes where the drawback hurts you (e.g. a Recoil path into danger)",
    "drawback_ally_hex": "While aiming: allies the card or its drawback would hit",
}
SFX_SUB = {
    "moves": "Class Move resolves (one per Move; `carry_on_the_peal_beat` on the beat)",
    "guards/riposte_raise": "`RIPOSTE_RAISED`", "guards/riposte_parry": "`PARRIED`",
    "guards/barnacle_absorb": "`SHELL_ABSORBED`", "guards/barnacle_break": "`SHELL_BROKEN`",
}


def extra_rows() -> list[str]:
    L = []
    for p in sorted((ROOT / "assets/vfx/moves").glob("*.tscn")):
        L.append(f"| `res://assets/vfx/moves/{p.name}` | Scene (CPUParticles2D) | about 1× hex | origin | {MOVE_EVENT[p.stem]} |")
    for p in sorted((ROOT / "assets/sfx/moves").glob("*.wav")):
        L.append(f"| `res://assets/sfx/moves/{p.name}` | WAV, {wav_len(p)} | - | - | {SFX_SUB['moves']}: {p.stem.replace('_', ' ')} |")
    for p in sorted((ROOT / "assets/ui/telegraphs/moves").glob("*.svg")):
        piv = "hex centre (128, 148)" if svg_size(p) == "256 × 296" else "left edge, centre line"
        L.append(f"| `res://assets/ui/telegraphs/moves/{p.name}` | SVG | {svg_size(p)} | {piv} | {MOVE_OVERLAY[p.stem]} |")
    for stem, ev in ICON_EVENT.items():
        L.append(f"| `res://assets/ui/icons/{stem}.svg` | SVG | 64 × 64 | centre | {ev} |")
    for folder in ("guards",):
        for p in sorted((ROOT / f"assets/vfx/{folder}").glob("*")):
            if p.suffix == ".svg":
                L.append(f"| `res://assets/vfx/{folder}/{p.name}` | SVG | {svg_size(p)} | hex centre (128, 148) | {GUARD_EVENT[p.stem]} |")
            elif p.suffix == ".tscn":
                L.append(f"| `res://assets/vfx/{folder}/{p.name}` | Scene (CPUParticles2D) | about 1× hex | origin | {GUARD_EVENT[p.stem]} |")
    for folder in ("guards",):
        for p in sorted((ROOT / f"assets/sfx/{folder}").glob("*.wav")):
            L.append(f"| `res://assets/sfx/{folder}/{p.name}` | WAV, {wav_len(p)} | - | - | {SFX_SUB[f'{folder}/{p.stem}']} |")
    for p in sorted((ROOT / "assets/ui/hud").glob("drawback_*.svg")):
        kw = p.stem.removeprefix("drawback_icon_")
        ev = HUD_EVENT.get(p.stem, f"Keyword icon on the card frame and in the aiming preview: {kw.capitalize()}")
        L.append(f"| `res://assets/ui/hud/{p.name}` | SVG | {svg_size(p)} | centre | {ev} |")
    return L


GLOAM_TEL = {
    "toll_ring_outline": "Toll Ring (marked ring of 6): outline, with the safe centre's Bone ring", "toll_ring_fill": "Toll Ring: fill (grows 0 to 1 over the delay)",
    "toll_ring_safe_centre": "Toll Ring: the safe centre hex on its own (Bone ring, no hatch)",
    "clapper_swing_outline": "Clapper Swing (aimed line of 3, push 2): outline, tether and push arrows", "clapper_swing_fill": "Clapper Swing: fill",
    "boss_footprint": "Under Old Gloam: marks the one hex it stands on, since its sprite leans over the neighbours",
}
NIGHT1_VFX = {
    "bosses/old_gloam_phase2": "Old Gloam breaks into Cracked (65%): crack ring, bronze shards, verdigris, water rising",
    "bosses/old_gloam_phase3": "Old Gloam breaks into Last Peal (30%): hauled out of the water, surge and foam",
    "bosses/old_gloam_death": "Old Gloam dies: gold rings and bubbles as the bell sinks",
    "bosses/old_gloam_toll_ring": "Toll Ring resolves: sound ring over the 6 hexes",
    "bosses/old_gloam_clapper": "Clapper Swing or Clapper Snap resolves: bronze arc along +x, rotate to the line",
    "enemies/brinebloat_burst": "Brinebloat bursts (Proving 2 at spawn, or on death): ferment gas and brine over the adjacent hexes",
    "enemies/brinebloat_swell": "Brinebloat swells: soft ferment pulse",
    "enemies/toll_taker_strike": "Toll-Taker's line of 4 resolves: coins and a thrust along +x, rotate to the line",
    "feel/kill_fodder": "Fodder (threat 1) dies: brine droplets",
    "feel/kill_standard": "Threat 2+ monster dies: canal-water splash",
    "feel/kill_elite": "Elite or boss dies: ring of light and water over 3 hexes",
    "feel/citizen_saved": "Drowned Citizen or Toll-Taker dies: black water runs out and a faint figure walks home",
}
NIGHT1_SFX = {
    "bosses/old_gloam_clapper_swing": "Clapper Swing declared", "bosses/old_gloam_clapper_snap": "Clapper Snap declared",
    "bosses/old_gloam_toll_ring": "Toll Ring declared", "bosses/old_gloam_undertoll": "Undertoll (Slow flower) declared",
    "bosses/old_gloam_phase2": "Break into Cracked: an off-key toll", "bosses/old_gloam_phase3": "Break into Last Peal: water surge and fast tolls",
    "bosses/old_gloam_death": "Old Gloam dies: one in-tune toll and a rising chord",
    "enemies/brinebloat_spit": "Brinebloat's adjacent attack", "enemies/brinebloat_swell": "Brinebloat swells", "enemies/brinebloat_burst": "Brinebloat bursts",
    "enemies/toll_taker_strike": "Toll-Taker's line of 4 resolves", "enemies/toll_taker_coins": "Toll-Taker declares (coins rattle)",
    "feel/answer_stamp": "Answer: wax-seal stamp and two bright notes",
    "feel/turnabout": "Turnabout pop", "feel/doubles": "Doubles pop", "feel/jackpot": "Jackpot pop", "feel/overheat": "Overheat pop",
    "feel/tide_turned": "Tide turned: one bright city Bell stroke", "feel/drawback_paid": "A drawback is paid", "feel/drawback_free": "A drawback is free this time",
    "feel/card_reject": "A card press is rejected", "feel/kill_fodder": "Fodder dies", "feel/kill_elite": "Elite or boss dies",
    "feel/citizen_saved": "A citizen is saved", "feel/room_clear_chord": "Room clear: the city Bell's major chord", "feel/heartbeat": "Your hero is hit below 25% HP",
}


def night1_rows() -> list[str]:
    L = []
    d = "assets/sprites/enemies/old_gloam"
    for n in BOSS_PHASES:
        L.append(f"| `res://{d}/{n}_frames.tres` | SpriteFrames | 5 animations | feet (256, 380) | Old Gloam, phase {1 if n == 'old_gloam' else n[-1]} |")
        for anim, ev in ANIM_EVENT.items():
            for fr in sorted((ROOT / d).glob(f"{n}_{anim}_*.png")):
                k = fr.stem.rsplit("_", 1)[1]
                L.append(f"| `res://{d}/{fr.name}` | PNG, {anim} frame {k} | 512 × 592 | feet (256, 380) | {ev} |")
    for p in sorted((ROOT / "assets/ui/telegraphs/old_gloam").glob("*.svg")):
        piv = "hex centre (128, 148)" if svg_size(p) == "256 × 296" else "axial (0, 0), see note"
        L.append(f"| `res://assets/ui/telegraphs/old_gloam/{p.name}` | SVG | {svg_size(p)} | {piv} | {GLOAM_TEL[p.stem]} |")
    for i, ph in ((1, "Muffled"), (2, "Cracked"), (3, "Last Peal")):
        L.append(f"| `res://assets/ui/hud/boss_phase_icon_{i}.svg` | SVG | 48 × 48 | centre | Boss bar: phase {i}, {ph} |")
    L.append("| `res://assets/ui/hud/boss_hp_notch.svg` | SVG | 16 × 48 | centre | Boss bar: notch at each phase threshold (65%, 30%) |")
    L.append("| `res://assets/ui/icons/offscreen_arrow.svg` | SVG | 64 × 64 | centre, points +x | An intent covering your hero is off screen: arrow at the screen edge (check 8) |")
    for name, ev in NIGHT1_VFX.items():
        L.append(f"| `res://assets/vfx/{name}.tscn` | Scene (CPUParticles2D) | about 1 to 3 hexes | origin | {ev} |")
    for name, ev in NIGHT1_SFX.items():
        L.append(f"| `res://assets/sfx/{name}.wav` | WAV, {wav_len(ROOT / 'assets/sfx' / (name + '.wav'))} | - | - | {ev} |")
    return L


WIRING_VFX = {
    "enemies/brinebloat_bite": "`brinebloat_bite` resolves: gas puff along +x, turned down the line",
    "enemies/brinebloat_surface": "A Brinebloat add surfaces: gas bubbles break the water",
    "enemies/toll_taker_surface": "A Toll-Taker add surfaces: black water and coin glints",
    "bosses/old_gloam_rise": "Old Gloam on the board (phase Muffled): a dome of canal water and a bronze ring",
    "bosses/old_gloam_undertoll": "`gloam_undertoll` resolves: the canal heaves up through the flower",
    "bosses/old_gloam_toll_ring_peal": "`gloam_toll_ring_peal` resolves: two bright rings and notes",
}
WIRING_SFX = {
    "bosses/old_gloam_creak": "Old Gloam declares Clapper Swing or Toll Ring: a low groan", "bosses/old_gloam_rise": "Old Gloam on the board",
    "bosses/old_gloam_toll_ring_peal": "`gloam_toll_ring_peal` resolves", "enemies/brinebloat_surface": "A Brinebloat add surfaces",
}
MUSIC = {
    "ambience": "Bed for the whole night: canal water, wind, creaks and drips. Plays alone in a phase break and after the room clears",
    "night": "Night 1 loop: drone, plucked bass, clockwork ticks, soft brass, the witch voice, a tubular bell on each Bell downbeat",
    "boss": "On top of night while Old Gloam is up: toms, brass stabs, a cracked low bell on each Bell",
    "peal": "On top of boss in phase Last Peal: fast bell arpeggios and tremolo strings",
    "sting_cracked": "Phase break into Cracked", "sting_last_peal": "Phase break into Last Peal", "sting_defeated": "Old Gloam dies",
}


def ogg_len(p: Path) -> str:
    import subprocess
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(p)], capture_output=True, text=True).stdout
    return f"{float(out or 0):.1f} s"


def night1_wiring_rows() -> list[str]:
    L = []
    for p in sorted((ROOT / "assets/ui/telegraphs/night1").glob("*.svg")):
        iid = p.stem.removesuffix("_hex_outline")
        L.append(f"| `res://assets/ui/telegraphs/night1/{p.name}` | SVG | {svg_size(p)} | hex centre (128, 148) | `{iid}`: per-hex outline (the anchor outline plus a small mark naming the attack) |")
    for name, ev in WIRING_VFX.items():
        L.append(f"| `res://assets/vfx/{name}.tscn` | Scene (CPUParticles2D) | about 1 to 3 hexes | origin | {ev} |")
    for name, ev in WIRING_SFX.items():
        L.append(f"| `res://assets/sfx/{name}.wav` | WAV, {wav_len(ROOT / 'assets/sfx' / (name + '.wav'))} | - | - | {ev} |")
    for name, ev in MUSIC.items():
        L.append(f"| `res://assets/music/night1/{name}.ogg` | OGG Vorbis stereo, {ogg_len(ROOT / 'assets/music/night1' / (name + '.ogg'))} | - | - | {ev} |")
    L.append("| `res://data/art/night1_art.tres` | NightArt | - | - | The Night 1 art table (see Night 1 wiring) |")
    who = {"enemy": "a monster's push, pull or skid (Aimed orange, long dashes)", "player": "your card's preview (Signal teal, dots)",
           "ally_hit": "a path that ends on or bumps a hero (Hostile red, dash and tick)"}
    for v, label in who.items():
        L.append(f"| `res://assets/ui/telegraphs/paths/path_step_{v}.svg` | SVG | 256 × 64 | left end, centre line (0, 32); points +x | One hex step of {label}: rotate from one hex centre to the next, scale 0.5 |")
        L.append(f"| `res://assets/ui/telegraphs/paths/path_arrow_{v}.svg` | SVG | 96 × 96 | centre; points +x | Arrowhead on the path's final hex, turned to the last step |")
        L.append(f"| `res://assets/ui/telegraphs/paths/bump_{v}.svg` | SVG | 128 × 128 | centre | The path stops against a unit, wall or object: starburst on the shared edge; bump damage `+N` as a Label in the slot at (104, 22) |")
    L.append("| `res://assets/ui/telegraphs/paths/canal_splash.svg` | SVG | 160 × 160 | centre | The path ends in the canal: the unit climbs out (3 damage) |")
    L.append("| `res://assets/ui/telegraphs/paths/canal_drowned.svg` | SVG | 160 × 160 | centre | The path ends in the canal and the unit drowns (max HP 6 or less, not Canal-born) |")
    L.append("| `res://assets/ui/theme/path_overlay_theme.tres` | Theme | - | - | Path overlay colours and textures under the theme type `PathOverlay` (see the art guide, Push and skid paths) |")
    return L


STORY_PICTURES = [
    "Intro 1: Lockhaven at dusk from the bell tower, gas lamps coming on along the canals",
    "Intro 2: the great Bell in its tower, its keeper winding the clockwork",
    "Intro 3: night on a quay, the canal bulging, Spawnlings crawling up the steps",
    "Intro 4: the lock-toll collector in his booth, black water from his eyes, counting coins",
    "Intro 5: the empty bridge; the screen stands the party's class poses on it",
    "Boss approach: the Sunken Steps, a dark ring in the water and a bell beneath it",
    "Outro 1: the calm basin, the party pulling the bell-ringer out of the water",
    "Outro 2: the ringer in a blanket, pointing upriver to the brewery chimneys",
    "Outro 3: a second dark ring upriver, a hooded watcher on a rooftop",
]


def gloam_heart_rows() -> list[str]:
    import gen_gloam_heart as gh
    d = "assets/sprites/enemies/old_gloam"
    w, h = gh.CLAPPER_SIZE
    piv = f"hinge ({gh.CLAPPER_PIVOT[0]}, {gh.CLAPPER_PIVOT[1]})"
    ip = f"hinge ({gh.ICON_PIVOT[0]}, {gh.ICON_PIVOT[1]})"
    side = {"l": "left rim (+35°)", "r": "right rim (−35°)"}
    L = [f"| `res://{d}/clapper.png` | PNG | {w} × {h} | {piv} | The bell heart's clapper, rotated about the hinge by the Gloam Bell's swing; hangs straight down at 0° |"]
    for s_ in ("l", "r"):
        L.append(f"| `res://{d}/clapper_strike_{s_}.tres` | SpriteFrames, `default`, {gh.STRIKE_FRAMES} frames at {gh.STRIKE_FPS:g} fps, once | {w} × {h} | {piv} | Strike flash as the clapper hits the {side[s_]}; drawn unrotated, on the hinge |")
        for i in range(gh.STRIKE_FRAMES):
            L.append(f"| `res://{d}/clapper_strike_{s_}_{i}.png` | PNG, strike frame {i} | {w} × {h} | {piv} | Frame {i} of the {side[s_]} strike flash |")
    L.append(f"| `res://assets/ui/hud/gloam_clapper_icon.svg` | SVG | {gh.ICON} × {gh.ICON} | {ip} | Off-screen Gloam Bell icon beside the Bell bar: the bell outline |")
    L.append(f"| `res://assets/ui/hud/gloam_clapper_icon_clapper.svg` | SVG | {gh.ICON_CLAPPER[0]} × {gh.ICON_CLAPPER[1]} | hinge, top centre ({gh.ICON_CLAPPER[0] // 2}, 0) | Off-screen Gloam Bell icon: the clapper, hung at the outline's hinge and rotated like the heart's |")
    for name, ev in (("", "Each Gloam toll (the clapper hits the rim)"), ("_l", "The clapper hits the left rim"), ("_r", "The clapper hits the right rim")):
        n = f"bosses/old_gloam_clapper_strike{name}"
        L.append(f"| `res://assets/sfx/{n}.wav` | WAV, {wav_len(ROOT / 'assets/sfx' / (n + '.wav'))} | - | - | {ev}; the attack is at sample 0 |")
    return L


def gh():
    import gen_gloam_heart
    return gen_gloam_heart


def _pt(p: tuple) -> str:
    return f"({p[0]}, {p[1]})"


def _hinge(phase: int) -> str:
    from gen_sprites import heart_hinge_canvas
    x, y = heart_hinge_canvas(phase)
    return f"({x}, {y})"


GLOAM_HEART_SECTION = [
    "", "## The Gloam Bell", "",
    "Old Gloam's bell heart shows the Gloam Bell (art guide section 16.2). The `old_gloam` entry in `data/art/night1_art.tres` names every file: "
    "`clapper`, `clapper_strike_l`, `clapper_strike_r`, `clapper_strike_sfx` (with `_l` and `_r`), `gloam_icon` and `gloam_icon_clapper`, "
    f"plus `clapper_pivot` {_pt(gh().CLAPPER_PIVOT)}, `clapper_rim_degrees` (35) and `gloam_icon_pivot` {_pt(gh().ICON_PIVOT)}. Each phase entry carries `clapper_hinge`, the hinge pixel on that phase's "
    "512 × 592 frames: " + ", ".join(f"{_hinge(i)} {n}" for i, n in ((1, "Muffled"), (2, "Cracked"), (3, "Last Peal"))) + ". `NightArt.find_in(entry, key)` loads a file and follows `NightArt.FALLBACKS`: "
    "a missing left or right strike sound falls back to `clapper_strike_sfx`, then to `bosses/old_gloam_clapper_snap`. A missing image gives null and that piece is not drawn.",
    "",
    "| Piece | How to place it |", "|---|---|",
    "| Clapper | A child of the boss sprite, so it inherits the 0.5 scale, hung from the top centre of `clapper.png` (as `GloamClapperView` does). Its position is `clapper_hinge - Vector2(256, 380)` in the boss sprite's own pixels, from the current phase's entry. Rotation 0° hangs straight down. Godot turns clockwise for positive angles, so +35° puts the ball on the left rim and −35° on the right. Hide it during `down`; those frames have a clapper drawn in. |",
    "| Strike flash | `AnimatedSprite2D` placed exactly like the clapper but never rotated; play `clapper_strike_l` on a left-rim hit and `clapper_strike_r` on a right-rim hit (about 120 ms), then hide it. |",
    "| HUD icon | `gloam_clapper_icon.svg` fills the 48 × 48 icon; `gloam_clapper_icon_clapper.svg` (16 × 32) hangs from its top centre at `gloam_icon_pivot` and turns with the same angle as the heart's clapper. Shown only while Old Gloam is off your screen. |",
    "| Sound | Play `clapper_strike_sfx_l` or `_r` on each hit, starting on the frame the clapper reaches the rim. |",
]


def story_rows() -> list[str]:
    L = []
    for i, pic in enumerate(STORY_PICTURES, 1):
        L.append(f"| `res://assets/story/night1/panel_{i:02d}.png` | PNG, 256 colours | 1920 × 1080 | top left | {pic} |")
    for p in sorted((ROOT / "assets/sprites/classes").glob("*/pose.png")):
        cid = p.parent.name
        L.append(f"| `res://assets/sprites/classes/{cid}/pose.png` | PNG | 512 × 592 | feet (256, 464) | Showcase pose for the {cid.replace('_', ' ')}: class select and the intro bridge panel |")
    return L


def tabletop_rows() -> list[str]:
    import gen_tabletop as tt
    hud = ROOT / "assets/ui/hud"
    L = ["| `res://assets/ui/hud/table_surface.svg` | SVG (embedded painting) | 1920 × 320 | top left | Tabletop HUD strip under the hand; seamless left to right (tile or stretch) |"]
    for p in sorted(hud.glob("dice_tray*.svg")):
        grp = p.stem.removeprefix("dice_tray").lstrip("_")
        what = f"Tray for the {grp.replace('_', ' ')} dice group" if grp else "Plain tray for a group without its own"
        L.append(f"| `res://assets/ui/hud/{p.name}` | SVG | {svg_size(p)} | centre | {what} |")
    for die, cat in tt.CATEGORY.items():
        d = f"assets/ui/hud/dice/{cat}"
        name = die.replace("_", " ")
        L.append(f"| `res://{d}/frames.tres` | SpriteFrames | tumble (4 frames, 8 fps, once), landed | centre | The {name} rolling, then its body |")
        L.append(f"| `res://{d}/landed.png` | PNG | 160 × 160 | die centre (80, 80) | Painted {name} body with an empty face window |")
        for i in range(tt.TUMBLE_FRAMES):
            L.append(f"| `res://{d}/tumble_{i}.png` | PNG, tumble frame {i} | 160 × 160 | die centre (80, 80) | Roll, 0.5 s in all |")
        faces = sorted(p.stem for p in (ROOT / d).glob("*.svg"))
        L.append(f"| `res://{d}/<face>.svg` | SVG | 160 × 160 | centre | Landed {name} showing a face; faces: {', '.join(f'`{x}`' for x in faces)} |")
    for p in sorted((hud / "dice/faces").glob("*.svg")):
        L.append(f"| `res://assets/ui/hud/dice/faces/{p.name}` | SVG | {svg_size(p)} | centre, on the die centre | Face `{p.stem}` alone: Tray, or on `landed.png` |")
    for p in sorted((ROOT / "assets/sfx/dice").glob("*.wav")):
        mat, kind, v = p.stem.rsplit("_", 2)
        ev = "Roll starts: the tumble" if kind == "tumble" else "Face shows: the settle"
        L.append(f"| `res://assets/sfx/dice/{p.name}` | WAV, {wav_len(p)} | - | - | {mat.capitalize()} die, variant {v}: {ev} |")
    return L


TABLETOP_SECTION = [
    "", "## Tabletop HUD", "",
    "The bottom of the HUD is a table seen from above (art guide section 21). `AssetLookup.table_surface()` gives the strip and "
    "`AssetLookup.dice_face(category, label)` a landed die showing a face (category `d2` to `d12` from the die's face count). "
    "`dice_tray(group_id)` gives a group's tray, or the plain tray. `die_frames(category)` plays `tumble` (0.5 s) and then `landed`; "
    "`die_body` and `die_tumble(category, i)` give single painted frames and `face_icon(label)` a face alone (an element without an icon falls back to `essence`). "
    "Painted frames and face icons are 2×: draw at `DIE_ART_SCALE` with the face centred on the die. "
    "`dice_sound(category, kind, variant)` gives `tumble` or `land` for the category's material (`DICE_MATERIAL`), variant 1 to `DICE_SOUND_VARIANTS`, "
    "falling back to `sfx/dice_tumble.wav` or `dice_land.wav`. Every other lookup returns null for a missing file, and the HUD draws plain shapes and writes the face.",
]


def card_rows() -> list[str]:
    L = []
    for p in sorted((ROOT / "assets/ui/hud/cards").glob("frame_*.svg")):
        cid = p.stem.removeprefix("frame_")
        L.append(f"| `res://assets/ui/hud/cards/{p.name}` | SVG | {svg_size(p)} | top left | Card frame for the {cid.replace('_', ' ')}; art window open, slots in `AssetLookup.CARD_SLOTS` |")
    for p in sorted((ROOT / "assets/ui/hud/cards/art").glob("*.png")):
        L.append(f"| `res://assets/ui/hud/cards/art/{p.name}` | PNG | 512 × 360 | top left, in the `art` slot | Art for the card `{p.stem}` |")
    return L


CARD_SECTION = [
    "", "## Card frames and card art", "",
    "`AssetLookup.card_frame(class_id)` gives a class's frame (300 × 420) and `card_art(card_id)` a card's painting (512 × 360). "
    "Draw the art in the frame's `art` slot first, then the frame over it, then the labels in the other `CARD_SLOTS` (frame pixels, scaled with the frame). "
    "A class without a frame falls back to `card_category_frame(group)`, the 150 × 210 placeholder; a card without art leaves the window dark.",
    "", "The art for the Lamplighter, Affineur, Lockkeeper, Bellringer, Scrap Shepherd, Underwriter, Notary of the Deep and Half-Drowned cards, "
    "Flash Powder and Second Wind comes from `tools/art/gen_cards_classes.py`; `docs/art/mockups/card_art_classes.png` shows those cards in their class frames.",
]


STORY_SECTION = [
    "", "## Story panels and class poses", "",
    "`AssetLookup.story_panel(sequence_id, index)` finds the painting for picture `index` (from 0) of a `StorySequenceData`: "
    "`STORY_SEQUENCES` maps `night1_intro` to panels 1 to 5, `night1_approach` to panel 6 and `night1_outro` to panels 7 to 9. "
    "A missing file gives null and the story screen shows the picture's description instead. `AssetLookup.class_pose(class_id)` finds a class's pose. "
    "On the bridge panel (`night1/panel_05`) the screen stands each party member's pose at `AssetLookup.BRIDGE_SLOTS` (feet points in panel pixels) "
    "at `BRIDGE_POSE_SCALE`, with a smaller party in the middle slots; a class without a pose is left off.",
]


def tell_rows() -> list[str]:
    import sys as _sys
    _sys.path.insert(0, str(ROOT / "tools/art"))
    from gen_tells import TELLS, folder
    L = []
    for rid, t in TELLS.items():
        name = t["m"]
        big = name.startswith("old_gloam")
        size, feet = ("512 × 592", "feet (256, 380)") if big else ("256 × 296", "feet (128, 232)")
        for fr, what in ((0, "wind-up"), (1, "held pose")):
            L.append(f"| `res://assets/sprites/{folder(name)}/{name}_tell_{rid}_{fr}.png` | PNG, tell frame {fr} | {size} | {feet} | `{rid}` tell, {what} (animation `tell_{rid}` in `{name}_frames.tres`) |")
        L.append(f"| `res://assets/sfx/routines/{rid}.wav` | WAV, {wav_len(ROOT / 'assets/sfx/routines' / (rid + '.wav'))} | - | - | `{rid}` tell sound, 0.31 s after the Bell toll |")
    ui = {
        "assets/ui/icons/status_exposed.svg": ("48 × 48", "Exposed, beside a Winded badge"),
        "assets/ui/telegraphs/paths/leap_arc_enemy.svg": ("256 × 128", "Leap arc, one hex step long from its left end (0, 112): scale x by the hexes leapt, rotate to the landing hex"),
        "assets/ui/hud/boss_routine_plate.svg": ("320 × 48", "Boss routine name plate under the boss bar (9-slice 24 × 12; the name is a Label)"),
    }
    for path, (size, use) in ui.items():
        L.append(f"| `res://{path}` | SVG | {size} | centre | {use} |")
    L.append("| `res://data/art/routine_tells.tres` | RoutineTellArt | - | - | The routine tell table (see Routine tells) |")
    return L


def fuse_rows() -> list[str]:
    L = []
    for p in sorted((ROOT / "assets/ui/telegraphs/fuse").glob("*.svg")):
        L.append(f"| `res://assets/ui/telegraphs/fuse/{p.name}` | SVG, white over Ink (tint with the player colour) | {svg_size(p)} | centre | Hero Fuse telegraph: {p.stem.removeprefix('fuse_').replace('_', ' ')} |")
    L.append(f"| `res://assets/sfx/fuse/fuse_hiss.wav` | WAV, {wav_len(ROOT / 'assets/sfx/fuse/fuse_hiss.wav')} | - | - | A Fuse's final second: rising hiss |")
    L.append("| `res://assets/ui/theme/fuse_telegraph_theme.tres` | Theme | - | - | Fuse tints per player slot and every Fuse texture, type `FuseTelegraph` |")
    return L


ROUTINE_SECTION = [
    "", "## Routine tells", "",
    "`RoutineTellArt` (`ui/fight/routine_tell_art.gd`, table `data/art/routine_tells.tres`) maps every routine id in [the monster roster](../rules/monsters.md) to its tell. "
    "When a monster declares step 1 of a routine (and again on each wind-up step), the fight should:",
    "",
    "- play `RoutineTellArt.tell_anim(routine_id)` once on the monster's `AnimatedSprite2D` and return to `idle` after `hold_seconds` (0.6 s); for Old Gloam, the animation is in the SpriteFrames of the routine's phase (`tell_frames(routine_id)`). An empty name means keep idle;",
    "- play `RoutineTellArt.tell_sound(routine_id)` at the monster on sound layer 3, `sound_delay` (0.3125 s) after the Bell toll. Null means silent;",
    "- draw the step pips under the order badge with `ui_texture(\"pip_empty\")`, `\"pip_filled\"` and `\"pip_lulled\"`; a quiet step's badge with `\"quiet_windup\"` or `\"quiet_winded\"` (plus `AssetLookup.icon(\"status_exposed\")`); a leap with `\"leap_arc\"`; a boss routine's name on `\"boss_plate\"`.",
    "",
    "The caption is `RoutineData.tell_caption` (data, not art).",
    "", "## Hero Fuse telegraph", "",
    "Fuse files are white over Ink; set `modulate` to `AssetLookup.fuse_colour(player_slot)` and read textures with `AssetLookup.fuse_icon(name)` (theme `FuseTelegraph` in `assets/ui/theme/fuse_telegraph_theme.tres`). "
    "Per hex: `hex_fill` under `hex_outline`. Over the anchor: `ring_under`, then `ring_fill` as a radial `TextureProgressBar` draining from 1 to 0 over the Fuse, `spark` on its leading edge, `badge` with `mark_<slot>` on it, and sockets on the rim. "
    "Clung: `cord` from the badge to the unit. Carried: `carried_ring` at the caster's feet. Last second: pulse the hexes and play `sfx/fuse/fuse_hiss`. Null from either lookup means draw the plain outline in the tint colour.",
]


def svg_size(p: Path) -> str:
    m = re.search(r'width="([\d.]+)" height="([\d.]+)"', p.read_text())
    return f"{float(m.group(1)):g} × {float(m.group(2)):g}" if m else "?"


def wav_len(p: Path) -> str:
    with wave.open(str(p)) as w:
        return f"{w.getnframes() / w.getframerate():.2f} s"


def main() -> None:
    L = ["# Asset manifest: placeholder art and sound", "",
         "Every placeholder asset (all ten classes, the enemies, Move summons, class Moves, guards and card drawbacks), with the event that should trigger it. "
         "All art is placeholder and generated by scripts in `tools/art/` (see the [art and audio guide](../art-audio-guide.md#14-placeholder-slice-assets)).", "",
         "## Conventions", "",
         "- **Sprites** are PNG at 2× on a 256 × 296 canvas. The feet are at (128, 232) in every frame. Use an `AnimatedSprite2D` with `centered = true`, "
         "`offset = Vector2(0, -84)` and `scale = Vector2(0.5, 0.5)` so the feet sit on the node origin at the hex centre. The player ring is separate "
         "(`res://assets/ui/icons/player_ring.svg`, tinted with the player colour, drawn under the sprite).",
         "- **Hex SVGs** are 256 × 296 at 2×: a pointy-top hex centred at (128, 148). Draw them with `scale = 0.5` (128 px wide at 1×), centred on the hex.",
         "- **Telegraph fills grow** from 0 to full over the intent's delay: scale each per-hex `*_fill.svg` from 0 to 1 around the hex centre (or set a shader mask). "
         "The outline shows at full size from the moment the intent is declared. Play `impact_flash.svg` on each hex when it resolves (scale 0.8 to 1.1, fade over 0.2 s).",
         "- **Shape telegraphs** (`*_line3_*`, `*_cone_*`, `*_flower7_*`) are pre-composed for previews and simple cases; the origin column gives the pixel position of axial (0, 0) "
         "(the monster's hex for Aimed shapes, the anchor hex for Marked ones). Offsets match `IntentData.offsets` facing east.",
         "- **VFX** scenes are `CPUParticles2D` (GL Compatibility safe), with no scripts. One-shot effects emit when added to the tree; free them after about 1 s. "
         "Trail effects (`dash_trail`, `butter_glide`, `enemy_skid`) emit while `emitting` is true and use world coordinates.",
         "- **Summons and objects** (`sprites/summons/`) use the hero sprite conventions: same canvas, feet and five animations. For objects that never walk (lamp, gate), `move` is a short shudder.",
         "- **Move effects** (`vfx/moves/<move_id>.tscn`) play at the hero's start hex when the Move resolves. Variants: `_arrive` at the end hex, `_trail` while moving (emits while `emitting` is true, world coordinates), `_hit` or `_flash` on each unit or hex the Move hits, `_beat` for the Bellringer's on-beat version. Line effects face east (+x): rotate the node to the move direction. Swaps (Substitution, Shepherd's Crook) play the same scene at both hexes.",
         "- **Bosses** use a 512 × 592 canvas with the feet at (256, 380), 84 px below the centre like the small canvas, so the same `offset = Vector2(0, -84)` and `scale = 0.5` work. A boss stands on one hex; its sprite leans over the neighbours. Each phase has its own SpriteFrames (`old_gloam`, `old_gloam_phase2`, `old_gloam_phase3`).",
         "- **SFX** are 44.1 kHz 16-bit mono WAV. Put the Bell toll, telegraph warning and cooldown cues on a bus that sits above combat noise (guide section 11).", ""]

    L += ["## Files", "", "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for group, names in (("heroes", HEROES), ("enemies", ENEMIES), ("summons", SUMMONS)):
        for n in names:
            d = f"assets/sprites/{group}/{n}"
            L.append(f"| `res://{d}/{n}_frames.tres` | SpriteFrames | 5 animations | feet (128, 232) | `AnimatedSprite2D.sprite_frames` for {n.replace('_', ' ')} |")
            for anim, ev in ANIM_EVENT.items():
                for fr in sorted((ROOT / d).glob(f"{n}_{anim}_*.png")):
                    k = fr.stem.rsplit("_", 1)[1]
                    L.append(f"| `res://{d}/{fr.name}` | PNG, {anim} frame {k} | 256 × 296 | feet (128, 232) | {ev} |")
    L += extra_rows()
    L += night1_rows()
    L += night1_wiring_rows()
    L += gloam_heart_rows()
    L += story_rows()
    L += tell_rows()
    L += fuse_rows()
    L += tabletop_rows()
    L += card_rows()
    for p in sorted((ROOT / "assets/ui/telegraphs").glob("*.svg")):
        stem = p.stem
        anchor = next((a for a in TEL_EVENT if stem.startswith(a)), None)
        if anchor:
            part = "outline (full size at once)" if stem.endswith("outline") else "fill (grows 0 to 1 over the delay)"
            ev = f"{TEL_EVENT[anchor]}: {part}"
        else:
            ev = {"impact_flash": "Intent resolves: flash on each hit hex", "order_badge": "Intent order number backplate (number as a Label)",
                  "warning_ring_under": "Intent countdown ring track", "warning_ring_fill": "Intent countdown ring fill (radial TextureProgressBar)",
                  "push_arrow": "Intent pushes: arrow on the pushed edge, rotated to the push direction",
                  "order_link": "Chained intents: small link icon on the later intent's order badge (first-night.md 1.8, check 5)",
                  "warning_ring_snap": "Snap intent: jagged countdown ring on the badge (check 6)",
                  "warning_ring_slow_outer": "Slow intent: second, dashed outer ring around the badge (check 6)",
                  "turnabout_hint": "A monster stands in another monster's intent: Brass curling arrow on its hex (check 10)",
          "routine_pip_empty": "Routine step still to come: pip under the order badge",
          "routine_pip_filled": "Routine's current step: filled pip under the order badge",
          "routine_pip_lulled": "Routine step delayed by Lulled: milk-drop pip",
          "quiet_windup_badge": "Quiet wind-up step: lone badge over the monster",
          "quiet_winded_badge": "Winded step: lone badge over the monster, with the Exposed icon beside it",
    "escalate_rim": "Last 0.75 s of a warning: Bone rim pulsed 3 times and scaled to 1.06 (section Intent readability)"}[stem]
        piv = "hex centre (128, 148)" if svg_size(p) == "256 × 296" else "centre"
        if any(s in stem for s in ("line3", "cone", "flower7")):
            piv = "axial (0, 0), see note"
        L.append(f"| `res://assets/ui/telegraphs/{p.name}` | SVG | {svg_size(p)} | {piv} | {ev} |")

    for p in sorted((ROOT / "assets/tiles").glob("*.svg")):
        L.append(f"| `res://assets/tiles/{p.name}` | SVG | {svg_size(p)} | hex centre (128, 148) | {TILE_EVENT[p.stem]} |")
    for p in sorted((ROOT / "assets/vfx").glob("*.tscn")):
        L.append(f"| `res://assets/vfx/{p.name}` | Scene (CPUParticles2D) | about 1× hex | origin | {VFX_EVENT[p.stem]} |")
    for n, ev in (("damage_number_plain", "Plain damage (Bone, 40 px)"), ("damage_number_element", "Elemental damage: white, set font_color to the element colour"),
                  ("damage_number_boosted", "Damage boosted by Exposed or Corroded (Brass, 52 px)")):
        L.append(f"| `res://assets/vfx/{n}.tres` | LabelSettings (Atkinson Hyperlegible Bold, Ink outline) | - | - | {ev} |")
    for p in sorted((ROOT / "assets/vfx/textures").glob("*.svg")):
        L.append(f"| `res://assets/vfx/textures/{p.name}` | SVG particle texture | {svg_size(p)} | centre | Used by the VFX scenes |")
    for p in sorted((ROOT / "assets/sfx").glob("*.wav")):
        L.append(f"| `res://assets/sfx/{p.name}` | WAV, {wav_len(p)} | - | - | {SFX_EVENT[p.stem]} |")
    L += ["", "Shape origins (pixel position of axial (0, 0) in the 2× file): " + "; ".join(
        f"`{k}` ({v})" for k, v in shape_origins().items()) + ".", "", "## Preview", "", "`docs/art/mockups/slice_sprites.png` shows the slice heroes, enemies, telegraphs, tiles, highlights and the butter trail on a hex board at 1×. "
          "`docs/art/mockups/classes_moves.png` shows all ten heroes, the Move summons and the Dredger, the Move reach previews, normal intents, both guards and the drawback markers. "
          "`docs/art/mockups/tabletop.png` shows the table strip with two dice trays and landed dice, every die's tumble frames and every face icon. "
          "`docs/art/mockups/card_frames.png` shows the ten class frames with sample labels and the thirteen Night 1 cards in their frames. "
          "`docs/art/mockups/first_night.png` shows the Brinebloat, the Toll-Taker, Old Gloam's three phases with its boss bar, its attacks, the readability extras, damage numbers and pops.", ""]
    L += FIGHT_WIRING + SIGNAL_WIRING + NIGHT1_WIRING + NIGHT1_TABLE + GLOAM_HEART_SECTION + STORY_SECTION + ROUTINE_SECTION + TABLETOP_SECTION + CARD_SECTION + dice_bag_section() + ANSWER_SECTION + LOBBY_SECTION + TRIALS_SECTION + objectives_section()
    L += deck_play_section()
    L += socket_section()
    L += symbol_faces_section()
    L += projectiles_section()
    L += element_badges_section()
    L += layered_pop_section()
    L += intent_telegraph_section()
    L += night1_audio_section()
    L += night1_intro_section()
    L += night1_outro_approach_section()
    L += menu_combat_music_section()
    L += road_dusk_paint_section()
    L += night2_section()
    L += night3_section()
    L += night4_section()
    L += dusk_vignette_section()
    L += night5_section()
    L += screen_art_section()
    text = "\n".join(L)
    path = ROOT / "docs/art/asset-manifest.md"
    if "--check" in sys.argv[1:]:
        current = path.read_text()
        if current != text:
            import difflib
            sys.stdout.writelines(difflib.unified_diff(
                current.splitlines(keepends=True),
                text.splitlines(keepends=True),
                fromfile="docs/art/asset-manifest.md",
                tofile="tools/art/gen_manifest.py",
            ))
            print("docs/art/asset-manifest.md drifted from tools/art/gen_manifest.py", file=sys.stderr)
            raise SystemExit(1)
        print("manifest matches")
        return
    path.write_text(text)
    print("manifest written")


# How the fight screen (ui/screens/fight_screen.gd) uses these files. It
# finds every file through AssetLookup (ui/fight/asset_lookup.gd) by path and
# draws a shape, or plays nothing, when a file is missing.
FIGHT_WIRING = [
    "## Fight screen wiring", "",
    "The fight screen looks every file up by path through `AssetLookup` (`ui/fight/asset_lookup.gd`). A missing file is not an error: units fall back to drawn shapes, hexes and telegraphs to drawn polygons, and effects and sounds are skipped.", "",
    "| Trigger (BattleEvent or state) | Files |",
    "|---|---|",
    "| Every hero, monster | `sprites/heroes/<class_id>/<class_id>_frames.tres`, `sprites/enemies/<enemy_id>/<enemy_id>_frames.tres`: `idle` loop; `move` while a unit slides to a new hex; `attack` on `CARD_PLAYED` (hero) and `TELEGRAPH_RESOLVED` (monster); `hit` on `DAMAGE`; `down` on `UNIT_DIED` |",
    "| Arena hexes | `tiles/tile_floor_cobble.svg` (street), `tile_water_canal.svg` (canal and Wellsprings), `tile_wall.svg`; `tile_hazard_bile.svg` under timed terrain |",
    "| Butter on a hex | `tiles/overlay_butter_trail.svg`, `overlay_butter_trail_melting.svg` in its last Bell |",
    "| Pointer, valid targets, Move destinations | `tiles/highlight_hover.svg`, `tiles/highlight_reachable.svg` |",
    "| Aimed card or Move covers an ally | `ui/telegraphs/ally_danger_hex_outline.svg` |",
    "| Live intent (`TELEGRAPH_STARTED` until resolved) | `ui/telegraphs/aimed_hex_*`, `marked_hex_*`, `summon_hex_*`: outline at once, fill grows over the delay |",
    "| `TELEGRAPH_RESOLVED` | `ui/telegraphs/impact_flash.svg` on each hit hex; `sfx/enemy_strike.wav` |",
    "| Last 1 s of a monster intent | `sfx/enemy_telegraph_warn.wav` |",
    "| `DAMAGE` | `vfx/hit_spark.tscn`; number with `vfx/damage_number_plain.tres` (`damage_number_boosted.tres` for friendly fire); `sfx/hero_hurt.wav` on a hero, else `hit_light.wav` (1 to 4) or `hit_heavy.wav` (5+) |",
    "| `HEAL` | `vfx/heal_pop.tscn` |",
    "| `CARD_PLAYED` | `vfx/card_play_flash.tscn`, `sfx/card_play.wav` |",
    "| `CARD_DRAWN` (after the opening hand) | `ui/hud/draw_pop_burst.svg` on the slot, `sfx/slot_draw_pop.wav` |",
    "| `DICE_ROLLED`, `FACE_ADDED` | `sfx/dice_roll.wav`, `sfx/dice_land.wav` |",
    "| `MOVED` (Step, tapped Motion) | `vfx/step_dust.tscn` |",
    "| `CLASS_MOVE` | `vfx/butter_glide.tscn` on each hex of a Butter Glide; `vfx/dash_trail.tscn` for any other class Move |",
    "| `SKIDDED`, `BUMPED` | `vfx/enemy_skid.tscn`, `vfx/skid_collision.tscn` |",
    "| `STATUS_APPLIED` | `vfx/status_puff.tscn`, tinted with the status's element colour |",
    "| `SURFACED` | `vfx/teleport_blink_in.tscn` |",
    "| `SUMMONED` | `vfx/swap_flash.tscn` |",
    "| `UNIT_DIED` | `vfx/death_puff.tscn`, `sfx/enemy_death.wav` |",
    "| `BELL` | `sfx/bell_toll.wav` |",
    "| `BATTLE_ENDED` | `sfx/win_sting.wav` or `sfx/lose_sting.wav` |",
    "| HUD | `ui/hud/card_frame_arts.svg`, `card_frame_rites.svg`, `card_frame_calls.svg`, `hand_slot_empty.svg`, `bell_dial_frame.svg` |",
    "",
    "Not used by the slice yet: `teleport_blink_out.tscn` (no class teleports yet), the pre-composed shape telegraphs, `order_badge.svg`, `push_arrow.svg`, `warning_ring_*.svg` and the HUD art not listed above; the screen draws those parts itself.",
    "",
]


# Events from the Moves and guards rules layers (core/battle) and the files for each.
SIGNAL_WIRING = [
    "## Moves, guards and drawbacks wiring", "",
    "| Trigger (BattleEvent or state) | Files |",
    "|---|---|",
    "| `CLASS_MOVE` (key = move id, hexes = path) | `vfx/moves/<move id>.tscn` at the first hex, `sfx/moves/<move id>.wav`; `<move id>_trail.tscn` along the path where it exists; `<move id>_arrive.tscn` at the last hex where it exists; `wick_jump_flash.tscn` on each crossed hex; `steam_dash_hit.tscn` and `ride_the_wheel_hit.tscn` on each unit hit; `carry_on_the_peal_beat.tscn` and `.wav` instead when the Bellringer moves on the beat |",
    "| `SWAPPED` (actor = hero, target = swapped unit, hexes = both hexes) | `vfx/moves/substitution.tscn` or `shepherds_crook.tscn` (by the hero's Move) at both hexes |",
    "| Aiming a Move | `ui/telegraphs/moves/`: `move_path_hex` and `move_path_end` for line Moves, `move_jump_target` (plus `move_leap_scatter` on the neighbours for Hedged Leap and `move_lamp_anchor` on lamps for Wick Jump), `move_swap_end` and `move_swap_link` for swaps, `move_reach_hex` or `move_reach_hex_beat` for step-like reach, `move_hit_hex` where the Move will hit |",
    "| `RIPOSTE_RAISED` until the next Bell | `ui/icons/guard_riposte.svg` over the monster, `vfx/guards/riposte_aura.svg` under it, `vfx/guards/riposte_raise.tscn`, `sfx/guards/riposte_raise.wav` |",
    "| `PARRIED` | `vfx/guards/riposte_parry.tscn` turned towards the hitter, `sfx/guards/riposte_parry.wav` |",
    "| Barnacle shell up | `ui/icons/guard_barnacle.svg` (value as a Label), `vfx/guards/barnacle_aura.svg` |",
    "| `SHELL_ABSORBED`, `SHELL_BROKEN` | `vfx/guards/barnacle_absorb.tscn` or `barnacle_break.tscn`, `sfx/guards/barnacle_absorb.wav` or `barnacle_break.wav` |",
    "| Aiming at a guarded monster | `ui/icons/guard_reflect.svg` beside the reflected damage in Hostile red |",
    "| Card with a drawback | `ui/hud/drawback_badge.svg` on the frame and `drawback_icon_<keyword>.svg` per drawback |",
    "| Aiming a card with a drawback | `ui/hud/drawback_self_hex.svg`, `drawback_ally_hex.svg` |",
    "",
]


# The game-feel layer (ui/feel/game_feel.gd) and Night 1 content.
NIGHT1_WIRING = [
    "## Game feel wiring", "",
    "`GameFeel` (`ui/feel/game_feel.gd`) is a node the fight screen creates. It reads every number from `data/feel/game_feel.tres` (`GameFeelTuning`), which holds exactly the values in [The First Night](../campaign/first-night.md) section 1. Sounds go through its five priority layers (voice limits, ducking, the repeat rule); `sound_layers` in the tuning file names the layer of each file, and unnamed files are layer 2 (yours) or 4 (others').", "",
    "| Trigger (BattleEvent or state) | Files |",
    "|---|---|",
    "| `DAMAGE` | hit-stop and shake by amount (section 1.2, 1.3); number styled by `number_style`; `sfx/feel/heartbeat.wav` when your hero is below 25% HP |",
    "| `TURNABOUT`, `DOUBLES`, `JACKPOT`, boiler `GAUGE_MAXED` | pops (section 1.5); `sfx/feel/turnabout.wav`, `doubles.wav`, `jackpot.wav`, `overheat.wav` |",
    "| `ANSWER` | ½ stamp on the slot, `sfx/feel/answer_stamp.wav` |",
    "| `ANSWER_TRIGGERED` | brass +1 pop on the hit hex (`vfx/feel/answer_plus_one.png`), `sfx/feel/answer_chime.wav`; the HUD glows ready hand cards with `ui/hud/answer_glow_edge.png` while `Battle.answer_eligible` is true |",
    "| `ENRAGED`; `COMMAND_REJECTED` | `sfx/feel/drawback_paid.wav`; `sfx/feel/card_reject.wav` |",
    "| `UNIT_DIED` | by tier: `vfx/feel/kill_fodder.tscn`, `kill_standard.tscn`, `kill_elite.tscn`, or `citizen_saved.tscn` for citizens; `sfx/feel/kill_fodder.wav`, `kill_elite.wav`, `citizen_saved.wav` |",
    "| `BATTLE_ENDED` win | room-clear steps (section 1.9), `sfx/feel/room_clear_chord.wav` |",
    "| Old Gloam on the board | `sprites/enemies/old_gloam/<phase>_frames.tres` (`NightArtDirector` swaps the SpriteFrames on `PHASE_CHANGED`), `ui/telegraphs/old_gloam/boss_footprint.svg` under it, `ui/hud/boss_phase_icon_<n>.svg` and `boss_hp_notch.svg` on the boss bar |",
    "| `PHASE_CHANGED` (Old Gloam's phase break) | `vfx/bosses/old_gloam_phase2.tscn` or `old_gloam_phase3.tscn`, `sfx/bosses/old_gloam_phase2.wav` or `old_gloam_phase3.wav`; GameFeel's 80 ms hit-stop on the boss and tier 3 shake |",
    "| Toll Ring, Clapper Swing, Clapper Snap, Undertoll | `ui/telegraphs/old_gloam/toll_ring_*` (safe centre drawn with `toll_ring_safe_centre.svg`), `clapper_swing_*` (aimed line of 3), `warning_ring_snap.svg` on the Snap badge, `night1/gloam_undertoll_hex_outline.svg` with `warning_ring_slow_outer.svg` for the Undertoll; `vfx/bosses/old_gloam_toll_ring.tscn`, `old_gloam_clapper.tscn`; `sfx/bosses/old_gloam_*.wav` |",
    "| Old Gloam dies | `vfx/bosses/old_gloam_death.tscn`, `sfx/bosses/old_gloam_death.wav`; the room clear runs 1.0 s of slow motion first |",
    "| Brinebloat | `vfx/enemies/brinebloat_swell.tscn` and `sfx/enemies/brinebloat_swell.wav` while it swells, `brinebloat_burst` (VFX and SFX) when it bursts, `sfx/enemies/brinebloat_spit.wav` on its adjacent attack |",
    "| Toll-Taker | `sfx/enemies/toll_taker_coins.wav` on declare, `vfx/enemies/toll_taker_strike.tscn` and `sfx/enemies/toll_taker_strike.wav` when its line of 4 resolves |",
    "",
]


# Routine intents copied into data/art/night1_art.tres (Fight Night 1, #83).
# They reuse another intent's files. The manifest summarises that; gen_night1.ART_TABLE
# does not list them, so the rows live here and the generator still reproduces the file.
INTENT_ALIAS_ROWS = [
    "| `brinebloat_belch`, `brinebloat_belch_windup` | same files as `brinebloat_bite` | generic | same resolve as `brinebloat_bite` |",
    "| `toll_taker_coin`, `toll_taker_lamp`, `toll_taker_lamp_windup` | `toll_taker_line` outline; the coin uses `marked_hex_fill` | `sfx/enemies/toll_taker_coins` | same resolve as `toll_taker_line` |",
    "| `gloam_backswing` | same files as `gloam_clapper_swing` | `sfx/bosses/old_gloam_creak` | same resolve as the swing |",
    "| `gloam_hush`, `gloam_winded` | same files as `gloam_toll_ring`, including the safe centre | `sfx/bosses/old_gloam_creak` | same resolve as the ring |",
    "| `gloam_hush_peal` | same files as `gloam_toll_ring_peal` | `sfx/bosses/old_gloam_creak` | same resolve as the peal |",
    "| `gloam_backwash` | `gloam_undertoll` outline, `marked_hex_fill` | `sfx/bosses/old_gloam_creak` | same resolve as the ring |",
]


# The Night 1 art table (data/art/night1_art.tres), generated by gen_night1.py.
def _table_section() -> list[str]:
    import gen_night1 as g
    L = ["## Night 1 wiring", "",
         "`data/art/night1_art.tres` (`NightArt`, `ui/fight/night_art.gd`) maps every intent id and boss phase id in `data/enemies/brinebloat.tres`, `toll_taker.tres` and `old_gloam.tres` to its files. "
         "The board draws an intent's `hex_outline` and `hex_fill` instead of the anchor's own files, the `centre` file on the hex a ring surrounds and the `badge_ring` file around the order badge. "
         "`NightArtDirector` (`ui/fight/night_art_director.gd`) plays the rest from the fight's events. Names are relative to `ui/telegraphs/`, `vfx/`, `sfx/` and `ui/hud/`; a missing entry or file falls back to the generic art. "
         "A test checks that every id in the enemy data has an entry and that every file exists.", "",
         "| Intent id | Telegraph | Declare | Resolve |", "|---|---|---|---|"]
    for iid, a in g.ART_TABLE["intents"].items():
        tel = f"`{a['hex_outline']}`, `{a['hex_fill']}`" + (f", centre `{a['centre']}`" if "centre" in a else "") + (f", badge `{a['badge_ring']}`" if "badge_ring" in a else "")
        L.append(f"| `{iid}` | {tel} | {('`sfx/' + a['declare_sfx'] + '`') if 'declare_sfx' in a else 'generic'} | `vfx/{a['resolve_vfx']}` ({'at the monster, turned down the line' if a['aim'] == 'line' else 'at the middle of the hexes'}), `sfx/{a['resolve_sfx']}` |")
    L += INTENT_ALIAS_ROWS
    L += ["", "| Phase id (`PHASE_CHANGED` key) | Sprite | Effect and sound | Music |", "|---|---|---|---|"]
    for pid, a in g.ART_TABLE["phases"].items():
        mus = f"`{a['music']}` layer" + (f", sting `{a['sting'].removeprefix('res://assets/')}`" if "sting" in a else "")
        L.append(f"| `{pid}` | `{a['frames'].removeprefix('res://assets/')}`, HUD `{a['icon']}` | `vfx/{a['enter_vfx']}`, `sfx/{a['enter_sfx']}` | {mus} |")
    L += ["", "| Monster | Events and files |", "|---|---|"]
    ev = {"surface": "`SURFACED`", "burst": "`BURST`", "swell": "Proving applied", "death": "`UNIT_DIED`"}
    for eid, a in g.ART_TABLE["enemies"].items():
        parts = []
        for k, label in ev.items():
            files = [f"`{('vfx/' if kk.endswith('_vfx') else 'sfx/' if kk.endswith('_sfx') else '')}{v.removeprefix('res://assets/')}`"
                     for kk, v in a.items() if kk.startswith(k + "_")]
            if files:
                parts.append(f"{label}: " + ", ".join(files))
        if "footprint" in a:
            parts.append(f"under it while alive: `{a['footprint']}`")
        L.append(f"| `{eid}` | {'; '.join(parts)} |")
    L += ["", "**Music.** `NightMusic` (`ui/audio/night_music.gd`) plays the four stems together on the Music bus (its own volume in Settings, Audio). "
          "They are 96 BPM, so one Bell (5 s) is 8 beats, 2 bars of 4/4, and the loop is 20 Bells (100 s); `NightMusic.BELL_SECONDS` and `BPM` hold the timing. "
          "Ambience and night play all night; the boss layer fades in while Old Gloam is up and the peal layer in its Last Peal phase. "
          "A phase break plays the phase's sting, cuts to the ambience, and brings the layers back on the first Bell downbeat at least one Bell later. "
          "GameFeel's layer-5 ducking (a heavy attack's declare ducks music 6 dB for 500 ms, warnings 4 dB, your own sounds 2 dB) is applied on top.", ""]
    return L


def shape_origins() -> dict[str, str]:
    import gen_board as gb
    out = {}
    for name, cells in gb.SHAPES.items():
        if name == "single":
            continue
        ox, oy, w, h = gb.shape_canvas(cells)
        out[name] = f"{ox:g}, {oy:g}"
    return out


NIGHT1_TABLE = _table_section()


# Answer feedback (gen_answer_feedback.py), looked up through AssetLookup.
def answer_feedback_section() -> list[str]:
    def png_size(p: Path) -> str:
        data = p.read_bytes()
        return f"{int.from_bytes(data[16:20], 'big')} × {int.from_bytes(data[20:24], 'big')}"

    pop, glow = ROOT / "assets/vfx/feel/answer_plus_one.png", ROOT / "assets/ui/hud/answer_glow_edge.png"
    chime = ROOT / "assets/sfx/feel/answer_chime.wav"
    return ["## Answer feedback", "",
            "Presentation for the Answer bonus (core rules 5.3), generated by `tools/art/gen_answer_feedback.py`. `GameFeel` plays the pop and the chime on `ANSWER_TRIGGERED`; `FightHud` glows hand cards while `Battle.answer_eligible` is true. "
            "Each file is found through `AssetLookup` (`answer_plus_one()`, `answer_glow()`, `sfx(AssetLookup.ANSWER_CHIME)`); a missing file gives null and the caller draws a Label or a brass outline, or stays silent. "
            "See the [art and audio guide](../art-audio-guide.md#25-answer-feedback).", "",
            "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|",
            f"| `res://assets/vfx/feel/answer_plus_one.png` | PNG | {png_size(pop)} | centre | Brass +1 pop on the hit hex: draw at 0.5, scale 0.4 to 1.3 to 1.0, fade out by 0.5 s |",
            f"| `res://assets/ui/hud/answer_glow_edge.png` | PNG | {png_size(glow)} | top left, stretched over the card | Hollow brass edge glow on a hand card that can Answer; pulse its alpha 25% to 60% |",
            f"| `res://assets/sfx/feel/answer_chime.wav` | WAV, {wav_len(chime)} | - | - | Short bright bell chime with the +1 pop |",
            ""]


ANSWER_SECTION = answer_feedback_section()


# Lobby look (gen_lobby.py), looked up through AssetLookup.
def lobby_section() -> list[str]:
    def png_size(p: Path) -> str:
        data = p.read_bytes()
        return f"{int.from_bytes(data[16:20], 'big')} × {int.from_bytes(data[20:24], 'big')}"

    d = ROOT / "assets/ui/lobby"
    rows = [
        ("slot_frame_1.png", "top left, draw at 0.5", "Player 1 slot plaque: Ivory band and dot mark"),
        ("slot_frame_2.png", "top left, draw at 0.5", "Player 2 slot plaque: Lime band and cross mark"),
        ("slot_frame_3.png", "top left, draw at 0.5", "Player 3 slot plaque: Sky band and diamond mark"),
        ("slot_frame_4.png", "top left, draw at 0.5", "Player 4 slot plaque: Steel blue band and bar mark"),
        ("slot_frame_5.png", "top left, draw at 0.5", "Player 5 slot plaque: Tan band and chevron mark"),
        ("slot_frame_6.png", "top left, draw at 0.5", "Player 6 slot plaque: Berry band and star mark"),
        ("slot_frame_empty.png", "top left, draw at 0.5", "Empty slot: dim iron plaque, dashed portrait ring and name plate"),
    ]
    for c in ["affineur", "bellringer", "kitchen_witch", "lamplighter", "lockkeeper", "notary_of_the_deep",
              "scrap_shepherd", "stoker", "the_half_drowned", "underwriter"]:
        rows.append((f"portrait_{c}.png", "centre", f"Class portrait: {c}"))
    rows += [
        ("portrait_random.png", "centre", "Random or not picked yet: question mark with a witch's hat"),
        ("ready_lamp_unlit.png", "top left, draw at 0.5", "Not ready: brass hand lamp with dark glass"),
        ("ready_lamp_lit.png", "top left, draw at 0.5", "Ready: the same lamp lit, with a warm halo"),
        ("host_mark.png", "top left, draw at 0.5", "Host: brass crown with a keyhole"),
        ("lobby_background.png", "top left", "Night canal city behind the lobby"),
        ("lobby_panel.png", "nine-patch, 64 px margins", "Brass-framed dark panel with corner brackets"),
    ]
    L = ["## Lobby look", "",
         "Art and sound for the multiplayer lobby, generated by `tools/art/gen_lobby.py`. All art is found through `AssetLookup` "
         "(`lobby_slot_frame(player_slot)`, `class_portrait(class_id)`, `ready_lamp(ready)`, `host_mark()`, `lobby_background()`, `lobby_panel()`, "
         "`sfx(AssetLookup.LOBBY_READY)`, `sfx(AssetLookup.LOBBY_START)`); a missing file gives null and the caller draws a plain shape or stays silent. "
         "See the [art and audio guide](../art-audio-guide.md#26-lobby). `docs/art/mockups/lobby_look.png` shows a six-slot lobby built from these files.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for name, piv, use in rows:
        L.append(f"| `res://assets/ui/lobby/{name}` | PNG | {png_size(d / name)} | {piv} | {use} |")
    for name, use in (("lobby_ready", "Ready click-chime: brass switch click into a short bright bell"),
                      ("lobby_start", "Start bell: three rising handbell strikes")):
        w = ROOT / f"assets/sfx/lobby/{name}.wav"
        L.append(f"| `res://assets/sfx/lobby/{name}.wav` | WAV, {wav_len(w)} | - | - | {use} |")
    L.append("")
    return L


LOBBY_SECTION = lobby_section()


# Road at Dusk (gen_class_trials.py), looked up through AssetLookup.
def trials_section() -> list[str]:
    def png_size(p: Path) -> str:
        data = p.read_bytes()
        return f"{int.from_bytes(data[16:20], 'big')} × {int.from_bytes(data[20:24], 'big')}"

    d = ROOT / "assets/ui/trials"
    classes = ["affineur", "bellringer", "kitchen_witch", "lamplighter", "lockkeeper", "notary_of_the_deep",
               "scrap_shepherd", "stoker", "the_half_drowned", "underwriter"]
    rows: list[tuple[str, str, str]] = []
    for c in classes:
        rows.append((f"intro_card_{c}.png", "top left, draw at 0.5", f"Road intro card: {c}"))
    rows += [
        ("pip_done.png", "centre, draw at 0.5", "Beat pip, cleared: brass disc with a tick"),
        ("pip_current.png", "centre, draw at 0.5", "Beat pip, current beat: lamp-lit ring (pulse it)"),
        ("pip_upcoming.png", "centre, draw at 0.5", "Beat pip, still to come: hollow iron ring"),
        ("strip_frame.png", "nine-patch, 64 px side margins, no vertical stretch", "Party progress strip backdrop"),
    ]
    for slot, nm, mk in ((1, "Ivory", "dot"), (2, "Lime", "cross"), (3, "Sky", "diamond"), (4, "Steel blue", "bar"),
                         (5, "Tan", "chevron"), (6, "Berry", "star")):
        rows.append((f"chip_frame_{slot}.png", "top left, draw at 0.5", f"Player {slot} chip: {nm} band and {mk} mark, class-icon window"))
    for slot, nm in ((1, "Ivory"), (2, "Lime"), (3, "Sky"), (4, "Steel blue"), (5, "Tan"), (6, "Berry")):
        rows.append((f"chip_badge_{slot}.png", "centre, draw at 0.5", f"Player {slot} collapsed chip: {nm} ring with the shape mark"))
    rows += [
        ("finished_flourish.png", "centre, draw at 0.5", "Brass laurel and star that pops over a chip when its road is done"),
        ("watch_eye.png", "top left, draw at 0.5", "Eye on a walker's chip, beside the watcher count"),
        ("spectator_frame.png", "nine-patch, 96 px margins, open centre", "Border shown while spectating a teammate's road"),
        ("spectator_banner.png", "top left, draw at 0.5", "Watching plate with an eye; the name goes in the text rect"),
        ("emote_ring.png", "centre, draw at 0.5", "White ring: tint with the watcher's ring colour"),
    ]
    emotes = [("bravo", "cheer", "Bravo: brass rosette medal"), ("lovely_answer", "cheer", "Lovely Answer: card with a brass tick"),
              ("bells_on_your_side", "cheer", "Bell's on your side: ringing brass bell"), ("clap", "cheer", "Clap: two hands with impact sparks"),
              ("butterfingers", "heckle", "Butterfingers: dropped stick of butter"), ("yawn", "heckle", "Yawn: wide mouth and Zs"),
              ("rotten_tomato", "heckle", "Rotten Tomato: splatting tomato"), ("wrong_way", "heckle", "Wrong Way: U-turn arrow and a cross")]
    for eid, kind, use in emotes:
        rows.append((f"emote_{eid}.png", "centre, draw at 0.5", f"Emote ({kind}), {use}"))
    L = ["## Road at Dusk look", "",
         "Art and sound for the Road at Dusk: intro cards, the party progress strip, spectating and emotes, generated by `tools/art/gen_class_trials.py` "
         "from the scripts in `docs/campaign/road-at-dusk/`. All art is found through `AssetLookup` "
         "(`trial_intro_card(class_id)`, `trial_progress_pip(state)`, `trial_strip_frame()`, `trial_chip_frame(player_slot)`, `trial_chip_badge(player_slot)`, "
         "`trial_finished_flourish()`, `trial_watch_eye()`, `spectator_frame()`, `spectator_banner()`, `emote(emote_id)`, `emote_ring()`, "
         "`sfx(AssetLookup.EMOTE_<ID>)`); a missing file gives null and the caller draws a plain shape or stays silent. "
         "See the [art and audio guide](../art-audio-guide.md#27-the-road-at-dusk). `docs/art/mockups/class_trials.png` shows the strip, the spectator view, an intro card and the emotes built from these files.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for name, piv, use in rows:
        L.append(f"| `res://assets/ui/trials/{name}` | PNG | {png_size(d / name)} | {piv} | {use} |")
    sounds = [("bravo", "two rising brass-horn notes"), ("lovely_answer", "three quick glassy plucks"), ("bells_on_your_side", "ding-dong of two small bells"),
              ("clap", "three claps"), ("butterfingers", "falling slide-whistle and a dull drop"), ("yawn", "breathy falling yawn"),
              ("rotten_tomato", "wet splat and a drip"), ("wrong_way", "two falling buzzer notes")]
    for eid, use in sounds:
        w = ROOT / f"assets/sfx/emote/emote_{eid}.wav"
        L.append(f"| `res://assets/sfx/emote/emote_{eid}.wav` | WAV, {wav_len(w)} | - | - | Emote sound: {use} |")
    L.append("")
    return L


TRIALS_SECTION = trials_section()


# Dice bags (gen_dice_bags.py), looked up through DiceBagArt (ui/fight/dice_bag_art.gd).
def dice_bag_section() -> list[str]:
    import gen_dice_bags as g
    L = ["", "## Dice bags", "",
         "`data/art/dice_bag_art.tres` (`DiceBagArt`, `ui/fight/dice_bag_art.gd`) maps each dice group id (`DiceGroupData.id`) to a bag style and names every file below; "
         "`DiceBagArt.style_for_index()` gives a bag's style from its style index, `DiceBagArt.belt_styles()` gives the styles for one belt with no style twice (up to eight), and `DiceBagArt.key_for_slot()` gives the key (1 to 6) of a bag by belt position. Files are found through `AssetLookup.find`, so a missing file gives null and the caller draws a shape in `DiceBagArt.colour()`. "
         "Die overlays are keyed by die category (`d2` to `d12`, as the table HUD's dice folders), use the die body canvas (160 × 160 at 2×, die centre = canvas centre) and draw over the body in this order: rim band, wear, then the face icon and the glyph at `DiceBagArt.glyph_rect()`. "
         "Key numbers are separate overlays because they follow belt order: draw `bag_key_<n>.svg` over the bag icon or sprite (same 128 × 128 geometry, scaled with it) and `tag_key_<n>.svg` over `tag.svg`; bags after the sixth have none, and dice never show a key. "
         "See the [art and audio guide](../art-audio-guide.md#24-dice-bags) for the palette.", "",
         "| Style | Groups | Files |", "|---|---|---|"]
    for sid, (name, cloth, _src, pat, gl) in g.STYLES.items():
        groups = ", ".join(f"`{k}`" for k, v in g.GROUPS.items() if v == sid)
        L.append(f"| {name} (`{sid}`, `{cloth}`, {pat}, {gl}) | {groups} | `res://assets/dice/bags/{sid}/bag_icon.svg` (128 × 128), `bag.png` (256 × 256), "
                 f"`tag.svg` (72 × 102), `die_glyph.svg` (32 × 32), `edge_<category>.svg` (160 × 160) |")
    L += ["", "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for p in sorted((ROOT / "assets/dice/wear").glob("*.svg")):
        what = "bag icon or sprite" if p.stem.startswith("bag_") else p.stem.rsplit("_", 1)[0] + " die body"
        L.append(f"| `res://assets/dice/wear/{p.name}` | SVG overlay | {svg_size(p)} | centre | Wear `{p.stem.rsplit('_', 1)[1]}` over the {what} |")
    for p in sorted((ROOT / "assets/dice/keys").glob("*.svg"), key=lambda q: (q.stem[:3], int(q.stem.rsplit("_", 1)[1]))):
        n = p.stem.rsplit("_", 1)[1]
        over = "`bag_icon.svg` or `bag.png`" if p.stem.startswith("bag_") else "`tag.svg`"
        L.append(f"| `res://assets/dice/keys/{p.name}` | SVG overlay | {svg_size(p)} | top left, over {over} | Bag in belt slot {n}: key number {n} on the tag plate |")
    L.append(f"| `res://assets/dice/marks/weight_plug.svg` | SVG | {svg_size(ROOT / 'assets/dice/marks/weight_plug.svg')} | centre | Weighted die: small brass plug on the heavy face |")
    L.append(f"| `res://docs/art/dice_bag_check.png` | PNG | - | - | Check sheet: every group as normal, grayscale and colour-blind simulations (`tools/art/check_dice_bags.py`) |")
    # Rarity: tag, drawstring, glyphs and glow per class, reveal flash and sting (AssetLookup.rarity_tag, rarity_tag_glyph,
    # rarity_drawstring, rarity_glow, bag_reveal_vfx, bag_reveal_sting; null for a missing file or an unknown class).
    for cls in g.RARITIES:
        name = g.RARITY[cls][0]
        n = g.RARITIES.index(cls) + 1
        base = f"assets/dice/rarity/{cls}"
        L.append(f"| `res://{base}/tag.svg` | SVG | {svg_size(ROOT / base / 'tag.svg')} | top left, the tag fills the top 72 × 102 as `tag.svg` | {name} rarity tag alone ({n} rivet{'s' if n > 1 else ''}, empty key plate): Satchel, bag pool, reveal; `tag_key_<n>.svg` and `tag_glyph_<glyph>.svg` go over it |")
        L.append(f"| `res://{base}/bag_tag.svg` | SVG overlay | {svg_size(ROOT / base / 'bag_tag.svg')} | top left, over `bag_icon.svg` or `bag.png` | {name} rarity tag on the bag, covering the brass tag; `bag_glyph_<glyph>.svg` and `bag_key_<n>.svg` go over it |")
        L.append(f"| `res://{base}/drawstring.svg` | SVG overlay | {svg_size(ROOT / base / 'drawstring.svg')} | top left, over `bag_icon.svg` or `bag.png`, under `bag_tag.svg` | {name} drawstring, covering the leather drawcord |")
        L.append(f"| `res://{base}/tag_glyph_<glyph>.svg`, `bag_glyph_<glyph>.svg` | SVG overlay | as `tag.svg`, `bag_tag.svg` | top left | The bag style's glyph struck in the {name} metal, one per glyph ({', '.join(sorted({s[4] for s in g.STYLES.values()}))}) |")
        if cls in g.GLOW_CLASSES:
            L.append(f"| `res://{base}/tag_glow.svg`, `bag_glow.svg` | SVG overlay | as `tag.svg`, `bag_tag.svg` | top left, between the tag and its glyph | {name} glow: pulse its alpha ({'4' if cls == 'aetherbound' else '6'} s), at rest with reduced motion |")
    for cls in g.RARITIES:
        L.append(f"| `res://assets/vfx/bags/reveal_{cls}.tscn` | Scene (CPUParticles2D) | about 1× hex | origin, on the bag | A {g.RARITY[cls][0]} bag is revealed: one-shot flash, free it after 1.5 s |")
    for cls in g.RARITIES:
        w = ROOT / f"assets/sfx/bags/reveal_{cls}.wav"
        L.append(f"| `res://assets/sfx/bags/reveal_{cls}.wav` | WAV, {wav_len(w)} | - | - | A {g.RARITY[cls][0]} bag is revealed: reveal sting |")
    L.append("")
    return L


# Fall Back and fight objectives (gen_objectives.py), looked up through AssetLookup.
OBJECTIVE_ROWS = [
    ("building_hex_outline", "hex centre (128, 148)", "Defend or Hold: each building hex with HP, over its tile"),
    ("building_hex_fallen", "hex centre (128, 148)", "A building hex at 0 HP: rubble and cracks"),
    ("building_hp_badge", "centre, on the building hex", "Building HP: house glyph, HP number as a Label in `BUILDING_HP_TEXT_RECT`"),
    ("building_hp_bar_under", "centre, under the badge", "Building HP bar track; the notch marks half (the Hold line)"),
    ("building_hp_bar_fill", "left, TextureProgressBar fill", "Building HP bar fill"),
    ("hold_zone_hex_outline", "hex centre (128, 148)", "Hold zone: brass dashed outline on each zone hex"),
    ("hold_zone_hex_fill", "hex centre (128, 148)", "Hold zone: faint brass wash with soft stripes, under telegraphs"),
    ("hold_zone_pennant", "pole foot (24, 120)", "Hold zone: one pennant on the zone's middle hex"),
    ("citizen_protect_ring", "hex centre (128, 148)", "Protect citizens: ring at each citizen's feet"),
    ("citizen_protect_badge", "centre, over the head", "Protect citizens: shield badge over each citizen"),
    ("citizen_exit_hex", "hex centre (128, 148)", "Protect citizens: the exit hex the citizens walk to"),
    ("destroy_target_reticle", "hex centre (128, 148)", "Destroy: brackets round the target's hex"),
    ("destroy_timer_ring_under", "centre", "Destroy timer ring track (8 ticks)"),
    ("destroy_timer_ring_fill", "centre, radial TextureProgressBar", "Destroy timer ring fill, drains clockwise from the top"),
    ("destroy_timer_plate", "centre", "Destroy timer centre: small bell, Bells left as a Label"),
    ("objective_banner", "nine-patch, 48 px margins", "Objective banner plate; icon in the left margin"),
    ("objective_icon_clear", "centre", "Banner icon: Clear (tentacle struck through)"),
    ("objective_icon_defend", "centre", "Banner icon: Defend (house and shield)"),
    ("objective_icon_hold", "centre", "Banner icon: Hold (pennant on a hex)"),
    ("objective_icon_protect_citizens", "centre", "Banner icon: Protect citizens (shield and walking figure)"),
    ("objective_icon_destroy", "centre", "Banner icon: Destroy (crosshair on a cracked bell)"),
]


def objectives_section() -> list[str]:
    L = ["", "## Fall Back and fight objectives", "",
         "Art and sound for Fall Back (core rules 5.8) and the fight objectives (core rules 10.1), generated by `tools/art/gen_objectives.py`. "
         "Every file is found through `AssetLookup` (`fall_back_vfx()`, `fall_back_land_vfx()`, `fall_back_sound()`, `fall_back_landing(blocked)`, "
         "`fall_back_path_step()`, `fall_back_path_arrow()`, `objective_icon(id)`, `objective_banner()`, `building_hex(fallen)`, `building_hp_badge()`, "
         "`building_hp_bar(fill)`, `hold_zone_hex(fill)`, `hold_zone_pennant()`, `citizen_protect_ring()`, `citizen_protect_badge()`, `citizen_exit_hex()`, "
         "`destroy_target_reticle()`, `destroy_timer_ring(fill)`, `destroy_timer_plate()`); a missing file gives null and the caller draws a shape or stays silent. "
         "The Fall Back path preview reuses `ui/telegraphs/paths/path_step_player.svg` and `path_arrow_player.svg`. "
         "See the [art and audio guide](../art-audio-guide.md#29-fall-back-and-fight-objectives). `docs/art/mockups/objective_art.png` shows them on a board.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|",
         "| `res://assets/vfx/fall_back/fall_back.tscn` | Scene (CPUParticles2D) | about 1× hex | origin, faces +x | `FALL_BACK` resolves: at the start hex, turned to the escape direction |",
         "| `res://assets/vfx/fall_back/fall_back_land.tscn` | Scene (CPUParticles2D) | about 1× hex | origin, faces +x | The hero lands at the end of a Fall Back |"]
    w = ROOT / "assets/sfx/fall_back/fall_back.wav"
    L.append(f"| `res://assets/sfx/fall_back/fall_back.wav` | WAV, {wav_len(w)} | - | - | `FALL_BACK` resolves: whoosh and a boot scuff |")
    for name, use in (("fall_back_landing", "Aiming or a fused Fall Back: landing ring, tinted with the caster's player colour"),
                      ("fall_back_blocked", "Landing refused (live telegraph, wall, occupied, unsafe canal): ring on the caster's own hex")):
        p = ROOT / f"assets/ui/telegraphs/fall_back/{name}.svg"
        L.append(f"| `res://assets/ui/telegraphs/fall_back/{name}.svg` | SVG | {svg_size(p)} | hex centre (128, 148) | {use} |")
    for name, piv, use in OBJECTIVE_ROWS:
        p = ROOT / f"assets/ui/objectives/{name}.svg"
        L.append(f"| `res://assets/ui/objectives/{name}.svg` | SVG | {svg_size(p)} | {piv} | {use} |")
    L.append("")
    return L


# Kitchen Witch and Stoker play effects and key caps (gen_cards_decks.py); the deck card art is in card_rows().
KEY_CAP_USE = {"space": "Add a face from the class dice group", "q": "Add a face from bag 1", "w": "Add a face from bag 2 (menus: focus up)",
               "e": "Add a face from bag 3", "r": "Add a face from bag 4", "a": "Menus: focus left", "s": "Menus: focus down",
               "d": "Menus: focus right", "esc": "Cancel the aim; menus: back", "tab": "Next tab (Shift+Tab: previous)",
               "f1": "Open the Codex", "enter": "Confirm", "shift": "With Tab: previous tab", "up": "Focus up", "down": "Focus down",
               "left": "Focus left", "right": "Focus right (Codex: into the entry)"}


def deck_play_section() -> list[str]:
    L = ["", "## Deck play effects and key caps", "",
         "Generated by `tools/art/gen_cards_decks.py`, with the deck card art above. `AssetLookup.card_play_vfx(card_id)` gives a card's play effect "
         "(a one-shot `CPUParticles2D` scene, no scripts: instance it at the hero's hex when the card is played and free it after 1 s), "
         "`card_play_sound(card_id)` its play sound (at most 0.6 s) and `key_cap(key)` a key cap icon (72 px tall at 2×, draw at 0.5). "
         "Each gives null for a missing file: skip the effect, play `sfx/card_play.wav`, or write the key name as a Label. "
         "See the [art and audio guide](../art-audio-guide.md#30-deck-card-art-play-effects-and-key-caps).", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for p in sorted((ROOT / "assets/vfx/cards").glob("*.tscn")):
        L.append(f"| `res://assets/vfx/cards/{p.name}` | Scene (CPUParticles2D) | about 1× hex | origin, at the hero's hex | Card `{p.stem}` played |")
    for p in sorted((ROOT / "assets/sfx/cards").glob("*.wav")):
        L.append(f"| `res://assets/sfx/cards/{p.name}` | WAV, {wav_len(p)} | - | - | Card `{p.stem}` played |")
    for p in sorted((ROOT / "assets/ui/hud/keys").glob("*.svg")):
        use = KEY_CAP_USE.get(p.stem, f"Hand slot {p.stem}: select, press again to fire")
        L.append(f"| `res://assets/ui/hud/keys/{p.name}` | SVG | {svg_size(p)} | top left | Key cap: {use} |")
    L.append("")
    return L


# Card sockets (gen_sockets.py).
SOCKET_TYPE_USE = {"force": "[F] socket, filled by a face with Force", "motion": "[M] socket, filled by a face with Motion",
                   "ward": "[W] socket, filled by a face with Ward", "spring": "[S] socket, filled by a face with Spring",
                   "any": "[Any] socket, filled by any face", "rare": "The card's rare slot, filled by a face with a rare symbol"}
SOCKET_STATE_USE = {"empty": "empty", "valid": "a face that fits is hovered or lit (dashed Lamp halo)",
                    "invalid": "the hovered face fits nothing here (iron rim and a bar)",
                    "filled": "filled: the face icon goes on top at SOCKET_FACE_RECT (16, 16, 80, 80)"}


def socket_section() -> list[str]:
    L = ["", "## Card sockets", "",
         "Generated by `tools/art/gen_sockets.py`. When a card is selected, its sockets sit on the rail above it, the rare slot last. "
         "`AssetLookup.socket(type, state)` gives a socket (types `force`, `motion`, `ward`, `spring`, `any`, `rare`; states `empty`, `valid`, `invalid`, `filled`; "
         "112 × 112 at 2×, draw at `SOCKET_ART_SCALE` 0.5), `socket_rail()` the rail, `socket_needs_badge()` the needs badge, "
         "`socket_fill_vfx()` the fill effect (a one-shot `CPUParticles2D` scene at the socket's centre, free it after 0.5 s), "
         "`socket_fill_sfx()` and `socket_reject_sfx()` the sounds (at most 0.3 s). Each gives null for a missing file: draw plain circles, skip the effect or stay silent. "
         "See the [art and audio guide](../art-audio-guide.md#31-card-sockets). `docs/art/mockups/card_sockets.png` shows them on the table HUD.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for t, tuse in SOCKET_TYPE_USE.items():
        for st, suse in SOCKET_STATE_USE.items():
            p = ROOT / f"assets/ui/hud/sockets/{t}_{st}.svg"
            L.append(f"| `res://assets/ui/hud/sockets/{p.name}` | SVG | {svg_size(p)} | centre | {tuse}: {suse} |")
    for name, piv, use in (("rail", "top left", "1× 9-slice the sockets sit on above the selected card; margins 28 left and right"),
                           ("needs", "centre, on the socket's top right", "A socket the card needs to fire")):
        p = ROOT / f"assets/ui/hud/sockets/{name}.svg"
        L.append(f"| `res://assets/ui/hud/sockets/{p.name}` | SVG | {svg_size(p)} | {piv} | {use} |")
    L.append("| `res://assets/vfx/sockets/socket_fill.tscn` | Scene (CPUParticles2D) | about 1 socket | origin, at the socket's centre | A face goes into a socket |")
    for name, use in (("socket_fill", "A face goes into a socket: brass latch click"),
                      ("socket_reject", "A face fits no socket, or the card has no free socket: two dull knocks")):
        p = ROOT / f"assets/sfx/sockets/{name}.wav"
        L.append(f"| `res://assets/sfx/sockets/{p.name}` | WAV, {wav_len(p)} | - | - | {use} |")
    L.append("")
    return L


# Symbol dice faces (gen_symbol_faces.py): one landed d6 face per face file.
def symbol_faces_section() -> list[str]:
    import gen_symbol_faces as sf
    L = ["", "## Symbol faces", "",
         "Generated by `tools/art/gen_symbol_faces.py` from one glyph per symbol (Force brass piston, Motion teal arrow, Ward steel shield, "
         "Spring copper clock spring, Hook iron grapnel, Fork tuning fork, Poppet stitched doll, Skeleton Key skull-bowed key, Blank dashed ring). "
         "Each face repeats a symbol's glyph for its count; a bright face has a brass rim. The files cover every face of `data/dice/` and every face "
         "the bag generator can build. `AssetLookup.symbol_face(face)` gives the SVG for a face Dictionary, or null when it has no file "
         "(write the face as text instead); `AssetLookup.symbol_face_file(face)` gives the name. 160 × 160 like the other landed d6 faces, each with a PNG copy. "
         "See the [art and audio guide](../art-audio-guide.md#32-symbol-faces). `docs/art/mockups/symbol_faces.png` is the contact sheet.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for name, face in sf.all_faces().items():
        p = ROOT / f"assets/ui/hud/dice/d6/{name}.svg"
        what = "Blank face" if not face else ", ".join(f"{k} x{n}" for k, n in sorted(face.items(), key=lambda kv: (sf.COMMONS + sf.RARES).index(kv[0])))
        L.append(f"| `res://assets/ui/hud/dice/d6/{name}.svg` (+ `.png`) | SVG, PNG | {svg_size(p)} | centre | Landed d6 face: {what} |")
    L.append("")
    return L


# Projectiles (gen_projectiles.py): bodies, path pieces and sounds (art guide section 28).
PROJECTILE_LOOK = {"bilge_gob": "Bilge Spitter's gob", "corpse_light": "Lantern Angler's corpse light", "round_shot": "Hermit Carronade's round shot",
                   "round_shot_chain": "Hermit Carronade's Chain Shot (two balls one hex apart, 192 × 448)", "ember": "Lamplighter's ember",
                   "clinker": "Stoker's clinker", "drift_log": "Lockkeeper's drift log"}
PROJECTILE_SOUND_USE = {"launch": "fired, at the muzzle hex", "hit": "hits a unit", "wall": "hits a wall or building", "fizzle": "reaches the end of its range"}


def projectiles_section() -> list[str]:
    import gen_projectiles as gp
    L = ["", "## Projectiles", "",
         "Generated by `tools/art/gen_projectiles.py`. `AssetLookup.projectile_frames(id)` gives a body (`idle` wobble, loops; `lunge`, 0.15 s on each step), "
         "192 × 192 PNG frames at 2× (draw at 0.5), centred and facing east: rotate it to the shot's facing. `projectile_rim_frames(&\"ember\")` is the ember's white rim, "
         "modulated with the player colour. `projectile_path(hero, piece)` gives a path piece on the hex canvas, facing east (hero pieces are white: modulate with the player colour). "
         "`projectile_sound(id, kind)`, `projectile_step_tick(hero)`, `projectile_front_warning()` and `projectile_clash_sound()` give the sounds. "
         "Each gives null for a missing file: draw a dot or a plain line, or stay silent. "
         "See the [art and audio guide](../art-audio-guide.md#28-projectiles). `docs/art/mockups/projectiles.png` shows them on a board.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for key in gp.BODIES + [f"{r}_rim" for r in gp.RIMS]:
        owner = "ember" if key == "ember_rim" else key
        look = "Ember's rim, tinted with the player colour" if key == "ember_rim" else PROJECTILE_LOOK[key]
        size = "192 × 448" if key == "round_shot_chain" else "192 × 192"
        L.append(f"| `res://assets/sprites/projectiles/{owner}/{key}_frames.tres` | SpriteFrames | idle 2, lunge 2 | centre | {look}: body in flight |")
        for anim, (n, _, _) in gp.ANIMS.items():
            for i in range(n):
                L.append(f"| `res://{gp.frame_name(key, anim, i)}` | PNG, {anim} frame {i} | {size} | centre | {look} |")
    for owner in ("monster", "hero"):
        for piece in ("straight", "turn_left", "turn_right", "end"):
            p = ROOT / f"assets/ui/projectiles/path_{owner}_{piece}.svg"
            tint = "Aimed orange with hatch" if owner == "monster" else "white, modulate with the player colour"
            L.append(f"| `res://assets/ui/projectiles/{p.name}` | SVG | {svg_size(p)} | hex centre (128, 148) | Path of a {owner} shot, {piece.replace('_', ' ')} piece ({tint}) |")
    shared = {"step_tick_monster": "A step where only monster shots move: low woody tick, under the music",
              "step_tick_hero": "A step where a hero's shot moves: higher glassy tick, under the music",
              "front_warning": "Last 0.5 s before a shot steps into a hero's hex, on that hero's layer",
              "clash": "Two shots clash, for everyone"}
    for name, use in shared.items():
        p = ROOT / f"assets/sfx/projectiles/{name}.wav"
        L.append(f"| `res://assets/sfx/projectiles/{p.name}` | WAV, {wav_len(p)} | - | - | {use} |")
    for pid in gp.IDS:
        for kind in gp.SOUND_KINDS:
            p = ROOT / f"assets/sfx/projectiles/{pid}_{kind}.wav"
            L.append(f"| `res://assets/sfx/projectiles/{p.name}` | WAV, {wav_len(p)} | - | - | {PROJECTILE_LOOK[pid]} {PROJECTILE_SOUND_USE[kind]} |")
    L.append("")
    return L


# Card element badges (gen_element_badges.py).
def element_badges_section() -> list[str]:
    import gen_element_badges as eb
    L = ["", "## Card element badges", "",
         "Generated by `tools/art/gen_element_badges.py`. `AssetLookup.element_badge(element_id)` gives an element's badge; draw it into "
         "`AssetLookup.CARD_ELEMENT_RECTS` (first and second element, 48 × 48 in 2× frame pixels). `AssetLookup.card_elements(card)` gives a card's "
         "elements from its effects. Null for a missing file: show no badge. "
         "See the [art and audio guide](../art-audio-guide.md#33-card-element-badges). `docs/art/mockups/element_badges.png` is the contact sheet.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for el in eb.element_ids():
        p = ROOT / f"assets/ui/hud/cards/elements/{el}.svg"
        L.append(f"| `res://assets/ui/hud/cards/elements/{p.name}` | SVG | {svg_size(p)} | top left, in a CARD_ELEMENT_RECTS rect | Card whose effects hit with {el.capitalize()} |")
    L.append("")
    return L


# Layered pop (gen_layered_pop.py).
def layered_pop_section() -> list[str]:
    L = ["", "## Layered pop", "",
         "Generated by `tools/art/gen_layered_pop.py`. The Layered pop of [The First Night](../campaign/first-night.md) section 1.5. "
         "`AssetLookup.layered_pop_vfx()` gives the scene (origin on the monster's first status pip; hide the flares past its pip count, "
         "set `Word.position.x` to the middle of the row, free it after 0.9 s), `layer_status_note(index)` the rising note for pip 0 to 5 "
         "and `layer_sting()` the sting after the last note; chain escalation pitches them up by up to 3 semitones. "
         "Null for a missing file: show the plain pop word, stay silent. "
         "See the [art and audio guide](../art-audio-guide.md#34-layered-pop). `docs/art/mockups/layered_pop.png` shows it over time.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|",
         "| `res://assets/vfx/layered/layered_pop.tscn` | Scene (Label, Sprite2D, AnimationPlayer) | 0.9 s | the first status pip | A third different status lands on one monster |"]
    p = ROOT / "assets/vfx/layered/pip_flare.svg"
    L.append(f"| `res://assets/vfx/layered/{p.name}` | SVG | {svg_size(p)} | centre | Brass flare on each pip in turn, used by the scene |")
    for i in range(6):
        p = ROOT / f"assets/sfx/layered/layer_status_note_{i}.wav"
        L.append(f"| `res://assets/sfx/layered/{p.name}` | WAV, {wav_len(p)} | - | - | Layered pop: note for status pip {i + 1}, rising |")
    p = ROOT / "assets/sfx/layered/layer_sting.wav"
    L.append(f"| `res://assets/sfx/layered/{p.name}` | WAV, {wav_len(p)} | - | - | Layered pop: the layer sting after the last note |")
    L.append("")
    return L


# Night 1 intent readability (gen_intent_telegraphs.py).
def intent_telegraph_section() -> list[str]:
    import gen_intent_telegraphs as it
    L = ["", "## Intent readability", "",
         "Generated by `tools/art/gen_intent_telegraphs.py`. `IntentTelegraphArt` (`ui/fight/intent_telegraph_art.gd`, table `data/art/intent_telegraphs.tres`) "
         "gives each Night 1 intent its attack kind, its wind-up SpriteFrames per monster frames and an outline fix; `kind_glyph(kind)`, `escalate_rim()`, "
         "`final_ticks()` and `windup(frames_name, intent_id)` return null for a missing file. The board draws the glyphs and the rim; `TelegraphCues` "
         "(`ui/fight/telegraph_cues.gd`) swaps in the wind-up and plays the ticks. "
         "See the [art and audio guide](../art-audio-guide.md#35-intent-readability). `docs/art/mockups/night1_telegraphs.png` shows every intent at 0 s, 1 s and 2.5 s.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for k in it.KINDS:
        p = ROOT / (it.KINDS_DIR % k)
        L.append(f"| `res://{it.KINDS_DIR % k}` | SVG | {svg_size(p)} | centre, draw at HEX_ART_SCALE | Attack-kind glyph `{k}` on every threatened hex and over the attacker |")
    p = ROOT / f"assets/sfx/{it.TICKS}.wav"
    L.append(f"| `res://assets/sfx/{it.TICKS}.wav` | WAV, {wav_len(p)} | - | - | Three rising ticks ending on the impact, once per due moment of monster intents (sound layer 1) |")
    for (frames, iid) in it.POSES:
        L.append(f"| `{it.windup_tres(frames, iid)}` | SpriteFrames (`windup` 2 frames, `idle` held) | {'512 × 592' if frames in it.BOSS else '256 × 296'} | feet as the monster's own frames | Wind-up of `{iid}` on `{frames}` |")
    L.append(f"| `res://{it.TABLE}` | IntentTelegraphArt | - | - | Kind, wind-ups and outline fix per intent |")
    L.append("")
    return L


# Night 1 audio (gen_night1_audio.py): intent wind-up sounds and class hit-confirms.
def night1_audio_section() -> list[str]:
    import gen_night1_audio as au
    L = ["", "## Night 1 audio", "",
         "Generated by `tools/art/gen_night1_audio.py`. `AssetLookup.monster_windup_sound(monster_id, intent_id)` and `class_hit_confirm(class_id)` "
         "return null for a missing id or file, and the fight screen stays silent. `WindupSounds` (`ui/fight/windup_sounds.gd`) plays a wind-up on the board "
         "at the monster (panned by its place on screen) from the telegraph's first frame until it resolves, keeping the play position at 2.5 s minus the time left; "
         "the fight screen plays the hitting hero's hit-confirm on every card hit on a monster. "
         "See the [art and audio guide](../art-audio-guide.md#36-night-1-audio).", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for monster, intent, kind, _v in au.intent_list():
        p = ROOT / f"{au.WINDUP_DIR}/{monster}/{intent}.wav"
        L.append(f"| `res://{au.WINDUP_DIR}/{monster}/{intent}.wav` | WAV, {wav_len(p)} | - | - | Wind-up of `{intent}`: {kind} family, {monster.replace('_', ' ')} voice; body loops every 0.625 s, last 0.75 s escalates |")
    for cls, (_fn, desc) in au.HITS.items():
        p = ROOT / f"{au.HIT_DIR}/{cls}.wav"
        L.append(f"| `res://{au.HIT_DIR}/{cls}.wav` | WAV, {wav_len(p)} | - | - | {cls.replace('_', ' ').capitalize()} hit-confirm: {desc} |")
    L.append("")
    return L



# Night 1 story intro (gen_story_intro.py, gen_intro_music.py): the added panels and the music cue.
def night1_intro_section() -> list[str]:
    import gen_story_intro as si
    L = ["", "## Night 1 story intro", "",
         "The intro (`data/campaign/night1_intro.tres`) is eight timed panels, about 60 s: four from `gen_story.py` (`panel_01` to `panel_04`), "
         "the three below from `tools/art/gen_story_intro.py`, and the bridge (`panel_05`). Each panel names its painting in `StoryPanelData.art`; "
         "`AssetLookup.story_panel(sequence_id, index, art)` and `story_music(sequence_id)` return null for a missing file, and the story screen then "
         "shows the picture's description or plays no music. See the [art and audio guide](../art-audio-guide.md#19-story-panels-and-class-poses).", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for name, fn in si.PANELS.items():
        doc = " ".join(fn.__doc__.split())
        L.append(f"| `res://{si.OUT % name}` | PNG, 256 colours | 1920 × 1080 | top left | Intro panel: {doc} |")
    L.append(f"| `res://assets/music/night1/intro.ogg` | OGG Vorbis stereo, {ogg_len(ROOT / 'assets/music/night1/intro.ogg')} | - | - | "
             "Intro cue under the eight panels: the Constant's toll on every 5 s Bell, the Leviathan's drone, the Choir's wrong-tuned bells from 24 s; "
             "ends on A on the Night 1 Bell grid (`tools/art/gen_intro_music.py`) |")
    L.append(f"| `{si.SHEET}` | PNG | - | - | Contact sheet: every intro panel with its narration, time and camera move |")
    L.append("")
    return L


# Night 1 outro panel 4 (gen_story_outro.py) and the boss-approach cue (gen_approach_music.py).
def night1_outro_approach_section() -> list[str]:
    import gen_story_outro as so
    L = ["", "## Night 1 outro panel 4 and boss-approach cue", "",
         "The outro (`data/campaign/night1_outro.tres`) is `panel_07` to `panel_10`, 10 s each; `panel_10` is painted by `tools/art/gen_story_outro.py`. "
         "The boss approach (`night1_approach`, `panel_06`) plays its cue through `AssetLookup.story_music(&\"night1_approach\")`, which returns null for a missing file. "
         "See the [art and audio guide](../art-audio-guide.md#19-story-panels-and-class-poses).", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    doc = " ".join(so.panel_10.__doc__.split())
    L.append(f"| `res://{so.OUT}` | PNG, 256 colours | 1920 × 1080 | top left | Outro panel 4: {doc} |")
    L.append(f"| `res://assets/music/night1/approach.ogg` | OGG Vorbis stereo, {ogg_len(ROOT / 'assets/music/night1/approach.ogg')} | - | - | "
             "Boss-approach cue: the Constant's toll cracked, detuned and late under the water, the Leviathan's drone; the last Bell rises onto the beat "
             "and ends on A on the Bell grid, into `boss.ogg` (`tools/art/gen_approach_music.py`) |")
    L.append(f"| `{so.SHEET}` | PNG | - | - | Contact sheet: the four outro panels with their narration and times |")
    L.append("")
    return L

def menu_combat_music_section() -> list[str]:
    L = ["", "## Menu and combat music, recorded Bell and dice", "",
         "`MusicController` (owned by `MenuApp`) plays these on the Music bus and crossfades between them; it fades out while a Night 1 fight's stems "
         "or a story cue play. `SfxVariants` picks the recorded Bell and dice variants. Accessors return null for a missing file. "
         "Sources and licences are in the [art and audio guide](../art-audio-guide.md#37-menu-and-combat-music-recorded-bell-and-dice).", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    music = [("menu", "Menu screens, looped: \"Oppressive Gloom\" by Kevin MacLeod (CC BY 4.0)"),
             ("combat_01", "Ordinary fights, looped, alternating with `combat_02`: \"Darkling\" by Kevin MacLeod (CC BY 4.0)"),
             ("combat_02", "Ordinary fights, looped, alternating with `combat_01`: \"Constance\" by Kevin MacLeod (CC BY 4.0)"),
             ("combat_03", "Boss fights and a node's last tide, looped: \"Ossuary 4 - Animate\" by Kevin MacLeod (CC BY 4.0)")]
    for name, ev in music:
        L.append(f"| `res://assets/music/{name}.ogg` | OGG Vorbis stereo, {ogg_len(ROOT / 'assets/music' / (name + '.ogg'))} | - | - | {ev} |")
    L.append("")
    return L

def road_dusk_paint_section() -> list[str]:
    p = ROOT / "assets/ui/trials/heckle_bubble.png"
    data = p.read_bytes()
    size = f"{int.from_bytes(data[16:20], 'big')} × {int.from_bytes(data[20:24], 'big')}"
    return ["", "## Road at Dusk painted pass and heckle bubble", "",
            "`tools/art/gen_road_dusk_paint.py` paints every Road at Dusk picture listed above (same names, sizes and margins) and adds the heckle bubble; "
            "run it after `gen_class_trials.py`, which still makes the emote sounds. `AssetLookup.heckle_bubble()` returns null for a missing file. "
            "See the [art and audio guide](../art-audio-guide.md#27-the-road-at-dusk).", "",
            "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|",
            f"| `res://assets/ui/trials/heckle_bubble.png` | PNG | {size} | nine-patch, margins 88, 40, 40, 62 (left, top, right, bottom); pointer tip (50, 122) | "
            "Enemy heckle bubble (onboarding 4.3): bone fill for dark ink text, iron rim with a canal-green line, spikes at the corners |", ""]


# Night 2, the Brewery Wharves (gen_night2_sprites.py, gen_night2_scenes.py, gen_night2_audio.py).
NIGHT2_SOUND_USE = {
    "bosses/vat_mother_shift_bell": "The Vat-Mother's shift bell rings on its own, off the Constant's beat, over the fork's hum",
    "bosses/vat_mother_fork_hum": "The Choir's tuning fork humming in the vat (2.5 s, 4 beats, loops)",
    "bosses/vat_mother_keg_roll": "A keg rolling down the wharf (1.25 s, 2 beats, loops while a keg is in flight)",
    "bosses/vat_mother_keg_reverse": "A hero turns a keg round: wood and brass clank, the keg spinning back",
    "bosses/vat_mother_keg_burst": "A keg bursts on the Vat-Mother or her adds: staves cracking, beer sloshing out",
    "bosses/vat_mother_rise": "The Vat-Mother rises out of the Great Vat at the fight's start",
    "bosses/vat_mother_phase2": "Phase 2: a hoop springs, the bell goes flatter",
    "bosses/vat_mother_phase3": "Phase 3: staves split, the bell flatter still",
    "bosses/vat_mother_approach": "Boss-approach sting: the shift bell, then again late, over the fork",
    "bosses/vat_mother_defeat": "The Vat-Mother sinks: the fork winds down and the Constant rings clean",
    "enemies/drayman_cask_lob": "Drayman heaves a hand-cask up its lobbed arc",
    "enemies/drayman_cask_land": "The hand-cask lands and splits",
    "enemies/hop_bine_pull": "Hop Bine tightens and snaps a unit one hex towards itself",
    "enemies/head_of_froth_split": "Head of Froth splits into two halves on a big hit",
    "enemies/head_of_froth_slosh": "Head of Froth or a split half sloshes on its target",
    "enemies/drayman_shove": "Drayman shoulder-shoves: a heavy thud and a wood-and-leather scrape",
    "enemies/drayman_surface": "A Drayman comes up onto the wharf: heavy boots and black canal water",
    "enemies/hop_bine_lash": "Hop Bine lashes: a wet thorny vine whip-crack",
    "enemies/hop_bine_surface": "A Hop Bine pulls up onto the wharf: wet roots and a canal splash",
    "enemies/froth_swell": "Head of Froth swells: viscous foam rising and bubbling",
    "enemies/froth_spatter": "A split half spatters: a wet frothy burst",
    "enemies/head_of_froth_surface": "A Head of Froth bubbles up out of the wort",
    "bosses/vat_ladle_sweep": "The Vat-Mother sweeps her brass-and-oak ladle through thick wort",
}
NIGHT2_MUSIC_USE = {
    "intro": "Night 2 story intro cue: the Constant and the shift bell rubbing a little off the beat, the wharf at night, the fork's hum under panel 4",
    "approach": "Night 2 boss-approach cue: the shift bell from inside the vat, later each Bell, over the fork; the last Bell lands on the beat on A",
    "ambience": "Bed for Night 2: wort canal, vat bubbles, steam and a crane chain. Plays alone in a phase break and after the room clears",
    "night": "Night 2 loop: wort drone, hop-pluck bass, barrel-hoop ticks, the shift bell on each Bell downbeat",
    "boss": "On top of night while the Vat-Mother is up: barrel toms, brass stabs, a flatter shift bell, the fork beating",
    "peal": "On top of boss in Boiling Over: fast froth, bright brass, the shift bell climbing",
    "phase_sting": "Phase break into Boiling Over: a hoop springs, the shift bell goes flatter, wort surges",
    "boss_defeated": "The Vat-Mother dies: the shift bell settles, the fork winds down, the Constant rings clean",
}


def night2_section() -> list[str]:
    import gen_night2_audio as na
    import gen_night2_scenes as ns
    import gen_night2_sprites as nsp
    import gen_projectiles as gp
    import gen_sprites as gs
    L = ["", "## Night 2: the Brewery Wharves", "",
         "Generated by `tools/art/gen_night2_sprites.py`, `tools/art/gen_night2_scenes.py` and `tools/art/gen_night2_audio.py`. "
         "Monsters use the sprite conventions above (`AssetLookup.enemy_frames(id)`; the Vat-Mother on the boss canvas, one SpriteFrames per phase, "
         "`vat_mother_frames(phase)`), wind-ups use `night2_windup(frames, intent)` and `monster_windup_sound(monster, intent)`, the keg is the projectile "
         "`rolling_keg` (`rolling_keg_frames(reversed)`, `projectile_sound`). Tiles, backdrop, Quiet Choir, story panels and sounds have their own accessors. "
         "Every accessor gives null for a missing file. See the [art and audio guide](../art-audio-guide.md#38-night-2-the-brewery-wharves); "
         "`docs/art/mockups/night2_brewery_wharves.png` shows the arena with every unit, the kegs, the wind-ups and the story panels.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for key in nsp.CHARACTERS:
        folder, name = gs.split_key(key)
        big = name in nsp.BOSS
        size, piv = ("512 × 592", "feet (256, 380)") if big else ("256 × 296", "feet (128, 232)")
        L.append(f"| `res://assets/sprites/{folder}/{name}_frames.tres` | SpriteFrames | 5 animations | {piv} | `AnimatedSprite2D.sprite_frames` for {name.replace('_', ' ')} |")
        for anim, (n, _, _) in gs.ANIMS.items():
            for i in range(n):
                L.append(f"| `res://assets/sprites/{folder}/{name}_{anim}_{i}.png` | PNG, {anim} frame {i} | {size} | {piv} | {ANIM_EVENT[anim]} |")
    for frames, iid in nsp.POSES:
        big = frames in nsp.BOSS
        size = "512 × 592" if big else "256 × 296"
        rel = f"assets/sprites/{nsp.folder(frames)}/windups/{frames}_{iid}"
        L.append(f"| `res://{rel}.tres` | SpriteFrames | windup 2, idle 1 | feet | Wind-up of `{iid}` on {frames.replace('_', ' ')}: from the declare until it resolves |")
        for fr in (0, 1):
            L.append(f"| `res://{rel}_{fr}.png` | PNG, wind-up frame {fr} | {size} | feet | {'Anticipation' if fr == 0 else 'Held pose with its accent'} |")
    for key in nsp.KEGS:
        look = "Rolling Keg turned round by a hero (brass rim, sparks)" if key.endswith("reversed") else "Rolling Keg, the Vat-Mother's (Aimed orange and sludge wake)"
        L.append(f"| `res://{gp.SPRITE_DIR}/{key}/{key}_frames.tres` | SpriteFrames | idle 2, lunge 2 | centre | {look}: body in flight |")
        for anim, (n, _, _) in gp.ANIMS.items():
            for i in range(n):
                L.append(f"| `res://{nsp.keg_frame(key, anim, i)}` | PNG, {anim} frame {i} | 192 × 192 | centre | {look} |")
    for kind in gp.SOUND_KINDS:
        p = ROOT / f"assets/sfx/projectiles/rolling_keg_{kind}.wav"
        L.append(f"| `res://assets/sfx/projectiles/{p.name}` | WAV, {wav_len(p)} | - | - | Rolling Keg {PROJECTILE_SOUND_USE[kind]} |")
    tile_use = {"wharf_planks": "Wharf hex: timber planks", "wort_canal": "Canal hex: wort-sheened black water", "barrel_wall": "Wall hex: stacked barrels (blocks movement)",
                "vat_edge": "The Great Vat's rim (blocks movement; the boss's side)", "wort_spill": "Hazard hex: spilt hot wort"}
    for name in ns.TILES:
        L.append(f"| `res://{ns.TILE_DIR}/{name}.png` | PNG | 256 × 296 | hex centre (128, 148) | {tile_use[name]} |")
    L.append(f"| `res://{ns.ART_DIR}/backdrop.png` | PNG, 256 colours | 1920 × 1080 | top left | Arena backdrop: malt houses, cranes, the Great Vat's gantry and shift bell |")
    for state, use in (("watching", "Quiet Choir on the roof, watching"), ("turned", "Quiet Choir turned away, after each room clear")):
        L.append(f"| `res://{ns.ART_DIR}/quiet_choir_{state}.png` | PNG | 480 × 320 (2×) | feet {ns.QUIET_CHOIR_ANCHOR} on backdrop {ns.QUIET_CHOIR_FEET} | {use} |")
    for name, fn in ns.PANELS.items():
        doc = " ".join(fn.__doc__.split())
        L.append(f"| `res://{ns.STORY_DIR}/{name}.png` | PNG, 256 colours | 1920 × 1080 | top left | Story {name.replace('_0', ' panel ')}: {doc} |")
    for name, use in NIGHT2_SOUND_USE.items():
        p = ROOT / f"assets/sfx/{name}.wav"
        L.append(f"| `res://assets/sfx/{name}.wav` | WAV, {wav_len(p)} | - | - | {use} |")
    for monster, intent, kind, _v in na.WINDUPS:
        p = ROOT / f"assets/sfx/windups/{monster}/{intent}.wav"
        L.append(f"| `res://assets/sfx/windups/{monster}/{intent}.wav` | WAV, {wav_len(p)} | - | - | Wind-up of `{intent}` ({kind}): loops each beat, escalates in the last 0.75 s |")
    for name, use in NIGHT2_MUSIC_USE.items():
        p = ROOT / f"assets/music/night2/{name}.ogg"
        L.append(f"| `res://assets/music/night2/{name}.ogg` | OGG Vorbis stereo, {ogg_len(p)} | - | - | {use} |")
    L.append(f"| `{ns.MOCKUP}` | PNG | 1920 × 1400 | - | Mockup: the arena, every Night 2 unit, the kegs, the wind-ups and the story panels |")
    L.append("")
    return L


# Night 3, the Chancery Cut (gen_night3_sprites.py, gen_night3_scenes.py, gen_night3_audio.py, gen_night3_music.py).
NIGHT3_MUSIC_USE = {
    "ambience": "Bed for Night 3: Chancery canal rain, distant counting-house clockwork and wet-ink stone hum. Plays alone in a phase break and after the room clears",
    "night": "Night 3 loop: dry escapement ticks, bowed low strings and harmonium, sparse brass scale chimes, Closing Bell on each Bell",
    "boss": "On top of night while the Auditor is up: press-thump percussion, dissonant brass ledger chords, mechanical ostinato",
    "peal": "On top of boss in the Closing Bell: bell-tower counter-rhythm, driving strings and percussion",
    "phase_sting": "Auditor phase shift: brass stamp and Closing Bell swell",
    "boss_defeated": "The Auditor dies: ledger-seal crack, then a resolving brass and bell cadence",
}
NIGHT3_SOUND_USE = {
    "bosses/auditor_rise": "The Auditor rises onto the trading floor at the fight's start",
    "bosses/auditor_phase2": "Phase 2: the shutters fall and the Closing Bell rings inside the ribcage",
    "bosses/auditor_closing_bell": "The Closing Bell rings inside the Auditor",
    "bosses/auditor_cosign": "The Auditor co-signs with its nearest clerks: red tapes run out",
    "bosses/auditor_tape_snap": "An Indemnity tape snaps",
    "bosses/auditor_ledger_row": "A ledger row runs wall to wall across the Exchange",
    "bosses/auditor_defeat": "The Auditor falls: the Closing Bell cracks and the Constant rings clean",
    "bosses/auditor_approach": "Boss-approach sting: the Closing Bell, then again late",
    "enemies/witness_tape_snap": "A Witness pair's red tape snaps taut or breaks",
    "enemies/witness_blot": "A Witness clerk blots a monster, turning its next attack",
    "enemies/witness_surface": "A Witness clerk surfaces onto the Exchange floor",
    "enemies/repossessor_foreclose": "The Repossessor forecloses on the fight's building",
    "enemies/repossessor_swing": "The Repossessor swings the confiscated lamp-post",
    "enemies/repossessor_surface": "The Repossessor surfaces onto the Exchange floor",
    "enemies/galley_press_roll": "The Galley Press's ink rollers turn",
    "enemies/galley_press_type_line": "The Galley Press rolls out a line of wet type",
    "enemies/galley_press_surface": "The Galley Press is set down on the Exchange floor",
}


def night3_section() -> list[str]:
    import gen_night3_audio as na
    import gen_night3_scenes as ns
    import gen_night3_sprites as nsp
    import gen_sprites as gs
    L = ["", "## Night 3: the Chancery Cut", "",
         "Generated by `tools/art/gen_night3_sprites.py`, `tools/art/gen_night3_scenes.py`, `tools/art/gen_night3_audio.py` and `tools/art/gen_night3_music.py`. "
         "Monsters use the sprite conventions above (`AssetLookup.enemy_frames(id)`; the Auditor on the boss canvas, one SpriteFrames per phase, "
         "`auditor_frames(phase)`), wind-ups use `night3_windup(frames, intent)` and `monster_windup_sound(monster, intent)`. "
         "Tiles, backdrop, props, story panels, sounds and combat music have their own accessors. "
         "Every accessor gives null for a missing file. See the [art and audio guide](../art-audio-guide.md#39-night-3-the-chancery-cut); "
         "`docs/art/mockups/night3_chancery_cut.png` shows the arena with every unit, the Indemnity padlock, the red tape, the wind-ups and the story panels.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for key in nsp.CHARACTERS:
        folder, name = gs.split_key(key)
        big = name in nsp.BOSS
        size, piv = ("512 × 592", "feet (256, 380)") if big else ("256 × 296", "feet (128, 232)")
        L.append(f"| `res://assets/sprites/{folder}/{name}_frames.tres` | SpriteFrames | 5 animations | {piv} | `AnimatedSprite2D.sprite_frames` for {name.replace('_', ' ')} |")
        for anim, (n, _, _) in gs.ANIMS.items():
            for i in range(n):
                L.append(f"| `res://assets/sprites/{folder}/{name}_{anim}_{i}.png` | PNG, {anim} frame {i} | {size} | {piv} | {ANIM_EVENT[anim]} |")
    for frames, iid in nsp.POSES:
        big = frames in nsp.BOSS
        size = "512 × 592" if big else "256 × 296"
        rel = f"assets/sprites/{nsp.folder(frames)}/windups/{frames}_{iid}"
        L.append(f"| `res://{rel}.tres` | SpriteFrames | windup 2, idle 1 | feet | Wind-up of `{iid}` on {frames.replace('_', ' ')}: from the declare until it resolves |")
        for fr in (0, 1):
            L.append(f"| `res://{rel}_{fr}.png` | PNG, wind-up frame {fr} | {size} | feet | {'Anticipation' if fr == 0 else 'Held pose with its accent'} |")
    tile_use = {"exchange_floor": "Exchange trading-floor hex: slate and marble",
                "chancery_canal": "Canal hex: straight black Chancery water",
                "ledger_wall": "Wall hex: ledger stacks and a brass railing (blocks movement)",
                "counting_house": "Counting-house / Exchange building hex, for Hold fights"}
    for name in ns.TILES:
        L.append(f"| `res://{ns.TILE_DIR}/{name}.png` | PNG | 256 × 296 | hex centre (128, 148) | {tile_use[name]} |")
    L.append(f"| `res://{ns.ART_DIR}/backdrop.png` | PNG, 256 colours | 1920 × 1080 | top left | Arena backdrop: counting-houses over the black canal, the Exchange clock and Closing Bell |")
    L.append(f"| `res://{ns.ART_DIR}/indemnity_padlock.png` | PNG | 256 × 256 (2×) | centre | Padlock badge on the Auditor's health bar while co-signed |")
    L.append(f"| `res://{ns.ART_DIR}/red_tape_tether.png` | PNG | 512 × 64 (2×) | centre, stretch along the line | Red-tape ribbon connecting bound units |")
    for name, fn in ns.PANELS.items():
        doc = " ".join(fn.__doc__.split())
        L.append(f"| `res://{ns.STORY_DIR}/{name}.png` | PNG, 256 colours | 1920 × 1080 | top left | Story {name.replace('_0', ' panel ')}: {doc} |")
    for name, use in NIGHT3_SOUND_USE.items():
        p = ROOT / f"assets/sfx/{name}.wav"
        L.append(f"| `res://assets/sfx/{name}.wav` | WAV, {wav_len(p)} | - | - | {use} |")
    for monster, intent, kind, _v in na.WINDUPS:
        p = ROOT / f"assets/sfx/windups/{monster}/{intent}.wav"
        L.append(f"| `res://assets/sfx/windups/{monster}/{intent}.wav` | WAV, {wav_len(p)} | - | - | Wind-up of `{intent}` ({kind}): loops each beat, escalates in the last 0.75 s |")
    for name, use in (("intro", "Night 3 story intro cue: the Constant and the Closing Bell at the wrong hour, clerks' paper, the black canal"),
                      ("approach", "Night 3 boss-approach cue: the Closing Bell from the trading floor, later each Bell; the last Bell lands on the beat on A")):
        p = ROOT / f"assets/music/night3/{name}.ogg"
        L.append(f"| `res://assets/music/night3/{name}.ogg` | OGG Vorbis stereo, {ogg_len(p)} | - | - | {use} |")
    for name, use in NIGHT3_MUSIC_USE.items():
        p = ROOT / f"assets/music/night3/{name}.ogg"
        L.append(f"| `res://assets/music/night3/{name}.ogg` | OGG Vorbis stereo, {ogg_len(p)} | - | - | {use} |")
    L.append(f"| `{ns.MOCKUP}` | PNG | 1920 × 1400 | - | Mockup: the arena, every Night 3 unit, the padlock, the red tape, the wind-ups and the story panels |")
    L.append("")
    return L


# Night 4, the Foundry Locks (gen_night4_sprites.py, gen_night4_scenes.py, gen_night4_audio.py).
NIGHT4_SOUND_USE = {
    "bosses/unrung_rise": "The Unrung rises in the casting pit at the fight's start: slag, a dull hum, steam",
    "bosses/unrung_mould_shatter": "Bodies break the Mould: clay cracking, brass ringing through",
    "bosses/unrung_phase2": "Phase 2: the Unrung is quenched and rung, the first true peal",
    "bosses/unrung_near_ring": "Near ring: a close sonic blast around the Unrung",
    "bosses/unrung_far_ring": "Far ring: the next Bell's distant ring across the arena",
    "bosses/unrung_slag_pour": "The Unrung pours slag onto marked hexes",
    "bosses/unrung_defeat": "The Unrung cools and cracks in the quench tank; the Constant answers",
    "bosses/unrung_approach": "Boss-approach sting: the unrung bell humming inside clay",
    "enemies/slag_hauler_charge": "Slag Hauler charges along his lane with the barrow",
    "enemies/slag_hauler_dump": "Slag Hauler dumps the crucible",
    "enemies/slag_hauler_surface": "A Slag Hauler surfaces from the canal",
    "enemies/riveter_plate": "Riveter plates a neighbour with a Barnacle shell",
    "enemies/riveter_hammer": "Riveter's hammer hits",
    "enemies/riveter_surface": "A Riveter surfaces from the locks",
    "enemies/kiln_toad_vent": "Kiln Toad fills with steam",
    "enemies/kiln_toad_slam": "Kiln Toad blasts every unit around it outward",
    "enemies/kiln_toad_surface": "A Kiln Toad surfaces from the canal",
}


def night4_section() -> list[str]:
    import gen_night4_audio as na
    import gen_night4_scenes as ns
    import gen_night4_sprites as nsp
    import gen_sprites as gs
    L = ["", "## Night 4: the Foundry Locks", "",
         "Generated by `tools/art/gen_night4_sprites.py`, `tools/art/gen_night4_scenes.py` and `tools/art/gen_night4_audio.py`. "
         "Monsters use the sprite conventions above (`AssetLookup.enemy_frames(id)`; the Unrung on the boss canvas, one SpriteFrames per phase, "
         "`unrung_frames(phase)`), wind-ups use `night4_windup(frames, intent)` and `monster_windup_sound(monster, intent)`. "
         "Tiles, backdrop, accents, story panels, sounds and music have their own accessors. "
         "Every accessor gives null for a missing file. See the [art and audio guide](../art-audio-guide.md#40-night-4-the-foundry-locks); "
         "`docs/art/mockups/night4_foundry_locks.png` shows the arena with every unit, both Unrung phases, the wind-ups and the story panels.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for key in nsp.CHARACTERS:
        folder, name = gs.split_key(key)
        big = name in nsp.BOSS
        size, piv = ("512 × 592", "feet (256, 380)") if big else ("256 × 296", "feet (128, 232)")
        L.append(f"| `res://assets/sprites/{folder}/{name}_frames.tres` | SpriteFrames | 5 animations | {piv} | `AnimatedSprite2D.sprite_frames` for {name.replace('_', ' ')} |")
        for anim, (n, _, _) in gs.ANIMS.items():
            for i in range(n):
                L.append(f"| `res://assets/sprites/{folder}/{name}_{anim}_{i}.png` | PNG, {anim} frame {i} | {size} | {piv} | {ANIM_EVENT[anim]} |")
    for frames, iid in nsp.POSES:
        big = frames in nsp.BOSS
        size = "512 × 592" if big else "256 × 296"
        rel = f"assets/sprites/{nsp.folder(frames)}/windups/{frames}_{iid}"
        L.append(f"| `res://{rel}.tres` | SpriteFrames | windup 2, idle 1 | feet | Wind-up of `{iid}` on {frames.replace('_', ' ')}: from the declare until it resolves |")
        for fr in (0, 1):
            L.append(f"| `res://{rel}_{fr}.png` | PNG, wind-up frame {fr} | {size} | feet | {'Anticipation' if fr == 0 else 'Held pose with its accent'} |")
    tile_use = {"foundry_floor": "Foundry hex: iron and stone floor", "steaming_canal": "Canal hex: steaming foundry water",
                "slag_tile": "Hazard hex: glowing molten slag", "foundry_wall": "Wall hex: foundry wall and crucible stack (blocks movement)",
                "lock_gate": "Lock-gate hex (blocks movement)"}
    for name in ns.TILES:
        L.append(f"| `res://{ns.TILE_DIR}/{name}.png` | PNG | 256 × 296 | hex centre (128, 148) | {tile_use[name]} |")
    L.append(f"| `res://{ns.ART_DIR}/backdrop.png` | PNG, 256 colours | 1920 × 1080 | top left | Arena backdrop: foundries along a canal of locks, chimneys, steam, the casting pit |")
    L.append(f"| `res://{ns.ART_DIR}/barnacle_shell.png` | PNG | 128 × 128 | centre | Barnacle shell overlay on a plated neighbour |")
    L.append(f"| `res://{ns.ART_DIR}/mould_crack.png` | PNG | 128 × 128 | centre | Shattered clay mould accent |")
    for name, fn in ns.PANELS.items():
        doc = " ".join(fn.__doc__.split())
        L.append(f"| `res://{ns.STORY_DIR}/{name}.png` | PNG, 256 colours | 1920 × 1080 | top left | Story {name.replace('_0', ' panel ')}: {doc} |")
    for name, use in NIGHT4_SOUND_USE.items():
        p = ROOT / f"assets/sfx/{name}.wav"
        L.append(f"| `res://assets/sfx/{name}.wav` | WAV, {wav_len(p)} | - | - | {use} |")
    for monster, intent, kind, _v in na.WINDUPS:
        p = ROOT / f"assets/sfx/windups/{monster}/{intent}.wav"
        L.append(f"| `res://assets/sfx/windups/{monster}/{intent}.wav` | WAV, {wav_len(p)} | - | - | Wind-up of `{intent}` ({kind}): loops each beat, escalates in the last 0.75 s |")
    music_use = {
        "intro": "Night 4 story intro cue: foundry night, slag hiss, the unrung hum under panel 4",
        "approach": "Night 4 boss-approach cue: the unrung bell later each Bell, then the pickup",
        "ambience": "Night 4 combat ambience stem: canal, steam, distant hammers (loops)",
        "night": "Night 4 combat night stem (loops)",
        "boss": "Night 4 combat boss stem: the Unrung's dull peal (loops)",
        "peal": "Night 4 combat peal stem (loops)",
        "phase_sting": "Phase sting: the Mould breaks and the Unrung is rung",
        "boss_defeated": "Boss defeated sting: the Unrung cools, the Constant answers",
    }
    for name, use in music_use.items():
        p = ROOT / f"assets/music/night4/{name}.ogg"
        L.append(f"| `res://assets/music/night4/{name}.ogg` | OGG Vorbis stereo, {ogg_len(p)} | - | - | {use} |")
    L.append(f"| `{ns.MOCKUP}` | PNG | 1920 × 1400 | - | Mockup: the arena, every Night 4 unit, both Unrung phases, the wind-ups and the story panels |")
    L.append("")
    return L


def dusk_vignette_section() -> list[str]:
    import gen_dusk_vignettes as dv
    L = ["", "## Dusk vignette art", "",
         "Painted dusk shots for Nights 2 to 5, generated by `tools/art/gen_dusk_vignettes.py`. "
         "Each `data/dusk/night_<n>.tres` wires all ten class `shots` and that night's `together_shot`. "
         "See the [art and audio guide](../art-audio-guide.md#41-dusk-vignette-art); "
         "`docs/art/mockups/dusk_vignettes.png` is the contact sheet.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for cid in dv.HEROES:
        L.append(f"| `res://{dv.ART}/hero_{cid}.png` | PNG, 256 colours | 1920 × 1080 | top left | {dv.HERO_USE[cid]} |")
    for n in dv.NIGHTS:
        L.append(f"| `res://{dv.ART}/night{n}_together.png` | PNG, 256 colours | 1920 × 1080 | top left | {dv.TOGETHER_USE[n]} |")
    L.append(f"| `{dv.MOCKUP}` | PNG | 1920 × 1480 | - | Mockup: the ten hero dusk shots and the four meeting-spot together shots |")
    L.append("")
    return L


NIGHT5_SOUND_USE = {
    "bosses/precentor_rise": "The Precentor takes the tower steps at the finale's start",
    "bosses/precentor_phase2": "Phase 2: the Choir's song becomes audible, a rising wrong chord, the moat boiling",
    "bosses/precentor_phase3": "Phase 3: the baton is cast aside and the Precentor sings with his own ruined voice",
    "bosses/precentor_downbeat": "Downbeat: the Precentor brings the baton down",
    "bosses/precentor_detune": "The Precentor's Detune: the fork a hair flat of the Constant",
    "bosses/precentor_choir_chord": "The Choir's wrong chord under the toll",
    "bosses/precentor_defeat": "The Precentor kneels and falls silent; the Constant starts to come back",
    "bosses/precentor_approach": "Boss-approach sting: the Constant ringing wrong over the moat",
    "bosses/leviathan_surge": "The Leviathan Surge rises through the moat",
    "bosses/leviathan_eye_close": "The last lid closes: the Leviathan's eye shuts",
    "enemies/hush_acolyte_detune": "A Hush Acolyte sings a Detune",
    "enemies/hush_acolyte_call_deep": "A Hush Acolyte calls Spawnlings from the canal",
    "enemies/hush_acolyte_surface": "A Hush Acolyte surfaces",
    "enemies/leviathan_tendril_slam": "A Leviathan Tendril slams the stones",
    "enemies/leviathan_tendril_sweep": "A Leviathan Tendril sweeps the moat's edge",
    "enemies/leviathan_tendril_surface": "A Leviathan Tendril rises from the moat",
    "props/tuning_weight_clang": "A hit on either Tuning Weight: the same deep bronze clang",
}


def night5_section() -> list[str]:
    import gen_night5_audio as na
    import gen_night5_scenes as ns
    import gen_night5_sprites as nsp
    import gen_sprites as gs
    L = ["", "## Night 5: the Constant", "",
         "Generated by `tools/art/gen_night5_sprites.py`, `tools/art/gen_night5_scenes.py` and `tools/art/gen_night5_audio.py`. "
         "Monsters use the sprite conventions above (`AssetLookup.enemy_frames(id)`; the Precentor on the boss canvas, one SpriteFrames per phase, "
         "`precentor_frames(phase)`), wind-ups use `night5_windup(frames, intent)` and `monster_windup_sound(monster, intent)`. "
         "Tiles, backdrop, Tuning Weights, Leviathan eyes, the Detune fork, story panels, sounds and music have their own accessors. "
         "Every accessor gives null for a missing file. See the [art and audio guide](../art-audio-guide.md#42-night-5-the-constant); "
         "`docs/art/mockups/night5_the_constant.png` shows the arena with every unit, the Weights, the eyes, the wind-ups and the story panels.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    for key in nsp.CHARACTERS:
        folder, name = gs.split_key(key)
        big = name in nsp.BOSS
        size, piv = ("512 × 592", "feet (256, 380)") if big else ("256 × 296", "feet (128, 232)")
        L.append(f"| `res://assets/sprites/{folder}/{name}_frames.tres` | SpriteFrames | 5 animations | {piv} | `AnimatedSprite2D.sprite_frames` for {name.replace('_', ' ')} |")
        for anim, (n, _, _) in gs.ANIMS.items():
            for i in range(n):
                L.append(f"| `res://assets/sprites/{folder}/{name}_{anim}_{i}.png` | PNG, {anim} frame {i} | {size} | {piv} | {ANIM_EVENT[anim]} |")
    for frames, iid in nsp.POSES:
        big = frames in nsp.BOSS
        size = "512 × 592" if big else "256 × 296"
        rel = f"assets/sprites/{nsp.folder(frames)}/windups/{frames}_{iid}"
        L.append(f"| `res://{rel}.tres` | SpriteFrames | windup 2, idle 1 | feet | Wind-up of `{iid}` on {frames.replace('_', ' ')}: from the declare until it resolves |")
        for fr in (0, 1):
            L.append(f"| `res://{rel}_{fr}.png` | PNG, wind-up frame {fr} | {size} | feet | {'Anticipation' if fr == 0 else 'Held pose with its accent'} |")
    tile_use = {"tower_stone": "Tower-square hex: worn stone", "moat_canal": "Moat hex: boiling canal water",
                "bell_pillar": "Bell-tower pillar (blocks movement)", "tower_parapet": "Tower parapet (blocks movement)"}
    for name in ns.TILES:
        L.append(f"| `res://{ns.TILE_DIR}/{name}.png` | PNG | 256 × 296 | hex centre (128, 148) | {tile_use[name]} |")
    L.append(f"| `res://{ns.ART_DIR}/backdrop.png` | PNG, 256 colours | 1920 × 1080 | top left | Arena backdrop: the Constant's bell tower at midnight, glowing canals, the Quiet Choir on the stairs |")
    for name, use in (("brass_weight", "The Brass Weight: same silhouette as the Iron Weight, hanging still"),
                      ("iron_weight", "The Iron Weight: same silhouette as the Brass Weight, hanging still"),
                      ("leviathan_eye_closed", "Slumber meter: the Leviathan's eye closed"),
                      ("leviathan_eye_half", "Slumber meter: the Leviathan's eye half open"),
                      ("leviathan_eye_wide", "Slumber meter: the Leviathan's eye wide"),
                      ("detune_fork_icon", "Detune: the tuning-fork icon over the singer and the stave note")):
        L.append(f"| `res://{ns.ART_DIR}/{name}.png` | PNG | see file | centre | {use} |")
    for name, fn in ns.PANELS.items():
        doc = " ".join(fn.__doc__.split())
        L.append(f"| `res://{ns.STORY_DIR}/{name}.png` | PNG, 256 colours | 1920 × 1080 | top left | Story {name.replace('_0', ' panel ')}: {doc} |")
    for name, use in NIGHT5_SOUND_USE.items():
        p = ROOT / f"assets/sfx/{name}.wav"
        L.append(f"| `res://assets/sfx/{name}.wav` | WAV, {wav_len(p)} | - | - | {use} |")
    for monster, intent, kind, _v in na.WINDUPS:
        p = ROOT / f"assets/sfx/windups/{monster}/{intent}.wav"
        L.append(f"| `res://assets/sfx/windups/{monster}/{intent}.wav` | WAV, {wav_len(p)} | - | - | Wind-up of `{intent}` ({kind}): loops each beat, escalates in the last 0.75 s |")
    music_use = {
        "intro": "Night 5 story intro cue: the Constant ringing wrong over Lockhaven's canals",
        "approach": "Night 5 boss-approach cue: the Choir's chord rising under the tower",
        "ambience": "Night 5 combat ambience: the moat and the tower at midnight (loops)",
        "night": "Night 5 combat stem: the night over the square (loops)",
        "boss": "Night 5 combat stem: the Precentor's fight (loops)",
        "peal": "Night 5 combat stem: the rising wrong Choir chord under the toll (loops)",
        "phase_sting": "Phase-break sting",
        "boss_defeated": "The Constant ringing in time and true: the fullest, warmest bell chord in the game",
    }
    for name, use in music_use.items():
        p = ROOT / f"assets/music/night5/{name}.ogg"
        L.append(f"| `res://assets/music/night5/{name}.ogg` | OGG Vorbis stereo, {ogg_len(p)} | - | - | {use} |")
    L.append(f"| `{ns.MOCKUP}` | PNG | 1920 × 1600 | - | Mockup: the arena, every Night 5 unit, the Weights, the eyes, the wind-ups and the story panels |")
    L.append("")
    return L


def screen_art_section() -> list[str]:
    L = ["", "## Combat juice and screen art", "",
         "Painted 1920 × 1080 PNG backdrops and transparent ornamental banners in `assets/art/screens/`. "
         "Every accessor returns null when the file is missing or `AssetLookup.enabled` is false. "
         "See the [art and audio guide](../art-audio-guide.md#43-combat-juice-and-screen-art); "
         "`docs/art/mockups/combat_juice_and_screens.png` is the contact sheet.", "",
         "| File | Type | Size | Pivot | Used for |", "|---|---|---|---|---|"]
    rows = [
        ("title_backdrop", "1920 × 1080", "Title: Lockhaven canals at night, the great Bell tower, gaslamps and rising mist (`AssetLookup.title_backdrop`)"),
        ("long_night_rest_backdrop", "1920 × 1080", "Long Night Rest sanctuary between Endless Watches (`AssetLookup.long_night_rest_backdrop`)"),
        ("long_night_rest_banner", "see file", "Long Night Rest ornamental header (`AssetLookup.long_night_rest_banner`)"),
        ("victory_backdrop", "1920 × 1080", "Dawn over calm canals after a win (`AssetLookup.victory_backdrop`)"),
        ("victory_banner", "see file", "Victory ornamental header (`AssetLookup.victory_banner`)"),
        ("defeat_backdrop", "1920 × 1080", "Rain, extinguished lamps and a rising tide after a loss (`AssetLookup.defeat_backdrop`)"),
        ("defeat_banner", "see file", "Defeat ornamental header (`AssetLookup.defeat_banner`)"),
    ]
    for name, size, use in rows:
        L.append(f"| `res://assets/art/screens/{name}.png` | PNG | {size} | top left | {use} |")
    L.append("| `docs/art/mockups/combat_juice_and_screens.png` | PNG | 1920 × 1480 | - | Mockup: the four screen backdrops, three banners and a combat juice / telegraph preview |")
    L.append("")
    return L


if __name__ == "__main__":
    main()


