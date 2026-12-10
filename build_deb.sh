#!/usr/bin/env bash
set -euo pipefail

# 在 macOS 上无需安装 Theos，直接用 Xcode 命令行工具编译 WCLiquidGlass.dylib 并打包为标准 .deb

OUT_DIR="dist"
STAGE_DIR="build_deb_stage"
DYLIB_NAME="WCLiquidGlass.dylib"
DEB_NAME="WCLiquidGlass_1.0.0_iphoneos-arm.deb"

rm -rf "$OUT_DIR" "$STAGE_DIR"
mkdir -p "$OUT_DIR"
mkdir -p "$STAGE_DIR/DEBIAN"
mkdir -p "$STAGE_DIR/Library/MobileSubstrate/DynamicLibraries"

echo "==> Compiling $DYLIB_NAME (arm64, zero external dependencies)..."
xcrun -sdk iphoneos clang \
  -arch arm64 \
  -miphoneos-version-min=14.0 \
  -dynamiclib \
  -fobjc-arc \
  -O2 \
  -framework Foundation \
  -install_name "@rpath/$DYLIB_NAME" \
  -o "$OUT_DIR/$DYLIB_NAME" \
  Tweak.m

# ad-hoc 签名（方便直接分发，全能签注入时会自动用你的证书重签）
codesign -f -s - "$OUT_DIR/$DYLIB_NAME"

echo "==> Checking dynamic library dependencies:"
otool -L "$OUT_DIR/$DYLIB_NAME"

echo "==> Packaging $DEB_NAME..."
cp control "$STAGE_DIR/DEBIAN/control"
cp "$OUT_DIR/$DYLIB_NAME" "$STAGE_DIR/Library/MobileSubstrate/DynamicLibraries/$DYLIB_NAME"
cp WCLiquidGlass.plist "$STAGE_DIR/Library/MobileSubstrate/DynamicLibraries/WCLiquidGlass.plist"
chmod 0755 "$STAGE_DIR/Library/MobileSubstrate/DynamicLibraries/$DYLIB_NAME"
chmod 0644 "$STAGE_DIR/DEBIAN/control" "$STAGE_DIR/Library/MobileSubstrate/DynamicLibraries/WCLiquidGlass.plist"

if command -v dpkg-deb >/dev/null 2>&1; then
  dpkg-deb -Zgzip -b "$STAGE_DIR" "$OUT_DIR/$DEB_NAME"
else
  # 无需安装 dpkg：用标准 tar + ar 构建合法的 Debian .deb 包
  TMP_DEB="$STAGE_DIR/_deb_tmp"
  mkdir -p "$TMP_DEB"
  printf "2.0\n" > "$TMP_DEB/debian-binary"
  COPYFILE_DISABLE=1 tar -czf "$TMP_DEB/control.tar.gz" -C "$STAGE_DIR/DEBIAN" .
  COPYFILE_DISABLE=1 tar -czf "$TMP_DEB/data.tar.gz" -C "$STAGE_DIR" Library
  (cd "$TMP_DEB" && ar -r "../../$OUT_DIR/$DEB_NAME" debian-binary control.tar.gz data.tar.gz)
fi

rm -rf "$STAGE_DIR"
echo "==> Done!"
ls -lh "$OUT_DIR/$DYLIB_NAME" "$OUT_DIR/$DEB_NAME"
