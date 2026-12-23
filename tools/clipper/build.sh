#!/bin/bash
# Builds the small video helper that CR8V Station carries for clips: FFmpeg
# (LGPL 2.1 or later) with OpenH264 (BSD), without any network code.
#   tools/clipper/build.sh linux|windows WORKDIR
# Needs gcc, g++, nasm, make, curl; for Windows also gcc/g++-mingw-w64-x86-64.
# The result goes to app/clipper/, with its licences next to it.
set -eu
system=$1; work=$2; root=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$work/$system"; cd "$work"
get() { [ -e "$1" ] || curl -fsSL -o "$1" "$2"; echo "$3  $1" | sha256sum -c - >/dev/null; }
get ff.tgz https://codeload.github.com/FFmpeg/FFmpeg/tar.gz/refs/tags/n7.1.1 f117507dc501f2a6c11f9241d8d0c3213846cfad91764361af37befd6b6c523d
get oh.tgz https://codeload.github.com/cisco/openh264/tar.gz/refs/tags/v2.6.0 558544ad358283a7ab2930d69a9ceddf913f4a51ee9bf1bfb9e377322af81a69
cd "$system"; tar xzf ../ff.tgz; tar xzf ../oh.tgz
out=$PWD/out; cores=${CORES:-2}
if [ "$system" = windows ]; then
  p=x86_64-w64-mingw32-
  make -s -C openh264-2.6.0 -j"$cores" OS=mingw_nt ARCH=x86_64 CC=${p}gcc CXX=${p}g++ AR=${p}ar PREFIX="$out" install-static
  cross="--enable-cross-compile --cross-prefix=$p --target-os=mingw32 --arch=x86_64"; name=windows.bin; exe=ffmpeg.exe
else
  make -s -C openh264-2.6.0 -j"$cores" ARCH=x86_64 PREFIX="$out" install-static
  cross=""; name=linux.bin; exe=ffmpeg
fi
cd FFmpeg-n7.1.1
# This release forgets a file its H.264 reader needs when H.265 is left out.
grep -q 'H264_SEI) += aom' libavcodec/Makefile || echo 'OBJS-$(CONFIG_H264_SEI) += aom_film_grain.o' >> libavcodec/Makefile
PKG_CONFIG_PATH=$out/lib/pkgconfig PKG_CONFIG_LIBDIR=$out/lib/pkgconfig ./configure $cross --pkg-config=pkg-config --pkg-config-flags=--static \
  --extra-ldflags=-static --extra-libs="-lstdc++ -lpthread -lm" --disable-everything --disable-autodetect --disable-network --disable-doc --disable-debug \
  --disable-ffplay --disable-ffprobe --disable-shared --enable-static --enable-small --enable-pthreads --disable-w32threads \
  --enable-libopenh264 --enable-encoder=libopenh264,aac,mjpeg,rawvideo,pcm_s16le --enable-decoder=h264,aac,rawvideo,pcm_f32le,pcm_s16le \
  --enable-parser=h264,aac --enable-demuxer=matroska,mpegts,concat,mov --enable-muxer=segment,mpegts,mp4,rawvideo,pcm_s16le,image2 \
  --enable-bsf=h264_mp4toannexb,aac_adtstoasc,extract_extradata --enable-protocol=file,pipe --enable-swscale --enable-swresample \
  --enable-filter=scale,format,aresample,aformat,null,anull,fps,setpts,trim,atrim > configure.log 2>&1 || { tail -5 configure.log ffbuild/config.log; exit 1; }
make -s -j"$cores" > make.log 2>&1 || { tail -20 make.log; exit 1; }
mkdir -p "$root/app/clipper"; cp "$exe" "$root/app/clipper/$name"
${p:-}strip "$root/app/clipper/$name"
cat COPYING.LGPLv2.1 > "$root/app/clipper/LICENSE-FFmpeg.txt"; cat ../openh264-2.6.0/LICENSE > "$root/app/clipper/LICENSE-OpenH264.txt"
ls -l "$root/app/clipper"
