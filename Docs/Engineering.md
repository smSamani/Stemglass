# Engineering notes

## Audio path

1. The SwiftUI app creates a hidden working directory under the selected output folder. Each job runs in a separate process. Cancellation and normal exits remove the working directory.
2. The worker decodes the first audio stream into disk-backed, two-channel float32 samples at 44,100 Hz. FFmpeg is restricted to local file input.
3. MLX processes overlapping chunks using the model’s native window size and a half-window stride. Reflected padding supplies context at the edges. The worker blends the overlap and discards the short inverse-transform tail.
4. InstV7n predicts the instrumental. ZFTurbo predicts the vocal. In both cases the worker subtracts that prediction from the mix to form the other track. A shared gain reduces both tracks if needed to avoid clipping.
5. The worker writes 24-bit PCM WAV files and a separate preview envelope for each track. The app moves only the two finished WAV files to the destination. AVAudioPlayer keeps the playback offset when switching tracks.

A close reconstruction of the mix demonstrates alignment, not separation quality. Listen to both outputs when evaluating a model.

## Setup and maintenance

The first job installs CPython and pinned wheels below the versioned Application Support folder. The app verifies the runtime archive and wheel downloads and checks the selected model files before every use. Model data uses safetensors. No Python code is loaded from the model repository.

| Component | Source of truth |
| --- | --- |
| App metadata | [Info.plist](../Sources/Info.plist) |
| CPython URL and digest | [start.sh](../Engine/start.sh) |
| Platform-specific wheels | [runtime.json](../Engine/runtime.json) |
| Model revision | [setup.py](../Engine/setup.py) |
| Model file digests | [models.sha256](../Engine/models.sha256) |

When changing the Python version or wheel set, bump the cache directory version in the app and test script. Recheck model shapes and filenames before updating the model revision.

## Verification

Run the offline manifest checks with `python3 Tests/check.py`. The GitHub Actions job checks the manifests, builds the app and verifies the archive on macOS. It does not perform GPU inference.

On an Apple silicon Mac, use a short WAV containing both vocals and instruments for the full test. This launches a muted test app and downloads both models if missing.

```sh
Tests/smoke.sh "/path/to/a short mix.wav"
```

The test checks both model paths, matching frame counts, distinct nonempty outputs, sample format, playback, pause, track switching, cancellation and invalid input. Test files live in a temporary folder. The model cache remains available.

## Release builds

Update the bundle version, run `Tools/package.sh`, then verify the ZIP and checksum in `build/`. The script uses an ad hoc signature. A Developer ID signature and Apple notarization are separate steps and are not part of this build.
