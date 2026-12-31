#!/bin/zsh
set -euo pipefail
umask 022
TASK_ROOT="${0:A:h:h}"
TASK_VERSION="${1:-1.1.0}"
TASK_BUILD_NUMBER="${2:-6}"
cd "$TASK_ROOT"
if [[ ! "$TASK_VERSION" =~ '^[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.]+)?$' ]]; then
    print -u2 "版本号格式无效。"
    exit 1
fi
TASK_INTEL_BUILD="${ZHIJIAN_INTEL_BUILD:-.build-intel}"
"$TASK_ROOT/scripts/build.sh" "${TASK_VERSION%%-*}" "$TASK_BUILD_NUMBER"
TASK_NATIVE_BIN="$(swift build -c release --show-bin-path)"
swift build -c release --triple x86_64-apple-macosx14.0 --scratch-path "$TASK_INTEL_BUILD" --product ZhijianApp
swift build -c release --triple x86_64-apple-macosx14.0 --scratch-path "$TASK_INTEL_BUILD" --product zhijian
TASK_INTEL_BIN="$(swift build -c release --triple x86_64-apple-macosx14.0 --scratch-path "$TASK_INTEL_BUILD" --show-bin-path)"
TASK_APP="$TASK_ROOT/build/知间.app"
for TASK_PRODUCT in ZhijianApp zhijian; do
    lipo -create "$TASK_NATIVE_BIN/$TASK_PRODUCT" "$TASK_INTEL_BIN/$TASK_PRODUCT" -output "$TASK_APP/Contents/MacOS/$TASK_PRODUCT"
    lipo "$TASK_APP/Contents/MacOS/$TASK_PRODUCT" -verify_arch arm64 x86_64
done
codesign --force --deep --sign - "$TASK_APP"
codesign --verify --deep --strict "$TASK_APP"
mkdir -p "$TASK_ROOT/dist"
TASK_ARCHIVE="Zhijian-$TASK_VERSION-macOS-universal"
ditto -c -k --sequesterRsrc --keepParent "$TASK_APP" "$TASK_ROOT/dist/$TASK_ARCHIVE.zip"
TASK_STAGE="$(mktemp -d "${TMPDIR:-/tmp}/zhijian-release.XXXXXX")"
trap 'rm -rf "$TASK_STAGE"' EXIT
ditto "$TASK_APP" "$TASK_STAGE/知间.app"
ln -s /Applications "$TASK_STAGE/Applications"
cp "$TASK_ROOT/docs/INSTALL.zh-CN.txt" "$TASK_STAGE/首次打开说明.txt"
hdiutil create -volname "知间 $TASK_VERSION" -srcfolder "$TASK_STAGE" -ov -format UDZO "$TASK_ROOT/dist/$TASK_ARCHIVE.dmg"
hdiutil verify "$TASK_ROOT/dist/$TASK_ARCHIVE.dmg"
cd "$TASK_ROOT/dist"
shasum -a 256 "$TASK_ARCHIVE.dmg" "$TASK_ARCHIVE.zip" > SHA256SUMS.txt
print "通用版已生成：$TASK_ROOT/dist"
