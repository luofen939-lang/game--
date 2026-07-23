#!/usr/bin/env python3
"""Generate original deterministic demo audio for 牛马上班记.

No external samples or network assets are used. The WAV files are intentionally
lightweight synthesized placeholders that can later be replaced by studio audio.
"""

from array import array
import math
from pathlib import Path
import random
from typing import Optional
import wave


ROOT = Path(__file__).resolve().parents[1]
SAMPLE_RATE = 22050
TAU = math.tau


def buffer_for(duration: float) -> array:
    return array("f", [0.0]) * int(duration * SAMPLE_RATE)


def envelope(index: int, count: int, attack: float, release: float) -> float:
    attack_count = max(1, int(attack * SAMPLE_RATE))
    release_count = max(1, int(release * SAMPLE_RATE))
    return min(1.0, index / attack_count, (count - index - 1) / release_count)


def add_tone(
    target: array,
    start: float,
    duration: float,
    frequency: float,
    amplitude: float,
    waveform: str = "sine",
    end_frequency: Optional[float] = None,
    attack: float = 0.01,
    release: float = 0.08,
) -> None:
    start_sample = max(0, int(start * SAMPLE_RATE))
    count = min(int(duration * SAMPLE_RATE), len(target) - start_sample)
    if count <= 0:
        return
    phase = 0.0
    end_frequency = frequency if end_frequency is None else end_frequency
    for local in range(count):
        ratio = local / max(1, count - 1)
        current_frequency = frequency + (end_frequency - frequency) * ratio
        phase += TAU * current_frequency / SAMPLE_RATE
        sine = math.sin(phase)
        if waveform == "soft_square":
            value = 0.78 * sine + 0.18 * math.sin(phase * 3.0)
        elif waveform == "triangle":
            value = 2.0 / math.pi * math.asin(sine)
        elif waveform == "pluck":
            value = sine + 0.32 * math.sin(phase * 2.0) + 0.12 * math.sin(phase * 3.0)
        else:
            value = sine
        env = envelope(local, count, attack, release)
        if waveform == "pluck":
            env *= math.exp(-4.2 * ratio)
        target[start_sample + local] += value * amplitude * env


def add_filtered_noise(
    target: array,
    start: float,
    duration: float,
    amplitude: float,
    seed: int,
    smoothing: float = 0.86,
    attack: float = 0.02,
    release: float = 0.08,
) -> None:
    rng = random.Random(seed)
    start_sample = max(0, int(start * SAMPLE_RATE))
    count = min(int(duration * SAMPLE_RATE), len(target) - start_sample)
    value = 0.0
    for local in range(max(0, count)):
        value = value * smoothing + rng.uniform(-1.0, 1.0) * (1.0 - smoothing)
        target[start_sample + local] += value * amplitude * envelope(local, count, attack, release)


def add_kick(target: array, start: float, amplitude: float = 0.34) -> None:
    add_tone(target, start, 0.18, 125.0, amplitude, end_frequency=48.0, release=0.13)


def add_soft_hit(target: array, start: float, weight: float = 1.0) -> None:
    add_tone(target, start, 0.22, 105.0 / weight, 0.28 * weight, end_frequency=48.0, release=0.17)
    add_filtered_noise(target, start, 0.12, 0.13 * weight, 410 + int(start * 100), smoothing=0.72, release=0.1)


def add_chime(target: array, start: float, notes: list[float], spacing: float = 0.12, amplitude: float = 0.18) -> None:
    for index, frequency in enumerate(notes):
        add_tone(target, start + index * spacing, 0.55, frequency, amplitude, "pluck", release=0.28)


def midi(note: int) -> float:
    return 440.0 * (2.0 ** ((note - 69) / 12.0))


def normalize_and_write(path: Path, samples: array, target_peak: float = 0.72) -> None:
    peak = max((abs(value) for value in samples), default=0.0)
    gain = target_peak / peak if peak > 0.00001 else 1.0
    pcm = array("h")
    for value in samples:
        softened = math.tanh(value * gain * 1.08) / math.tanh(1.08)
        pcm.append(int(max(-1.0, min(1.0, softened)) * 32767))
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(SAMPLE_RATE)
        output.writeframes(pcm.tobytes())


def generate_music(name: str, bpm: float, bars: int, progression: list[list[int]], melody: list[int], urgent: bool = False) -> None:
    beat = 60.0 / bpm
    duration = bars * 4 * beat
    track = buffer_for(duration)
    for bar in range(bars):
        bar_start = bar * 4 * beat
        chord = progression[bar % len(progression)]
        # Warm toy-keyboard pad.
        for note in chord:
            add_tone(track, bar_start, beat * 3.85, midi(note), 0.026, "triangle", attack=0.12, release=0.25)
        # Walking bass and soft commute rhythm.
        for beat_index in range(4):
            step = bar_start + beat_index * beat
            add_tone(track, step, beat * 0.62, midi(chord[0] - 12), 0.085, "pluck", release=0.16)
            add_kick(track, step, 0.12 if not urgent else 0.17)
            if beat_index in (1, 3):
                add_filtered_noise(track, step, 0.1, 0.075 if not urgent else 0.1, 8000 + bar * 9 + beat_index, smoothing=0.62, release=0.08)
        # Bell-like melody, deliberately sparse and playful.
        for step_index in range(8):
            if not urgent and step_index in (3, 7) and bar % 2:
                continue
            note = melody[(bar * 8 + step_index) % len(melody)]
            add_tone(track, bar_start + step_index * beat * 0.5, beat * 0.42, midi(note), 0.095, "pluck", release=0.12)
            if urgent and step_index % 2 == 1:
                add_filtered_noise(track, bar_start + step_index * beat * 0.5, 0.035, 0.035, 12000 + bar * 11 + step_index, smoothing=0.35, release=0.025)
    normalize_and_write(ROOT / "assets/audio/music" / f"{name}.wav", track, 0.56)


def generate_ambience(name: str) -> None:
    duration = 16.0
    track = buffer_for(duration)
    # A low, calm city bed common to every zone.
    add_tone(track, 0.0, duration, 48.0, 0.018, release=0.04)
    add_tone(track, 0.0, duration, 73.0, 0.012, release=0.04)
    add_filtered_noise(track, 0.0, duration, 0.14, 31000 + len(name), smoothing=0.965, attack=0.08, release=0.08)

    if name == "city_morning_ambience":
        for index, moment in enumerate((1.2, 4.8, 8.5, 12.7)):
            add_tone(track, moment, 0.18, 1250 + index * 80, 0.08, end_frequency=1780 + index * 90, release=0.08)
            add_tone(track, moment + 0.22, 0.14, 1450, 0.055, end_frequency=1950, release=0.07)
        add_tone(track, 5.5, 4.0, 92.0, 0.04, end_frequency=68.0, attack=0.5, release=0.8)
    elif name == "old_town_ambience":
        add_tone(track, 0.0, duration, 58.0, 0.035)
        for moment in (2.0, 6.0, 10.0, 14.0):
            add_filtered_noise(track, moment, 0.8, 0.18, 32000 + int(moment), smoothing=0.93, release=0.35)
    elif name == "construction_ambience":
        for index, moment in enumerate((1.0, 2.7, 5.2, 7.0, 10.1, 13.4)):
            add_soft_hit(track, moment, 0.55 + (index % 2) * 0.15)
        for moment in (4.0, 4.55, 11.5, 12.05):
            add_tone(track, moment, 0.16, 680.0, 0.075, "soft_square", release=0.08)
    elif name == "commercial_street":
        for index, moment in enumerate((1.5, 5.2, 9.0, 13.0)):
            add_tone(track, moment, 2.1, 120.0 + index * 7, 0.045, end_frequency=78.0, attack=0.35, release=0.55)
        add_chime(track, 3.0, [midi(72), midi(76)], 0.18, 0.04)
        add_chime(track, 11.0, [midi(74), midi(77)], 0.18, 0.04)
    elif name == "subway_ambience":
        add_tone(track, 0.0, duration, 42.0, 0.055)
        add_tone(track, 0.0, duration, 84.0, 0.022)
        add_chime(track, 3.2, [midi(69), midi(72), midi(76)], 0.22, 0.055)
        add_tone(track, 7.0, 5.0, 65.0, 0.055, end_frequency=48.0, attack=0.7, release=1.0)
    elif name == "office_lobby":
        add_tone(track, 0.0, duration, 60.0, 0.028)
        add_tone(track, 0.0, duration, 120.0, 0.012)
        for moment in (2.0, 7.0, 12.0):
            add_chime(track, moment, [midi(79), midi(83)], 0.1, 0.045)
    normalize_and_write(ROOT / "assets/audio/ambience" / f"{name}.wav", track, 0.33)


def make_sfx(name: str) -> array:
    durations = {
        "ui_success": 2.2, "ui_failure": 2.0,
        "horse_victory": 1.1, "cow_victory": 1.1,
        "cow_charge_loop": 1.2, "cow_rope_climb": 1.2,
        "horse_rope_deploy": 0.65,
    }
    track = buffer_for(durations.get(name, 0.55))

    if name in ("horse_step", "cow_step"):
        add_soft_hit(track, 0.015, 0.42 if name.startswith("horse") else 0.62)
    elif name.endswith("_jump"):
        base = 180.0 if name.startswith("horse") else 125.0
        add_tone(track, 0.01, 0.28, base, 0.28, end_frequency=base * 2.1, release=0.1)
    elif "light_land" in name:
        add_soft_hit(track, 0.02, 0.48 if name.startswith("horse") else 0.62)
    elif "heavy_land" in name:
        add_soft_hit(track, 0.015, 0.88 if name.startswith("horse") else 1.05)
        add_tone(track, 0.02, 0.38, 72.0, 0.23, end_frequency=42.0, release=0.3)
    elif name in ("horse_kick_windup", "cow_horn_charge"):
        start = 260.0 if name.startswith("horse") else 145.0
        add_tone(track, 0.01, 0.32, start, 0.18, "triangle", end_frequency=start * 1.55, release=0.08)
    elif name in ("horse_kick_miss", "cow_horn_miss"):
        add_filtered_noise(track, 0.02, 0.28, 0.48, 42001 + len(name), smoothing=0.88, release=0.15)
        add_tone(track, 0.02, 0.24, 520.0, 0.09, end_frequency=210.0, release=0.13)
    elif name in ("horse_kick_hit", "cow_horn_hit", "cow_charge_impact"):
        weight = 1.0 if name == "cow_charge_impact" else 0.84
        add_soft_hit(track, 0.01, weight)
        add_tone(track, 0.035, 0.42, 330.0, 0.18, "soft_square", end_frequency=120.0, release=0.26)
    elif name in ("horse_launched", "cow_kicked"):
        start = 220.0 if name == "horse_launched" else 170.0
        add_tone(track, 0.01, 0.5, start, 0.23, "triangle", end_frequency=start * 3.0, release=0.17)
    elif name in ("horse_wall_hit", "cow_wall_hit"):
        add_soft_hit(track, 0.01, 0.72 if name.startswith("horse") else 0.98)
        add_tone(track, 0.16, 0.28, 510.0, 0.08, end_frequency=350.0, release=0.18)
    elif name == "horse_rope_deploy":
        for index in range(5):
            add_filtered_noise(track, 0.06 + index * 0.085, 0.14, 0.22, 44000 + index, smoothing=0.9, release=0.08)
        add_chime(track, 0.42, [midi(69)], amplitude=0.08)
    elif name == "cow_rope_grab":
        add_filtered_noise(track, 0.01, 0.28, 0.3, 45001, smoothing=0.9, release=0.14)
        add_tone(track, 0.04, 0.25, 160.0, 0.16, end_frequency=105.0, release=0.17)
    elif name == "cow_charge_loop":
        for moment in (0.06, 0.36, 0.66, 0.96):
            add_soft_hit(track, moment, 0.5)
        add_tone(track, 0.0, 1.2, 55.0, 0.055, release=0.03)
    elif name == "cow_rope_climb":
        for index, moment in enumerate((0.08, 0.36, 0.64, 0.92)):
            add_filtered_noise(track, moment, 0.2, 0.24, 46000 + index, smoothing=0.91, release=0.1)
            add_tone(track, moment, 0.16, 145.0, 0.07, end_frequency=105.0, release=0.1)
    elif name.endswith("_victory"):
        root_note = 67 if name.startswith("horse") else 60
        add_chime(track, 0.02, [midi(root_note), midi(root_note + 4), midi(root_note + 7), midi(root_note + 12)], 0.18, 0.17)
    elif name == "ui_hover":
        add_tone(track, 0.005, 0.09, 760.0, 0.14, "pluck", release=0.045)
    elif name == "ui_confirm":
        add_chime(track, 0.005, [midi(72), midi(76)], 0.075, 0.13)
    elif name == "ui_back":
        add_chime(track, 0.005, [midi(72), midi(67)], 0.075, 0.11)
    elif name == "ui_pause":
        add_tone(track, 0.01, 0.16, 330.0, 0.18, "soft_square", release=0.1)
        add_tone(track, 0.07, 0.16, 260.0, 0.14, "soft_square", release=0.1)
    elif name == "ui_checkpoint":
        add_chime(track, 0.02, [midi(67), midi(72), midi(79)], 0.13, 0.16)
    elif name == "ui_success":
        add_chime(track, 0.02, [midi(60), midi(64), midi(67), midi(72), midi(76)], 0.27, 0.18)
        add_tone(track, 1.2, 0.9, midi(60), 0.08, "triangle", release=0.7)
    elif name == "ui_failure":
        add_chime(track, 0.02, [midi(64), midi(62), midi(59)], 0.32, 0.14)
        add_tone(track, 0.9, 0.8, midi(48), 0.08, "triangle", release=0.6)
    elif name == "ui_countdown_warning":
        add_tone(track, 0.005, 0.16, 880.0, 0.16, "pluck", release=0.08)
    return track


def main() -> None:
    music_specs = [
        ("main_menu", 110.0, 24, [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]], [72, 76, 79, 76, 74, 72, 67, 71], False),
        ("level_normal", 126.0, 32, [[62, 66, 69], [59, 62, 66], [55, 59, 62], [57, 61, 64]], [74, 78, 81, 78, 76, 74, 69, 73], False),
        ("level_urgent", 148.0, 24, [[62, 65, 69], [60, 64, 67], [57, 60, 64], [59, 62, 66]], [74, 77, 81, 77, 76, 79, 83, 79], True),
    ]
    for spec in music_specs:
        generate_music(*spec)

    for ambience in (
        "city_morning_ambience", "old_town_ambience", "construction_ambience",
        "commercial_street", "subway_ambience", "office_lobby",
    ):
        generate_ambience(ambience)

    sfx_names = (
        "horse_step", "horse_jump", "horse_light_land", "horse_heavy_land",
        "horse_kick_windup", "horse_kick_miss", "horse_kick_hit", "horse_launched",
        "horse_wall_hit", "horse_rope_deploy", "horse_victory",
        "cow_step", "cow_jump", "cow_light_land", "cow_heavy_land",
        "cow_horn_charge", "cow_horn_miss", "cow_horn_hit", "cow_charge_loop",
        "cow_charge_impact", "cow_wall_hit", "cow_kicked", "cow_rope_grab",
        "cow_rope_climb", "cow_victory",
        "ui_hover", "ui_confirm", "ui_back", "ui_pause", "ui_checkpoint",
        "ui_success", "ui_failure", "ui_countdown_warning",
    )
    for name in sfx_names:
        normalize_and_write(ROOT / "assets/audio/sfx" / f"{name}.wav", make_sfx(name), 0.68)

    print(f"Generated {len(music_specs)} music loops, 6 ambience loops, and {len(sfx_names)} SFX files.")


if __name__ == "__main__":
    main()
