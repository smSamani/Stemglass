# Third-party components

The app archive contains the Swift executable, icon, project scripts and manifests. It does not ship pretrained weights, a Python runtime, FFmpeg or third-party wheels. The setup process fetches these components from their respective hosts.

- [Python standalone builds](https://github.com/astral-sh/python-build-standalone/releases/tag/20261215) supply CPython 3.11.18 for arm64.
- [Apple MLX](https://github.com/ml-explore/mlx) and [mlx-audio-separator](https://github.com/ssmall256/mlx-audio-separator) provide inference. [NumPy](https://numpy.org/) handles buffering.
- [imageio-ffmpeg](https://github.com/imageio/imageio-ffmpeg) supplies the [FFmpeg](https://ffmpeg.org/) executable. The executable has its own licensing terms.
- [Gabox](https://huggingface.co/GaboxR67/MelBandRoformers) created InstV7n. The MLX conversion is by ssmall256.
- [Roman Solovyev (ZFTurbo)](https://github.com/ZFTurbo/Music-Source-Separation-Training) created the vocals v1 checkpoint. Xocialize converted it for MLX.

Both models come from the [pinned MLX catalog](https://huggingface.co/ssmall256/mlx-audio-separator/tree/679ec88c16a262170d617b02ee7f25da6dd137eb). Its [third-party notices](https://huggingface.co/ssmall256/mlx-audio-separator/blob/679ec88c16a262170d617b02ee7f25da6dd137eb/THIRD_PARTY_NOTICES.md) document the provenance of the weights, including the absence of a recorded redistribution license for InstV7n and the timing of the ZFTurbo license. Consult the original authors for permissions beyond the documented terms.
