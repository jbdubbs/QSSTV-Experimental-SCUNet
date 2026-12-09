#!/bin/bash
# Build the SCUNet module for this Linux machine into dist/<platform>/ (issue #236):
#   tools/scunet/build-linux.sh [onnxruntime-dir] [scunet256.onnx]
# onnxruntime-dir is an unpacked onnxruntime-linux-*-1.22.0 release (include/ and lib/); downloaded when not given.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ARCH=$(uname -m); case $ARCH in x86_64) P=linux-x86_64; O=x64;; aarch64) P=linux-arm64; O=aarch64;; *) echo "unsupported $ARCH"; exit 2;; esac
ORTV=1.22.0
OUT=${DIST:-$HERE/dist}/$P
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
ORT=${1:-}
if [ -z "$ORT" ]; then
  curl -sSL -o "$W/ort.tgz" "https://github.com/microsoft/onnxruntime/releases/download/v$ORTV/onnxruntime-linux-$O-$ORTV.tgz"
  tar xzf "$W/ort.tgz" -C "$W"; ORT=$W/onnxruntime-linux-$O-$ORTV
fi
MODEL=${2:-$HERE/scunet256.onnx}
[ -f "$MODEL" ] || { echo "no $MODEL: run export_onnx.py first"; exit 2; }
mkdir -p "$OUT"
g++ -O2 -std=c++17 -I"$ORT/include" "$HERE/qsstv-scunet.cpp" -L"$ORT/lib" -lonnxruntime -Wl,-rpath,'$ORIGIN' -o "$OUT/qsstv-scunet"
cp -L "$ORT/lib/libonnxruntime.so.$ORTV" "$OUT/libonnxruntime.so.1"      # the name the helper asks for (its soname)
cp "$MODEL" "$OUT/scunet256.onnx"
cp "$ORT/LICENSE" "$OUT/LICENSE-onnxruntime.txt"
if [ -f "$HERE/LICENSE-SCUNet.txt" ]; then cp "$HERE/LICENSE-SCUNet.txt" "$OUT/LICENSE-SCUNet.txt"; else cp "$HERE/../../src/nr/SCUNET_LICENSE" "$OUT/LICENSE-SCUNet.txt"; fi
echo "built $OUT"; ls -l "$OUT"
