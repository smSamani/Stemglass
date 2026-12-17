"""Validate supply-chain pins without downloads. Optionally check rendered WAV pairs."""

import hashlib
import json
import re
import sys
import wave
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
wheels = json.loads((ROOT / "Engine/runtime.json").read_text())
assert len(wheels) == 15
for artifact in wheels:
    url = urlparse(artifact["url"])
    assert url.scheme == "https" and url.hostname == "files.pythonhosted.org"
    assert url.path.endswith(".whl") and artifact["bytes"] > 0
    assert re.fullmatch("[a-f0-9]{64}", artifact["sha256"])

entries = (ROOT / "Engine/models.sha256").read_text().splitlines()
assert len(entries) == 5
for line in entries:
    digest, relative = line.split()
    assert re.fullmatch("[a-f0-9]{64}", digest)
    assert re.fullmatch(
        r"models/mel-roformer-[a-z0-9-]+/(LICENSE|config\.json|model\.safetensors)",
        relative,
    )

for folder in sys.argv[1:]:
    counts, hashes = set(), set()
    for filename in ["Instrumental.wav", "Vocals.wav"]:
        file = Path(folder) / filename
        with wave.open(str(file)) as track:
            assert (
                track.getframerate(),
                track.getnchannels(),
                track.getsampwidth(),
            ) == (44100, 2, 3)
            assert track.getnframes() > 0
            counts.add(track.getnframes())
            frames = track.readframes(track.getnframes())
            assert len(frames) == track.getnframes() * 6 and any(frames)
            hashes.add(hashlib.sha256(frames).digest())
    assert len(counts) == 1 and len(hashes) == 2
    print(folder, "passed", counts.pop(), "frames")
print("Checks passed")
