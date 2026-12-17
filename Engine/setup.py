"""Prepare a versioned user cache from pinned HTTPS artifacts, then launch the worker."""

import hashlib
import json
import os
import signal
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
source, job_path, mode, cache_path = sys.argv[1:]
job, cache = Path(job_path), Path(cache_path)
origin = "https://huggingface.co/ssmall256/mlx-audio-separator/resolve/679ec88c16a262170d617b02ee7f25da6dd137eb/"
model = "mel-roformer-zfturbo-vocals-v1" if mode == "fast" else "mel-roformer-instv7n"


def message(text):
    (job / "setup").write_text(text)


def run(command, callback=None):
    with subprocess.Popen(command) as task:
        try:
            while task.poll() is None:
                try:
                    task.wait(timeout=0.35)
                except subprocess.TimeoutExpired:
                    if callback:
                        callback()
            if task.returncode:
                raise RuntimeError(command[0])
        finally:
            if task.poll() is None:
                task.kill()


def valid(file, digest):
    if not file.is_file():
        return False
    with file.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest() == digest


def download(url, path, digest, caption):
    message(caption)
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=path.parent) as staging:
        temp = Path(staging) / path.name

        def progress():
            if temp.exists():
                message(f"{caption} · {temp.stat().st_size / 1e6:.0f} MB received")

        run(
            [
                "/usr/bin/curl",
                "-q",
                "-fsSL",
                "--proto",
                "=https",
                "--proto-redir",
                "=https",
                "--retry",
                "3",
                "--connect-timeout",
                "20",
                "--max-time",
                "1800",
                url,
                "-o",
                str(temp),
            ],
            progress,
        )
        if not valid(temp, digest):
            raise RuntimeError("Checksum mismatch")
        temp.replace(path)


def install():
    target = cache / "packages"
    if not target.exists():
        (job / "error").write_text("runtime")
        wheels = json.loads((HERE / "runtime.json").read_text())
        with tempfile.TemporaryDirectory(dir=cache) as stage:
            files = []
            for i, wheel in enumerate(wheels, 1):
                path = Path(stage) / wheel["url"].split("/")[-1]
                download(
                    wheel["url"],
                    path,
                    wheel["sha256"],
                    f"Downloading engine {i} of {len(wheels)}",
                )
                files.append(str(path))
            message("Installing the audio engine")
            packages = Path(stage) / "packages"
            run(
                [
                    sys.executable,
                    "-IB",
                    "-m",
                    "pip",
                    "--isolated",
                    "--disable-pip-version-check",
                    "install",
                    "--no-cache-dir",
                    "--no-index",
                    "--no-deps",
                    "--no-compile",
                    "--target",
                    str(packages),
                    *files,
                ]
            )
            packages.rename(target)
    (job / "error").write_text("download")
    for line in (HERE / "models.sha256").read_text().splitlines():
        digest, relative = line.split()
        if relative.startswith("models/" + model + "/"):
            path = cache / relative
            message("Verifying the model")
            if not valid(path, digest):
                download(
                    origin + relative,
                    path,
                    digest,
                    "Downloading " + ("ZFTurbo" if mode == "fast" else "InstV7n"),
                )
    (job / "setup").unlink(missing_ok=True)
    (job / "error").unlink(missing_ok=True)
    os.execv(
        sys.executable,
        [
            sys.executable,
            "-IB",
            str(HERE / "split.py"),
            source,
            job_path,
            mode,
            cache_path,
        ],
    )


def cancel(*_):
    raise SystemExit(2)


signal.signal(signal.SIGTERM, cancel)
install()
