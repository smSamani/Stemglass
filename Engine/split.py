"""Stemglass's offline separation worker. Called with source, unique staging directory and mode."""

import json
import math
import os
import shutil
import signal
import subprocess
import sys
import traceback
import wave
from pathlib import Path
import itertools

ROOT = Path(sys.argv[4])
sys.path.insert(0, str(ROOT / "packages"))
source = Path(sys.argv[1]).resolve()
job = Path(sys.argv[2])
fast = sys.argv[3] == "fast"
rate = 44100
parent = os.getppid()


def status(percent):
    if os.getppid() != parent:
        raise SystemExit(2)
    (job / "progress").write_text(str(int(percent)))


def separate():
    status(1)
    import mlx.core as mx
    import numpy as np
    from mlx_audio_separator.hf_mel_roformer import load_local_model, load_model_data
    from mlx_audio_separator.separator.models.roformer.loader import load_roformer_model

    ff = ROOT / "packages/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v9.0"
    raw = job / "input.f32"
    if not source.is_file():
        raise ValueError("file")
    status(3)
    cmd = [
        str(ff),
        "-v",
        "error",
        "-nostdin",
        "-xerror",
        "-protocol_whitelist",
        "file",
        "-i",
        str(source),
        "-map",
        "0:a:0",
        "-vn",
        "-ac",
        "2",
        "-ar",
        str(rate),
        "-f",
        "f32le",
        str(raw),
    ]
    with subprocess.Popen(
        cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL
    ) as proc:
        try:
            while proc.poll() is None:
                try:
                    proc.wait(timeout=0.5)
                except subprocess.TimeoutExpired:
                    status(3)
        finally:
            if proc.poll() is None:
                proc.kill()
    if proc.returncode or not raw.exists() or not raw.stat().st_size:
        raise ValueError("decode")
    x = np.memmap(raw, dtype="<f4", mode="r").reshape(-1, 2)
    n = len(x)
    if n * 6 > 2**32 - 60:
        raise ValueError("long")
    if shutil.disk_usage(job).free < n * 20 + 10000000:
        raise ValueError("space")
    status(5)
    d = (
        ROOT
        / "models"
        / ("mel-roformer-zfturbo-vocals-v1" if fast else "mel-roformer-instv7n")
    )
    weights = d / "model.safetensors"
    if not weights.is_file():
        raise ValueError("model")
    if fast:
        meta = load_model_data(d)
        model = load_local_model(d, meta)
        size = meta["inference"]["chunk_size"]
    else:
        meta = json.loads((d / "config.json").read_text())
        model, _ = load_roformer_model(str(weights), meta)
        model.eval()
        size = meta["audio"]["chunk_size"]
    # Symmetric context at both ends. Normalize each overlap before writing it.
    hop = size // 2
    count = math.ceil(n / hop)
    window = np.ones((size, 1), np.float32)
    edge = size // 10
    window[:edge, 0] = np.linspace(0, 1, edge)
    window[-edge:, 0] = np.linspace(1, 0, edge)
    window[-512:] = 0  # short iSTFT tail in the ZFTurbo checkpoint
    denom = window[hop:] + window[:hop]
    peak = 0.0
    tail = None
    target = job / "target.f32"
    status(7)
    with target.open("wb") as tmp:
        for j in range(count + 1):
            start = (j - 1) * hop
            part = x[max(0, start) : start + size]
            pad = (max(0, -start), max(0, start + size - n))
            if pad != (0, 0):
                part = np.pad(part, (pad, (0, 0)), mode="reflect")
            samples = mx.array(np.ascontiguousarray(part.T[None]))
            y = np.array(model(samples), dtype=np.float32).reshape(2, size).T
            if not np.isfinite(y).all():
                raise ValueError("invalid")
            y *= window
            if j:
                mix = x[start : start + hop]
                prediction = ((tail + y[:hop]) / denom)[: len(mix)]
                peak = max(
                    peak,
                    float(np.abs(prediction).max()),
                    float(np.abs(mix - prediction).max()),
                )
                tmp.write(prediction.tobytes())
            tail = y[hop:].copy()
            status(7 + 84 * (j + 1) / (count + 1))
    # Apply one gain to both stems only if needed to prevent PCM clipping.
    gain = min(1.0, 0.999 / max(1.0e-8, peak))
    predicted = np.memmap(target, dtype="<f4", mode="r").reshape(n, 2)
    out = job / "audio"
    out.mkdir()

    def pcm(a):
        v = np.rint(a * (gain * 8388607)).astype("<i4")
        return v.view(np.uint8).reshape(-1, 4)[:, :3].tobytes()

    with (
        wave.open(str(out / "Vocals.wav"), "wb") as vocal,
        wave.open(str(out / "Instrumental.wav"), "wb") as music,
    ):
        for stream in (vocal, music):
            stream.setparams((2, 3, rate, n, "NONE", "NONE"))
        for k in range(0, n, rate * 10):
            section = slice(k, k + rate * 10)
            a = predicted[section]
            b = x[section] - a
            vocal.writeframesraw(pcm(a if fast else b))
            music.writeframesraw(pcm(b if fast else a))
            status(92 + 7 * k / n)

    # Downsample peaks for the two preview tracks, keeping them out of the export.
    def envelope(data):
        limits = np.linspace(0, n, 145, dtype=int)
        return [
            round(float(np.abs(data[a:b]).max()), 5) if b > a else 0
            for a, b in itertools.pairwise(limits)
        ]

    main = envelope(predicted)
    limits = np.linspace(0, n, 145, dtype=int)
    residual = [
        round(float(np.abs(x[a:b] - predicted[a:b]).max()), 5) if b > a else 0
        for a, b in itertools.pairwise(limits)
    ]
    (job / "peaks").write_text(
        json.dumps([residual, main] if fast else [main, residual])
    )
    status(100)


def stop(*args):
    raise SystemExit(2)


signal.signal(signal.SIGTERM, stop)
try:
    separate()
except Exception as e:
    traceback.print_exc()
    reason = (
        str(e)
        if isinstance(e, ValueError)
        else "space"
        if getattr(e, "errno", 0) == 28
        else "engine"
    )
    (job / "error").write_text(reason[:100])
    sys.exit(1)
