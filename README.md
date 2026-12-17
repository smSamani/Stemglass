<p align="center"><img src="Docs/Icon.png" width="100" alt=""></p>
<h1 align="center">Stemglass</h1>
<p align="center">Turn a song into a vocal track and an instrumental on your Mac.</p>
<p align="center">
  <a href="https://github.com/smSamani/Stemglass/releases/latest"><b>Download for Apple silicon</b></a> &nbsp; · &nbsp;
  <a href="#installation">Installation</a> &nbsp; · &nbsp;
  <a href="Docs/Engineering.md">How it works</a>
</p>
<p align="center">
  <a href="https://github.com/smSamani/Stemglass/actions/workflows/build.yml"><img alt="Build" src="https://github.com/smSamani/Stemglass/actions/workflows/build.yml/badge.svg"></a>
  <a href="https://github.com/smSamani/Stemglass/releases"><img alt="Latest release" src="https://img.shields.io/github/v/release/smSamani/Stemglass?color=38a99c"></a>
  <img alt="macOS 26 or later" src="https://img.shields.io/badge/macOS-26%2B-242933?logo=apple">
</p>

<p align="center"><img src="Docs/Import.png" alt="Stemglass import window with High quality and Fast modes" width="700"></p>

Drop a song into the window, pick a model and click **Separate tracks**. Stemglass saves two time-aligned, stereo WAV files at 44.1 kHz and 24 bits. Play either track, then switch to the other without losing your place.

## Installation

1. Use an **Apple silicon Mac with macOS 26 or later**. Download the ZIP and `SHA256SUMS` from the [latest release](https://github.com/smSamani/Stemglass/releases/latest).
2. In the download folder, run `shasum -a 256 -c SHA256SUMS` to check the archive. Unzip it and drag **Stemglass.app** into Applications.
3. Launch Stemglass. The build has an ad hoc signature and has not been notarized by Apple. If macOS blocks it, review [Apple’s guidance](https://support.apple.com/en-us/102445) before deciding whether to open it. You can also [build from source](#build-from-source).

The first separation downloads a private copy of the audio engine (about 135 MB) and the chosen model. Each model downloads once. Allow about 3 GB of free space for setup and a typical song. No account, API key or system Python installation is needed.

## Pick a model

| Mode | Model | Download | Best starting point |
| --- | --- | ---: | --- |
| High quality | [Gabox InstV7n](https://huggingface.co/ssmall256/mlx-audio-separator/blob/main/cards/mel-roformer-instv7n.md) | 871 MiB | Making a backing track or exporting a final mix |
| Fast | [ZFTurbo Vocals v1](https://huggingface.co/ssmall256/mlx-audio-separator/blob/main/cards/mel-roformer-zfturbo-vocals-v1.md) | 64 MiB | Auditioning songs and trying short clips |

Both modes produce `Vocals.wav` and `Instrumental.wav`. Results depend on the mix. Reverb, layered harmonies and instruments that overlap the voice can bleed into the other track. Try **Separate again** with the other model to compare.

<p align="center"><img src="Docs/Tracks.png" alt="Instrumental and vocal waveforms with separate playback and Finder controls" width="700"></p>

## Files and privacy

- Open local MP3, WAV, M4A, FLAC, AIFF or OGG files with **⌘O** or drag and drop. Protected streams are unsupported.
- The destination defaults to `~/Music/Stemglass`. Click the folder button to change it. Repeated exports get numbered folders. Your original stays untouched.
- Audio processing runs on your Mac. Setup fetches pinned components from GitHub, PyPI and Hugging Face over HTTPS. The app verifies their SHA-256 hashes. Your audio is never sent to those services. A cloud-synced destination follows your own sync settings.
- Once the selected model and runtime are cached, separation works offline. To reset the cache, quit Stemglass and move `~/Library/Application Support/Stemglass/1` to the Trash. Your exports are separate.

## Build from source

Install Apple’s Command Line Tools with a macOS 26 or newer SDK, then run

```sh
git clone https://github.com/smSamani/Stemglass.git
cd Stemglass
Tools/build.sh
open build/Stemglass.app
```

See the [engineering notes](Docs/Engineering.md) for the signal path, dependency pins, tests and packaging instructions.

## Credits and terms

Built by [smSamani](https://github.com/smSamani) with SwiftUI, AVFoundation, [MLX](https://github.com/ml-explore/mlx) and [mlx-audio-separator](https://github.com/ssmall256/mlx-audio-separator). See [third-party credits and model terms](Docs/Credits.md) before redistributing any components.

Copyright © 2026 smSamani. All rights reserved for original code and artwork. No open-source license has been granted.
