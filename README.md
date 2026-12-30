# FFmpeg audio decoders for Android TV

Sources and build instructions of the FFmpeg libraries shipped in our Android TV media player, as required by the
GNU LGPL 2.1.

## What is shipped

- FFmpeg 6.1.7 (tag `n6.1.7`, commit `64f08760e20e4b48b5278f1cc1f8829f3c198f5c`), **unmodified**.
- Libraries: `libavcodec.so`, `libavutil.so`, `libswresample.so`, for `armeabi-v7a` and `arm64-v8a`.
- Decoders: `truehd`, `mlp`, `dca`, `ac3`, `eac3` only. No `--enable-gpl`, no `--enable-nonfree`, no `--enable-version3`.
- They are loaded by `libffmpegJNI.so`, built from the `decoder_ffmpeg` module of
  [AndroidX Media3 1.6.1](https://github.com/androidx/media/tree/1.6.1/libraries/decoder_ffmpeg) (Apache License 2.0).

## Source code

Each [release](../../releases) of this repository carries the source archive of the version shipped.

`ffmpeg-6.1.7.tar.xz`, SHA-256:

    db5b3f7b268989b6bb7089bd6a2fa3dc3a7154dcce641eab7c22da67c8285b42

## Build

On macOS or Linux, with the Android SDK, NDK `26.1.10909125` and CMake `3.22.1`:

    scripts/build-ffmpeg.sh

The script gets FFmpeg and Media3 at the versions above and writes the libraries to `jniLibs/`.
`scripts/media3-build-arm.sh` shows the exact `configure` options: it is Media3's script, changed to build shared
libraries with 16 KB pages.

## Replacing the libraries

The FFmpeg libraries are separate files inside the APK, under `lib/<abi>/`. To use your own build, replace them in the
APK, then align and sign it again (`zipalign`, `apksigner`).

## Licence

FFmpeg is licensed under the [GNU LGPL 2.1 or later](COPYING.LGPLv2.1). This project is not affiliated with FFmpeg.
