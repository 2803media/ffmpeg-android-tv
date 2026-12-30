#!/bin/bash
# Builds the TrueHD, MLP, DTS, AC-3 and E-AC-3 audio decoders of FFmpeg for Android (ARM 32 and 64 bits).
# Needs Android NDK 26.1.10909125 and CMake 3.22.1 from the Android SDK. See README.md.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
NDK="$SDK/ndk/26.1.10909125"
CMAKE="$SDK/cmake/3.22.1/bin"
WORK="${FFMPEG_WORK:-$HOME/media3-ffmpeg}"
# A released version, never a branch: its exact sources must be provided (LGPL).
VERSION=6.1.7
OUT="${FFMPEG_OUT:-$ROOT/jniLibs}"
FFMPEG="$WORK/ffmpeg-$VERSION"
HOST=darwin-x86_64
[ "$(uname)" = Linux ] && HOST=linux-x86_64

mkdir -p "$WORK"
[ -d "$FFMPEG" ] || git clone --depth 1 --branch "n$VERSION" https://git.ffmpeg.org/ffmpeg.git "$FFMPEG"
[ -d "$WORK/media" ] || git clone --depth 1 --branch 1.6.1 https://github.com/androidx/media.git "$WORK/media"

JNI="$WORK/media/libraries/decoder_ffmpeg/src/main/jni"
ln -sfn "$FFMPEG" "$JNI/ffmpeg"

# Media3's script, stopped before the two x86 processors and changed to build shared libraries, so that
# FFmpeg stays apart from the binding code (LGPL). 16 KB pages are asked for them too.
awk '/--libdir=android-libs\/x86 /{exit} {print}' "$JNI/build_ffmpeg.sh" | sed '$d' \
    | sed -e 's/--enable-static$/--disable-static/' \
          -e 's/--disable-shared$/--enable-shared --extra-ldsoflags=-Wl,-z,max-page-size=16384/' > "$WORK/build_arm.sh"
grep -q -- --enable-shared "$WORK/build_arm.sh" || { echo "Media3 script has changed, check it." >&2; exit 1; }
rm -rf "$FFMPEG/android-libs" "$WORK/out" "$WORK/jni"
bash "$WORK/build_arm.sh" "$WORK/media/libraries/decoder_ffmpeg/src/main" "$NDK" "$HOST" 26 truehd mlp dca ac3 eac3

# Media3's CMakeLists, linking the shared libraries instead of the static ones.
mkdir -p "$WORK/jni"
ln -s "$FFMPEG" "$WORK/jni/ffmpeg"
cp "$JNI/ffmpeg_jni.cc" "$WORK/jni/"
sed -e 's/^\( *\)STATIC$/\1SHARED/' -e 's/lib${ffmpeg_lib}\.a)/lib${ffmpeg_lib}.so)/' "$JNI/CMakeLists.txt" > "$WORK/jni/CMakeLists.txt"

rm -rf "$OUT"
for abi in armeabi-v7a arm64-v8a; do
    "$CMAKE/cmake" -S "$WORK/jni" -B "$WORK/out/$abi" -G Ninja -DCMAKE_MAKE_PROGRAM="$CMAKE/ninja" \
        -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
        -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-26 -DCMAKE_BUILD_TYPE=Release
    "$CMAKE/cmake" --build "$WORK/out/$abi"
    mkdir -p "$OUT/$abi"
    for lib in "$WORK/out/$abi/libffmpegJNI.so" "$FFMPEG/android-libs/$abi"/lib{avcodec,avutil,swresample}.so; do
        "$NDK/toolchains/llvm/prebuilt/$HOST/bin/llvm-strip" \
            -o "$OUT/$abi/$(basename "$lib")" "$lib"
    done
done
