#!/usr/bin/env python3
"""Procedural royalty-free horn audio synthesizer & QA validator for Edgerunners 2079.

Generates 48 kHz mono Ogg Vorbis horn SFX under r6/audioware/Edgerunners2079/sfx/:
  - horn_dixie.ogg   (cb2079_horn_dixie)   : 12-note 5-trumpet automotive air-horn Dixie phrase
  - horn_clown.ogg   (cb2079_horn_clown)   : double-squeeze rubber-bulb nasal reed clown horn
  - horn_airhorn.ogg (cb2079_horn_airhorn) : heavy multi-chime pneumatic truck/train air horn,
                                             engineered for seamless zero-click wrap-around looping

Follows diagnostic-first audio engineering QA:
  - Peak normalized on decoded Ogg Vorbis output to <= -1.50 dBFS (4x true-peak <= -1.0 dBTP)
  - Zero clipped samples, zero DC offset (|mean| < 1e-4)
  - Click-free attack/release edges on one-shots and verified wrap-around seam continuity on loop
  - Optional 192 kbps MP3 ear-check renders (including 3x decoded loop concatenation of airhorn)
"""

from __future__ import annotations

import argparse
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from scipy import signal

SR = 48000
TARGET_PEAK_DBFS = -1.58  # Keeps decoded Vorbis sample peak strictly <= -1.50 dBFS
MAX_ALLOWED_PEAK_DBFS = -1.50
MAX_ALLOWED_TRUE_PEAK_DBTP = -1.00
VORBIS_QUALITY = "8"  # High-quality mono Vorbis (~128-160 kbps) for minimal MDCT boundary ripple


def find_repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def resolve_ffmpeg(explicit: Optional[str]) -> Tuple[Path, Path]:
    candidates: List[Path] = []
    if explicit:
        candidates.append(Path(explicit))
    env_bin = os.environ.get("FFMPEG_BIN")
    if env_bin:
        candidates.append(Path(env_bin))
    which_ff = shutil.which("ffmpeg")
    if which_ff:
        candidates.append(Path(which_ff))
    repo_root = find_repo_root()
    candidates.append(repo_root.parent / "2076-voices" / "tools" / "ffmpeg" / "ffmpeg.exe")
    candidates.append(repo_root.parent / "2076-voices" / "tools" / "ffmpeg" / "ffmpeg")

    for cand in candidates:
        if cand.is_file():
            ffprobe = cand.with_name("ffprobe.exe" if cand.suffix.lower() == ".exe" else "ffprobe")
            if not ffprobe.is_file():
                which_pr = shutil.which("ffprobe")
                if which_pr:
                    ffprobe = Path(which_pr)
            if ffprobe.is_file():
                return cand.resolve(), ffprobe.resolve()
    raise FileNotFoundError(
        "Could not locate ffmpeg + ffprobe. Pass --ffmpeg, set FFMPEG_BIN, "
        "or ensure ../2076-voices/tools/ffmpeg/ffmpeg.exe is present."
    )


def c2_quintic(u: np.ndarray) -> np.ndarray:
    """C2-continuous quintic smoothstep on [0, 1] for click-free fades."""
    u = np.clip(u, 0.0, 1.0)
    return u * u * u * (u * (6.0 * u - 15.0) + 10.0)


def apply_biquad_peak(x: np.ndarray, sr: int, f0: float, gain_db: float, q: float) -> np.ndarray:
    """Audio EQ Cookbook peaking EQ filter."""
    a_lin = 10.0 ** (gain_db / 40.0)
    w0 = 2.0 * math.pi * f0 / sr
    cos_w0 = math.cos(w0)
    alpha = math.sin(w0) / (2.0 * q)
    b0 = 1.0 + alpha * a_lin
    b1 = -2.0 * cos_w0
    b2 = 1.0 - alpha * a_lin
    a0 = 1.0 + alpha / a_lin
    a1 = -2.0 * cos_w0
    a2 = 1.0 - alpha / a_lin
    b = np.array([b0 / a0, b1 / a0, b2 / a0], dtype=np.float64)
    a = np.array([1.0, a1 / a0, a2 / a0], dtype=np.float64)
    return signal.lfilter(b, a, x)


def remove_dc_and_hpf(x: np.ndarray, sr: int, cutoff_hz: float = 40.0) -> np.ndarray:
    sos = signal.butter(4, cutoff_hz / (0.5 * sr), btype="highpass", output="sos")
    y = signal.sosfiltfilt(sos, x)
    return y - np.mean(y)


def gentle_master_limit_4x(x: np.ndarray, sr: int, target_peak_db: float = -1.65) -> np.ndarray:
    """Normalize cleanly, apply mild symmetric 4x true-peak limiting (<= 2 dB GR), and strip DC."""
    y = x - np.mean(x)
    peak = float(np.max(np.abs(y)))
    if peak < 1e-12:
        return y
    # Bring peaks ~1.2 dB above target ceiling so only highest transients kiss the limiter
    ceil_lin = 10.0 ** (target_peak_db / 20.0)
    y = y * ((ceil_lin * 1.12) / peak)

    y_up = signal.resample_poly(y, 4, 1)
    knee = 0.86 * ceil_lin
    mag = np.abs(y_up)
    over = np.maximum(mag - knee, 0.0)
    headroom = ceil_lin - knee
    compressed = np.where(
        mag > knee,
        knee + headroom * np.tanh(over / max(headroom, 1e-9)),
        mag,
    )
    scale = np.where(mag > 1e-12, compressed / mag, 1.0)
    out = signal.resample_poly(y_up * scale, 1, 4)[: len(y)]
    # Post-limiter DC removal so asymmetric waveshaping + limiting never leaves DC offset
    out = remove_dc_and_hpf(out, sr, cutoff_hz=35.0)
    return out


def add_outdoor_early_reflections(x: np.ndarray, sr: int) -> np.ndarray:
    """Tight mono street/hood early reflections so one-shot horns sit naturally outdoors."""
    taps = [
        (0.0068, 0.13),
        (0.0142, -0.095),
        (0.0228, 0.065),
        (0.0345, -0.040),
        (0.0500, 0.022),
    ]
    tail_pad = int(0.085 * sr)
    out = np.zeros(len(x) + tail_pad, dtype=np.float64)
    out[: len(x)] += x
    sos_lp = signal.butter(2, 3100.0 / (0.5 * sr), btype="lowpass", output="sos")
    wet_src = signal.sosfilt(sos_lp, x)
    for delay_s, gain in taps:
        d = int(round(delay_s * sr))
        out[d : d + len(x)] += gain * wet_src
    return out


# ---------------------------------------------------------------------------
# 1. DIXIE HORN (12-note 5-trumpet General Lee air horn)
# ---------------------------------------------------------------------------
def synth_dixie_note(
    freq_hz: float,
    dur_s: float,
    sr: int,
    rng: np.random.Generator,
    is_final: bool = False,
    detune_cents: float = 0.0,
) -> np.ndarray:
    """Synthesize one pneumatic automotive air-horn trumpet blast."""
    release_s = 0.16 if is_final else 0.042
    total_s = dur_s + release_s
    n = int(round(total_s * sr))
    t = np.arange(n, dtype=np.float64) / sr

    f_base = freq_hz * (2.0 ** (detune_cents / 1200.0))

    # Pneumatic air-pressure pitch scoop up on attack + slight droop on release + micro-flutter
    attack_scoop = -44.0 * np.exp(-t / 0.016)
    rel_u = np.clip((t - dur_s) / max(release_s, 1e-4), 0.0, 1.0)
    release_droop = -28.0 * (rel_u ** 1.5)
    flutter = 3.8 * np.sin(2.0 * math.pi * 23.0 * t + rng.uniform(0.0, 2.0 * math.pi))
    cents = attack_scoop + release_droop + flutter
    f_inst = f_base * (2.0 ** (cents / 1200.0))
    phase = 2.0 * math.pi * np.cumsum(f_inst) / sr

    # Amplitude envelope: punchy pneumatic valve transient + natural air-pressure sag
    att_s = 0.014
    att_env = c2_quintic(t / att_s)
    pressure_bump = 1.0 + 0.24 * np.exp(-((t - 0.022) / 0.020) ** 2)
    rel_env = 1.0 - c2_quintic(rel_u)
    env = att_env * pressure_bump * rel_env

    # Automotive metallic/ABS air-trumpet harmonic profile: warm brass body, rolled-off fizz
    harm_weights = [
        (1, 1.00),
        (2, 0.96),
        (3, 0.84),
        (4, 0.62),
        (5, 0.44),
        (6, 0.30),
        (7, 0.20),
        (8, 0.13),
        (9, 0.085),
        (10, 0.055),
        (11, 0.032),
        (12, 0.018),
    ]
    raw = np.zeros(n, dtype=np.float64)
    # Brass flare opens brightly on attack transient and mellows slightly into sustain
    bright_mod = 0.40 + 0.60 * np.clip(env / 1.15, 0.0, 1.15)
    for k, w in harm_weights:
        if k * f_base >= 12000.0:
            break
        ph_k = k * phase + (0.22 * k if k % 2 == 0 else -0.15 * k)
        dyn_w = w * (bright_mod ** (0.35 * max(k - 2, 0)))
        raw += dyn_w * np.sin(ph_k)

    # Balanced diaphragm saturation (odd + subtle even harmonics, zero DC bias)
    raw = raw / max(float(np.std(raw)), 1e-9) * 0.65
    driven = np.tanh(1.18 * raw + 0.08 * (raw * raw))
    driven -= np.mean(driven)

    # Compressed-air valve chuff on attack + subtle breath in sustain
    noise = rng.standard_normal(n)
    sos_air = signal.butter(3, [1200.0 / (0.5 * sr), 4400.0 / (0.5 * sr)], btype="bandpass", output="sos")
    air = signal.sosfilt(sos_air, noise)
    air_env = (0.055 * np.exp(-t / 0.018) + 0.012) * env

    return (driven * env) + (air * air_env)


def build_horn_dixie(sr: int) -> np.ndarray:
    rng = np.random.default_rng(207901)
    # Iconic 12-note 5-trumpet General Lee Dixie melody in Bb major:
    # F5 D5 Bb4 Bb4 Bb4 C5 D5 Eb5 F5 F5 F5 D5
    pitches = {
        "Bb4": (466.16, -3.0),
        "C5": (523.25, +3.5),
        "D5": (587.33, -2.0),
        "Eb5": (622.25, +4.5),
        "F5": (698.46, +2.0),
    }
    # Brisk energetic General Lee 2/4 march rhythm: unit = 0.105s -> ~2.35s total
    u = 0.105
    phrase: List[Tuple[str, float, float]] = [
        ("F5", 1.0, 0.88),
        ("D5", 1.0, 0.88),
        ("Bb4", 2.0, 0.74),  # crisp solenoid re-articulation before repeated Bb4
        ("Bb4", 2.0, 0.74),
        ("Bb4", 1.0, 0.86),
        ("C5", 1.0, 0.88),
        ("D5", 1.0, 0.88),
        ("Eb5", 1.0, 0.88),
        ("F5", 2.0, 0.74),   # crisp solenoid re-articulation before repeated F5
        ("F5", 2.0, 0.74),
        ("F5", 2.0, 0.86),
        ("D5", 4.0, 0.95),   # triumphant held final note
    ]

    lead_in = 0.016
    cursor = lead_in
    events: List[Tuple[int, np.ndarray]] = []
    max_end = 0
    for idx, (note_name, units, gate) in enumerate(phrase):
        freq, detune = pitches[note_name]
        is_final = idx == len(phrase) - 1
        blast = synth_dixie_note(
            freq_hz=freq,
            dur_s=units * u * gate,
            sr=sr,
            rng=rng,
            is_final=is_final,
            detune_cents=detune,
        )
        start_samp = int(round(cursor * sr))
        events.append((start_samp, blast))
        max_end = max(max_end, start_samp + len(blast))
        cursor += units * u

    buf = np.zeros(max_end + int(0.045 * sr), dtype=np.float64)
    for start_samp, blast in events:
        buf[start_samp : start_samp + len(blast)] += blast

    # Automotive under-hood brass horn-flare EQ: warm mid projection, smooth top end
    buf = apply_biquad_peak(buf, sr, f0=920.0, gain_db=3.5, q=1.4)
    buf = apply_biquad_peak(buf, sr, f0=1850.0, gain_db=3.2, q=1.7)
    buf = apply_biquad_peak(buf, sr, f0=3600.0, gain_db=-3.8, q=1.1)
    sos_lp = signal.butter(4, 5400.0 / (0.5 * sr), btype="lowpass", output="sos")
    buf = signal.sosfiltfilt(sos_lp, buf)
    buf = add_outdoor_early_reflections(buf, sr)
    buf = remove_dc_and_hpf(buf, sr, cutoff_hz=180.0)
    buf = gentle_master_limit_4x(buf, sr, target_peak_db=-1.65)

    # Guarantee click-free leading/trailing edges to exact silence (after HPF/limiting)
    fade_in = int(0.010 * sr)
    fade_out = int(0.060 * sr)
    buf[:fade_in] *= c2_quintic(np.linspace(0.0, 1.0, fade_in))
    buf[-fade_out:] *= 1.0 - c2_quintic(np.linspace(0.0, 1.0, fade_out))
    buf -= np.mean(buf)
    buf[0] = 0.0
    buf[-1] = 0.0
    return buf


# ---------------------------------------------------------------------------
# 2. CLOWN HORN (classic double-squeeze nasal rubber-bulb "honk-honk!")
# ---------------------------------------------------------------------------
def synth_clown_honk(
    dur_s: float,
    sr: int,
    rng: np.random.Generator,
    f_start: float,
    f_peak: float,
    f_end: float,
) -> np.ndarray:
    """Synthesize one rubber-bulb metal free-reed clown honk."""
    n = int(round((dur_s + 0.065) * sr))
    t = np.arange(n, dtype=np.float64) / sr
    u = np.clip(t / dur_s, 0.0, 1.0)

    # Hand-squeeze pitch arch: brisk elastic rise into peak, comedic droop on release
    rise_curve = c2_quintic(np.clip(u / 0.26, 0.0, 1.0))
    fall_curve = c2_quintic(np.clip((u - 0.44) / 0.56, 0.0, 1.0))
    f_inst = f_start + (f_peak - f_start) * rise_curve + (f_end - f_peak) * fall_curve
    f_inst *= 1.0 + 0.013 * np.sin(2.0 * math.pi * 33.0 * t + rng.uniform(0.0, 2.0 * math.pi))
    phase = 2.0 * math.pi * np.cumsum(f_inst) / sr

    # Pressure envelope with bouncy rubber-bulb onset and reed-stall release
    att = c2_quintic(np.clip(t / 0.020, 0.0, 1.0))
    rel = 1.0 - c2_quintic(np.clip((t - dur_s * 0.70) / (dur_s * 0.30 + 0.038), 0.0, 1.0))
    reed_flutter = 1.0 + 0.08 * np.sin(2.0 * math.pi * 39.0 * t) * (1.0 - 0.45 * att * rel)
    env = att * rel * reed_flutter

    # Free-reed raw waveform: lean fundamental, bold nasal 2nd..8th harmonics
    harm_weights = [
        (1, 0.45),
        (2, 0.96),
        (3, 1.00),
        (4, 0.82),
        (5, 0.66),
        (6, 0.46),
        (7, 0.34),
        (8, 0.22),
        (9, 0.14),
        (10, 0.08),
    ]
    raw = np.zeros(n, dtype=np.float64)
    for k, w in harm_weights:
        raw += w * np.sin(k * phase + 0.32 * (k - 1))

    raw = raw / max(float(np.std(raw)), 1e-9) * 0.62
    reed = np.tanh(1.75 * raw + 0.22 * (raw * raw))
    reed -= np.mean(reed)

    # Classic conical-bell nasal clown "HONK" formants (warmer, less shrill at 3 kHz)
    honk = apply_biquad_peak(reed, sr, f0=860.0, gain_db=7.5, q=2.5)
    honk = apply_biquad_peak(honk, sr, f0=1680.0, gain_db=5.8, q=2.6)
    honk = apply_biquad_peak(honk, sr, f0=2900.0, gain_db=-1.5, q=1.5)
    honk = apply_biquad_peak(honk, sr, f0=410.0, gain_db=-3.5, q=1.2)

    # Rubber-bulb air puff at leading edge
    puff_noise = rng.standard_normal(n)
    sos_puff = signal.butter(3, [850.0 / (0.5 * sr), 3800.0 / (0.5 * sr)], btype="bandpass", output="sos")
    puff = signal.sosfilt(sos_puff, puff_noise)
    puff_env = 0.060 * np.exp(-((t - 0.014) / 0.017) ** 2) + 0.014 * env

    return honk * env + puff * puff_env


def build_horn_clown(sr: int) -> np.ndarray:
    rng = np.random.default_rng(207902)
    # Double-squeeze "HONK - HOOONK!"
    h1 = synth_clown_honk(dur_s=0.21, sr=sr, rng=rng, f_start=382.0, f_peak=440.0, f_end=390.0)
    h2 = synth_clown_honk(dur_s=0.35, sr=sr, rng=rng, f_start=370.0, f_peak=424.0, f_end=305.0)

    t1 = int(0.018 * sr)
    t2 = int(0.320 * sr)
    total_n = max(t1 + len(h1), t2 + len(h2)) + int(0.055 * sr)
    buf = np.zeros(total_n, dtype=np.float64)
    buf[t1 : t1 + len(h1)] += 0.95 * h1
    buf[t2 : t2 + len(h2)] += 1.00 * h2

    # Subtle rubber-bulb rebound air suction between squeezes
    inh_start = int(0.240 * sr)
    inh_len = int(0.075 * sr)
    inh_t = np.linspace(0.0, 1.0, inh_len)
    inh_noise = rng.standard_normal(inh_len)
    sos_inh = signal.butter(3, [1100.0 / (0.5 * sr), 3000.0 / (0.5 * sr)], btype="bandpass", output="sos")
    inh = signal.sosfilt(sos_inh, inh_noise) * (np.sin(math.pi * inh_t) ** 2)
    buf[inh_start : inh_start + inh_len] += 0.020 * inh

    sos_lp = signal.butter(4, 5200.0 / (0.5 * sr), btype="lowpass", output="sos")
    buf = signal.sosfiltfilt(sos_lp, buf)
    buf = add_outdoor_early_reflections(buf, sr)
    buf = remove_dc_and_hpf(buf, sr, cutoff_hz=150.0)
    buf = gentle_master_limit_4x(buf, sr, target_peak_db=-1.65)

    fade_in = int(0.010 * sr)
    fade_out = int(0.055 * sr)
    buf[:fade_in] *= c2_quintic(np.linspace(0.0, 1.0, fade_in))
    buf[-fade_out:] *= 1.0 - c2_quintic(np.linspace(0.0, 1.0, fade_out))
    buf -= np.mean(buf)
    buf[0] = 0.0
    buf[-1] = 0.0
    return buf


# ---------------------------------------------------------------------------
# 3. AIR HORN (heavy multi-chime pneumatic truck/train horn, seamless loop)
# ---------------------------------------------------------------------------
def circular_eq_fft(x: np.ndarray, sr: int) -> np.ndarray:
    """Zero-phase circular FFT EQ so periodicity across sample N-1 -> 0 stays exact."""
    n = len(x)
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)

    with np.errstate(divide="ignore", invalid="ignore"):
        hp = np.where(freqs > 0.0, 1.0 / np.sqrt(1.0 + (95.0 / np.maximum(freqs, 1e-6)) ** 8), 0.0)
        lp = 1.0 / np.sqrt(1.0 + (freqs / 5600.0) ** 8)

    def gauss_bump(f_arr: np.ndarray, f0: float, width_oct: float, gain_db: float) -> np.ndarray:
        oct_dist = np.log2(np.maximum(f_arr, 1.0) / f0)
        return 10.0 ** ((gain_db / 20.0) * np.exp(-0.5 * (oct_dist / width_oct) ** 2))

    # Aggressive cast-aluminum locomotive/semi-truck air-horn bell resonance
    eq = (
        hp
        * lp
        * gauss_bump(freqs, 260.0, 0.42, +2.0)   # chesty rig low-end weight
        * gauss_bump(freqs, 820.0, 0.36, +4.2)   # raw cast-metal horn throat bark
        * gauss_bump(freqs, 1580.0, 0.38, +4.5)  # snarling air-horn midrange projection
        * gauss_bump(freqs, 2750.0, 0.35, +2.6)  # bright highway-piercing edge
        * gauss_bump(freqs, 4300.0, 0.45, -3.5)  # tame synthetic fizz
    )
    eq[0] = 0.0  # Exact zero DC bin
    return np.fft.irfft(spec * eq, n=n)


def build_horn_airhorn(sr: int) -> np.ndarray:
    """Synthesize a 2.000s (96000-sample) seamless-loop heavy pneumatic truck/train air horn.

    Voiced after classic Nathan K3LA / heavy semi-truck multi-chime horns with paired
    twin-trumpet detuned chimes (every component quantized to exact 0.5 Hz multiples)
    plus circularly periodic brass diaphragm snarl and compressed-air turbulence.
    """
    rng = np.random.default_rng(207903)
    loop_s = 2.0
    n = int(round(loop_s * sr))  # 96000 samples exact -> 0.5 Hz frequency grid
    t = np.arange(n, dtype=np.float64) / sr

    # Nathan K3LA + heavy semi-truck air-horn chord (exact 0.5 Hz multiples):
    # F#3/B3 truck base + snarling D#4/F#4/B4 K3LA chimes + slightly detuned twin brass bells
    # producing aggressive organic 1.0-1.5 Hz pneumatic beating (exact integer cycles/2s!).
    chimes = [
        # (freq_hz, amp, harmonic_rolloff, phase0)
        (185.0, 0.44, 0.84, 0.15),   # 370 cyc — deep rig sub-chime (F#3)
        (247.0, 0.82, 0.86, 1.05),   # 494 cyc — heavy semi-truck low horn (B3)
        (311.0, 0.96, 0.88, 0.42),   # 622 cyc — K3LA chime 1 (D#4)
        (312.0, 0.45, 0.86, 2.18),   # 624 cyc — detuned twin (+5.5c -> 1.0 Hz gritty truck growl!)
        (370.0, 0.92, 0.88, 1.74),   # 740 cyc — K3LA chime 2 (F#4)
        (494.0, 0.78, 0.87, 0.88),   # 988 cyc — K3LA chime 3 (B4)
        (495.5, 0.36, 0.85, 2.91),   # 991 cyc — detuned twin (+5.2c -> 1.5 Hz high brass shimmer!)
    ]

    # Periodic pneumatic compressor/diaphragm turbulence (exact integer cycles in 2.0s)
    amp_shimmer = (
        1.0
        + 0.032 * np.sin(2.0 * math.pi * 3.5 * t + 0.4)
        + 0.022 * np.sin(2.0 * math.pi * 8.5 * t + 1.9)
        + 0.014 * np.sin(2.0 * math.pi * 19.5 * t + 0.8)  # subtle diaphragm buzz
    )
    pm_buzz = (
        0.014 * np.sin(2.0 * math.pi * 2.0 * t + 0.7)
        + 0.008 * np.sin(2.0 * math.pi * 7.5 * t + 2.2)
    )

    raw = np.zeros(n, dtype=np.float64)
    for f0, amp, roll, ph0 in chimes:
        chime_sig = np.zeros(n, dtype=np.float64)
        for k in range(1, 18):
            fk = k * f0
            if fk >= 12000.0:
                break
            # Emphasize brassy 2nd-6th harmonics for snarling metallic air-horn projection
            brass_shape = (1.28 if 2 <= k <= 6 else 1.0) * (roll ** (k - 1)) / (k ** 0.45)
            chime_sig += brass_shape * np.sin(2.0 * math.pi * fk * t + ph0 * k + k * pm_buzz)
        raw += amp * chime_sig

    # Circularly-periodic compressed-air turbulence & reed-rasp layer in rFFT domain
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)
    noise_mag = np.exp(-0.5 * ((np.log2(np.maximum(freqs, 1.0) / 1900.0)) / 0.82) ** 2)
    noise_mag *= (freqs >= 650.0) & (freqs <= 6200.0)
    rand_phases = rng.uniform(0.0, 2.0 * math.pi, size=len(freqs))
    noise_spec = noise_mag * np.exp(1j * rand_phases)
    noise_spec[0] = 0.0
    if n % 2 == 0:
        noise_spec[-1] = 0.0
    air_roar = np.fft.irfft(noise_spec, n=n)
    air_roar /= max(float(np.std(air_roar)), 1e-12)

    # Combine tones + pneumatic air roar, apply balanced brass-diaphragm saturation
    combined = (raw * amp_shimmer)
    combined /= max(float(np.std(combined)), 1e-12)
    combined += 0.11 * air_roar
    driven = np.tanh(1.42 * combined + 0.06 * (combined * combined))
    driven -= np.mean(driven)

    # Circular zero-phase horn-bell EQ (preserves exact periodicity + zeroes DC bin)
    shaped = circular_eq_fft(driven, sr)

    # Gentle pointwise circular limiting (preserves exact periodicity!)
    peak0 = float(np.max(np.abs(shaped)))
    ceil_lin = 10.0 ** (-1.65 / 20.0)
    shaped = shaped * ((ceil_lin * 1.08) / max(peak0, 1e-12))
    knee = 0.88 * ceil_lin
    mag = np.abs(shaped)
    over = np.maximum(mag - knee, 0.0)
    headroom = ceil_lin - knee
    shaped = np.sign(shaped) * np.where(
        mag > knee,
        knee + headroom * np.tanh(over / max(headroom, 1e-9)),
        mag,
    )
    # Exact circular DC removal (zeroes rFFT bin 0 without touching periodicity)
    spec_dc = np.fft.rfft(shaped)
    spec_dc[0] = 0.0
    shaped = np.fft.irfft(spec_dc, n=n)

    # Circularly rotate so sample 0 is at the cleanest upward zero-crossing with smallest
    # local boundary amplitude + slope (minimizes libvorbis MDCT zero-padding boundary error).
    prev = np.roll(shaped, 1)
    zc_idx = np.where((prev <= 0.0) & (shaped >= 0.0))[0]
    if len(zc_idx) > 0:
        scores = np.abs(shaped[zc_idx]) + np.abs(prev[zc_idx]) + 0.15 * np.abs(shaped[zc_idx] - prev[zc_idx])
        best_shift = int(zc_idx[int(np.argmin(scores))])
        shaped = np.roll(shaped, -best_shift)

    return shaped


# ---------------------------------------------------------------------------
# ENCODING, CLOSED-LOOP GAIN CALIBRATION & DIAGNOSTIC MEASUREMENT
# ---------------------------------------------------------------------------
def encode_ogg_vorbis(
    samples: np.ndarray,
    sr: int,
    out_ogg: Path,
    ffmpeg_bin: Path,
    quality: str = VORBIS_QUALITY,
) -> None:
    out_ogg.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_wav = Path(tmp.name)
    try:
        sf.write(str(tmp_wav), samples.astype(np.float32), sr, subtype="FLOAT")
        cmd = [
            str(ffmpeg_bin),
            "-y",
            "-v",
            "error",
            "-i",
            str(tmp_wav),
            "-ac",
            "1",
            "-ar",
            str(sr),
            "-c:a",
            "libvorbis",
            "-q:a",
            quality,
            str(out_ogg),
        ]
        subprocess.run(cmd, check=True)
    finally:
        if tmp_wav.exists():
            tmp_wav.unlink()


def measure_true_peak_dbtp(x: np.ndarray) -> float:
    x_up = signal.resample_poly(x.astype(np.float64), 4, 1)
    tp = float(np.max(np.abs(x_up)))
    return 20.0 * math.log10(max(tp, 1e-12))


def measure_lufs(x: np.ndarray, sr: int) -> float:
    meter = pyln.Meter(sr)
    arr = x.astype(np.float64)
    if len(arr) < int(0.45 * sr):
        arr = np.pad(arr, (0, int(0.45 * sr) - len(arr)))
    return float(meter.integrated_loudness(arr))


def probe_ogg_metadata(ogg_path: Path, ffprobe_bin: Path) -> Dict[str, object]:
    cmd = [
        str(ffprobe_bin),
        "-v",
        "error",
        "-show_streams",
        "-show_format",
        "-of",
        "json",
        str(ogg_path),
    ]
    res = subprocess.run(cmd, check=True, capture_output=True, text=True)
    data = json.loads(res.stdout)
    stream = data["streams"][0]
    fmt = data["format"]
    return {
        "codec": stream.get("codec_name"),
        "sample_rate": int(stream.get("sample_rate", 0)),
        "channels": int(stream.get("channels", 0)),
        "duration_s": float(fmt.get("duration", 0.0)),
        "size_bytes": int(fmt.get("size", 0)),
    }


def measure_ogg_diagnostics(
    ogg_path: Path,
    ffprobe_bin: Path,
    is_loop: bool,
) -> Dict[str, object]:
    meta = probe_ogg_metadata(ogg_path, ffprobe_bin)
    x, sr = sf.read(str(ogg_path), dtype="float64", always_2d=False)
    if x.ndim != 1:
        raise ValueError(f"{ogg_path.name}: expected mono, got shape {x.shape}")

    peak = float(np.max(np.abs(x)))
    peak_dbfs = 20.0 * math.log10(max(peak, 1e-12))
    rms = float(np.sqrt(np.mean(x * x)))
    rms_dbfs = 20.0 * math.log10(max(rms, 1e-12))
    tp_dbtp = measure_true_peak_dbtp(x)
    lufs = measure_lufs(x, sr)
    dc_offset = float(np.mean(x))
    clipped_samples = int(np.sum(np.abs(x) >= 0.999))

    d1 = np.diff(x)
    d2 = np.diff(x, n=2)
    interior_d1_max = float(np.max(np.abs(d1)))
    interior_d2_p99 = float(np.percentile(np.abs(d2), 99.0))
    interior_d2_max = float(np.max(np.abs(d2)))

    diag: Dict[str, object] = {
        "file": ogg_path.name,
        "codec": meta["codec"],
        "sample_rate": sr,
        "channels": meta["channels"],
        "samples": int(len(x)),
        "duration_s": round(len(x) / sr, 4),
        "size_bytes": meta["size_bytes"],
        "peak_dbfs": round(peak_dbfs, 3),
        "true_peak_dbtp": round(tp_dbtp, 3),
        "rms_dbfs": round(rms_dbfs, 3),
        "lufs": round(lufs, 2),
        "dc_offset": round(dc_offset, 7),
        "clipped_samples": clipped_samples,
        "start_abs": round(float(abs(x[0])), 6),
        "end_abs": round(float(abs(x[-1])), 6),
    }

    if is_loop:
        seam_d1 = float(abs(x[0] - x[-1]))
        seam_d2_a = float(abs(x[1] - 2.0 * x[0] + x[-1]))
        seam_d2_b = float(abs(x[0] - 2.0 * x[-1] + x[-2]))
        seam_d2 = max(seam_d2_a, seam_d2_b)
        x2 = np.concatenate([x, x])
        sos_hp = signal.butter(4, 1400.0 / (0.5 * sr), btype="highpass", output="sos")
        hp = signal.sosfiltfilt(sos_hp, x2)
        seam_idx = len(x)
        seam_hp_peak = float(np.max(np.abs(hp[seam_idx - 16 : seam_idx + 16])))
        interior_hp_peak = float(np.max(np.abs(hp[sr // 4 : seam_idx - sr // 4])))
        diag["loop_seam_d1"] = round(seam_d1, 6)
        diag["loop_seam_d1_ratio_vs_max"] = round(seam_d1 / max(interior_d1_max, 1e-12), 4)
        diag["loop_seam_d2"] = round(seam_d2, 6)
        diag["loop_seam_d2_ratio_vs_p99"] = round(seam_d2 / max(interior_d2_p99, 1e-12), 4)
        diag["loop_seam_d2_ratio_vs_max"] = round(seam_d2 / max(interior_d2_max, 1e-12), 4)
        diag["loop_seam_hp1400_ratio"] = round(seam_hp_peak / max(interior_hp_peak, 1e-12), 4)

    return diag


def calibrate_and_encode(
    pcm: np.ndarray,
    sr: int,
    out_ogg: Path,
    ffmpeg_bin: Path,
    ffprobe_bin: Path,
    is_loop: bool,
) -> Dict[str, object]:
    """Normalize PCM and iteratively trim for Vorbis overshoot so decoded peak <= -1.50 dBFS."""
    peak_in = float(np.max(np.abs(pcm)))
    if peak_in < 1e-12:
        raise ValueError(f"{out_ogg.name}: silent synthesis buffer")
    gain_db = TARGET_PEAK_DBFS - (20.0 * math.log10(peak_in))

    diag: Dict[str, object] = {}
    for _ in range(4):
        scaled = pcm * (10.0 ** (gain_db / 20.0))
        encode_ogg_vorbis(scaled, sr, out_ogg, ffmpeg_bin)
        diag = measure_ogg_diagnostics(out_ogg, ffprobe_bin, is_loop=is_loop)
        dec_peak = float(diag["peak_dbfs"])
        dec_tp = float(diag["true_peak_dbtp"])
        if (
            dec_peak <= MAX_ALLOWED_PEAK_DBFS
            and dec_peak >= -1.85
            and dec_tp <= MAX_ALLOWED_TRUE_PEAK_DBTP
        ):
            break
        delta_peak = TARGET_PEAK_DBFS - dec_peak
        delta_tp = (MAX_ALLOWED_TRUE_PEAK_DBTP - 0.15) - dec_tp
        gain_db += min(delta_peak, delta_tp)

    return diag


def validate_diagnostics(diag: Dict[str, object], is_loop: bool) -> List[str]:
    errs: List[str] = []
    name = str(diag["file"])
    if diag["codec"] != "vorbis":
        errs.append(f"{name}: expected codec vorbis, got {diag['codec']}")
    if diag["sample_rate"] != SR:
        errs.append(f"{name}: expected {SR} Hz, got {diag['sample_rate']}")
    if diag["channels"] != 1:
        errs.append(f"{name}: expected 1 channel (mono), got {diag['channels']}")
    if float(diag["peak_dbfs"]) > MAX_ALLOWED_PEAK_DBFS:
        errs.append(f"{name}: decoded peak {diag['peak_dbfs']} dBFS > {MAX_ALLOWED_PEAK_DBFS} dBFS")
    if float(diag["true_peak_dbtp"]) > MAX_ALLOWED_TRUE_PEAK_DBTP:
        errs.append(f"{name}: decoded true peak {diag['true_peak_dbtp']} dBTP > {MAX_ALLOWED_TRUE_PEAK_DBTP} dBTP")
    if int(diag["clipped_samples"]) > 0:
        errs.append(f"{name}: {diag['clipped_samples']} clipped samples")
    if abs(float(diag["dc_offset"])) > 1e-4:
        errs.append(f"{name}: DC offset {diag['dc_offset']} exceeds 1e-4")

    if not is_loop:
        if float(diag["start_abs"]) > 1e-3:
            errs.append(f"{name}: non-zero start sample {diag['start_abs']}")
        if float(diag["end_abs"]) > 1e-3:
            errs.append(f"{name}: non-zero end sample {diag['end_abs']}")
    else:
        if float(diag["loop_seam_d1_ratio_vs_max"]) > 0.65:
            errs.append(f"{name}: wrap-around d1 jump ratio too high ({diag['loop_seam_d1_ratio_vs_max']})")
        if float(diag["loop_seam_d2_ratio_vs_max"]) > 0.85:
            errs.append(f"{name}: wrap-around d2 click ratio too high ({diag['loop_seam_d2_ratio_vs_max']})")
        if float(diag["loop_seam_hp1400_ratio"]) > 1.05:
            errs.append(f"{name}: wrap-around >1.4kHz seam spike ({diag['loop_seam_hp1400_ratio']})")
    return errs


def render_ear_check_mp3s(
    ogg_paths: Dict[str, Path],
    ear_dir: Path,
    ffmpeg_bin: Path,
) -> List[Path]:
    ear_dir.mkdir(parents=True, exist_ok=True)
    rendered: List[Path] = []
    for stem, ogg_path in ogg_paths.items():
        mp3_out = ear_dir / f"{stem}_earcheck.mp3"
        subprocess.run(
            [
                str(ffmpeg_bin),
                "-y",
                "-v",
                "error",
                "-i",
                str(ogg_path),
                "-c:a",
                "libmp3lame",
                "-b:a",
                "192k",
                str(mp3_out),
            ],
            check=True,
        )
        rendered.append(mp3_out)

    # Render a 3x decoded wrap-around loop of horn_airhorn.ogg to inspect seam continuity by ear
    air_ogg = ogg_paths["horn_airhorn"]
    x_air, sr = sf.read(str(air_ogg), dtype="float64", always_2d=False)
    x_3x = np.concatenate([x_air, x_air, x_air])
    f_edge = int(0.015 * sr)
    x_3x[:f_edge] *= c2_quintic(np.linspace(0.0, 1.0, f_edge))
    x_3x[-f_edge:] *= 1.0 - c2_quintic(np.linspace(0.0, 1.0, f_edge))
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_wav = Path(tmp.name)
    try:
        sf.write(str(tmp_wav), x_3x.astype(np.float32), sr, subtype="FLOAT")
        mp3_loop = ear_dir / "horn_airhorn_loop3x_earcheck.mp3"
        subprocess.run(
            [
                str(ffmpeg_bin),
                "-y",
                "-v",
                "error",
                "-i",
                str(tmp_wav),
                "-c:a",
                "libmp3lame",
                "-b:a",
                "192k",
                str(mp3_loop),
            ],
            check=True,
        )
        rendered.append(mp3_loop)
    finally:
        if tmp_wav.exists():
            tmp_wav.unlink()

    return rendered


def main() -> int:
    parser = argparse.ArgumentParser(description="Build & validate Edgerunners 2079 custom horn OGG SFX.")
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=find_repo_root() / "r6" / "audioware" / "Edgerunners2079" / "sfx",
        help="Destination directory for horn_*.ogg files.",
    )
    parser.add_argument("--ffmpeg", type=str, default=None, help="Optional explicit path to ffmpeg binary.")
    parser.add_argument(
        "--ear-check-dir",
        type=Path,
        default=None,
        help="Optional temp directory to render 192 kbps MP3 ear-check clips (including 3x airhorn loop).",
    )
    args = parser.parse_args()

    ffmpeg_bin, ffprobe_bin = resolve_ffmpeg(args.ffmpeg)
    out_dir: Path = args.out_dir.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)

    specs = [
        ("horn_dixie", build_horn_dixie, False),
        ("horn_clown", build_horn_clown, False),
        ("horn_airhorn", build_horn_airhorn, True),
    ]

    all_diags: List[Dict[str, object]] = []
    all_errors: List[str] = []
    ogg_paths: Dict[str, Path] = {}

    for stem, synth_fn, is_loop in specs:
        pcm = synth_fn(SR)
        ogg_path = out_dir / f"{stem}.ogg"
        diag = calibrate_and_encode(pcm, SR, ogg_path, ffmpeg_bin, ffprobe_bin, is_loop=is_loop)
        errs = validate_diagnostics(diag, is_loop=is_loop)
        all_diags.append(diag)
        all_errors.extend(errs)
        ogg_paths[stem] = ogg_path

    print("=== Edgerunners 2079 Custom Horn SFX Diagnostics ===")
    print(json.dumps(all_diags, indent=2))

    if args.ear_check_dir is not None:
        mp3s = render_ear_check_mp3s(ogg_paths, args.ear_check_dir, ffmpeg_bin)
        print("Ear-check MP3s rendered:")
        for p in mp3s:
            print(f"  {p}")

    if all_errors:
        print("QA VALIDATION FAILED:", file=sys.stderr)
        for e in all_errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    print("QA VALIDATION PASSED: all 3 horn OGG assets meet peak, DC, click, and loop-seam specs.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
