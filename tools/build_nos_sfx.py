#!/usr/bin/env python3
"""Procedural royalty-free NOS audio synthesizer & QA validator for Edgerunners 2079.

Generates 48 kHz mono Ogg Vorbis NOS SFX under r6/audioware/Edgerunners2079/sfx/:
  - nos_boost_loop.ogg (cb2079_nos_boost_loop) : pressurized N2O jet roar + turbo spool
                                                 combustion thrust, engineered for seamless
                                                 zero-click wrap-around looping (2.000s)
  - nos_purge.ogg      (cb2079_nos_purge)      : NFS U2 / street-racer standstill solenoid
                                                 cryogenic N2O line purge hiss (~1.40s)

Follows diagnostic-first audio engineering QA:
  - Peak normalized on decoded Ogg Vorbis output to <= -1.50 dBFS (4x true-peak <= -1.0 dBTP)
  - Zero clipped samples, zero DC offset (|mean| < 1e-4)
  - Click-free attack/release edges on one-shots and verified wrap-around seam continuity on loop
  - Optional 192 kbps MP3 ear-check renders (including 3x decoded loop concatenation)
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
TARGET_PEAK_DBFS = -1.60  # Keeps decoded Vorbis sample peak strictly <= -1.50 dBFS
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


def gentle_master_limit_4x(x: np.ndarray, sr: int, target_peak_db: float = -1.68) -> np.ndarray:
    """Normalize cleanly, apply mild symmetric 4x true-peak limiting (<= 2 dB GR), and strip DC."""
    y = x - np.mean(x)
    peak = float(np.max(np.abs(y)))
    if peak < 1e-12:
        return y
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
    out = remove_dc_and_hpf(out, sr, cutoff_hz=45.0)
    return out


def add_hood_early_reflections(x: np.ndarray, sr: int) -> np.ndarray:
    """Tight mono hood-vent / asphalt early reflections for outdoor NOS purge realism."""
    taps = [
        (0.0045, 0.14),
        (0.0102, -0.095),
        (0.0175, 0.060),
        (0.0270, -0.032),
        (0.0390, 0.016),
    ]
    tail_pad = int(0.065 * sr)
    out = np.zeros(len(x) + tail_pad, dtype=np.float64)
    out[: len(x)] += x
    sos_lp = signal.butter(2, 4200.0 / (0.5 * sr), btype="lowpass", output="sos")
    wet_src = signal.sosfilt(sos_lp, x)
    for delay_s, gain in taps:
        d = int(round(delay_s * sr))
        out[d : d + len(x)] += gain * wet_src
    return out


def make_periodic_band_noise(
    n: int,
    sr: int,
    rng: np.random.Generator,
    f_center: float,
    width_oct: float,
    f_min: float,
    f_max: float,
) -> np.ndarray:
    """Create exactly circularly-periodic shaped noise via rFFT."""
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)
    oct_dist = np.log2(np.maximum(freqs, 1.0) / f_center)
    mag = np.exp(-0.5 * (oct_dist / width_oct) ** 2)
    mag *= (freqs >= f_min) & (freqs <= f_max)
    phases = rng.uniform(0.0, 2.0 * math.pi, size=len(freqs))
    spec = mag * np.exp(1j * phases)
    spec[0] = 0.0
    if n % 2 == 0:
        spec[-1] = 0.0
    y = np.fft.irfft(spec, n=n)
    std = float(np.std(y))
    return y / max(std, 1e-12)


# ---------------------------------------------------------------------------
# 1. NOS BOOST LOOP (2.000s seamless pressurized N2O jet roar + turbo thrust)
# ---------------------------------------------------------------------------
def circular_nos_eq_fft(x: np.ndarray, sr: int) -> np.ndarray:
    """Zero-phase circular FFT EQ preserving exact wrap-around periodicity."""
    n = len(x)
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, d=1.0 / sr)

    with np.errstate(divide="ignore", invalid="ignore"):
        hp = np.where(freqs > 0.0, 1.0 / np.sqrt(1.0 + (68.0 / np.maximum(freqs, 1e-6)) ** 8), 0.0)
        lp = 1.0 / np.sqrt(1.0 + (freqs / 6400.0) ** 8)

    def gauss_bump(f_arr: np.ndarray, f0: float, width_oct: float, gain_db: float) -> np.ndarray:
        oct_dist = np.log2(np.maximum(f_arr, 1.0) / f0)
        return 10.0 ** ((gain_db / 20.0) * np.exp(-0.5 * (oct_dist / width_oct) ** 2))

    eq = (
        hp
        * lp
        * gauss_bump(freqs, 145.0, 0.55, +3.0)   # afterburner combustion chest weight
        * gauss_bump(freqs, 420.0, 0.48, +2.6)   # roaring exhaust throat body
        * gauss_bump(freqs, 1450.0, 0.58, +2.8)  # pressurized N2O intake/jet rush
        * gauss_bump(freqs, 2750.0, 0.46, +1.5)  # high-velocity gas hiss edge
        * gauss_bump(freqs, 4600.0, 0.48, -3.8)  # smooth top-end (zero digital sizzle)
    )
    eq[0] = 0.0
    return np.fft.irfft(spec * eq, n=n)


def build_nos_boost_loop(sr: int) -> np.ndarray:
    """Synthesize a 2.000s (96000-sample) seamless-loop NOS boost roar & turbine rush.

    All oscillators and turbulence modulators are quantized to exact 0.5 Hz multiples
    (integer cycles per 2.0s) so sample N-1 -> 0 has exact mathematical continuity.
    """
    rng = np.random.default_rng(207910)
    loop_s = 2.0
    n = int(round(loop_s * sr))  # 96000 samples exact -> 0.5 Hz grid
    t = np.arange(n, dtype=np.float64) / sr

    # Layer 1: Deep afterburner/exhaust combustion roar (70..480 Hz)
    roar_low = make_periodic_band_noise(n, sr, rng, f_center=165.0, width_oct=0.82, f_min=68.0, f_max=560.0)
    roar_mod = (
        1.0
        + 0.18 * np.sin(2.0 * math.pi * 3.5 * t + 0.3)
        + 0.12 * np.sin(2.0 * math.pi * 8.0 * t + 1.7)
        + 0.08 * np.sin(2.0 * math.pi * 19.5 * t + 2.4)
    )

    # Layer 2: High-pressure N2O exhaust jet / flame rush (400..5200 Hz)
    jet_mid = make_periodic_band_noise(n, sr, rng, f_center=1300.0, width_oct=0.92, f_min=380.0, f_max=5000.0)
    jet_hi = make_periodic_band_noise(n, sr, rng, f_center=3100.0, width_oct=0.70, f_min=1500.0, f_max=7000.0)
    jet_mod = (
        1.0
        + 0.12 * np.sin(2.0 * math.pi * 2.5 * t + 0.9)
        + 0.08 * np.sin(2.0 * math.pi * 6.5 * t + 2.8)
        + 0.06 * np.sin(2.0 * math.pi * 14.0 * t + 0.4)
    )

    # Layer 3: Turbulent combustion firing growl (exact integer cycles in 2.0s, noise-modulated)
    turbulence = make_periodic_band_noise(n, sr, rng, f_center=22.0, width_oct=1.2, f_min=3.0, f_max=85.0)
    pm_growl = 0.055 * turbulence + 0.025 * np.sin(2.0 * math.pi * 4.5 * t + 0.6)
    growl = (
        0.55 * np.sin(2.0 * math.pi * 84.0 * t + pm_growl)
        + 0.45 * np.sin(2.0 * math.pi * 126.0 * t + 1.5 * pm_growl + 0.7)
        + 0.28 * np.sin(2.0 * math.pi * 168.0 * t + 2.0 * pm_growl + 1.3)
        + 0.14 * np.sin(2.0 * math.pi * 252.0 * t + 3.0 * pm_growl + 2.1)
    )
    growl *= 1.0 + 0.15 * np.tanh(turbulence)
    growl /= max(float(np.std(growl)), 1e-12)

    # Layer 4: Aerodynamic pressurized-nozzle / turbo spool air-whistle (broadband-modulated so it sounds
    # like real pressurized gas rushing through a nozzle & intake, NOT a steady synth sine tone)
    nozzle_band = make_periodic_band_noise(n, sr, rng, f_center=1950.0, width_oct=0.22, f_min=1350.0, f_max=2800.0)
    nozzle_mod = 1.0 + 0.22 * np.sin(2.0 * math.pi * 3.0 * t + 0.5) + 0.14 * np.sin(2.0 * math.pi * 7.5 * t + 2.1)
    nozzle_whistle = nozzle_band * nozzle_mod
    nozzle_whistle /= max(float(np.std(nozzle_whistle)), 1e-12)

    combined = (
        0.64 * (roar_low * roar_mod)
        + 0.80 * (jet_mid * jet_mod)
        + 0.34 * (jet_hi * jet_mod)
        + 0.24 * growl
        + 0.20 * nozzle_whistle
    )
    combined /= max(float(np.std(combined)), 1e-12)

    # Gentle warm saturation (preserves exact periodicity, zero DC bias)
    driven = np.tanh(0.95 * combined)
    driven -= np.mean(driven)

    shaped = circular_nos_eq_fft(driven, sr)

    # Pointwise circular soft-limiting (exact periodicity preserved, gentle ~1 dB GR)
    peak0 = float(np.max(np.abs(shaped)))
    ceil_lin = 10.0 ** (-1.68 / 20.0)
    shaped = shaped * ((ceil_lin * 1.05) / max(peak0, 1e-12))
    knee = 0.88 * ceil_lin
    mag = np.abs(shaped)
    over = np.maximum(mag - knee, 0.0)
    headroom = ceil_lin - knee
    shaped = np.sign(shaped) * np.where(
        mag > knee,
        knee + headroom * np.tanh(over / max(headroom, 1e-9)),
        mag,
    )

    # Exact circular DC removal (zeroes bin 0 without touching periodicity)
    spec_dc = np.fft.rfft(shaped)
    spec_dc[0] = 0.0
    shaped = np.fft.irfft(spec_dc, n=n)

    # Rotate to cleanest upward zero-crossing with smallest local slope for libvorbis MDCT seam
    prev = np.roll(shaped, 1)
    zc_idx = np.where((prev <= 0.0) & (shaped >= 0.0))[0]
    if len(zc_idx) > 0:
        scores = np.abs(shaped[zc_idx]) + np.abs(prev[zc_idx]) + 0.20 * np.abs(shaped[zc_idx] - prev[zc_idx])
        best_shift = int(zc_idx[int(np.argmin(scores))])
        shaped = np.roll(shaped, -best_shift)

    return shaped


# ---------------------------------------------------------------------------
# 2. NOS PURGE ONE-SHOT (~1.40s cryogenic solenoid blast + pressurized vent)
# ---------------------------------------------------------------------------
def build_nos_purge(sr: int) -> np.ndarray:
    """Synthesize a ~1.40s NFS U2-style standstill N2O purge solenoid blast & hiss."""
    rng = np.random.default_rng(207911)
    body_s = 1.335  # + 0.065s hood reflection tail = 1.400s total
    n = int(round(body_s * sr))
    t = np.arange(n, dtype=np.float64) / sr

    raw_white = rng.standard_normal(n)
    raw_white2 = rng.standard_normal(n)

    # 1) Initial metallic solenoid valve crack + pressurized burst punch (0.008..0.045s)
    t_valve = np.maximum(t - 0.008, 0.0)
    solenoid_click = (
        np.sin(2.0 * math.pi * 1650.0 * t_valve) * 0.6
        + np.sin(2.0 * math.pi * 3120.0 * t_valve) * 0.4
        + np.sin(2.0 * math.pi * 320.0 * t_valve) * 0.5
    ) * np.exp(-t_valve / 0.0065) * (t >= 0.008)

    # 2) Multi-band cryogenic N2O gas jet hiss (time-varying spectral shift as line pressure drops)
    sos_hi = signal.butter(3, [2600.0 / (0.5 * sr), 8200.0 / (0.5 * sr)], btype="bandpass", output="sos")
    sos_mid = signal.butter(3, [1100.0 / (0.5 * sr), 3600.0 / (0.5 * sr)], btype="bandpass", output="sos")
    sos_lo = signal.butter(3, [320.0 / (0.5 * sr), 1250.0 / (0.5 * sr)], btype="bandpass", output="sos")

    hiss_hi = signal.sosfilt(sos_hi, raw_white)
    hiss_mid = signal.sosfilt(sos_mid, raw_white2)
    hiss_lo = signal.sosfilt(sos_lo, raw_white)

    hiss_hi /= max(float(np.std(hiss_hi)), 1e-12)
    hiss_mid /= max(float(np.std(hiss_mid)), 1e-12)
    hiss_lo /= max(float(np.std(hiss_lo)), 1e-12)

    # Pressurized valve envelope: crisp 18ms snap open, punchy initial crest, energetic mid-sustain,
    # subtle pressure-wave flutter, and smooth valve shutoff around 1.05..1.33s
    att = c2_quintic(np.clip((t - 0.008) / 0.020, 0.0, 1.0))
    burst_crest = 1.0 + 0.55 * np.exp(-((t - 0.040) / 0.065) ** 2)
    # Slight pressure drop across sustain + subtle cryo-line flutter
    pressure_slope = np.clip(1.0 - 0.34 * np.clip((t - 0.08) / 0.95, 0.0, 1.0), 0.55, 1.0)
    flutter = 1.0 + 0.06 * np.sin(2.0 * math.pi * 16.0 * t) + 0.04 * np.sin(2.0 * math.pi * 27.0 * t + 1.1)
    shutoff = 1.0 - c2_quintic(np.clip((t - 0.92) / 0.39, 0.0, 1.0))
    env_main = att * burst_crest * pressure_slope * flutter * shutoff

    # High cryo sparkle starts brightest during high pressure and recedes earlier on shutoff
    env_hi = env_main * (1.15 - 0.55 * c2_quintic(np.clip((t - 0.12) / 0.95, 0.0, 1.0)))
    # Lower hood-vent body blooms slightly after the initial crack and tails off smoothly
    env_lo = env_main * (0.55 + 0.45 * c2_quintic(np.clip((t - 0.05) / 0.25, 0.0, 1.0)))

    # Subtle nozzle whistle formant sweeping down slightly as pressure drops (3600 -> 2400 Hz)
    f_nozzle = 3550.0 - 1150.0 * c2_quintic(np.clip((t - 0.03) / 1.10, 0.0, 1.0))
    ph_nozzle = 2.0 * math.pi * np.cumsum(f_nozzle) / sr
    # Modulate whistle by band-limited noise so it sounds aerodynamic, not like a pure sine tone
    sos_mod = signal.butter(2, 180.0 / (0.5 * sr), btype="lowpass", output="sos")
    aero_mod = signal.sosfilt(sos_mod, rng.standard_normal(n))
    aero_mod /= max(float(np.std(aero_mod)), 1e-12)
    nozzle_whistle = np.sin(ph_nozzle) * (0.55 + 0.45 * np.tanh(aero_mod)) * env_hi

    # Crisp secondary valve-close metallic "tck" at ~0.95s
    t_close = np.maximum(t - 0.95, 0.0)
    close_click = (
        np.sin(2.0 * math.pi * 1950.0 * t_close) * 0.5
        + np.sin(2.0 * math.pi * 920.0 * t_close) * 0.4
    ) * np.exp(-t_close / 0.0055) * (t >= 0.95)

    buf = (
        0.58 * hiss_hi * env_hi
        + 0.72 * hiss_mid * env_main
        + 0.34 * hiss_lo * env_lo
        + 0.075 * nozzle_whistle
        + 0.24 * solenoid_click
        + 0.09 * close_click
    )

    # Sculpted pneumatic hood-vent EQ: crisp air jet without ear-piercing 6k+ harshness
    buf = apply_biquad_peak(buf, sr, f0=1750.0, gain_db=2.8, q=1.3)
    buf = apply_biquad_peak(buf, sr, f0=3200.0, gain_db=2.2, q=1.4)
    buf = apply_biquad_peak(buf, sr, f0=6200.0, gain_db=-4.2, q=1.0)
    sos_lp = signal.butter(4, 8200.0 / (0.5 * sr), btype="lowpass", output="sos")
    buf = signal.sosfiltfilt(sos_lp, buf)
    buf = add_hood_early_reflections(buf, sr)
    buf = remove_dc_and_hpf(buf, sr, cutoff_hz=110.0)
    buf = gentle_master_limit_4x(buf, sr, target_peak_db=-1.68)

    # Click-free leading and trailing fades to exact silence
    fade_in = int(0.008 * sr)
    fade_out = int(0.065 * sr)
    buf[:fade_in] *= c2_quintic(np.linspace(0.0, 1.0, fade_in))
    buf[-fade_out:] *= 1.0 - c2_quintic(np.linspace(0.0, 1.0, fade_out))
    buf -= np.mean(buf)
    buf[0] = 0.0
    buf[-1] = 0.0
    return buf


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
    for _ in range(5):
        scaled = pcm * (10.0 ** (gain_db / 20.0))
        encode_ogg_vorbis(scaled, sr, out_ogg, ffmpeg_bin)
        diag = measure_ogg_diagnostics(out_ogg, ffprobe_bin, is_loop=is_loop)
        dec_peak = float(diag["peak_dbfs"])
        dec_tp = float(diag["true_peak_dbtp"])
        if (
            dec_peak <= MAX_ALLOWED_PEAK_DBFS
            and dec_peak >= -1.90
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

    # Render a 3x decoded wrap-around loop of nos_boost_loop.ogg to inspect seam continuity by ear
    boost_ogg = ogg_paths["nos_boost_loop"]
    x_boost, sr = sf.read(str(boost_ogg), dtype="float64", always_2d=False)
    x_3x = np.concatenate([x_boost, x_boost, x_boost])
    f_edge = int(0.015 * sr)
    x_3x[:f_edge] *= c2_quintic(np.linspace(0.0, 1.0, f_edge))
    x_3x[-f_edge:] *= 1.0 - c2_quintic(np.linspace(0.0, 1.0, f_edge))
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_wav = Path(tmp.name)
    try:
        sf.write(str(tmp_wav), x_3x.astype(np.float32), sr, subtype="FLOAT")
        mp3_loop = ear_dir / "nos_boost_loop_3x_earcheck.mp3"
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
    parser = argparse.ArgumentParser(description="Build & validate Edgerunners 2079 NOS OGG SFX.")
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=find_repo_root() / "r6" / "audioware" / "Edgerunners2079" / "sfx",
        help="Destination directory for nos_*.ogg files.",
    )
    parser.add_argument("--ffmpeg", type=str, default=None, help="Optional explicit path to ffmpeg binary.")
    parser.add_argument(
        "--ear-check-dir",
        type=Path,
        default=None,
        help="Optional temp directory to render 192 kbps MP3 ear-check clips (including 3x boost loop).",
    )
    args = parser.parse_args()

    ffmpeg_bin, ffprobe_bin = resolve_ffmpeg(args.ffmpeg)
    out_dir: Path = args.out_dir.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)

    specs = [
        ("nos_boost_loop", build_nos_boost_loop, True),
        ("nos_purge", build_nos_purge, False),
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

    print("=== Edgerunners 2079 NOS SFX Diagnostics ===")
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

    print("QA VALIDATION PASSED: all 2 NOS OGG assets meet peak, DC, click, and loop-seam specs.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
