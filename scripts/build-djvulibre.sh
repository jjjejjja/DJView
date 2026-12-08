#!/usr/bin/env bash
#
# Собирает DjVuLibre как статический XCFramework для iOS.
# Требуется macOS с Xcode и autotools:
#   brew install autoconf automake libtool
#
# Использование:
#   DJVU_VERSION=3.5.27.1 ./scripts/build-djvulibre.sh
#
# Результат: packages/DjVuKit/Vendor/DjVuLibre.xcframework

set -euo pipefail

DJVU_VERSION="${DJVU_VERSION:-3.5.27.1}"
MIN_IOS="${MIN_IOS:-17.0}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${ROOT}/build/djvulibre"
SRC="${WORK}/src"
OUT="${ROOT}/packages/DjVuKit/Vendor"
LOG_DIR="${WORK}/logs"

mkdir -p "$WORK" "$OUT" "$LOG_DIR"

echo "==> DjVuLibre ${DJVU_VERSION}"

if [ ! -d "$SRC" ]; then
  git clone --depth 1 --branch "upstream/${DJVU_VERSION}" \
    https://github.com/barak/djvulibre.git "$SRC"
fi

if [ ! -x "$SRC/configure" ]; then
  # Homebrew ставит libtoolize как glibtoolize.
  if command -v glibtoolize >/dev/null 2>&1; then
    export LIBTOOLIZE="$(command -v glibtoolize)"
  fi
  ( cd "$SRC" && autoreconf -fi )
fi

HEADERS="${WORK}/headers"
rm -rf "$HEADERS"
mkdir -p "$HEADERS"
cp "$SRC"/libdjvu/*.h "$HEADERS"/

build_slice() {
  local sdk="$1"
  local arch="$2"
  local platform_flag="$3"
  local name="$4"

  local dir="${WORK}/${name}"
  local sdkpath
  sdkpath="$(xcrun --sdk "$sdk" --show-sdk-path)"
  local cc cxx ar ranlib strip
  cc="$(xcrun --sdk "$sdk" -f clang)"
  cxx="$(xcrun --sdk "$sdk" -f clang++)"
  ar="$(xcrun --sdk "$sdk" -f ar)"
  ranlib="$(xcrun --sdk "$sdk" -f ranlib)"
  strip="$(xcrun --sdk "$sdk" -f strip)"

  local flags="-arch ${arch} -isysroot ${sdkpath} ${platform_flag}${MIN_IOS} -O2 -fcommon -fPIC -DNDEBUG"

  # Для x86_64-симулятора host и build совпадают, и configure решает,
  # что сборка нативная, после чего пытается запустить iOS-бинарник.
  # Другой host OS заставляет его включить режим кросс-компиляции.
  local host="${arch}-apple-darwin"
  if [ "$arch" = "x86_64" ]; then
    host="x86_64-apple-ios"
  fi

  echo "==> ${name} (${sdk}/${arch})"

  rm -rf "$dir"
  mkdir -p "$dir"
  cp -Rp "$SRC" "$dir/src"
  rm -rf "$dir/src/.git"

  ( cd "$dir/src" && ./configure \
      --host="${host}" \
      --build="$(uname -m)-apple-darwin" \
      --prefix="${dir}/prefix" \
      --disable-shared \
      --enable-static \
      --disable-xmltools \
      --disable-desktopfiles \
      CC="$cc" \
      CXX="$cxx" \
      AR="$ar" \
      RANLIB="$ranlib" \
      STRIP="$strip" \
      CFLAGS="$flags" \
      CXXFLAGS="$flags -std=c++11" \
      LDFLAGS="$flags" \
      > "${LOG_DIR}/${name}-configure.log" 2>&1 )

  # cp -R меняет mtime, из-за чего make уходит в am--refresh и запускает
  # configure параллельно с самим собой. Выравниваем метки времени.
  find "$dir/src" -exec touch -t 200001010101.01 {} +

  make -C "$dir/src/libdjvu" -j"$(sysctl -n hw.ncpu)" \
      > "${LOG_DIR}/${name}-build.log" 2>&1

  cp "$dir/src/libdjvu/.libs/libdjvulibre.a" "${WORK}/${name}.a"
}

build_slice iphoneos arm64 "-miphoneos-version-min=" device-arm64
build_slice iphonesimulator arm64 "-mios-simulator-version-min=" simulator-arm64
build_slice iphonesimulator x86_64 "-mios-simulator-version-min=" simulator-x86_64

echo "==> Собираю universal-библиотеку для симулятора"
lipo -create \
  "${WORK}/simulator-arm64.a" \
  "${WORK}/simulator-x86_64.a" \
  -output "${WORK}/libdjvulibre-simulator.a"

rm -rf "$OUT/DjVuLibre.xcframework"
xcodebuild -create-xcframework \
  -library "${WORK}/device-arm64.a" \
  -headers "$HEADERS" \
  -library "${WORK}/libdjvulibre-simulator.a" \
  -headers "$HEADERS" \
  -output "$OUT/DjVuLibre.xcframework"

echo "==> Готово: $OUT/DjVuLibre.xcframework"
